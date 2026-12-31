class_name TravelCutscene
extends RefCounted
## Viagem entre estados, depois de se classificar numa região.
##
## Continua o mapa da tela "CLASSIFICADO!": o avião da equipe decola do estado
## que ficou para trás e voa até o próximo, com a câmera atrás dele e a rota
## se acendendo no mapa. Na chegada ele solta um cartão-postal do estado, que
## vem girando até a câmera e leva o carimbo do correio com o número da
## região. Depois de [constant END], o aviso para continuar pisca. Confirmar
## antes disso pula para o cartão.
##
## Tudo depende só de [member time], então pular é avançar o relógio. O mapa é
## o [BrazilMap]; a arte vem de tools/art/make_brazil_map.py e make_travel.py
## e, os marcos dos estados, de tools/art/make_landmarks.py.

const PLANE_PATH := "res://assets/ui/travel_plane.png"
const STAMP_PATH := "res://assets/ui/travel_stamp.png"
const POSTCARDS_PATH := "res://assets/ui/postcards.png"
const POSTCARDS_META := "res://data/postcards.json"
const LANDMARKS_PATH := "res://assets/sprites/landmarks.png"
const LANDMARKS_META := "res://data/landmarks.json"

## Linha do tempo (segundos desde o início da cena).
const PLANE_IN := 0.2  ## O avião decola.
const PLANE_ARRIVE := 3.7
const CARD_AT := 3.7  ## O cartão se solta.
const CARD_LAND := 4.7
const STAMP_AT := 5.1
const END := 5.7

## Som de cada momento: [tempo, efeito, tom, volume em dB].
const CUES := [
	[PLANE_IN, "plane", 1.0, -2.0],
	[CARD_AT, "whoosh", 1.3, -6.0],
	[STAMP_AT, "stamp", 1.0, 0.0],
]

const PLANE_FRAME := Vector2(56, 56)  ## O quadro seguinte é a sombra.
const CLIMB := 14.0  ## Distância da sombra no meio do voo.
const STAMP_AT_PICTURE := Vector2(104, 3)
const STAMP_RING := Vector2(20, 20)  ## Centro do anel do carimbo.

const CARD_SIZE := Vector2(268, 168)
const CARD_CENTER_Y := 116.0
const PICTURE := Rect2(6, 6, 256, 112)
const LANDMARK_BASE := 107.0  ## Base dos marcos dentro da foto.
const LANDMARK_HALF := 128.0  ## Cada painel tem um marco em cada ponta.
const PAPER := Color("f6f0dc")
const PAPER_EDGE := Color("cdbf98")
const CARD_INK := Color("2a2c44")

var time := 0.0
var _from := ""
var _to := ""
var _to_label := ""  ## Com a sigla, para a faixa de cima.
var _from_id := ""
var _to_id := ""
var _done: Array[String] = []  ## Estados já vencidos.
var _first_race := ""
var _number := ""
var _sounds := true
var _card_src := Rect2()
var _landmark_src := Rect2()
var _title_color := UiKit.ACCENT


## [param from] é o nome, com a sigla, do estado que ficou para trás e
## [param career] já está no próximo.
func _init(from: String, championship: Championship, career: CareerState, sounds := true) -> void:
	var to := championship.stage_of(career)
	var region := championship.region(career.region_index)
	_from = from.to_upper()
	_to = String(region.name).to_upper()
	_to_label = Championship.label_of(region).to_upper()
	_first_race = String(championship.race(career.region_index, 0).name)
	_number = "%d/%d" % [to + 1, championship.region_count()]
	_sounds = sounds
	var id := String(region.id)
	_card_src = rect_of(read_json(POSTCARDS_META).get(id, [0, 0, 256, 112]))
	_landmark_src = rect_of(read_json(LANDMARKS_META).panels.get(id, [0, 0, 0, 0]))
	_to_id = id
	_from_id = career.route[maxi(to - 1, 0)]
	_done = career.route.slice(0, to)


static func read_json(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


static func rect_of(r: Array) -> Rect2:
	return Rect2(r[0], r[1], r[2], r[3])


## O cartão já chegou e a cena espera o jogador.
func finished() -> bool:
	return time >= END


## Pula direto para o cartão carimbado, sem os sons do caminho.
func skip() -> void:
	if time < END:
		time = END
		if _sounds:
			Audio.play("stamp")


func tick(delta: float) -> void:
	var before := time
	time += delta
	if not _sounds:
		return
	for cue: Array in CUES:
		if before < cue[0] and time >= cue[0]:
			Audio.play(cue[1], cue[2], cue[3])


# --- Movimento ----------------------------------------------------------------


static func _progress(now: float, from: float, to: float) -> float:
	return clampf((now - from) / (to - from), 0.0, 1.0)


## Quanto do voo já foi feito, de 0 a 1: decola e pousa devagar.
func flight() -> float:
	return smoothstep(PLANE_IN, PLANE_ARRIVE, time)


## Lugar do avião no mapa: a rota faz um arco leve entre as duas capitais.
func plane_position(at := -1.0) -> Vector2:
	var t := flight() if at < 0.0 else at
	var from := BrazilMap.center(_from_id)
	var to := BrazilMap.center(_to_id)
	var side := (to - from).orthogonal() * 0.16
	return from.lerp(to, t) + side * sin(t * PI)


# --- Desenho ------------------------------------------------------------------


## Mapa, rota e avião, na tela toda.
func draw_backdrop(ci: CanvasItem, full: Vector2) -> void:
	var here := plane_position()
	var arrived := time >= PLANE_ARRIVE
	var origin := BrazilMap.draw(ci, full, here, _done, _to_id if arrived else "", time)
	_draw_route(ci, origin)
	if time < CARD_LAND:
		_draw_plane(ci, origin + here)


## Rota: pontos que acendem entre as duas capitais.
func _draw_route(ci: CanvasItem, origin: Vector2) -> void:
	var span := BrazilMap.center(_from_id).distance_to(BrazilMap.center(_to_id))
	var dots := maxi(4, int(span / 7.0))
	var done := flight()
	for i in dots + 1:
		var t := float(i) / dots
		var at := (origin + plane_position(t)).round()
		ci.draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), UiKit.INK)
		var lit := t <= done and done > 0.0
		ci.draw_rect(Rect2(at - Vector2.ONE, Vector2(2, 2)), UiKit.ACCENT if lit else UiKit.ICE)
	for id: String in [_from_id, _to_id]:
		var at := (origin + BrazilMap.center(id)).round()
		ci.draw_rect(Rect2(at - Vector2(4, 4), Vector2(8, 8)), UiKit.INK)
		ci.draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), UiKit.ICE)
		ci.draw_rect(Rect2(at - Vector2.ONE * 2, Vector2(4, 4)), UiKit.BAD)


func _draw_plane(ci: CanvasItem, at: Vector2) -> void:
	var t := flight()
	var ahead := plane_position(minf(t + 0.02, 1.0)) - plane_position(maxf(t - 0.02, 0.0))
	var high := sin(t * PI)
	var sheet := UiKit.texture(PLANE_PATH)
	var size := PLANE_FRAME * (0.7 + 0.3 * high)
	var dest := Rect2(-size / 2.0, size)
	var shadow := at + Vector2(0.6, 1.0) * CLIMB * high + Vector2(1, 2)
	ci.draw_set_transform(shadow.round(), ahead.angle())
	ci.draw_texture_rect_region(
		sheet, dest, Rect2(Vector2(PLANE_FRAME.x, 0), PLANE_FRAME), Color(0, 0, 0, 0.35)
	)
	ci.draw_set_transform(at.round(), ahead.angle())
	ci.draw_texture_rect_region(sheet, dest, Rect2(Vector2.ZERO, PLANE_FRAME))
	ci.draw_set_transform(Vector2.ZERO)


## Nomes dos estados e cartão, no conteúdo 320x224 centrado.
func draw(ci: CanvasItem, size: Vector2) -> void:
	var there := UiKit.ICE if time < PLANE_ARRIVE else UiKit.GOOD
	ci.draw_rect(Rect2(8, 6, size.x - 16, 16), Color(UiKit.INK, 0.72))
	PixelFont.draw_outlined(ci, Vector2(14, 17), _from, 8, UiKit.WHITE)
	PixelFont.draw_outlined(ci, Vector2(size.x / 2, 17), ">", 8, UiKit.ACCENT, 0)
	PixelFont.draw_outlined(ci, Vector2(size.x - 14, 17), _to_label, 8, there, 1)
	if time >= CARD_AT:
		_draw_card(ci, size)
	if finished() and fmod(time - END, 1.0) < 0.65:
		PixelFont.draw_outlined(
			ci, Vector2(size.x / 2, size.y - 8), "START / ENTER: ir para os boxes", 8, UiKit.ICE, 0
		)


## Cartão: sai pequeno de onde o avião está e vem girando até a câmera.
func _draw_card(ci: CanvasItem, size: Vector2) -> void:
	var t := _progress(time, CARD_AT, CARD_LAND)
	var eased := 1.0 - pow(1.0 - t, 3.0)
	var from := Vector2(size.x / 2.0, size.y * BrazilMap.FOCUS)
	var center := from.lerp(Vector2(size.x / 2.0, CARD_CENTER_Y), eased)
	# Passa um pouco do tamanho e assenta; o carimbo dá outro tranco.
	var zoom := lerpf(0.06, 1.0, eased) + sin(t * PI) * 0.12
	var hit := time - STAMP_AT
	if hit >= 0.0 and hit < 0.12:
		center.y += 2.0
	var angle := (1.0 - eased) * -TAU * 1.25
	# O ponto (0, 0) do cartão é o canto dele; o resto é desenhado a partir daí.
	var base := Display.center_offset(ci.get_viewport_rect().size, size)
	var turn := Transform2D(angle, Vector2(zoom, zoom), 0.0, base + center)
	var corner := turn * (-CARD_SIZE / 2.0)
	ci.draw_set_transform_matrix(Transform2D(turn.x, turn.y, corner.round()))
	_draw_card_face(ci)
	if hit >= 0.0:
		_draw_stamp(ci, hit)
	ci.draw_set_transform(base)


## Corpo do nome do estado no cartão; os compridos usam a letra menor.
static func title_size(text: String) -> int:
	return 32 if UiKit.text_width(text, 32) <= CARD_SIZE.x - 8 else 16


func _draw_card_face(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(Vector2(4, 5), CARD_SIZE), Color(0, 0, 0, 0.45))
	ci.draw_rect(Rect2(Vector2.ZERO, CARD_SIZE).grow(1), UiKit.INK)
	ci.draw_rect(Rect2(Vector2.ZERO, CARD_SIZE), PAPER)
	ci.draw_rect(Rect2(0, CARD_SIZE.y - 2, CARD_SIZE.x, 2), PAPER_EDGE)
	ci.draw_rect(PICTURE.grow(1), UiKit.INK)
	ci.draw_texture_rect_region(UiKit.texture(POSTCARDS_PATH), PICTURE, _card_src)
	# Os dois marcos do estado: as pontas do painel, lado a lado.
	var tall := _landmark_src.size.y
	var half := Vector2(LANDMARK_HALF, tall)
	var top := PICTURE.position + Vector2(0, LANDMARK_BASE - tall)
	var sheet := UiKit.texture(LANDMARKS_PATH)
	ci.draw_texture_rect_region(sheet, Rect2(top, half), Rect2(_landmark_src.position, half))
	var right := _landmark_src.position + Vector2(_landmark_src.size.x - LANDMARK_HALF, 0)
	ci.draw_texture_rect_region(
		sheet, Rect2(top + Vector2(LANDMARK_HALF, 0), half), Rect2(right, half)
	)
	var middle := CARD_SIZE.x / 2.0
	var title := title_size(_to)
	var base := 145 if title == 32 else 140
	UiKit.bold_outlined(ci, Vector2(middle, base), _to, title, _title_color, 0)
	var line := Lang.t("Primeira parada: %s") % _first_race
	var width := UiKit.text_width(line, 8)
	ci.draw_string(
		PixelFont.get_font(),
		Vector2(floorf(middle - width / 2.0), 160),
		line,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		8,
		CARD_INK
	)


## Carimbo batido no céu da foto, entre os marcos: chega grande e encolhe até o papel.
func _draw_stamp(ci: CanvasItem, age: float) -> void:
	var stamp := UiKit.texture(STAMP_PATH)
	var size := stamp.get_size()
	var at := PICTURE.position + STAMP_AT_PICTURE
	var press := _progress(age, 0.0, 0.1)
	var grow := lerpf(1.6, 1.0, press)
	var ring := at + STAMP_RING
	ci.draw_circle(ring, 20.0 * grow, Color(PAPER, 0.8))
	ci.draw_texture_rect(stamp, Rect2(ring - STAMP_RING * grow, size * grow), false)
	if press < 1.0:
		return
	var width := UiKit.text_width(_number, 8)
	ci.draw_string(
		PixelFont.get_font(),
		ring + Vector2(-floorf(width / 2.0), 4),
		_number,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		8,
		CARD_INK
	)
