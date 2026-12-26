class_name PodiumCutscene
extends RefCounted
## Pódio da região: os três primeiros da classificação, quando o jogador se
## classifica no fim de um estado.
##
## Dia de festa com dois marcos do estado ao fundo, bandeirinhas nas cores dele e
## a torcida. Os degraus sobem do piso um a um (3º, 2º e 1º), cada um com o
## carro girando e o piloto na frente. Quando o campeão chega ao topo, um
## clarão abre o título, os pilotos estouram espumante e cai confete. Depois de
## [constant END] segundos o aviso para continuar pisca. Confirmar antes disso
## pula para o fim da cena.
##
## Estados com visual próprio ([PodiumLook]) começam antes, com [constant LEAD]
## segundos de festa típica na praça; uma faixa nas cores do estado corta para o
## pódio, que ganha piso, degraus, enfeites e torcida do lugar.
##
## O desenho tem três camadas, como em [ChampionCutscene]: fundo na tela toda
## ([method draw_backdrop]), conteúdo 320x224 centrado ([method draw]) e frente
## ([method draw_front]). A arte vem de tools/art/make_landmarks.py e
## tools/art/make_podium.py; a música "podium", de tools/audio/make_music.py.

const LANDMARKS_PATH := "res://assets/sprites/landmarks.png"
const LANDMARKS_META := "res://data/landmarks.json"
const CARS_PATH := "res://assets/sprites/podium_cars.png"
const DRIVER_PATH := "res://assets/sprites/podium_driver.png"
const PODIUM_META := "res://data/podium.json"
const RIVALS_PATH := "res://data/rivals.json"

## Linha do tempo (segundos). Cada degrau: quando começa a subir.
const RISE_AT: Array[float] = [3.0, 1.75, 0.5]  ## 1º, 2º e 3º.
const RISE := 1.0  ## Duração da subida.
const PARTY_AT := 4.0  ## Clarão, título, espumante e confete.
const SIGN_FALL := 0.45  ## Descida da placa com o nome do estado.
const END := 6.0  ## A partir daqui o aviso de continuar aparece.

const LEAD := 2.0  ## Festa típica, antes do tempo zero.
const CUT_AT := 0.3  ## Meio da faixa que leva da festa ao pódio.
const WIPE := 0.5  ## Duração da faixa.
const PARTY_X := 104.0  ## Distância entre as figuras da festa.
const PARTY_Y := 213.0  ## Pés das figuras da festa.
const PARTY_BACK_Y := 181.0  ## Pés das figuras de trás.
const FIREWORK_LIFE := 1.3

const HORIZON := 134.0  ## Base dos marcos (conteúdo 320x224).
const PLAZA := 162.0  ## Onde acaba a torcida e começa o piso.
const FLOOR_Y := 188.0  ## Base dos degraus.
const STEP_X: Array[float] = [0.0, -99.0, 99.0]  ## Centro de cada degrau.
const STEP_H: Array[float] = [42.0, 29.0, 19.0]
const STEP_W := 96.0
const STEP_DEPTH := 9.0  ## Tampo do degrau, visto um pouco de cima.
const CAR_YAW: Array[int] = [13, 11, 13]  ## Quadro em que cada carro para.
const DRIVER_X: Array[float] = [36.0, -34.0, 35.0]
const HIDDEN := 54.0  ## Quanto o carro começa abaixo do piso.

const GOLD := Color("ffd23c")
const MEDALS: Array[Color] = [Color("ffc83c"), Color("c4ced8"), Color("d08a4a")]
const STEP_FACE := Color("2c3444")
const STEP_TOP := Color("dfe5ec")
const PAVING := Color("8d8f9a")
const FENCE := Color("e8ecf2")
const SKIN: Array[Color] = [Color("e8b28a"), Color("b97a52"), Color("7a4c34"), Color("f0c8a4")]
const SHIRTS: Array[Color] = [
	Color("d0483c"),
	Color("3a6ea8"),
	Color("e8c04a"),
	Color("4a9a5a"),
	Color("e6ddd0"),
	Color("7a5aa0")
]
const NIGHT := Color(0.5, 0.52, 0.78)  ## Tinge os marcos quando o céu é noturno.

static var _landmarks := {}
static var _podium := {}

var time := 0.0
var region_name := ""
var player_place := 0
## Do 1º ao 3º: {name, points, color, model, player}.
var steps: Array[Dictionary] = []
var _id := ""
var _flag: Array[Color] = []
var _sounds := true
var _rng := RandomNumberGenerator.new()
var _full := Vector2(Display.BASE)
var _confetti: Array = []  ## {pos, vel, phase, color} em coordenadas da tela.
var _drops: Array = []  ## {pos, vel, life} em coordenadas do conteúdo.
var _palette := {}
var _backdrop: Backdrop
var _backdrop_size := Vector2i.ZERO
var _style := ""  ## Fundo da região, atrás dos marcos.
var _look: PodiumLook  ## Null no pódio comum.
var _fireworks: Array = []  ## {pos, age, color} em frações da tela.
var _next_firework := PARTY_AT


## Crie antes de fechar a região: a classificação zera quando ela fecha.
func _init(career: CareerState, championship: Championship, sounds := true) -> void:
	_sounds = sounds
	_rng.seed = 2026 + career.region_index
	region_name = String(championship.region(career.region_index).name)
	player_place = career.player_region_place()
	_id = String(landmarks().order[career.region_index])
	for hex: String in landmarks().flags[_id]:
		_flag.append(Color(hex))
	_look = PodiumLook.for_state(_id)
	if _look:
		time = -LEAD
	var look := _racer_looks(career)
	for row: Array in career.region_standings().slice(0, 3):
		var step: Dictionary = look.get(row[0], {"color": Color.WHITE, "model": 0})
		step.name = row[0]
		step.points = row[1]
		step.player = row[0] == career.player_name
		steps.append(step)
	var theme := championship.theme_for(career.region_index)
	if _look:
		_style = theme.get("backdrop", "")
	var road := RoadRenderer.new()
	road.set_look(
		theme.get("palette", {}), Weather.get_weather(Weather.CLEAR), {"from": DayTime.DAY}
	)
	_palette = road.palette.duplicate()
	road.free()


static func landmarks() -> Dictionary:
	if _landmarks.is_empty():
		_landmarks = JSON.parse_string(FileAccess.get_file_as_string(LANDMARKS_META))
	return _landmarks


static func podium_meta() -> Dictionary:
	if _podium.is_empty():
		_podium = JSON.parse_string(FileAccess.get_file_as_string(PODIUM_META))
	return _podium


## Cor e modelo de cada piloto, iguais aos da corrida.
static func _racer_looks(career: CareerState) -> Dictionary:
	var race := Race.new(Track.new(), 1)
	var player := race.add_player(career.player_name, Dealer.car_color(career), 0.0)
	player.model = Cars.model_of(career.car_id)
	race.add_rivals_from_file(RIVALS_PATH, career.points.size())
	var out := {}
	for r in race.racers:
		out[r.name] = {"color": r.color, "model": r.model}
	return out


## A cena já mostrou tudo e espera o jogador.
func finished() -> bool:
	return time >= END


## Pula direto para o fim (confete e espumante continuam).
func skip() -> void:
	if time < END:
		_sounds = false
		# Em passos curtos: a festa já aparece espalhada pela tela.
		while time < END:
			tick(minf(1.0 / 30.0, END - time + 0.0001))


func tick(delta: float) -> void:
	var before := time
	time += delta
	if _look and _crossed(before, CUT_AT - WIPE / 2.0):
		_play("whoosh", 0.9, -4.0)
	for i in steps.size():
		if _crossed(before, RISE_AT[i]):
			_play("whoosh", 0.75 + 0.12 * (2 - i), -8.0)
		if _crossed(before, RISE_AT[i] + RISE):
			_play("podium_step", 1.15 - 0.15 * (2 - i))
	if _crossed(before, PARTY_AT):
		_play("cork")
		_play("cheer", 1.0, -3.0)
	if time >= PARTY_AT:
		while _confetti.size() < 80:
			_confetti.append(_new_confetti(before < PARTY_AT))
		_spray(delta)
		if _look and _look.fireworks:
			_launch_fireworks(delta)
	for c: Dictionary in _confetti:
		c.phase += delta * 5.0
		c.pos += Vector2(c.vel.x + sin(c.phase) * 14.0, c.vel.y) * delta
		if c.pos.y > _full.y + 4:
			c.merge(_new_confetti(false), true)
	for d: Dictionary in _drops:
		d.life -= delta
		d.vel.y += 190.0 * delta
		d.pos += d.vel * delta
	_drops = _drops.filter(func(d: Dictionary) -> bool: return d.life > 0.0)


func _crossed(before: float, at: float) -> bool:
	return before < at and time >= at


func _play(sfx: String, pitch := 1.0, volume_db := 0.0) -> void:
	if _sounds:
		Audio.play(sfx, pitch, volume_db)


func _launch_fireworks(delta: float) -> void:
	for f: Dictionary in _fireworks:
		f.age += delta
	_fireworks = _fireworks.filter(func(f: Dictionary) -> bool: return f.age < FIREWORK_LIFE)
	if time < _next_firework:
		return
	_next_firework = time + _rng.randf_range(0.35, 0.8)
	var colors := _party_colors()
	(
		_fireworks
		. append(
			{
				"pos": Vector2(_rng.randf_range(0.06, 0.94), _rng.randf_range(0.1, 0.36)),
				"age": 0.0,
				"color": colors[_rng.randi() % colors.size()],
			}
		)
	)
	_play("firework", _rng.randf_range(0.85, 1.15), -10.0)


func _party_colors() -> Array[Color]:
	return _look.confetti if _look else _flag


func _new_confetti(burst: bool) -> Dictionary:
	var colors := _party_colors()
	return {
		"pos": Vector2(_rng.randf() * _full.x, -_rng.randf_range(4.0, 120.0 if burst else 10.0)),
		"vel": Vector2(_rng.randf_range(-8, 8), _rng.randf_range(26, 46)),
		"phase": _rng.randf() * TAU,
		"color": GOLD if _rng.randf() < 0.3 else colors[_rng.randi() % colors.size()],
	}


## Jato de espumante: forte no estouro, depois em golfadas.
func _spray(delta: float) -> void:
	var t := time - PARTY_AT
	var tip: Array = podium_meta().driver.bottle
	for i in steps.size():
		var force := 1.0 if t < 1.6 else maxf(0.0, sin(t * 2.6 + i * 2.1)) * 0.75
		if force < 0.25 or _rng.randf() > delta * 75.0 * force:
			continue
		var mouth := _driver_pos(i) + Vector2(_facing(i) * (tip[0] - 13.0), tip[1] - 34.0)
		var speed := _rng.randf_range(70.0, 120.0) * force
		var angle := -1.05 + _rng.randf_range(-0.16, 0.16)
		var vel := Vector2(cos(angle) * _facing(i), sin(angle)) * speed
		_drops.append({"pos": mouth, "vel": vel, "life": _rng.randf_range(0.6, 1.1)})


# --- Posições -----------------------------------------------------------------


func _content_w() -> float:
	return minf(_full.x, UiKit.CONTENT_MAX_W)


## Subida do degrau [param i], de 0 (escondido) a 1 (no lugar).
func rise(i: int) -> float:
	var t := clampf((time - RISE_AT[i]) / RISE, 0.0, 1.0)
	return 1.0 - pow(1.0 - t, 3.0)


## Altura (y) do tampo do degrau: começa abaixo do piso, com o carro em cima.
func _top(i: int) -> float:
	return roundf(FLOOR_Y + HIDDEN - (HIDDEN + STEP_H[i]) * rise(i))


func _center_x(i: int) -> float:
	return floorf(_content_w() / 2.0) + STEP_X[i]


func _driver_pos(i: int) -> Vector2:
	return Vector2(_center_x(i) + DRIVER_X[i], _top(i) + 3.0)


## Lado para onde o piloto aponta a garrafa: sempre para fora do carro.
func _facing(i: int) -> float:
	return signf(DRIVER_X[i])


# --- Fundo --------------------------------------------------------------------


static func _a(color: Color, alpha: float) -> Color:
	return Color(color, CarSprite.safe_alpha(clampf(alpha, 0.0, 1.0)))


func draw_backdrop(ci: CanvasItem, full: Vector2) -> void:
	_full = full
	CarSprite.use_material(ci)
	CarSprite.ensure_filter(ci)
	var top := Display.center_offset(full, Vector2(_content_w(), Display.BASE.y)).y
	var horizon := top + HORIZON
	if _backdrop == null or _backdrop_size != Vector2i(full):
		_backdrop_size = Vector2i(full)
		_backdrop = Backdrop.new()
		_backdrop.build(
			_backdrop_size, int(horizon), _palette, 0.25, _palette.sky_horizon, hash(_id), _style
		)
	ci.draw_texture(_backdrop.sky, Vector2.ZERO)
	_draw_fireworks(ci, full)
	var night := _is_night()
	if night:
		for i in 60:
			var h := _hash(i)
			var glow := 0.4 + 0.3 * sin(time * 2.5 + h)
			var at := Vector2(floorf(full.x * fposmod(h * 0.0137, 1.0)), h % int(horizon * 0.7))
			ci.draw_rect(Rect2(at, Vector2.ONE), _a(Color.WHITE, glow))
	else:
		_draw_clouds(ci, full, top)
	Backdrop.draw_layer(ci, _backdrop.far, horizon, 40.0, full.x)
	Backdrop.draw_layer(ci, _backdrop.near, horizon, 90.0, full.x)
	_draw_landmarks(ci, full, horizon, NIGHT if night else Color.WHITE)
	ci.draw_rect(Rect2(0, horizon, full.x, full.y - horizon), _palette.grass_dark)
	_draw_crowd(ci, full, horizon, night)
	if _look:
		_look.draw_floor(ci, full, top + PLAZA)
		_look.draw_fence(ci, full, top + PLAZA, time)
	else:
		_draw_plaza(ci, full, top + PLAZA)
	_draw_bunting(ci, full, top)


func _is_night() -> bool:
	return (_palette.sky_top as Color).get_luminance() < 0.12


static func _hash(n: int) -> int:
	return absi((n * 73856093) ^ ((n + 17) * 19349663)) % 9973


func _draw_clouds(ci: CanvasItem, full: Vector2, top: float) -> void:
	for i in 5:
		var h := _hash(i + 50)
		var w := 34.0 + h % 30
		var x := floorf(fposmod(h * 1.7 + time * (2.0 + i * 0.6), full.x + w * 2.0) - w)
		var y := top + 26.0 + h % 52
		var white := _a(Color.WHITE, 0.75)
		ci.draw_rect(Rect2(x, y, w, 3), white)
		ci.draw_rect(Rect2(x + 6, y - 3, w * 0.6, 3), white)
		ci.draw_rect(Rect2(x + 12, y - 5, w * 0.3, 2), white)


## Os dois marcos, um de cada lado; telas largas os afastam do pódio. Os que
## sangram na borda do painel vão até a borda da tela, para não sair cortados.
func _draw_landmarks(ci: CanvasItem, full: Vector2, horizon: float, tone: Color) -> void:
	var p: Array = landmarks().panels[_id]
	var half := Vector2(p[2] / 2.0, p[3])
	var spread := (_content_w() - Display.BASE.x) / 2.0
	var pan := roundf(_pan() * 5.0)
	var edge := maxf(spread, ceilf((full.x - Display.BASE.x) / 2.0))
	var bleeds: Array = landmarks().bleeds[_id]
	var tex := UiKit.texture(LANDMARKS_PATH)
	for side in 2:
		var push := edge if bleeds[side] else spread
		var x := floorf(full.x / 2.0) + (-half.x - push if side == 0 else push) + pan
		var src := Rect2(Vector2(p[0] + half.x * side, p[1]), half)
		ci.draw_texture_rect_region(
			tex, Rect2(Vector2(x, horizon - half.y + 1).floor(), half), src, tone
		)


## Movimento de câmera da festa, de 1 a -1; parado no pódio.
func _pan() -> float:
	return 0.0 if on_podium() else -2.0 * (time + LEAD) / (CUT_AT + LEAD) + 1.0


## A câmera já saiu da festa típica e está no pódio.
func on_podium() -> bool:
	return _look == null or time >= CUT_AT


func _draw_fireworks(ci: CanvasItem, full: Vector2) -> void:
	for f: Dictionary in _fireworks:
		var u: float = f.age / FIREWORK_LIFE
		var reach := 44.0 * (1.0 - pow(1.0 - u, 3.0))
		var center: Vector2 = f.pos * full
		for k in 18:
			var dir := Vector2.from_angle(TAU * k / 18.0) * (1.0 if k % 2 else 0.6)
			for tail in 3:
				var at := center + dir * maxf(0.0, reach - tail * 4.0) + Vector2(0, 12.0 * u * u)
				var color: Color = f.color.lightened(0.4 if tail == 0 else 0.0)
				ci.draw_rect(
					Rect2(at.floor(), Vector2.ONE * (3 if tail == 0 else 2)),
					_a(color, (1.0 - u) * (1.0 - tail * 0.25))
				)


## Torcida em três fileiras, com bandeiras do estado, atrás da grade.
func _draw_crowd(ci: CanvasItem, full: Vector2, horizon: float, night: bool) -> void:
	var cheer := 1.0 if time >= PARTY_AT or not on_podium() else 0.35
	var shirts := _look.shirts if _look else SHIRTS
	var skins := _look.skins if _look else SKIN
	var dim := 0.45 if night else 0.0
	for row in 3:
		var y := horizon + 3 + row * 7
		var i := 0
		var x := -float(row % 2) * 4.0
		while x < full.x:
			var h := _hash(i + row * 400)
			var bob := floorf(maxf(0.0, sin(time * (5.0 + h % 4) + h)) * 2.99 * cheer)
			var shirt := shirts[h % shirts.size()].darkened(dim + 0.22 - row * 0.11)
			ci.draw_rect(Rect2(x, y + 4 - bob, 6, 8), shirt)
			ci.draw_rect(
				Rect2(x + 1, y - bob, 4, 4),
				skins[(h / 7) % skins.size()].darkened(dim + 0.15 - row * 0.07)
			)
			ci.draw_rect(Rect2(x + 1, y - 1 - bob, 4, 2), Color("2a2026"))
			if _look:
				_look.draw_crowd_hat(ci, Vector2(x, y - 1 - bob), h, dim)
			if h % 9 == 0:
				_draw_flag(ci, Vector2(x + 6, y - 9 - bob), h, dim)
			x += 8.0
			i += 1


func _draw_flag(ci: CanvasItem, at: Vector2, h: int, dim: float) -> void:
	ci.draw_rect(Rect2(at, Vector2(1, 14)), Color("4a3a30"))
	for k in 3:
		var wave := roundf(sin(time * 7.0 + h + k * 1.2))
		ci.draw_rect(Rect2(at + Vector2(1 + k * 3, wave), Vector2(3, 6)), _flag[k].darkened(dim))


func _draw_plaza(ci: CanvasItem, full: Vector2, y: float) -> void:
	# Grade com painéis nas cores do estado.
	ci.draw_rect(Rect2(0, y - 9, full.x, 10), UiKit.INK)
	var x := fposmod(full.x / 2.0, 32.0) - 32.0
	var i := 0
	while x < full.x:
		var color := _flag[i % 3]
		ci.draw_rect(Rect2(floorf(x) + 1, y - 8, 30, 7), color)
		ci.draw_rect(Rect2(floorf(x) + 1, y - 8, 30, 1), color.lightened(0.35))
		x += 32.0
		i += 1
	ci.draw_rect(Rect2(0, y, full.x, full.y - y), PAVING.darkened(0.35))
	ci.draw_rect(Rect2(0, y, full.x, 2), PAVING.darkened(0.6))
	# Piso em perspectiva.
	var cx := floorf(full.x / 2.0)
	for k in range(-14, 15):
		var line := PAVING.darkened(0.48)
		ci.draw_line(Vector2(cx + k * 24.0, y + 2), Vector2(cx + k * 52.0, full.y), line, 1.0)
	var gap := 4.0
	var row := y + 5.0
	while row < full.y:
		ci.draw_rect(Rect2(0, floorf(row), full.x, 1), PAVING.darkened(0.48))
		row += gap
		gap *= 1.45


## Bandeirinhas nas cores do estado, ou o enfeite típico dele, de ponta a ponta no alto.
func _draw_bunting(ci: CanvasItem, full: Vector2, top: float) -> void:
	var span := 160.0
	var count := ceili(full.x / span) + 1
	var x0 := fposmod(full.x / 2.0, span) - span
	var last := Vector2.INF
	for i in count * 10 + 1:
		var u := fposmod(i / 10.0, 1.0)
		var p := Vector2(x0 + i * span / 10.0, top + 1 + 40.0 * u * (1.0 - u))
		p.y += sin(time * 1.6 + i * 0.5) * 0.8
		p = p.floor()
		if last != Vector2.INF:
			ci.draw_line(last, p, Color("3a3440"), 1.0)
			var c := (last + p) / 2.0
			if _look:
				_look.draw_hanging(ci, c.floor(), i, time)
				last = p
				continue
			var sway := roundf(sin(time * 3.0 + i) * 1.2)
			ci.draw_colored_polygon(
				PackedVector2Array([c + Vector2(-5, 0), c + Vector2(5, 0), c + Vector2(sway, 10)]),
				_flag[i % 3]
			)
		last = p


# --- Pódio --------------------------------------------------------------------


func draw(ci: CanvasItem, size: Vector2) -> void:
	if not on_podium():
		_draw_party(ci, size)
		return
	_draw_sides(ci, size)
	# O 1º fica mais ao fundo: os degraus dos lados passam na frente dele.
	for i in steps.size():
		if time >= RISE_AT[i]:
			_draw_step(ci, i)
	for d: Dictionary in _drops:
		var big: bool = d.life > 0.5
		ci.draw_rect(
			Rect2(d.pos.floor(), Vector2.ONE * (2 if big else 1)), _a(Color("fff6d8"), d.life * 2.0)
		)
	_draw_captions(ci)
	_draw_title(ci, size)
	if finished() and fmod(time - END, 1.0) < 0.65:
		PixelFont.draw_outlined(
			ci, Vector2(size.x / 2, size.y - 3), "START / ENTER: continuar", 8, UiKit.ICE, 0
		)


## A festa típica: três figuras na frente e, nos vãos, outras mais ao fundo.
func _draw_party(ci: CanvasItem, size: Vector2) -> void:
	var center := floorf(size.x / 2.0)
	for k in 4:
		var x := center + (k - 1.5) * PARTY_X + _pan() * 9.0
		var id: String = _look.sides[k % _look.sides.size()]
		PodiumLook.draw_figure(ci, PodiumLook.SMALL, id, Vector2(x, PARTY_BACK_Y), time, k * 2)
	for k in _look.party.size():
		var x := center + (k - 1) * PARTY_X + _pan() * 16.0
		PodiumLook.draw_figure(ci, PodiumLook.LARGE, _look.party[k], Vector2(x, PARTY_Y), time, k)
	var w := UiKit.text_width(_look.greeting, 16) + 20.0
	var plate := Rect2(floorf(center - w / 2.0), 26, w, 24)
	PodiumLook.sign_plate(ci, plate)
	UiKit.bold(ci, plate.position + Vector2(10, 18), _look.greeting, 16, UiKit.ICE)


## Em telas largas, a festa continua dos dois lados do pódio.
func _draw_sides(ci: CanvasItem, size: Vector2) -> void:
	if _look == null:
		return
	var edge := STEP_X[2] + STEP_W / 2.0
	var width := PodiumLook.figure_width(PodiumLook.SMALL)
	var room := (_full.x - edge * 2.0) / 2.0
	if room < width * 0.7:
		return
	for side in 2:
		var x := (
			size.x / 2.0 + (edge + minf(room, width + 16.0) / 2.0) * (-1.0 if side == 0 else 1.0)
		)
		var id: String = _look.sides[side % _look.sides.size()]
		PodiumLook.draw_figure(ci, PodiumLook.SMALL, id, Vector2(x, 208), time, side * 3)


func _draw_step(ci: CanvasItem, i: int) -> void:
	var c := _center_x(i)
	var top := _top(i)
	var left := c - STEP_W / 2.0
	var medal := MEDALS[i]
	# Vão escuro no piso, de onde o degrau sai.
	ci.draw_rect(Rect2(left - 2, FLOOR_Y - STEP_DEPTH, STEP_W + 4, STEP_DEPTH + 2), UiKit.INK)
	var back := top - STEP_DEPTH
	if back < FLOOR_Y:
		ci.draw_rect(Rect2(left - 1, back - 1, STEP_W + 2, FLOOR_Y - back + 2), UiKit.INK)
		ci.draw_rect(Rect2(left, back, STEP_W, minf(STEP_DEPTH, FLOOR_Y - back)), STEP_TOP)
	if top < FLOOR_Y:
		var h := FLOOR_Y - top
		if _look:
			_look.draw_step_face(ci, i, Rect2(left, top, STEP_W, STEP_H[i]), FLOOR_Y)
		else:
			ci.draw_rect(Rect2(left, top, STEP_W, h), STEP_FACE)
		ci.draw_rect(Rect2(left, top, STEP_W, minf(3, h)), medal)
		ci.draw_rect(Rect2(left, top, STEP_W, 1), medal.lightened(0.5))
		ci.draw_rect(Rect2(left, top, 2, h), medal.darkened(0.25))
		ci.draw_rect(Rect2(left + STEP_W - 2, top, 2, h), medal.darkened(0.45))
	_draw_car(ci, i, Vector2(c, top - 5))
	_draw_driver(ci, i)
	if FLOOR_Y - top >= 17:
		var number := "%dº" % (i + 1)
		var y := top + 3 + floorf((STEP_H[i] - 3) / 2.0) + 5
		UiKit.bold_outlined(ci, Vector2(c, y), number, 32 if i == 0 else 16, medal, 0)


## Desenha só o que está acima do piso: o resto ainda não saiu do vão.
func _clipped(
	ci: CanvasItem, path: String, at: Vector2, src: Rect2, tag: Color, mirror := false
) -> void:
	var limit := FLOOR_Y + 1.0 - at.y
	if limit <= 0.0:
		return
	var size := Vector2(src.size.x, minf(src.size.y, limit))
	var dest := Rect2(at.floor(), size)
	if mirror:
		dest.size.x = -dest.size.x
	ci.draw_texture_rect_region(UiKit.texture(path), dest, Rect2(src.position, size), tag)


func _car_frame(i: int) -> int:
	var frames := int(podium_meta().car.frames)
	# Dá uma volta e meia enquanto sobe e para de frente para o público.
	var left := 1.0 - rise(i)
	return posmod(CAR_YAW[i] + roundi(left * frames * 1.5) * (1 if i != 1 else -1), frames)


func _draw_car(ci: CanvasItem, i: int, at: Vector2) -> void:
	var meta: Dictionary = podium_meta().car
	var size := Vector2(meta.frame[0], meta.frame[1])
	var anchor := Vector2(meta.anchor[0], meta.anchor[1])
	var frame := _car_frame(i)
	if at.y < FLOOR_Y:
		ci.draw_rect(Rect2(at.x - 42, at.y - 2, 84, 6), _a(Color.BLACK, 0.35))
	var src := Rect2(Vector2(frame, steps[i].model) * size, size)
	_clipped(ci, CARS_PATH, at - anchor, src, Color(steps[i].color, CarSprite.CAR_ALPHA))
	# Faróis piscam na comemoração.
	var t := time - PARTY_AT
	if t < 0.0 or fmod(t + i * 0.2, 0.6) > 0.3 or t > 2.4:
		return
	var model: String = CarSprite.meta().models[steps[i].model]
	for p: Array in podium_meta().lamps[model][frame]:
		var lamp := (at + Vector2(p[0], p[1])).floor()
		ci.draw_circle(lamp, 7.0, _a(Color("fff4c0"), 0.3))
		ci.draw_rect(Rect2(lamp - Vector2(9, 0), Vector2(19, 1)), _a(Color.WHITE, 0.7))
		ci.draw_rect(Rect2(lamp - Vector2(3, 1), Vector2(7, 3)), Color.WHITE)


func _draw_driver(ci: CanvasItem, i: int) -> void:
	var f: Array = podium_meta().driver.frame
	var size := Vector2(f[0], f[1])
	var pose := 0
	var t := time - PARTY_AT
	if t >= 0.0:
		pose = 3 + int(t * 6.0 + i) % 2
		if t > 1.6 and sin(t * 2.6 + i * 2.1) < 0.2:
			pose = 1 + int(t * 5.0 + i) % 2
	elif time >= RISE_AT[i] + RISE:
		pose = 1 + int(time * 5.0 + i) % 2
	var at := _driver_pos(i) - Vector2(size.x / 2.0, size.y)
	var src := Rect2(Vector2(pose * size.x, 0), size)
	var tag := Color(steps[i].color, CarSprite.CAR_ALPHA)
	_clipped(ci, DRIVER_PATH, at, src, tag, _facing(i) < 0.0)
	if _look and at.y + 8.0 < FLOOR_Y:
		var hop := 1.0 if pose in [2, 4] else 0.0
		_look.draw_driver_hat(ci, (at + Vector2(size.x / 2.0, 4.0 - hop)).floor())


## Placa com nome e pontos embaixo de cada degrau, quando ele chega ao lugar;
## a do jogador é amarela.
func _draw_captions(ci: CanvasItem) -> void:
	for i in steps.size():
		if time < RISE_AT[i] + RISE * 0.7:
			continue
		var x := _center_x(i)
		var yellow: bool = steps[i].player
		var ink := UiKit.INK if yellow else UiKit.ICE
		PodiumLook.sign_plate(ci, Rect2(x - 46, FLOOR_Y + 2, 92, 22), yellow)
		_centered(ci, Vector2(x, FLOOR_Y + 12), steps[i].name, ink)
		var medal := UiKit.INK if yellow else MEDALS[i].lightened(0.2)
		_centered(ci, Vector2(x, FLOOR_Y + 21), "%d pts" % steps[i].points, medal)


static func _centered(ci: CanvasItem, at: Vector2, text: String, color: Color) -> void:
	var from := Vector2(floorf(at.x - UiKit.text_width(text, 8) / 2.0), at.y)
	ci.draw_string(PixelFont.get_font(), from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, color)


## Placa de rodovia com o escudo e o nome do estado, que desce na festa.
func _draw_title(ci: CanvasItem, size: Vector2) -> void:
	if time < PARTY_AT:
		return
	var title := region_name.to_upper()
	# Nome comprido fica menor, para a placa não cobrir os marcos.
	var font_size := 32 if UiKit.text_width(title, 32) <= size.x - 190 else 16
	var text_w := maxf(UiKit.text_width(title, font_size), UiKit.text_width(subtitle(), 8))
	var tall := 46.0 if font_size == 32 else 36.0
	var w := text_w + 50.0
	var k := clampf((time - PARTY_AT) / SIGN_FALL, 0.0, 1.0)
	# Cai, passa um pouco do lugar e volta.
	var drop := pow(1.0 - k, 2.0) * 80.0 - sin(k * PI) * 5.0
	var plate := Rect2(floorf((size.x - w) / 2.0), roundf(16.0 - drop), w, tall)
	for x: float in [plate.position.x + 14.0, plate.end.x - 17.0]:
		ci.draw_rect(Rect2(x - 1, -60, 5, plate.position.y + 60), UiKit.INK)
		ci.draw_rect(Rect2(x, -60, 3, plate.position.y + 60), Color("9aa2ae"))
		ci.draw_rect(Rect2(x, -60, 1, plate.position.y + 60), Color("d8dee6"))
	PodiumLook.sign_plate(ci, plate)
	PodiumLook.shield(ci, plate.position + Vector2(21, floorf(tall / 2.0)), _id.to_upper())
	var center := plate.position.x + 38.0 + text_w / 2.0
	var base := plate.position.y + tall - 17.0
	var x0 := floorf(center - UiKit.text_width(title, font_size) / 2.0)
	UiKit.bold(ci, Vector2(x0, base), title, font_size, UiKit.ICE)
	ci.draw_rect(Rect2(plate.position.x + 38, base + 3, text_w, 1), Color(UiKit.ICE, 0.45))
	_centered(ci, Vector2(center, plate.end.y - 5), subtitle(), UiKit.ICE)


func subtitle() -> String:
	match player_place:
		1:
			return "Você venceu o estadual!"
		2, 3:
			return "Você subiu ao pódio em %dº lugar!" % player_place
	return "Você: %dº lugar, classificado!" % player_place


func draw_front(ci: CanvasItem, full: Vector2) -> void:
	for c: Dictionary in _confetti:
		var paper := _look.confetti_size if _look else Vector2(3, 2)
		var w := maxf(1.0, roundf(absf(cos(c.phase)) * paper.x))
		ci.draw_rect(Rect2(c.pos.floor(), Vector2(w, paper.y)), c.color)
	var flash := time - PARTY_AT
	if flash >= 0.0 and flash < 0.4:
		ci.draw_rect(Rect2(Vector2.ZERO, full), _a(Color.WHITE, 0.8 * (1.0 - flash / 0.4)))
	var shown := time + (LEAD if _look else 0.0)
	if shown < 0.4:
		ci.draw_rect(Rect2(Vector2.ZERO, full), _a(Color.BLACK, 1.0 - shown / 0.4))
	if _look:
		_draw_wipe(ci, full)


## Três faixas inclinadas nas cores do estado que varrem a tela e escondem o
## corte da festa para o pódio.
func _draw_wipe(ci: CanvasItem, full: Vector2) -> void:
	var u := (time - CUT_AT) / WIPE + 0.5
	if u <= 0.0 or u >= 1.0:
		return
	var slant := full.y * 0.4
	var width := full.x + slant * 2.0
	# De fora da tela, à esquerda, até fora à direita; no meio cobre tudo.
	var left := lerpf(-width - slant, full.x, u)
	for k in 3:
		var a := left + width * k / 3.0
		var b := left + width * (k + 1) / 3.0
		ci.draw_colored_polygon(
			PackedVector2Array(
				[
					Vector2(a + slant, 0),
					Vector2(b + slant + 1, 0),
					Vector2(b + 1, full.y),
					Vector2(a, full.y)
				]
			),
			_flag[k]
		)
