class_name RainStorm
extends RefCounted
## Chuva de uma corrida: a intensidade sobe e desce aos poucos e, quando há
## trovoada, caem raios seguidos do trovão.
##
## Uma só por corrida: as visões da tela dividida mostram a mesma chuva e o
## mesmo raio. Os limites vêm do campo `storm` do clima em `data/weather.json`:
## `intensity` ([mínima, máxima], de 0 a 1) e `lightning` (chance de a corrida
## ter trovoada).

## Um raio caiu a [param distance] (0 = em cima da pista, 1 = no horizonte).
signal struck(distance: float)
## O som do raio chegou: quanto mais longe ele cai, mais o trovão demora.
signal thundered(distance: float)

const CHANGE_RATE := 0.1  ## Variação da intensidade por segundo.
const HOLD := Vector2(4.0, 9.0)  ## Segundos numa intensidade antes de mudar.
const FIRST_STRIKE := 5.0  ## Nenhum raio antes disso (cena de pré-largada).
const MIN_GAP := 3.5  ## Entre raios, para o clarão nunca virar pisca-pisca.
const MAX_GAP := 11.0
const STRIKE_MIN_INTENSITY := 0.45  ## Chuva mais fraca não tem raio.
const THUNDER_DELAY := Vector2(0.2, 2.8)  ## Atraso do raio mais perto e do mais longe.
const BOLT_TIME := 0.4  ## Segundos em que o risco do raio aparece.
const BOLT_MAX_DISTANCE := 0.65  ## Mais longe, só o céu clareia.
const BOLT_STEPS := 12
const SKY_FLASH := Color(0.8, 0.86, 1.0, 0.6)
const BOLT_COLOR := Color(1.0, 1.0, 1.0)
const BOLT_GLOW := Color(0.62, 0.72, 1.0, 0.45)

var intensity := 0.5
## Quanto da chuva está caindo (0 = ainda não começou ou já parou). Muda quando
## o tempo vira no meio da corrida (veja [SkyChange]) e multiplica a intensidade.
var amount := 1.0
var has_lightning := false
var _range := Vector2(0.5, 0.5)
var _level := 0.5  ## Intensidade com a chuva toda.
var _target := 0.5
var _hold := 0.0
var _strike_in := FIRST_STRIKE
var _age := INF  ## Segundos desde o último raio.
var _distance := 1.0
var _bolt: Array[PackedVector2Array] = []
var _pending: Array[Vector2] = []  ## Trovões a caminho: (segundos, distância).
var _rng := RandomNumberGenerator.new()


## Cria a chuva do clima [param weather], ou null se nele não chove.
static func for_weather(weather: Dictionary, seed_value: int) -> RainStorm:
	if not weather.has("storm"):
		return null
	return RainStorm.new(weather.storm, seed_value)


func _init(config: Dictionary, seed_value: int) -> void:
	_rng.seed = seed_value
	_range = Vector2(config.intensity[0], config.intensity[1])
	has_lightning = _rng.randf() < float(config.get("lightning", 0.0))
	intensity = _rng.randf_range(_range.x, _range.y)
	_level = intensity
	_target = intensity
	_hold = _rng.randf_range(HOLD.x, HOLD.y)


func step(dt: float) -> void:
	_step_level(dt)
	intensity = _level * amount
	_age += dt
	for i in range(_pending.size() - 1, -1, -1):
		_pending[i].x -= dt
		if _pending[i].x <= 0.0:
			var distance := _pending[i].y
			_pending.remove_at(i)
			thundered.emit(distance)
	_strike_in -= dt
	if has_lightning and _strike_in <= 0.0 and intensity >= STRIKE_MIN_INTENSITY:
		strike(_rng.randf())


func _step_level(dt: float) -> void:
	_level = move_toward(_level, _target, CHANGE_RATE * dt)
	if _level != _target:
		return
	_hold -= dt
	if _hold > 0.0:
		return
	_hold = _rng.randf_range(HOLD.x, HOLD.y)
	# Vai sempre para a outra metade da faixa, para a mudança ser notada.
	var middle := (_range.x + _range.y) / 2.0
	if _level < middle:
		_target = _rng.randf_range(lerpf(middle, _range.y, 0.4), _range.y)
	else:
		_target = _rng.randf_range(_range.x, lerpf(middle, _range.x, 0.4))


## Solta um raio a [param distance] (0 a 1).
func strike(distance: float) -> void:
	_distance = distance
	_age = 0.0
	_bolt = _make_bolt()
	_pending.append(Vector2(lerpf(THUNDER_DELAY.x, THUNDER_DELAY.y, distance), distance))
	# Chuva mais forte, raios mais seguidos.
	var gap := lerpf(MAX_GAP, MIN_GAP + 1.0, intensity) * _rng.randf_range(0.7, 1.3)
	_strike_in = maxf(MIN_GAP, gap)
	struck.emit(distance)


## Clarão do raio (0 a 1): um golpe de luz e, logo depois, outro mais fraco.
func flash() -> float:
	var light := exp(-_age * 14.0)
	if _age > 0.16:
		light = maxf(light, 0.7 * exp(-(_age - 0.16) * 6.0))
	return light * lerpf(1.0, 0.4, _distance) if light > 0.02 else 0.0


## Riscos do raio visível agora, de (0, 0) no alto à esquerda a (1, 1) no
## horizonte à direita. O primeiro é o tronco; os outros, galhos.
func bolt() -> Array[PackedVector2Array]:
	if _age > BOLT_TIME or _distance > BOLT_MAX_DISTANCE:
		return []
	return _bolt


func _make_bolt() -> Array[PackedVector2Array]:
	var lines: Array[PackedVector2Array] = []
	var at := Vector2(_rng.randf_range(0.12, 0.88), 0.0)
	var trunk := PackedVector2Array([at])
	var drift := _rng.randf_range(-0.012, 0.012)
	for i in BOLT_STEPS:
		at = Vector2(at.x + drift + _rng.randf_range(-0.03, 0.03), (i + 1.0) / BOLT_STEPS)
		trunk.append(at)
	lines.append(trunk)
	for k in 2:
		var from := _rng.randi_range(2, BOLT_STEPS - 5)
		var side := -1.0 if k == 0 else 1.0
		var branch := PackedVector2Array([trunk[from]])
		var tip := trunk[from]
		for i in _rng.randi_range(3, 4):
			tip += Vector2(side * _rng.randf_range(0.01, 0.045), 0.7 / BOLT_STEPS)
			branch.append(tip)
		lines.append(branch)
	return lines


## Clarão no céu ([param sky]) e o risco do raio, atrás do fundo da pista.
func draw_lightning(ci: CanvasItem, sky: Rect2) -> void:
	var level := flash()
	if level <= 0.0:
		return
	ci.draw_rect(sky, Color(SKY_FLASH, SKY_FLASH.a * level))
	var alpha := minf(1.0, level * 2.0)
	var px := float(PixelDetail.factor)
	var lines := bolt()
	for i in lines.size():
		var points := PackedVector2Array()
		for p in lines[i]:
			points.append((sky.position + p * sky.size).round())
		var trunk := i == 0
		var glow := Color(BOLT_GLOW, BOLT_GLOW.a * alpha)
		ci.draw_polyline(points, glow, (5.0 if trunk else 3.0) * px)
		ci.draw_polyline(points, Color(BOLT_COLOR, alpha), (2.0 if trunk else 1.0) * px)
