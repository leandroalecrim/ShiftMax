class_name TravelCutscene
extends RefCounted
## Viagem entre países, depois de se classificar numa região.
##
## Continua o globo da tela "CLASSIFICADO!": o planeta começa a girar, o avião
## de carga da equipe entra pela esquerda, cruza o céu enquanto a rota no alto
## da tela se completa e acelera para fora. No caminho ele solta um
## cartão-postal do próximo país, que vem girando até a câmera e leva o
## carimbo do correio com o número da região. Depois de [constant END], o
## aviso para continuar pisca. Confirmar antes disso pula para o cartão.
##
## Tudo depende só de [member time], então pular é avançar o relógio. A arte
## vem de tools/art/make_travel.py e, os marcos dos países, de
## tools/art/make_landmarks.py.

const SEA_PATH := "res://assets/ui/travel_sea.png"
const LAND_PATH := "res://assets/ui/travel_land.png"
const PLANE_PATH := "res://assets/ui/travel_plane.png"
const STAMP_PATH := "res://assets/ui/travel_stamp.png"
const POSTCARDS_PATH := "res://assets/ui/postcards.png"
const POSTCARDS_META := "res://data/postcards.json"
const LANDMARKS_PATH := "res://assets/sprites/landmarks.png"
const LANDMARKS_META := "res://data/landmarks.json"

## Linha do tempo (segundos desde o início da cena).
const PLANE_IN := 0.2
const PLANE_CRUISE := 1.7  ## O avião chega ao meio da tela.
const PLANE_LEAVE := 3.3  ## Acelera para fora.
const PLANE_GONE := 4.3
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

# Medidas de tools/art/make_globe.py e make_travel.py.
const GLOBE_R := 420.0
const GLOBE_TOP := 6.0
const PLANE_SIZE := Vector2(168, 64)
const PROPS: Array[Vector2] = [Vector2(117, 28), Vector2(103, 41)]  ## Eixos das hélices.
const TAIL_SMOKE: Array[Vector2] = [Vector2(84, 28), Vector2(70, 41)]
const STAMP_AT_PICTURE := Vector2(104, 3)
const STAMP_RING := Vector2(20, 20)  ## Centro do anel do carimbo.

const SPIN_DISTANCE := 780.0  ## Quanto o planeta gira, em pixels da faixa.
const PLANE_Y := 86.0  ## Centro do avião (conteúdo 320x224).
const CARD_SIZE := Vector2(268, 168)
const CARD_CENTER_Y := 116.0
const PICTURE := Rect2(6, 6, 256, 112)
const LANDMARK_BASE := 107.0  ## Base dos marcos dentro da foto.
const LANDMARK_HALF := 128.0  ## Cada painel tem um marco em cada ponta.
const PAPER := Color("f6f0dc")
const PAPER_EDGE := Color("cdbf98")
const CARD_INK := Color("2a2c44")
const PUFF := Color("dce8f6")
const BLADE := Color("e6f0f7")

var time := 0.0
var _from := ""
var _to := ""
var _first_race := ""
var _number := ""
var _sounds := true
var _card_src := Rect2()
var _landmark_src := Rect2()
var _title_color := UiKit.ACCENT
var _stars: Array = []  ## [x 0..1, y 0..1, distância]


## [param from] é o nome da região que ficou para trás e [param to] o índice
## da próxima em [param championship].
func _init(from: String, championship: Championship, to: int, sounds := true) -> void:
	var region := championship.region(to)
	_from = from.to_upper()
	_to = String(region.name).to_upper()
	_first_race = String(championship.race(to, 0).name)
	_number = "%d/%d" % [to + 1, championship.region_count()]
	_sounds = sounds
	var id := String(region.id)
	_card_src = _rect(_read(POSTCARDS_META).get(id, [0, 0, 256, 112]))
	_landmark_src = _rect(_read(LANDMARKS_META).panels.get(id, [0, 0, 0, 0]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 60:
		_stars.append([rng.randf(), rng.randf(), rng.randf_range(0.2, 1.0)])


static func _read(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


static func _rect(r: Array) -> Rect2:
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


## Giro do planeta: parte e para devagar.
func spin() -> float:
	return SPIN_DISTANCE * smoothstep(0.0, END, time)


## Centro do avião no conteúdo de largura [param width]; [param edge] é o
## quanto a tela passa do conteúdo em cada lado.
func plane_position(width: float, edge := 0.0) -> Vector2:
	var outside := edge + PLANE_SIZE.x / 2.0 + 10.0
	var enter := 1.0 - pow(1.0 - _progress(time, PLANE_IN, PLANE_CRUISE), 3.0)
	var leave := pow(_progress(time, PLANE_LEAVE, PLANE_GONE), 2.4)
	var x := lerpf(-outside, width * 0.46, enter)
	x += 12.0 * _progress(time, PLANE_CRUISE, PLANE_LEAVE)
	x = lerpf(x, width + outside, leave)
	var y := PLANE_Y + (1.0 - enter) * 26.0 - leave * 34.0 + sin(time * 2.6) * 2.5
	return Vector2(x, y)


# --- Desenho ------------------------------------------------------------------


## Espaço, estrelas e o globo girando, na tela toda.
func draw_backdrop(ci: CanvasItem, full: Vector2) -> void:
	ci.draw_rect(Rect2(Vector2.ZERO, full), UiKit.INK)
	var shown := _progress(time, 0.0, 0.8)
	for s: Array in _stars:
		var x := fposmod(s[0] * full.x - spin() * 0.12 * s[2], full.x)
		var at := Vector2(x, s[1] * (full.y - 60.0)).floor()
		ci.draw_rect(Rect2(at, Vector2.ONE), Color(UiKit.ICE, 0.7 * s[2] * shown))
	_draw_globe(ci, full)


func _draw_globe(ci: CanvasItem, full: Vector2) -> void:
	var sea := UiKit.texture(SEA_PATH)
	var land := UiKit.texture(LAND_PATH)
	var size := sea.get_size()
	var at := Vector2(floorf((full.x - size.x) / 2.0), full.y - size.y)
	ci.draw_texture(sea, at)
	# A faixa é plana: cada trecho com o mesmo topo desce até a curva do globo.
	var shift := floorf(spin())
	var start := 0
	var top := globe_top(0)
	for x in range(1, int(size.x) + 1):
		var next := globe_top(x) if x < int(size.x) else -1
		if next == top:
			continue
		var part := Vector2(x - start, size.y - top)
		ci.draw_texture_rect_region(
			land, Rect2(at + Vector2(start, top), part), Rect2(Vector2(start + shift, 0), part)
		)
		start = x
		top = next


## Primeira linha do globo na coluna [param x] da imagem.
static func globe_top(x: int) -> int:
	var dx := x + 0.5 - 256.0
	return ceili(GLOBE_TOP + GLOBE_R - sqrt(GLOBE_R * GLOBE_R - dx * dx) - 0.5)


## Avião, rota e cartão, no conteúdo 320x224 centrado. [param edge] é o quanto
## a tela passa do conteúdo em cada lado.
func draw(ci: CanvasItem, size: Vector2, edge := 0.0) -> void:
	if time < PLANE_GONE:
		_draw_plane(ci, plane_position(size.x, edge))
	_draw_route(ci, size)
	if time >= CARD_AT:
		_draw_card(ci, size)
	if finished() and fmod(time - END, 1.0) < 0.65:
		PixelFont.draw_outlined(
			ci, Vector2(size.x / 2, size.y - 8), "START / ENTER: ir para os boxes", 8, UiKit.ICE, 0
		)


func _draw_plane(ci: CanvasItem, center: Vector2) -> void:
	var at := (center - PLANE_SIZE / 2.0).floor()
	# Rastro dos motores: duas faixas que abrem e se desfazem para trás.
	for engine: Vector2 in TAIL_SMOKE:
		for i in 30:
			var fade := 1.0 - i / 30.0
			var thick := 1.0 + floorf(i / 8.0)
			var sway := roundf(sin(i * 0.35 - time * 7.0 + engine.x) * i * 0.05)
			var puff := at + engine + Vector2(-(i + 1) * 6.0, sway - floorf(thick / 2.0))
			ci.draw_rect(Rect2(puff, Vector2(6, thick)), Color(PUFF, 0.55 * fade))
	ci.draw_texture(UiKit.texture(PLANE_PATH), at)
	# Hélices: disco translúcido e uma pá que pisca de comprimento.
	for i in PROPS.size():
		var hub := at + PROPS[i]
		var reach := 6.0 + 5.0 * absf(sin(time * 41.0 + i))
		ci.draw_rect(Rect2(hub.x - 1, hub.y - 12, 3, 24), Color(BLADE, 0.25))
		ci.draw_rect(Rect2(hub.x, roundf(hub.y - reach), 1, roundf(reach * 2.0)), BLADE)
	# Luz de navegação na ponta da asa.
	if fmod(time, 0.7) < 0.12:
		ci.draw_rect(Rect2(at + Vector2(63, 52), Vector2(3, 3)), Color.WHITE)


## Rota: país de origem, pontos que acendem e país de destino.
func _draw_route(ci: CanvasItem, size: Vector2) -> void:
	var y := 17.0
	PixelFont.draw_outlined(ci, Vector2(12, y), _from, 8, UiKit.DIM)
	var there := UiKit.ICE if time < PLANE_GONE else UiKit.GOOD
	PixelFont.draw_outlined(ci, Vector2(size.x - 12, y), _to, 8, there, 1)
	var left := 12.0 + UiKit.text_width(_from, 8) + 8.0
	var right := size.x - 12.0 - UiKit.text_width(_to, 8) - 8.0
	var dots := maxi(2, int((right - left) / 7.0))
	var done := smoothstep(PLANE_IN, PLANE_GONE, time)
	for i in dots:
		var x := roundf(lerpf(left, right - 2.0, float(i) / (dots - 1)))
		var lit := float(i) / (dots - 1) <= done and done > 0.0
		ci.draw_rect(Rect2(x, y - 4, 2, 2), UiKit.ACCENT if lit else UiKit.BAR_EDGE)
	# Aviãozinho na ponta da linha acesa.
	var tip := Vector2(roundf(lerpf(left, right, done)), y - 3)
	ci.draw_rect(Rect2(tip + Vector2(-5, -1), Vector2(9, 2)), UiKit.ICE)
	ci.draw_rect(Rect2(tip + Vector2(-2, -4), Vector2(2, 8)), UiKit.ICE)
	ci.draw_rect(Rect2(tip + Vector2(-5, -3), Vector2(1, 6)), UiKit.ICE)


## Cartão: sai pequeno de onde o avião está e vem girando até a câmera.
func _draw_card(ci: CanvasItem, size: Vector2) -> void:
	var t := _progress(time, CARD_AT, CARD_LAND)
	var eased := 1.0 - pow(1.0 - t, 3.0)
	var from := Vector2(size.x * 0.72, PLANE_Y - 8.0)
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


func _draw_card_face(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(Vector2(4, 5), CARD_SIZE), Color(0, 0, 0, 0.45))
	ci.draw_rect(Rect2(Vector2.ZERO, CARD_SIZE).grow(1), UiKit.INK)
	ci.draw_rect(Rect2(Vector2.ZERO, CARD_SIZE), PAPER)
	ci.draw_rect(Rect2(0, CARD_SIZE.y - 2, CARD_SIZE.x, 2), PAPER_EDGE)
	ci.draw_rect(PICTURE.grow(1), UiKit.INK)
	ci.draw_texture_rect_region(UiKit.texture(POSTCARDS_PATH), PICTURE, _card_src)
	# Os dois marcos do país: as pontas do painel, lado a lado.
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
	UiKit.bold_outlined(ci, Vector2(middle, 145), _to, 32, _title_color, 0)
	var line := "Primeira parada: %s" % _first_race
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
