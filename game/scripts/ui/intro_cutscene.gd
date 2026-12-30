class_name IntroCutscene
extends RefCounted
## Cena de abertura, mostrada uma vez quando o jogo abre.
##
## A referência abre com fundo preto, textos que surgem em degraus e um logo
## cortado por linhas finas de mira. Aqui as miras viram o fio condutor: elas
## correm pela tela e travam no alvo de cada tomada.
##   1. Tela preta com a chamada do campeonato.
##   2. Rodovia à noite: os rivais passam e o carro inicial ultrapassa todos.
##   3. Close na roda.
##   4. Conta-giros no vermelho e a troca de marcha.
##   5. Faróis acendem de frente e o carro avança até o clarão.
## Depois disso a tela de título assume, com o logo já no lugar
## ([method draw_arrival] desenha o clarão e as miras por cima dela).
##
## Tudo depende só de [member time], então pular é trocar de tela. A imagem é
## uma faixa de 224 px de altura, com tarjas pretas em cima e embaixo. A arte
## vem de tools/art/make_intro.py; a trilha "intro" (tools/audio/make_music.py)
## tem as viradas nos mesmos tempos dos cortes.

const CARS_PATH := "res://assets/sprites/intro_cars.png"
const CLOSE_PATH := "res://assets/sprites/intro_close.png"
const WHEEL_PATH := "res://assets/sprites/intro_wheel.png"
const FRONT_PATH := "res://assets/sprites/intro_front.png"

# Medidas de tools/art/make_intro.py.
const CAR_FRAME := Vector2(180, 58)
const CAR_PHASES := 8  ## Fases do giro das rodas.
const CAR_ANCHOR := Vector2(129, 51)
const CAR_NOSE := -115.0  ## Bico, a partir do eixo traseiro.
const CLOSE_AXLE := Vector2(320, 130)
## Fundo escuro da caixa de roda, em relação ao eixo.
const CLOSE_WELL := Rect2(-70, -60, 140, 102)
const WHEEL_SIZE := 128.0
const WHEEL_FRAMES := 8
const FRONT_ANCHOR := Vector2(110, 125)  ## Chão sob os pneus da frente.
const FRONT_LAMPS: Array[Vector2] = [Vector2(53, 99), Vector2(167, 99)]

## Cortes (segundos), nas batidas da trilha.
const ROAD_AT := 2.0
const WHEEL_AT := 6.0
const DIAL_AT := 7.5
const FRONT_AT := 9.0
const END := 11.0
const SHIFT_AT := DIAL_AT + 0.75  ## Troca de marcha.
const LAMP_AT := FRONT_AT + 0.5  ## Os faróis acendem.
const RUSH_AT := FRONT_AT + 1.1  ## O carro avança para a câmera.
const ARRIVAL := 1.3  ## Duração do clarão e das miras sobre o título.

## Som de cada momento: [tempo, efeito, tom, volume em dB].
const CUES := [
	[2.3, "whoosh", 1.0, -4.0],
	[3.0, "whoosh", 0.8, -8.0],
	[3.9, "whoosh", 1.15, 0.0],
	[5.35, "nitro", 1.0, -2.0],
	[SHIFT_AT, "shift", 1.0, 0.0],
	[LAMP_AT, "lamp", 1.0, 0.0],
	[RUSH_AT, "whoosh", 0.7, 0.0],
	[END, "logo_hit", 1.0, 0.0],
]

const LINES: Array[String] = ["16 ESTADOS. 64 CORRIDAS.", "UM CAMPEÃO BRASILEIRO."]

const BAND_H := 224.0
const BAR_H := 22.0  ## Tarja de cinema, dentro da faixa.
const CITY_Y := 130.0  ## Base da cidade.
const ROAD_Y := 142.0
const FAR_LANE := 164.0
const NEAR_LANE := 190.0
const SCROLL := 620.0  ## Velocidade do chão, em pixels por segundo.

const SIGHT := Color("3fa9e8")
const SKY_TOP := Color("04061a")
const SKY_LOW := Color("3a1a58")
const CITY_FAR := Color("1c1440")
const CITY_NEAR := Color("0d0b22")
const WINDOWS: Array[Color] = [Color("ffd98a"), Color("ff9a5a"), Color("8fd0ff")]
const ASPHALT := Color("17181f")
const ASPHALT_LINE := Color("23252e")
const RAIL := Color("4a5064")
const LAMP_LIGHT := Color("ffdca0")
const HEADLIGHT := Color("fff4d0")
const TAIL := Color("ff3b30")

var time := 0.0
var _sounds := true
var _body := Cars.color_of(Cars.DEFAULT_ID)


func _init(sounds := true) -> void:
	_sounds = sounds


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


# --- Desenho ------------------------------------------------------------------


func draw(ci: CanvasItem, full: Vector2) -> void:
	CarSprite.use_material(ci)
	ci.draw_rect(Rect2(Vector2.ZERO, full), Color.BLACK)
	var top := Display.center_offset(full, Vector2(full.x, BAND_H)).y
	ci.draw_set_transform(Vector2(0, top))
	if time < ROAD_AT:
		_draw_words(ci, full.x)
	elif time < WHEEL_AT:
		_draw_road_shot(ci, full.x, time - ROAD_AT)
	elif time < DIAL_AT:
		_draw_wheel_shot(ci, full.x, time - WHEEL_AT)
	elif time < FRONT_AT:
		_draw_dial_shot(ci, full.x, time - DIAL_AT)
	else:
		_draw_front_shot(ci, full.x, time - FRONT_AT)
	_draw_cut(ci, full.x)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	# Tarjas: escondem também o que passou da faixa em telas altas.
	ci.draw_rect(Rect2(0, 0, full.x, top + BAR_H), Color.BLACK)
	var low := top + BAND_H - BAR_H
	ci.draw_rect(Rect2(0, low, full.x, full.y - low), Color.BLACK)
	if time > 1.0:
		PixelFont.draw_outlined(
			ci, Vector2(full.x - 8, low + 14), "START: PULAR", 8, UiKit.DIM.darkened(0.25), 1
		)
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


static func _hash(n: int) -> int:
	return absi((n * 73856093) ^ ((n + 17) * 19349663)) % 9973


## Corte seco com um piscar preto no começo de cada tomada.
func _draw_cut(ci: CanvasItem, w: float) -> void:
	for at: float in [ROAD_AT, WHEEL_AT, DIAL_AT, FRONT_AT]:
		var t := time - at
		var length := 0.5 if at == ROAD_AT else 0.12
		if t >= 0.0 and t < length:
			ci.draw_rect(Rect2(0, 0, w, BAND_H), _a(Color.BLACK, _step(1.0 - t / length)))


## Miras: duas linhas finas que cruzam a tela e travam em [param target].
func _draw_sight(ci: CanvasItem, w: float, target: Vector2, t: float, radius: float) -> void:
	if t < 0.0:
		return
	var k := 1.0 - pow(1.0 - clampf(t / 0.45, 0.0, 1.0), 3.0)
	var x := roundf(lerpf(w, target.x, k))
	var y := roundf(lerpf(0.0, target.y, k))
	var r := roundf(radius + (1.0 - k) * 40.0)
	var line := _a(SIGHT, 0.75)
	ci.draw_rect(Rect2(0, y, maxf(x - r, 0.0), 1), line)
	ci.draw_rect(Rect2(x + r, y, maxf(w - x - r, 0.0), 1), line)
	ci.draw_rect(Rect2(x, 0, 1, maxf(y - r, 0.0)), line)
	ci.draw_rect(Rect2(x, y + r, 1, maxf(BAND_H - y - r, 0.0)), line)
	if k > 0.98 and fmod(t, 0.2) < 0.13:
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				var corner := Vector2(x + sx * r, y + sy * r)
				var len_x := Vector2(minf(corner.x, corner.x - sx * 6.0), corner.y)
				var len_y := Vector2(corner.x, minf(corner.y, corner.y - sy * 6.0))
				ci.draw_rect(Rect2(len_x, Vector2(7, 1)), UiKit.ACCENT)
				ci.draw_rect(Rect2(len_y, Vector2(1, 7)), UiKit.ACCENT)


# --- 1. Chamada ---------------------------------------------------------------


func _draw_words(ci: CanvasItem, w: float) -> void:
	var out := 1.0 - clampf((time - 1.7) / 0.25, 0.0, 1.0)
	var c := Vector2(w / 2.0, BAND_H / 2.0)
	var k := 1.0 - pow(1.0 - clampf(time / 0.7, 0.0, 1.0), 3.0)
	for side: float in [-1.0, 1.0]:
		var start := c.x - w * 0.5 * side
		var from := minf(start, start + side * w * k)
		ci.draw_rect(Rect2(from, c.y + side * 26.0, w * k, 1), _a(SIGHT, 0.7 * _step(out)))
	for i in LINES.size():
		var shown := _step((time - 0.2 - i * 0.6) / 0.3) * _step(out)
		if shown <= 0.0:
			continue
		var color := (UiKit.ICE if i == 0 else UiKit.ACCENT) * Color(shown, shown, shown)
		UiKit.bold(ci, Vector2(c.x, c.y - 4 + i * 18), LINES[i], 16, color, 0)


# --- 2. Rodovia ---------------------------------------------------------------


func _draw_road_shot(ci: CanvasItem, w: float, t: float) -> void:
	var scroll := t * SCROLL
	_draw_sky(ci, w)
	_draw_city(ci, w, scroll * 0.03, 26, CITY_FAR, 62, 5)
	_draw_city(ci, w, scroll * 0.08, 34, CITY_NEAR, 46, 2)
	_draw_highway(ci, w, scroll)
	# Eixo traseiro de cada carro, em frações da largura; a frente aponta para
	# a esquerda e o mundo corre para a direita.
	var out := 230.0
	var trovao := lerpf(-60.0, w + out, clampf((t - 0.5) / 1.5, 0.0, 1.0))
	var faisca := lerpf(w + out, w * 0.5 + 150.0, _ease((t - 1.9) / 1.2))
	faisca += maxf(t - 3.2, 0.0) * 420.0
	var vento := lerpf(w + out, -60.0, (t - 0.1) / 1.1)
	var brasa := lerpf(w + out, w * 0.5 + 50.0, _ease((t - 1.6) / 1.2))
	var boost := maxf(t - 3.35, 0.0)
	brasa -= boost * boost * 1250.0
	_draw_car(ci, "trovao", Vector2(trovao, FAR_LANE), t)
	_draw_car(ci, "faisca", Vector2(faisca, FAR_LANE), t)
	_draw_car(ci, "vento", Vector2(vento, NEAR_LANE), t)
	_draw_car(ci, Cars.DEFAULT_ID, Vector2(brasa, NEAR_LANE), t, boost > 0.0)
	_draw_posts(ci, w, scroll)


static func _ease(k: float) -> float:
	return 1.0 - pow(1.0 - clampf(k, 0.0, 1.0), 3.0)


func _draw_sky(ci: CanvasItem, w: float) -> void:
	var bands := 12
	for i in bands:
		var y0 := floorf(CITY_Y * i / bands)
		var y1 := floorf(CITY_Y * (i + 1) / bands)
		ci.draw_rect(Rect2(0, y0, w, y1 - y0), SKY_TOP.lerp(SKY_LOW, float(i) / (bands - 1)))
	for i in 60:
		var h := _hash(i)
		var x := floorf(w * fposmod(h * 0.0137, 1.0))
		var glow := 0.35 + 0.35 * sin(time * 3.0 + h)
		ci.draw_rect(Rect2(x, 24 + h % 60, 1, 1), _a(Color.WHITE, glow))


## Fileira de prédios sem fim: [param step] pixels por prédio, até
## [param tall] de altura, uma janela acesa a cada [param sparse].
func _draw_city(
	ci: CanvasItem, w: float, shift: float, step: int, color: Color, tall: int, sparse: int
) -> void:
	var first := floori(-shift / step) - 1
	for i in range(first, first + ceili(w / step) + 3):
		var h := _hash(i + step * 100)
		var x := floorf(i * step + shift)
		var height := 14 + h % tall
		var width := step - h % 7
		ci.draw_rect(Rect2(x, CITY_Y - height, width, height), color)
		if h % 5 == 0:
			ci.draw_rect(Rect2(x + width / 2, CITY_Y - height - 9, 1, 9), color)
			if fmod(time + h, 1.0) < 0.5:
				ci.draw_rect(Rect2(x + width / 2, CITY_Y - height - 10, 1, 1), TAIL)
		var n := h
		for wy in range(4, height - 3, 5):
			for wx in range(3, width - 3, 4):
				n = (n * 31 + 7) % 9973
				if n % (sparse + 1) == 0:
					var tone := WINDOWS[(n / 7) % WINDOWS.size()]
					var at := Vector2(x + wx, CITY_Y - height + wy)
					ci.draw_rect(Rect2(at, Vector2(2, 2)), tone.darkened(0.15 + sparse * 0.08))


func _draw_highway(ci: CanvasItem, w: float, scroll: float) -> void:
	ci.draw_rect(Rect2(0, CITY_Y, w, ROAD_Y - CITY_Y), Color("0a0b12"))
	# Guard-rail ao fundo.
	var x := fposmod(scroll * 0.8, 24.0) - 24.0
	while x < w:
		ci.draw_rect(Rect2(floorf(x), 132, 3, 10), RAIL.darkened(0.4))
		x += 24.0
	ci.draw_rect(Rect2(0, 132, w, 4), RAIL)
	ci.draw_rect(Rect2(0, 132, w, 1), RAIL.lightened(0.35))
	ci.draw_rect(Rect2(0, ROAD_Y, w, BAND_H - ROAD_Y), ASPHALT)
	ci.draw_rect(Rect2(0, ROAD_Y + 2, w, 1), UiKit.ICE.darkened(0.35))
	# Riscos no asfalto e a faixa tracejada entre as pistas.
	for i in 14:
		var h := _hash(i + 900)
		var y := 148.0 + h % 52
		var speed := 0.9 + (y - ROAD_Y) * 0.008
		var at := fposmod(h * 3.7 + scroll * speed, w + 60.0) - 60.0
		ci.draw_rect(Rect2(floorf(at), y, 30 + h % 30, 1), ASPHALT_LINE)
	x = fposmod(scroll, 90.0) - 90.0
	while x < w:
		ci.draw_rect(Rect2(floorf(x), 171, 48, 2), UiKit.ICE.darkened(0.25))
		x += 90.0


## Postes na frente de tudo, com a luz caindo sobre a pista.
func _draw_posts(ci: CanvasItem, w: float, scroll: float) -> void:
	var gap := 310.0
	var x := fposmod(scroll, gap) - gap
	while x < w + 80.0:
		var px := floorf(x)
		var head := Vector2(px + 34, 40)
		ci.draw_colored_polygon(
			PackedVector2Array(
				[head, head + Vector2(8, 0), Vector2(px + 96, 202), Vector2(px - 20, 202)]
			),
			_a(LAMP_LIGHT, 0.10)
		)
		ci.draw_rect(Rect2(px, 38, 3, 104), Color("20222c"))
		ci.draw_rect(Rect2(px, 38, 40, 2), Color("20222c"))
		ci.draw_rect(Rect2(head, Vector2(9, 2)), LAMP_LIGHT)
		x += gap


func _draw_car(ci: CanvasItem, id: String, at: Vector2, t: float, nitro := false) -> void:
	if at.x < CAR_NOSE * 0.5 - 60.0 or at.x > ci.get_viewport_rect().size.x + 150.0:
		return
	var pos := at.floor()
	pos.y += 1.0 if fmod(t * 9.0 + at.y, 2.0) < 0.5 else 0.0
	var nose := pos + Vector2(CAR_NOSE, -14)
	# Facho dos faróis e mancha de luz na pista.
	for spread: float in [1.0, 0.55]:
		var low := 13.0 * spread
		ci.draw_colored_polygon(
			PackedVector2Array(
				[
					nose,
					nose + Vector2(-120, -9 * spread),
					nose + Vector2(-120, low),
					nose + Vector2(0, 3)
				]
			),
			_a(HEADLIGHT, 0.13)
		)
	ci.draw_rect(Rect2(pos.x - 118, at.y - 1, 146, 4), _a(Color.BLACK, 0.5))
	# Rastro da lanterna.
	var trail := 90.0 if nitro else 46.0
	for i in 4:
		var length := trail * (1.0 - i * 0.22)
		ci.draw_rect(Rect2(pos.x + 22, pos.y - 20, length, 2), _a(TAIL, 0.2))
	if nitro:
		var flame := 16.0 + 8.0 * float(int(t * 30.0) % 2)
		ci.draw_rect(Rect2(pos.x + 24, pos.y - 10, flame, 4), Color("4fb4ff"))
		ci.draw_rect(Rect2(pos.x + 24, pos.y - 9, flame * 0.6, 2), Color.WHITE)
	var phase := posmod(int(t * 48.0), CAR_PHASES)
	var src := Rect2(Vector2(phase, Cars.model_of(id)) * CAR_FRAME, CAR_FRAME)
	_sprite(ci, CARS_PATH, Rect2(pos - CAR_ANCHOR, CAR_FRAME), src, Cars.color_of(id), 0.18)
	ci.draw_rect(Rect2(nose, Vector2(3, 2)), HEADLIGHT)


## Sprite de carro na cor [param body], escurecido por [param night].
static func _sprite(
	ci: CanvasItem, path: String, dest: Rect2, src: Rect2, body: Color, night: float
) -> void:
	var tex := UiKit.texture(path)
	ci.draw_texture_rect_region(tex, dest, src, Color(body, CarSprite.CAR_ALPHA))
	if night > 0.0:
		var shade := _a(Color("05060f"), night)
		ci.draw_texture_rect_region(CarSprite.silhouette_texture(tex), dest, src, shade)


# --- 3. Roda ------------------------------------------------------------------


func _draw_wheel_shot(ci: CanvasItem, w: float, t: float) -> void:
	var axle := Vector2(floorf(w / 2.0), 124)
	var ground := axle.y + WHEEL_SIZE / 2.0
	ci.draw_rect(Rect2(0, 0, w, BAND_H), Color("0b0a1c"))
	# Luzes da cidade viram riscos.
	for i in 22:
		var h := _hash(i + 300)
		var length := 40.0 + h % 90
		var x := fposmod(h * 5.3 + t * (700.0 + h % 500), w + length) - length
		var tone := WINDOWS[h % WINDOWS.size()].darkened(0.45)
		ci.draw_rect(Rect2(floorf(x), 26 + h % 118, length, 1 + h % 2), tone)
	ci.draw_rect(Rect2(0, ground - 14, w, BAND_H), ASPHALT)
	ci.draw_rect(Rect2(0, ground - 14, w, 1), RAIL)
	for i in 16:
		var h := _hash(i + 600)
		var y := ground - 11 + h % 28
		var x := fposmod(h * 3.1 + t * 1500.0, w + 120.0) - 120.0
		ci.draw_rect(Rect2(floorf(x), y, 60 + h % 60, 1), ASPHALT_LINE.lightened(0.1))
	ci.draw_rect(Rect2(axle.x - 190, ground - 3, w, 5), _a(Color.BLACK, 0.6))
	# A cada poste, a luz varre a lataria.
	var pass_k := fposmod(t, 0.5) / 0.5
	var night := 0.5 - 0.42 * maxf(0.0, 1.0 - absf(pass_k - 0.4) * 4.0)
	var bob := Vector2(0, 1.0 if fmod(t * 14.0, 2.0) < 0.8 else 0.0)
	var close := UiKit.texture(CLOSE_PATH).get_size()
	var dest := Rect2(axle - CLOSE_AXLE + bob, close)
	# Fundo da caixa de roda, roda e, por cima, a lataria vazada: o para-lama
	# cobre o topo do pneu.
	ci.draw_rect(Rect2(axle + CLOSE_WELL.position + bob, CLOSE_WELL.size), Color("07070b"))
	var phase := posmod(int(t * 38.0), WHEEL_FRAMES)
	var src := Rect2(phase * WHEEL_SIZE, 0, WHEEL_SIZE, WHEEL_SIZE)
	var at := Rect2(axle - Vector2.ONE * WHEEL_SIZE / 2.0, Vector2.ONE * WHEEL_SIZE)
	_sprite(ci, WHEEL_PATH, at, src, Color.WHITE, night * 0.6)
	# Borrão do giro.
	for i in 3:
		var a := -t * 23.0 + i * TAU / 3.0
		ci.draw_arc(axle, 24.0 + i * 7.0, a, a + 1.1, 12, _a(Color.WHITE, 0.22), 1.0)
	_sprite(ci, CLOSE_PATH, dest, Rect2(Vector2.ZERO, close), _body, night)
	# Faíscas e poeira saindo do pneu.
	for i in 18:
		var h := _hash(i + 40)
		var life := fposmod(t * 2.6 + h * 0.013, 1.0)
		var p := Vector2(axle.x + 18 + life * (90 + h % 130), ground - 3)
		p.y -= sin(life * PI) * (4 + h % 20)
		var tone := HEADLIGHT if life < 0.3 else UiKit.ACCENT
		ci.draw_rect(Rect2(p.floor(), Vector2(4 if life < 0.5 else 2, 1)), _a(tone, 1.0 - life))
	_draw_sight(ci, w, axle, t - 0.15, 68.0)


# --- 4. Conta-giros -----------------------------------------------------------


## Rotação (0 a 1) durante a tomada: sobe até o corte, cai na troca e sobe.
static func rpm_at(t: float) -> float:
	var shift := SHIFT_AT - DIAL_AT
	if t < shift:
		return lerpf(0.45, 1.0, pow(clampf(t / (shift - 0.08), 0.0, 1.0), 0.8))
	var u := t - shift
	if u < 0.12:
		return lerpf(1.0, 0.58, u / 0.12)
	return lerpf(0.58, 1.0, clampf((u - 0.12) / 0.6, 0.0, 1.0))


func _draw_dial_shot(ci: CanvasItem, w: float, t: float) -> void:
	ci.draw_rect(Rect2(0, 0, w, BAND_H), Color("050609"))
	var c := Vector2(floorf(w / 2.0) - 48, 124)
	var r := 78.0
	var rpm := rpm_at(t)
	var shifted := time >= SHIFT_AT
	var a0 := PI * 0.8
	var sweep := PI * 1.2
	var red := 0.82
	# Mostrador.
	ci.draw_circle(c, r + 5, Color("1a1d25"))
	ci.draw_circle(c, r + 3, Color("090a0e"))
	ci.draw_arc(c, r, a0, a0 + sweep * red, 48, UiKit.BAR_EDGE, 2.0)
	ci.draw_arc(c, r - 1, a0 + sweep * red, a0 + sweep, 16, UiKit.ACCENT, 5.0)
	ci.draw_arc(c, r - 8, a0, a0 + sweep * rpm, 48, SIGHT if rpm < red else UiKit.ACCENT, 4.0)
	for i in 41:
		var k := i / 40.0
		var dir := Vector2.from_angle(a0 + sweep * k)
		var major := i % 5 == 0
		var tone := UiKit.ICE if k < red else UiKit.ACCENT
		ci.draw_line(c + dir * (r - (20 if major else 16)), c + dir * (r - 12), tone, 1.0)
		if major:
			var at := c + dir * (r - 28) + Vector2(0, 4)
			PixelFont.draw_outlined(ci, at, str(i / 5 + 1), 8, tone, 0)
	PixelFont.draw_outlined(ci, c + Vector2(0, 32), "x1000 RPM", 8, UiKit.DIM, 0)
	# Ponteiro, tremendo no corte de giro.
	var shake := 0.02 * sin(t * 90.0) if rpm > 0.97 else 0.0
	var dir := Vector2.from_angle(a0 + sweep * (rpm + shake))
	var side := dir.orthogonal()
	ci.draw_colored_polygon(
		PackedVector2Array([c + side * 3, c + dir * (r - 14), c - side * 3, c - dir * 12]),
		UiKit.ACCENT
	)
	ci.draw_circle(c, 7.0, Color("2a2e38"))
	ci.draw_circle(c, 4.0, UiKit.BAR_EDGE)
	_draw_gear(ci, c + Vector2(r + 26, 0), t, rpm, shifted)
	_draw_sight(ci, w, c, t - 0.1, 12.0)


## Luzes de troca, marcha em destaque e velocidade.
func _draw_gear(ci: CanvasItem, at: Vector2, t: float, rpm: float, shifted: bool) -> void:
	var blink := rpm > 0.95 and fmod(t, 0.1) < 0.05
	for i in 7:
		var on := rpm > 0.5 + i * 0.065
		var tone := UiKit.GOOD if i < 3 else (Color("ffd23c") if i < 5 else UiKit.ACCENT)
		if blink:
			tone = Color.WHITE
		var box := Rect2(at.x + i * 12, at.y - 60, 9, 7)
		ci.draw_rect(box.grow(1), Color("1a1d25"))
		ci.draw_rect(box, tone if on else tone.darkened(0.8))
	PixelFont.draw_outlined(ci, at + Vector2(0, -34), "MARCHA", 8, UiKit.DIM)
	# A marcha nova entra por baixo, no lugar da antiga.
	var u := time - SHIFT_AT
	var pop := maxf(0.0, 1.0 - u / 0.2) if shifted else 0.0
	var color := UiKit.ICE.lerp(UiKit.ACCENT, pop)
	var origin := ci.get_viewport_rect().size
	var top := Display.center_offset(origin, Vector2(origin.x, BAND_H)).y
	var big := at + Vector2(0, 26 + roundf(pop * 10.0) + top)
	ci.draw_set_transform(big, 0.0, Vector2(3, 3))
	UiKit.bold(ci, Vector2.ZERO, "5" if shifted else "4", 32, color)
	ci.draw_set_transform(Vector2(0, top))
	var kmh := int(lerpf(168.0, 212.0, clampf(t / (FRONT_AT - DIAL_AT), 0.0, 1.0)))
	UiKit.bold(ci, at + Vector2(0, 58), "%d" % kmh, 16, UiKit.ICE)
	PixelFont.draw_outlined(ci, at + Vector2(36, 58), "KM/H", 8, UiKit.DIM)


# --- 5. Faróis ----------------------------------------------------------------


func _draw_front_shot(ci: CanvasItem, w: float, t: float) -> void:
	var lit := time - LAMP_AT
	var rush := clampf((time - RUSH_AT) / (END - RUSH_AT), 0.0, 1.0)
	var scale := 1.0 + pow(rush, 3.0) * 3.0
	var floor_at := Vector2(floorf(w / 2.0), 178.0 + pow(rush, 3.0) * 60.0)
	# Os faróis piscam ao acender, e depois ficam.
	var on := lit >= 0.0 and not (lit > 0.06 and lit < 0.12)
	ci.draw_rect(Rect2(0, 0, w, BAND_H), Color("030408"))
	ci.draw_rect(Rect2(0, 158, w, BAND_H), Color("0a0b10"))
	if on:
		for i in 5:
			var half := (150.0 - i * 22.0) * scale
			var y := 162.0 + i * 3.0
			ci.draw_rect(Rect2(floor_at.x - half, y, half * 2, BAND_H), _a(HEADLIGHT, 0.035))
	# Faixas da pista vindo para a câmera.
	if rush > 0.0:
		for i in 26:
			var h := _hash(i + 70)
			var angle := h * 0.61
			var from := 40.0 + fposmod(h + rush * 420.0, 260.0)
			var dir := Vector2.from_angle(angle)
			var c := floor_at - Vector2(0, 40)
			ci.draw_line(c + dir * from, c + dir * (from + 50.0 * rush), _a(SIGHT, 0.5 * rush), 1.0)
	var size := UiKit.texture(FRONT_PATH).get_size()
	var dest := Rect2((floor_at - FRONT_ANCHOR * scale).round(), (size * scale).round())
	ci.draw_rect(
		Rect2(floor_at.x - 98 * scale, floor_at.y - 5 * scale, 196 * scale, 8 * scale),
		_a(Color.BLACK, 0.7)
	)
	var night := 0.3 if on else lerpf(1.0, 0.86, clampf(t / 0.4, 0.0, 1.0))
	_sprite(ci, FRONT_PATH, dest, Rect2(Vector2.ZERO, size), _body, night)
	if on:
		for lamp in FRONT_LAMPS:
			_draw_lamp(ci, dest.position + lamp * scale, scale, lit, rush)
	if rush < 0.25:
		var target := dest.position + FRONT_LAMPS[1] * scale
		_draw_sight(ci, w, target, t - 0.05, 20.0)


## Farol aceso: miolo branco, halo e o risco horizontal da lente.
func _draw_lamp(ci: CanvasItem, at: Vector2, scale: float, lit: float, rush: float) -> void:
	var burst := maxf(0.0, 1.0 - lit / 0.35)
	var glow := scale * (1.0 + burst * 0.8 + rush * 1.5)
	for i in 9:
		ci.draw_circle(at, (38.0 - i * 4.0) * glow, _a(HEADLIGHT, 0.035 + i * 0.012))
	ci.draw_rect(Rect2(at - Vector2(16, 3) * scale, Vector2(32, 5) * scale), HEADLIGHT)
	ci.draw_rect(Rect2(at - Vector2(12, 2) * scale, Vector2(24, 3) * scale), Color.WHITE)
	var streak := (70.0 + burst * 120.0) * glow
	ci.draw_rect(Rect2(at.x - streak, at.y, streak * 2, 1), _a(HEADLIGHT, 0.55))
	ci.draw_rect(Rect2(at.x - streak * 0.5, at.y - 1, streak, 3), _a(HEADLIGHT, 0.3))
