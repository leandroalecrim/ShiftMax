class_name ChampionCutscene
extends RefCounted
## Cena de vitória do campeonato, depois da última região.
##
## Noite de festa: céu com estrelas, holofotes varrendo, arquibancada com
## flashes de câmera e o palco. O carro do jogador entra pela direita e freia
## no centro; um clarão abre o título "CAMPEÃO BRASILEIRO" (letra por letra), a
## taça sobe do piso ao lado do carro, os fogos estouram no céu, cai confete
## e aparece o resumo da campanha. Depois de [constant END] segundos, o aviso
## para continuar pisca. Confirmar antes disso pula para o fim da cena.
##
## Tudo é desenhado no nó do menu do campeonato em três camadas: o fundo em
## coordenadas da tela ([method draw_backdrop]), o conteúdo 320x224 centrado
## ([method draw]) e a frente ([method draw_front]: confete e clarão).

const TROPHY_PATH := "res://assets/ui/trophy.png"  ## tools/art/make_ui.py
const SIDE_PATH := GarageView.SIDE_PATH
const SIDE_FRAME := GarageView.SIDE_FRAME
const SIDE_ANCHOR := GarageView.SIDE_ANCHOR

## Linha do tempo (segundos desde o início da cena).
const CAR_IN := 0.5  ## O carro aparece na direita.
const CAR_STOP := 3.0  ## O carro para no centro.
const TITLE_AT := 3.1  ## Clarão e título.
const LETTER_STEP := 0.06  ## Intervalo entre as letras do título.
const LETTER_FALL := 0.35  ## Tempo de queda de cada letra.
const TROPHY_AT := 3.6  ## A taça começa a subir.
const TROPHY_RISE := 1.1
const FIREWORKS_AT := 3.3
const STATS_AT := 5.0  ## Primeira linha do resumo.
const STATS_STEP := 0.3
const END := 6.6  ## A partir daqui o aviso de continuar aparece.

const TITLE := "CAMPEÃO BRASILEIRO"
const TITLE_SIZE := 32
const FLOOR_Y := 192.0  ## Onde as rodas tocam o palco (conteúdo 320x224).
const CAR_X := 0.62  ## Centro do carro parado, em fração da largura.
const TROPHY_X := 44.0  ## Centro da taça.

const SKY_TOP := Color("05061a")
const SKY_LOW := Color("2a1450")
const STAND := Color("0c0d18")
const STAND_EDGE := Color("1d2036")
const STAGE := Color("17191f")
const STAGE_LINE := Color("262a33")
const BEAM := Color(1.0, 0.95, 0.75)
const GOLD := Color("ffd23c")
const RAY := Color("fff3b0")  ## Raios atrás da taça.
const PARTY: Array[Color] = [
	Color("ff5a24"),
	Color("ffd23c"),
	Color("6fe3ff"),
	Color("7ee081"),
	Color("ff6bd5"),
	Color("e6f0f7"),
]

var career: CareerState
var championship: Championship
var time := 0.0
var _rng := RandomNumberGenerator.new()
var _stars: Array = []  ## [x 0..1, y 0..1, fase]
var _sparks: Array = []  ## {pos, vel, life, max, color} em coordenadas da tela.
var _confetti: Array = []  ## {pos, vel, phase, color}
var _smoke: Array = []  ## {pos, life} em coordenadas do conteúdo.
var _next_firework := FIREWORKS_AT
var _full := Vector2(320, 224)
var _sounds := true


func _init(
	p_career: CareerState, p_championship: Championship, seed := 2026, sounds := true
) -> void:
	career = p_career
	championship = p_championship
	_sounds = sounds
	_rng.seed = seed
	for i in 70:
		_stars.append([_rng.randf(), _rng.randf() * 0.5, _rng.randf() * TAU])


## A cena já mostrou tudo e espera o jogador.
func finished() -> bool:
	return time >= END


## Pula direto para o fim (fogos e confete continuam).
func skip() -> void:
	if time < END:
		tick(END - time)


func tick(delta: float) -> void:
	var before := time
	time += delta
	if before < TITLE_AT and time >= TITLE_AT:
		_play("firework", 0.8)
	# Fogos: em passos fixos para o pulo ([method skip]) dar o mesmo resultado.
	while time >= _next_firework:
		_burst(time - _next_firework)
		_next_firework += _rng.randf_range(0.45, 0.9)
	if time >= TITLE_AT:
		var want := 90
		while _confetti.size() < want:
			_confetti.append(_new_confetti(before < TITLE_AT))
	_step_particles(delta)


func _play(sfx: String, pitch := 1.0) -> void:
	if _sounds:
		Audio.play(sfx, pitch)


# --- Partículas ---------------------------------------------------------------


func _burst(age: float) -> void:
	var center := Vector2(
		_rng.randf_range(0.12, 0.88) * _full.x, _rng.randf_range(0.1, 0.38) * _full.y
	)
	var color: Color = PARTY[_rng.randi() % PARTY.size()]
	var count := 36
	for i in count:
		var angle := TAU * i / count + _rng.randf_range(-0.08, 0.08)
		var speed := _rng.randf_range(45.0, 75.0)
		var life := _rng.randf_range(1.0, 1.4)
		var spark := {
			"pos": center,
			"vel": Vector2.from_angle(angle) * speed,
			"life": life,
			"max": life,
			"color": color
		}
		_sparks.append(spark)
	_step_list(_sparks.slice(_sparks.size() - count), age)
	if age < 0.05:
		_play("firework", _rng.randf_range(0.85, 1.15))


func _new_confetti(from_top_only: bool) -> Dictionary:
	var y := -_rng.randf_range(4.0, 40.0) if from_top_only else -4.0
	return {
		"pos": Vector2(_rng.randf() * _full.x, y),
		"vel": Vector2(_rng.randf_range(-8, 8), _rng.randf_range(22, 40)),
		"phase": _rng.randf() * TAU,
		"color": PARTY[_rng.randi() % PARTY.size()],
	}


func _step_particles(delta: float) -> void:
	_step_list(_sparks, delta)
	_sparks = _sparks.filter(func(s): return s.life > 0.0)
	for c in _confetti:
		c.phase += delta * 5.0
		c.pos += Vector2(c.vel.x + sin(c.phase) * 14.0, c.vel.y) * delta
		if c.pos.y > _full.y + 4:
			var fresh := _new_confetti(false)
			c.pos = fresh.pos
			c.vel = fresh.vel
	for s in _smoke:
		s.life -= delta
		s.pos += Vector2(6, -5) * delta
	_smoke = _smoke.filter(func(s): return s.life > 0.0)
	if time > CAR_IN and time < CAR_STOP + 0.2 and _rng.randf() < delta * 30.0:
		var back := _car_x() + 110.0
		_smoke.append({"pos": Vector2(back, FLOOR_Y), "life": 0.7})


static func _step_list(list: Array, delta: float) -> void:
	for s in list:
		s.life -= delta
		s.vel *= pow(0.35, delta)
		s.vel.y += 30.0 * delta
		s.pos += s.vel * delta


# --- Desenho ------------------------------------------------------------------


## Centro do carro no eixo x (conteúdo): entra pela direita e freia.
func _car_x() -> float:
	var stop := _content_w() * CAR_X
	var start := _content_w() + 150.0
	var t := clampf((time - CAR_IN) / (CAR_STOP - CAR_IN), 0.0, 1.0)
	var eased := 1.0 - pow(1.0 - t, 3.0)
	return lerpf(start, stop, eased)


func _content_w() -> float:
	return minf(_full.x, UiKit.CONTENT_MAX_W)


func _offset() -> Vector2:
	return Display.center_offset(_full, Vector2(_content_w(), Display.BASE.y))


## Cor com alfa que não confunde o shader dos carros.
static func _a(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, CarSprite.safe_alpha(clampf(alpha, 0.0, 1.0)))


func _fade_in() -> float:
	return clampf(time / 0.8, 0.0, 1.0)


## Céu, estrelas, fogos, holofotes, arquibancada e piso, na tela toda.
func draw_backdrop(ci: CanvasItem, full: Vector2) -> void:
	_full = full
	var floor_y := _offset().y + FLOOR_Y
	var horizon := floor_y - 58.0
	# Céu em faixas (gradiente com degraus, como nos 16 bits).
	var bands := 12
	for i in bands:
		var y0 := floorf(horizon * i / bands)
		var y1 := floorf(horizon * (i + 1) / bands)
		ci.draw_rect(Rect2(0, y0, full.x, y1 - y0 + 1), SKY_TOP.lerp(SKY_LOW, float(i) / bands))
	for s in _stars:
		var twinkle := 0.5 + 0.5 * sin(time * 2.5 + s[2])
		ci.draw_rect(
			Rect2(floorf(s[0] * full.x), floorf(s[1] * horizon), 1, 1),
			_a(Color.WHITE, 0.25 + twinkle * 0.6)
		)
	_draw_sparks(ci)
	_draw_beams(ci, full, floor_y)
	_draw_stands(ci, full, horizon, floor_y)
	# Palco: piso escuro com linhas de perspectiva e faixa de destaque na borda.
	ci.draw_rect(Rect2(0, floor_y - 18, full.x, full.y - floor_y + 18), STAGE)
	ci.draw_rect(Rect2(0, floor_y - 18, full.x, 1), UiKit.ACCENT)
	var cx := full.x / 2.0
	for i in range(-10, 11):
		var x0 := cx + i * 18.0
		var x1 := cx + i * 46.0
		ci.draw_line(Vector2(x0, floor_y - 17), Vector2(x1, full.y), STAGE_LINE, 1.0)
	for k in 4:
		var y := floor_y - 17 + pow(k + 1, 1.6) * 3.0
		ci.draw_rect(Rect2(0, floorf(y), full.x, 1), STAGE_LINE)
	if time < 0.8:
		ci.draw_rect(Rect2(Vector2.ZERO, full), _a(Color.BLACK, 1.0 - _fade_in()))


func _draw_sparks(ci: CanvasItem) -> void:
	for s in _sparks:
		var k: float = s.life / s.max
		var color: Color = s.color.lerp(Color.WHITE, 0.6) if k > 0.85 else s.color
		var tail: Vector2 = s.pos - s.vel * 0.06
		var alpha := minf(1.0, k * 1.6)
		ci.draw_line(tail.floor(), s.pos.floor(), _a(color, alpha * 0.7), 1.0)
		ci.draw_rect(Rect2(s.pos.floor(), Vector2.ONE * (2 if k > 0.35 else 1)), _a(color, alpha))
		if k > 0.9:
			ci.draw_circle(s.pos, 2.0, _a(Color.WHITE, (k - 0.9) * 6.0))


func _draw_beams(ci: CanvasItem, full: Vector2, floor_y: float) -> void:
	for side: int in [-1, 1]:
		var base := Vector2(full.x / 2.0 + side * full.x * 0.42, floor_y - 30)
		var angle := -PI / 2 + side * (-0.45 + 0.35 * sin(time * 0.9 + (0.0 if side < 0 else 1.7)))
		var dir := Vector2.from_angle(angle)
		var normal := Vector2(-dir.y, dir.x)
		var far := base + dir * full.y * 1.4
		var spread := 26.0
		ci.draw_colored_polygon(
			PackedVector2Array(
				[base - normal * 2, base + normal * 2, far + normal * spread, far - normal * spread]
			),
			_a(BEAM, 0.07 * _fade_in())
		)
		ci.draw_colored_polygon(
			PackedVector2Array(
				[
					base - normal,
					base + normal,
					far + normal * spread * 0.4,
					far - normal * spread * 0.4
				]
			),
			_a(BEAM, 0.06 * _fade_in())
		)


## Arquibancada: degraus escuros com cabeças balançando e flashes de câmera.
func _draw_stands(ci: CanvasItem, full: Vector2, horizon: float, floor_y: float) -> void:
	ci.draw_rect(Rect2(0, horizon, full.x, floor_y - 18 - horizon), STAND)
	var rows := 4
	var cheer := 1.0 if time >= TITLE_AT else 0.3
	for r in rows:
		var y := horizon + 4 + r * 9
		ci.draw_rect(Rect2(0, y + 6, full.x, 1), STAND_EDGE)
		var x := float(r % 2) * 3.0
		while x < full.x:
			var h := int(x * 7.0 + r * 13.0)
			var bob := floorf(maxf(0.0, sin(time * (6.0 + h % 5) + h)) * 2.0 * cheer)
			var tone := Color("23263a") if h % 3 else Color("2e2a3c")
			ci.draw_rect(Rect2(x, y + 1 - bob, 3, 5), tone)
			# Flash de câmera: um quadrado branco que dura um instante.
			var flash := fposmod(time * 1.7 + h * 0.37, 6.0)
			if time >= TITLE_AT and flash < 0.07:
				ci.draw_rect(Rect2(x - 1, y - bob, 4, 3), Color.WHITE)
			x += 6.0


## Carro, taça, título e resumo, no conteúdo 320x224 centrado.
func draw(ci: CanvasItem, size: Vector2) -> void:
	_draw_trophy(ci)
	_draw_smoke(ci)
	_draw_car(ci)
	_draw_title(ci, size)
	_draw_stats(ci, size)
	if finished() and fmod(time - END, 1.0) < 0.65:
		_center(ci, Vector2(size.x / 2, size.y - 6), "START / ENTER: voltar ao menu", 8, UiKit.ICE)


func _draw_car(ci: CanvasItem) -> void:
	if time < CAR_IN:
		return
	var car_id := career.car_id
	var model := Cars.model_of(car_id)
	var src := Rect2(Vector2(0, model * SIDE_FRAME.y), SIDE_FRAME)
	# Mergulho da frente na freada e um leve balanço ao parar.
	var settle := time - CAR_STOP
	var bob := 0.0
	if settle > 0.0 and settle < 0.5:
		bob = roundf(sin(settle * TAU * 2.0) * (0.5 - settle) * 3.0)
	var center := Vector2(_car_x(), FLOOR_Y)
	var at := Vector2(center.x - SIDE_FRAME.x / 2.0 + 6, FLOOR_Y - SIDE_ANCHOR.y + bob)
	# Sombra no piso.
	ci.draw_rect(Rect2(center.x - 120, FLOOR_Y + 3, 232, 4), _a(Color.BLACK, 0.45))
	var body := Dealer.car_color(career)
	CarSprite.use_material(ci)
	ci.draw_texture_rect_region(
		UiKit.texture(SIDE_PATH),
		Rect2(at.round(), SIDE_FRAME),
		src,
		Color(body.r, body.g, body.b, CarSprite.CAR_ALPHA)
	)


func _draw_smoke(ci: CanvasItem) -> void:
	for s in _smoke:
		var k: float = s.life / 0.7
		var r := 3.0 + (1.0 - k) * 6.0
		ci.draw_circle(s.pos.floor(), r, _a(Color("9aa0ac"), k * 0.35))


func _draw_trophy(ci: CanvasItem) -> void:
	if time < TROPHY_AT:
		return
	var tex := UiKit.texture(TROPHY_PATH)
	var tsize := tex.get_size()
	var t := clampf((time - TROPHY_AT) / TROPHY_RISE, 0.0, 1.0)
	var eased := 1.0 - pow(1.0 - t, 2.0)
	var top := FLOOR_Y + 6 - tsize.y * eased
	var center := Vector2(TROPHY_X, FLOOR_Y + 6 - tsize.y * 0.62)
	# Raios girando atrás da taça quando ela termina de subir.
	if t >= 1.0:
		var glow := clampf((time - TROPHY_AT - TROPHY_RISE) / 0.5, 0.0, 1.0)
		# Leque só para cima: cada raio nasce num lado e some no outro.
		for i in 6:
			var u := fposmod(time * 0.12 + i / 6.0, 1.0)
			var a := PI + u * PI
			var fade := sin(u * PI)
			var p1 := center + Vector2.from_angle(a - 0.13) * 56.0
			var p2 := center + Vector2.from_angle(a + 0.13) * 56.0
			ci.draw_colored_polygon(
				PackedVector2Array([center, p1, p2]), _a(RAY, 0.3 * glow * fade)
			)
		ci.draw_circle(center, 16.0, _a(RAY, 0.18 * glow))
	# Só a parte acima do piso aparece (a taça sai de um alçapão).
	var visible := tsize.y * eased
	ci.draw_texture_rect_region(
		tex,
		Rect2(Vector2(TROPHY_X - tsize.x / 2.0, top).floor(), Vector2(tsize.x, visible)),
		Rect2(Vector2.ZERO, Vector2(tsize.x, visible))
	)
	# Brilho que passa pela taça de tempos em tempos.
	var shine := fmod(time - TROPHY_AT, 2.5)
	if t >= 1.0 and shine < 0.4:
		var sx := TROPHY_X - tsize.x / 2.0 + shine / 0.4 * tsize.x
		ci.draw_rect(Rect2(floorf(sx), top + 6, 2, 26), _a(Color.WHITE, 0.5))


func _draw_title(ci: CanvasItem, size: Vector2) -> void:
	var title := Lang.t(TITLE)
	if time < TITLE_AT:
		return
	var width := UiKit.text_width(title, TITLE_SIZE)
	var font_size := TITLE_SIZE if width <= size.x - 8 else 16
	width = UiKit.text_width(title, font_size)
	var x := floorf((size.x - width) / 2.0)
	var base_y := 38.0 if font_size == TITLE_SIZE else 26.0
	for i in title.length():
		var ch := title[i]
		var start := TITLE_AT + i * LETTER_STEP
		if time < start:
			break
		var lx := x + UiKit.text_width(title.left(i), font_size)
		var k := clampf((time - start) / LETTER_FALL, 0.0, 1.0)
		# Cai de cima e quica uma vez.
		var drop := (1.0 - k) * (1.0 - k) * -40.0 + sin(k * PI) * -3.0 * (1.0 - k)
		var color := Color.WHITE.lerp(GOLD, k) if k < 1.0 else GOLD
		if ch != " ":
			UiKit.bold_outlined(ci, Vector2(lx, base_y + drop), ch, font_size, color)
	if time >= TITLE_AT + title.length() * LETTER_STEP + 0.3:
		_center(ci, Vector2(size.x / 2, base_y + 14), _subtitle(), 9, UiKit.ICE)


func _subtitle() -> String:
	return Lang.t("Você venceu os %d estados!") % championship.region_count()


func stats() -> Array:
	return [
		["PILOTO", PlayerName.of(career, career.player_name)],
		["CARRO", String(Cars.get_car(career.car_id).name)],
		["ESTADOS", "%d / %d" % [championship.region_count(), championship.region_count()]],
		["SALDO FINAL", CarPicker.money(career.money)],
	]


func _draw_stats(ci: CanvasItem, size: Vector2) -> void:
	if time < STATS_AT:
		return
	var rows := stats()
	var left := TROPHY_X + 40.0
	var right := size.x - 14.0
	var y := 70.0
	var shown := 0
	for i in rows.size():
		if time < STATS_AT + i * STATS_STEP:
			break
		shown = i + 1
	var box := Rect2(left - 6, y - 10, right - left + 12, shown * 13 + 6)
	ci.draw_rect(box, _a(Color.BLACK, 0.55))
	ci.draw_rect(box, _a(UiKit.ACCENT, 0.9), false, 1.0)
	for i in shown:
		var row: Array = rows[i]
		PixelFont.draw_outlined(ci, Vector2(left, y + i * 13), row[0], 8, UiKit.DIM)
		PixelFont.draw_outlined(ci, Vector2(right, y + i * 13), row[1], 9, GOLD, 1)


## Confete e clarão, na frente de tudo (coordenadas da tela).
func draw_front(ci: CanvasItem, full: Vector2) -> void:
	for c in _confetti:
		var w := maxf(1.0, absf(cos(c.phase)) * 3.0)
		ci.draw_rect(Rect2(c.pos.floor(), Vector2(roundf(w), 2)), c.color)
	var flash := time - TITLE_AT
	if flash >= 0.0 and flash < 0.45:
		ci.draw_rect(Rect2(Vector2.ZERO, full), _a(Color.WHITE, 0.85 * (1.0 - flash / 0.45)))


static func _center(
	ci: CanvasItem, pos: Vector2, text: String, font_size: int, color: Color
) -> void:
	PixelFont.draw_outlined(ci, pos, text, font_size, color, 0)
