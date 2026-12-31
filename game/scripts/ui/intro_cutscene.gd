class_name IntroCutscene
extends RefCounted
## Cena de abertura, mostrada uma vez quando o jogo abre: uma viagem curta pelos
## estados da campanha, na ordem dela.
##   1. O mapa do Brasil, com a rota se acendendo de capital em capital.
##   2. O carro inicial na estrada, sempre em frente; a paisagem muda de estado a
##      cada batida, atrás da placa da divisa. Em cima, a rota com as siglas.
##   3. No último estado ele dispara com o nitro até o clarão.
## Depois disso a tela de título assume, com o logo já no lugar
## ([method draw_arrival] desenha o clarão e as miras por cima dela).
##
## Tudo depende só de [member time], então pular é trocar de tela. A imagem é
## uma faixa de 224 px de altura, com tarjas pretas em cima e embaixo. As
## paisagens são as dos cartões-postais da viagem ([TravelCutscene]); o mapa vem de
## tools/art/make_brazil_map.py, os carros de tools/art/make_intro.py e a
## trilha "intro", com uma batida por estado, de tools/audio/make_music.py.

const CARS_PATH := "res://assets/sprites/intro_cars.png"
const MAP_PATH := "res://assets/ui/brazil_small.png"

# Medidas de tools/art/make_intro.py e make_brazil_map.py.
const CAR_FRAME := Vector2(180, 58)
const CAR_PHASES := 8  ## Fases do giro das rodas.
const CAR_ANCHOR := Vector2(129, 51)
const MAP_SCALE := 0.3  ## Do [BrazilMap] para o mapa pequeno.

## Linha do tempo (segundos), nas batidas da trilha.
const STATES := 16
const STEP := 0.75  ## Tempo de cada estado: uma batida.
const ROAD_AT := STEP * 3.0
const RUSH_AT := ROAD_AT + STEP * STATES
const END := RUSH_AT + STEP * 2.0
const SWEEP := 0.34  ## A divisa atravessa a tela, com a batida no meio.
const ROUTE_FROM := 0.2  ## A rota se acende no mapa.
const ROUTE_TO := 1.95
const ARRIVAL := 1.3  ## Duração do clarão e das miras sobre o título.

## Som de cada momento: [tempo, efeito, tom, volume em dB].
const CUES := [
	[ROAD_AT, "whoosh", 1.0, -4.0],
	[ROAD_AT + STEP * 4.0, "whoosh", 1.15, -5.0],
	[ROAD_AT + STEP * 8.0, "whoosh", 1.0, -5.0],
	[ROAD_AT + STEP * 12.0, "whoosh", 1.15, -5.0],
	[RUSH_AT, "nitro", 1.0, -2.0],
	[END, "logo_hit", 1.0, 0.0],
]

## Rivais que ficam para trás: [modelo, segundo da viagem, segundos na tela].
const RIVALS := [["trovao", 2.75, 1.7], ["faisca", 5.75, 1.7], ["vento", 8.75, 1.7]]

const LINES: Array[String] = ["16 ESTADOS. 64 CORRIDAS.", "UM CAMPEÃO BRASILEIRO."]

const BAND_H := 224.0
const BAR_H := 22.0  ## Tarja de cinema, dentro da faixa.
const ROAD_Y := 142.0
const FAR_LANE := 164.0
const NEAR_LANE := 190.0
const SCROLL := 500.0  ## Velocidade do chão, em pixels por segundo.
const EDGE := 100.0  ## Pontas do cartão que se repetem em telas largas (sem o sol).
const LANDMARK_HALF := 160.0  ## Metade do painel: um marco em cada ponta.
const CREEP := 36.0  ## Quanto os marcos andam enquanto o estado está na tela.

const SIGHT := Color("3fa9e8")
const SEA := Color("0c1a38")
const SEA_LINE := Color("16294e")
const ASPHALT := Color("34363f")
const ASPHALT_LINE := Color("42454f")
const POST := Color("8d97a3")
const TAIL := Color("ff3b30")

var time := 0.0
var _sounds := true
var _route: Array[String] = []
var _names: Array[String] = []
var _cards := {}
var _panels := {}


func _init(championship: Championship, sounds := true) -> void:
	_sounds = sounds
	_route = championship.route
	for id in _route:
		var region := championship.region(championship.index_of(id))
		_names.append(String(region.name).to_upper())
	_cards = TravelCutscene.read_json(TravelCutscene.POSTCARDS_META)
	_panels = TravelCutscene.read_json(TravelCutscene.LANDMARKS_META).panels
	# Carregadas agora, para nenhum corte engasgar.
	for path: String in [
		MAP_PATH, CARS_PATH, TravelCutscene.POSTCARDS_PATH, TravelCutscene.LANDMARKS_PATH
	]:
		UiKit.texture(path)


func finished() -> bool:
	return time >= END


func tick(delta: float) -> void:
	var before := time
	time += delta
	if not _sounds:
		return
	for cue: Array in CUES:
		if before < cue[0] and time >= cue[0]:
			Audio.play(cue[1], cue[2], cue[3])


## Lugar na rota do estado que está na tela no instante [param now].
static func stop_at(now: float) -> int:
	return clampi(floori((now - ROAD_AT) / STEP), 0, STATES - 1)


# --- Desenho ------------------------------------------------------------------


func draw(ci: CanvasItem, full: Vector2) -> void:
	CarSprite.use_material(ci)
	ci.draw_rect(Rect2(Vector2.ZERO, full), Color.BLACK)
	var top := Display.center_offset(full, Vector2(full.x, BAND_H)).y
	ci.draw_set_transform(Vector2(0, top))
	if time < ROAD_AT:
		_draw_map(ci, full.x)
	else:
		_draw_road_trip(ci, full.x, top)
	# Piscar preto na abertura e no corte do mapa para a estrada.
	for at: float in [0.0, ROAD_AT]:
		var t := time - at
		if t >= 0.0 and t < 0.25:
			ci.draw_rect(Rect2(0, 0, full.x, BAND_H), _a(Color.BLACK, _step(1.0 - t / 0.25)))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	# Tarjas: escondem também o que passou da faixa em telas altas.
	ci.draw_rect(Rect2(0, 0, full.x, top + BAR_H), Color.BLACK)
	var low := top + BAND_H - BAR_H
	ci.draw_rect(Rect2(0, low, full.x, full.y - low), Color.BLACK)
	if time >= ROAD_AT:
		_draw_stops(ci, full.x, top)
	_draw_caption(ci, low)
	if time > 1.0:
		var skip_color := UiKit.DIM.darkened(0.25)
		PixelFont.draw_outlined(ci, Vector2(full.x - 8, low + 14), "START: PULAR", 8, skip_color, 1)
	var white := 1.0 - (END - time) / 0.3
	if white > 0.0:
		ci.draw_rect(Rect2(Vector2.ZERO, full), _a(Color.WHITE, white * white))


## Clarão e miras sobre a tela de título, [param t] segundos depois do fim.
static func draw_arrival(ci: CanvasItem, full: Vector2, logo_center: Vector2, t: float) -> void:
	if t >= ARRIVAL:
		return
	# As miras correm do meio do logo para fora e se apagam.
	var k := 1.0 - pow(1.0 - clampf(t / 0.8, 0.0, 1.0), 3.0)
	var fade := _step(1.0 - clampf((t - 0.7) / 0.6, 0.0, 1.0))
	var half := full.x / 2.0 * k
	var c := logo_center.round()
	for y: float in [-26.0, 26.0]:
		ci.draw_rect(Rect2(c.x - half, c.y + y, half * 2.0, 1), _a(SIGHT, 0.8 * fade))
	for side: float in [-1.0, 1.0]:
		var x := roundf(c.x + side * 134.0 * k)
		ci.draw_rect(Rect2(x, c.y - 26 - 30 * k, 1, 52 + 60 * k), _a(SIGHT, 0.6 * fade))
		ci.draw_rect(Rect2(x - 3, c.y - 29, 7, 7), _a(UiKit.ACCENT, fade), false, 1.0)
	var flash := 1.0 - t / 0.5
	if flash > 0.0:
		ci.draw_rect(Rect2(Vector2.ZERO, full), _a(Color.WHITE, flash))


## Cor com alfa que não confunde o shader dos carros.
static func _a(color: Color, alpha: float) -> Color:
	return Color(color, CarSprite.safe_alpha(clampf(alpha, 0.0, 1.0)))


## Fade em degraus, como a troca de paleta dos consoles de 16 bits.
static func _step(k: float) -> float:
	return ceilf(clampf(k, 0.0, 1.0) * 5.0) / 5.0


static func _ease(k: float) -> float:
	return 1.0 - pow(1.0 - clampf(k, 0.0, 1.0), 3.0)


static func _hash(n: int) -> int:
	return absi((n * 73856093) ^ ((n + 17) * 19349663)) % 9973


## Legenda na tarja de baixo: a chamada ou o nome do estado, que sobe a cada
## divisa.
func _draw_caption(ci: CanvasItem, low: float) -> void:
	var text := LINES[0]
	var color := UiKit.ICE
	var age := time - ROUTE_FROM
	if time >= RUSH_AT:
		text = LINES[1]
		color = UiKit.ACCENT
		age = time - RUSH_AT
	elif time >= ROAD_AT:
		text = _names[stop_at(time)]
		color = UiKit.YELLOW
		age = fmod(time - ROAD_AT, STEP)
	if age < 0.0:
		return
	var rise := roundf(4.0 * (1.0 - _ease(age / 0.12)))
	UiKit.bold(ci, Vector2(10, low + 17 + rise), text, 16, color)


## A rota na tarja de cima: uma sigla por estado, dourada depois de visitada.
func _draw_stops(ci: CanvasItem, w: float, top: float) -> void:
	var insets := Display.side_insets()
	var margin := 14.0 + maxf(insets.x, insets.y)
	var gap := (w - margin * 2.0) / (STATES - 1)
	var here := stop_at(time)
	var trip := clampf((time - ROAD_AT) / STEP - 0.5, 0.0, STATES - 1.0)
	ci.draw_rect(Rect2(margin, top + 17, w - margin * 2.0, 1), UiKit.BAR_EDGE)
	ci.draw_rect(Rect2(margin, top + 17, gap * trip, 1), UiKit.YELLOW)
	for i in STATES:
		var x := roundf(margin + gap * i)
		var color := UiKit.DIM.darkened(0.3)
		if i < here:
			color = UiKit.YELLOW_DARK
		elif i == here:
			color = UiKit.ICE
		PixelFont.draw_outlined(ci, Vector2(x, top + 12), _route[i].to_upper(), 8, color, 0)
		ci.draw_rect(Rect2(x - 1, top + 16, 3, 3), color)
	var car := roundf(margin + gap * trip)
	ci.draw_rect(Rect2(car - 3, top + 15, 7, 5), UiKit.INK)
	ci.draw_rect(Rect2(car - 2, top + 16, 5, 3), UiKit.ACCENT)


# --- 1. Mapa ------------------------------------------------------------------


func _draw_map(ci: CanvasItem, w: float) -> void:
	ci.draw_rect(Rect2(0, 0, w, BAND_H), SEA)
	# Meridianos e paralelos, a partir do meio.
	for i in range(-12, 13):
		ci.draw_rect(Rect2(floorf(w / 2.0) + i * 32, 0, 1, BAND_H), SEA_LINE)
		ci.draw_rect(Rect2(0, 112 + i * 32, w, 1), SEA_LINE)
	var map := UiKit.texture(MAP_PATH)
	var size := map.get_size()
	var corner := Vector2(w / 2.0 - size.x / 2.0, 112.0 - size.y / 2.0).round()
	ci.draw_texture(map, corner)
	var stops := PackedVector2Array()
	for id in _route:
		stops.append((corner + BrazilMap.center(id) * MAP_SCALE).round())
	var trip := clampf((time - ROUTE_FROM) / (ROUTE_TO - ROUTE_FROM), 0.0, 1.0) * (STATES - 1)
	# Só as últimas pernas ficam no mapa; a rota inteira viraria um novelo.
	var leg := mini(floori(trip), STATES - 2)
	var tip := stops[leg].lerp(stops[leg + 1], trip - leg)
	for i in range(maxi(leg - 2, 0), leg + 1):
		var to := tip if i == leg else stops[i + 1]
		ci.draw_line(stops[i], to, UiKit.INK, 4.0)
		ci.draw_line(stops[i], to, UiKit.YELLOW if i == leg else UiKit.YELLOW_DARK, 2.0)
	for i in STATES:
		var lit := time >= ROUTE_FROM and i <= trip
		ci.draw_rect(Rect2(stops[i] - Vector2(2, 2), Vector2(5, 5)), UiKit.INK)
		var color := UiKit.YELLOW if lit else UiKit.ICE
		ci.draw_rect(Rect2(stops[i] - Vector2.ONE, Vector2(3, 3)), color)
	tip = tip.round()
	ci.draw_rect(Rect2(tip - Vector2(3, 3), Vector2(7, 7)), UiKit.INK)
	ci.draw_rect(Rect2(tip - Vector2(2, 2), Vector2(5, 5)), UiKit.ACCENT)


# --- 2. Estrada ---------------------------------------------------------------


func _draw_road_trip(ci: CanvasItem, w: float, top: float) -> void:
	var t := time - ROAD_AT
	# A divisa vem da direita empurrando o estado anterior para fora.
	var border := clampi(roundi(t / STEP), 1, STATES - 1)
	var k := (t - border * STEP) / SWEEP + 0.5
	if k <= 0.0:
		_draw_state(ci, w, 0.0, border - 1)
	elif k >= 1.0:
		_draw_state(ci, w, 0.0, border)
	else:
		var x := roundf(w * (1.0 - k))
		_draw_state(ci, w, 0.0, border)
		_draw_state(ci, w, x - w, border - 1)
		_draw_border_sign(ci, x, border)
	_draw_road(ci, w, t)
	for rival: Array in RIVALS:
		var pass_k: float = (t - rival[1]) / rival[2]
		if pass_k > 0.0 and pass_k < 1.0:
			_draw_car(ci, rival[0], Vector2(lerpf(w + 60.0, -140.0, pass_k), FAR_LANE), top)
	var boost := maxf(time - RUSH_AT, 0.0)
	var x := lerpf(-150.0, w / 2.0 - 45.0, _ease(t / 0.9)) + sin(t * 1.7) * 6.0
	x += boost * boost * 420.0
	_draw_car(ci, Cars.DEFAULT_ID, Vector2(x, NEAR_LANE), top, boost > 0.0)


## Paisagem do estado de lugar [param stop] na rota, deslocada [param shift]
## pixels. Nunca passa da borda direita, que é onde encosta a divisa.
func _draw_state(ci: CanvasItem, w: float, shift: float, stop: int) -> void:
	var id := _route[stop]
	_draw_card(ci, w, shift, TravelCutscene.rect_of(_cards[id]))
	# Os marcos nascem cortados nas pontas do painel: ficam nas bordas da tela.
	var from := ROAD_AT + stop * STEP - SWEEP / 2.0
	var until := END if stop == STATES - 1 else from + STEP + SWEEP
	var creep := CREEP * clampf((time - from) / (until - from), 0.0, 1.0)
	var panel := TravelCutscene.rect_of(_panels[id])
	var half := Vector2(LANDMARK_HALF, panel.size.y)
	var sheet := UiKit.texture(TravelCutscene.LANDMARKS_PATH)
	var y := BAR_H + TravelCutscene.LANDMARK_BASE - half.y
	var left := Vector2(roundf(shift - creep), y)
	ci.draw_texture_rect_region(sheet, Rect2(left, half), Rect2(panel.position, half))
	var right := Vector2(roundf(shift + w - half.x + CREEP - creep), y)
	var src := Vector2(panel.end.x - half.x, panel.position.y)
	var room := Vector2(minf(half.x, shift + w - right.x), half.y)
	ci.draw_texture_rect_region(sheet, Rect2(right, room), Rect2(src, room))


## Céu e chão do cartão [param src] no meio; os lados repetem as pontas dele,
## espelhadas a cada volta para não haver emenda.
func _draw_card(ci: CanvasItem, w: float, shift: float, src: Rect2) -> void:
	var x := floorf((w - src.size.x) / 2.0)
	var sheet := UiKit.texture(TravelCutscene.POSTCARDS_PATH)
	_draw_slab(ci, sheet, Rect2(shift + x, 0, src.size.x, 0), src)
	var left := Rect2(src.position, Vector2(EDGE, src.size.y))
	var right := Rect2(src.end.x - EDGE, src.position.y, EDGE, src.size.y)
	for i in ceili(x / EDGE + 0.01):
		var flip := i % 2 == 0
		var width := minf(EDGE, x + 1.0 - i * EDGE)
		if width <= 0.0:
			break
		_draw_slab(ci, sheet, Rect2(shift + x - (i + 1) * EDGE, 0, EDGE, 0), left, flip)
		# A sobra cortada é a ponta de fora: o começo da imagem, se espelhada.
		var part := Rect2(right.position, Vector2(width, right.size.y))
		if flip:
			part.position.x += EDGE - width
		_draw_slab(ci, sheet, Rect2(shift + x + src.size.x + i * EDGE, 0, width, 0), part, flip)


## Um pedaço do cartão, do alto da faixa até a estrada: as últimas linhas do
## chão se repetem até a beira do asfalto.
func _draw_slab(ci: CanvasItem, sheet: Texture2D, dest: Rect2, src: Rect2, flip := false) -> void:
	var width := -dest.size.x if flip else dest.size.x
	var at := Vector2(dest.position.x, BAR_H)
	ci.draw_texture_rect_region(sheet, Rect2(at, Vector2(width, src.size.y)), src)
	var rest := ROAD_Y - BAR_H - src.size.y
	var foot := Rect2(src.position.x, src.end.y - rest, src.size.x, rest)
	at.y = ROAD_Y - rest
	ci.draw_texture_rect_region(sheet, Rect2(at, Vector2(width, rest)), foot)


## Poste e placa verde da divisa, com a sigla do estado que começa.
func _draw_border_sign(ci: CanvasItem, x: float, stop: int) -> void:
	ci.draw_rect(Rect2(x - 3, BAR_H, 6, ROAD_Y - BAR_H), UiKit.INK)
	ci.draw_rect(Rect2(x - 2, BAR_H, 4, ROAD_Y - BAR_H), POST)
	ci.draw_rect(Rect2(x - 2, BAR_H, 1, ROAD_Y - BAR_H), POST.lightened(0.4))
	UiKit.board(ci, Rect2(x - 22, 56, 44, 28))
	UiKit.label(ci, Vector2(x, 76), _route[stop].to_upper(), 16, UiKit.ICE, 0)


func _draw_road(ci: CanvasItem, w: float, t: float) -> void:
	var scroll := t * SCROLL
	ci.draw_rect(Rect2(0, ROAD_Y, w, BAND_H - ROAD_Y), ASPHALT)
	ci.draw_rect(Rect2(0, ROAD_Y, w, 1), UiKit.INK)
	ci.draw_rect(Rect2(0, ROAD_Y + 3, w, 1), UiKit.ICE.darkened(0.15))
	# Riscos no asfalto e a faixa tracejada entre as pistas.
	for i in 14:
		var h := _hash(i + 900)
		var y := 149.0 + h % 51
		var speed := 0.9 + (y - ROAD_Y) * 0.008
		var at := fposmod(h * 3.7 - scroll * speed, w + 60.0) - 60.0
		ci.draw_rect(Rect2(floorf(at), y, 30 + h % 30, 1), ASPHALT_LINE)
	var x := fposmod(-scroll, 90.0) - 90.0
	while x < w:
		ci.draw_rect(Rect2(floorf(x), 171, 48, 2), UiKit.YELLOW)
		x += 90.0


## Carro andando para a direita, com o eixo traseiro em [param at]. A arte
## aponta para a esquerda: o desenho é espelhado em volta do eixo.
func _draw_car(ci: CanvasItem, id: String, at: Vector2, top: float, nitro := false) -> void:
	var bob := 1.0 if fmod(time * 9.0 + at.y, 2.0) < 0.5 else 0.0
	ci.draw_set_transform(at.floor() + Vector2(0, top), 0.0, Vector2(-1, 1))
	ci.draw_rect(Rect2(-118, -1, 146, 4), _a(Color.BLACK, 0.45))
	if nitro:
		for i in 4:
			ci.draw_rect(Rect2(22, bob - 20, 90.0 * (1.0 - i * 0.22), 2), _a(TAIL, 0.2))
		var flame := 16.0 + 8.0 * float(int(time * 30.0) % 2)
		ci.draw_rect(Rect2(24, bob - 10, flame, 4), Color("4fb4ff"))
		ci.draw_rect(Rect2(24, bob - 9, flame * 0.6, 2), Color.WHITE)
	var phase := posmod(int(time * 39.0), CAR_PHASES)
	var src := Rect2(Vector2(phase, Cars.model_of(id)) * CAR_FRAME, CAR_FRAME)
	var dest := Rect2(Vector2(0, bob) - CAR_ANCHOR, CAR_FRAME)
	var paint := Color(Cars.color_of(id), CarSprite.CAR_ALPHA)
	ci.draw_texture_rect_region(UiKit.texture(CARS_PATH), dest, src, paint)
	ci.draw_set_transform(Vector2(0, top))
