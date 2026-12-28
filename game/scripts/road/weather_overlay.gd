class_name WeatherOverlay
extends Node2D
## Partículas do clima por cima da estrada: chuva (na intensidade da
## [RainStorm] da corrida, com o clarão dos raios) e neve. Tudo em coordenadas
## de pixels do jogo (o nó amplia na definição alta), sem texturas.

const MIN_DROPS := 18.0  ## Pingos numa tela de 320x224 na garoa...
const MAX_DROPS := 170.0  ## ...e na chuva mais forte.
const MAX_AREA := 2.0  ## Telas maiores ganham mais pingos, até este fator.
const SNOW_FLAKES := 80
const RAIN_COLOR := Color(0.8, 0.85, 0.95, 0.45)
const WIND_SPEED := 260.0  ## Pixels por segundo que uma rajada leva a chuva para o lado.
const SNOW_COLOR := Color(1, 1, 1, 0.85)
const FLASH_COLOR := Color(0.86, 0.91, 1.0, 0.3)
const GLOOM_COLOR := Color(0.03, 0.05, 0.09, 0.2)  ## Escurece no auge da chuva.
const SPLASH_TIME := 0.06  ## Segundos entre um conjunto de respingos e outro.
const MAX_SPLASHES := 26.0

var kind := ""  ## "", "rain", "storm" ou "snow".
var storm: RainStorm  ## Intensidade e raios; sem ela, chuva média.
var rain_color := RAIN_COLOR  ## Cor dos pingos (o tema pode trocar).
var speed_factor := 0.0  ## 0 a 1: velocidade do carro, inclina a chuva.
var wind := 0.0  ## Vento de lado agora (-1 a 1): inclina a chuva e a neve.
var shelter := 0.0  ## 0 a 1: quanto um túnel protege da chuva.
var _drops: Array[Vector3] = []  ## x, y, fase/velocidade.
var _splashes := PackedVector2Array()
var _splash_clock := 0.0
var _rng := RandomNumberGenerator.new()


func setup(p_kind: String, seed_value := 1) -> void:
	kind = p_kind
	_rng.seed = seed_value
	_drops.clear()
	_splashes.clear()
	var count := 0
	match kind:
		"rain", "storm":
			count = int(MAX_DROPS * MAX_AREA)
		"snow":
			count = SNOW_FLAKES
	var size := _size()
	for i in count:
		_drops.append(
			Vector3(_rng.randf() * size.x, _rng.randf() * size.y, _rng.randf_range(0.6, 1.0))
		)
	visible = count > 0
	queue_redraw()


func _size() -> Vector2:
	if not is_inside_tree():
		return Vector2(320, 224)
	return get_viewport_rect().size / PixelDetail.factor


func intensity() -> float:
	return storm.intensity if storm else 0.5


## Quanto da chuva está caindo (0 a 1; veja [member RainStorm.amount]).
func amount() -> float:
	return storm.amount if storm else 1.0


## Quantos pingos aparecem agora numa tela de tamanho [param size].
func drop_count(size: Vector2) -> int:
	var area := clampf(size.x * size.y / (320.0 * 224.0), 0.5, MAX_AREA)
	var drops := lerpf(MIN_DROPS * amount(), MAX_DROPS, intensity())
	return mini(_drops.size(), int(drops * area))


func step(dt: float) -> void:
	scale = Vector2.ONE * PixelDetail.factor
	if _drops.is_empty():
		return
	visible = amount() > 0.0
	if not visible:
		return
	var size := _size()
	var snow := kind == "snow"
	var fall := lerpf(250.0, 430.0, intensity())
	for i in _drops.size():
		var d := _drops[i]
		if snow:
			d.y += (25.0 + 35.0 * speed_factor) * d.z * dt
			d.x += sin(d.y * 0.05 + d.z * 10.0) * 12.0 * dt + wind * WIND_SPEED * 0.6 * d.z * dt
		else:
			d.y += fall * d.z * dt
			d.x += (wind * WIND_SPEED - 60.0 * (0.3 + speed_factor)) * dt
		if d.y > size.y:
			d.y -= size.y
			d.x = _rng.randf() * size.x
		d.x = fposmod(d.x, size.x)
		_drops[i] = d
	if not snow:
		_step_splashes(dt, size)
	queue_redraw()


## Respingos no chão, só com chuva de média para forte.
func _step_splashes(dt: float, size: Vector2) -> void:
	_splash_clock -= dt
	if _splash_clock > 0.0:
		return
	_splash_clock = SPLASH_TIME
	_splashes.clear()
	for i in int(MAX_SPLASHES * clampf((intensity() - 0.35) / 0.65, 0.0, 1.0)):
		var at := Vector2(_rng.randf() * size.x, size.y * _rng.randf_range(0.62, 0.98))
		_splashes.append(at.floor())


func _draw() -> void:
	if shelter >= 1.0:
		return
	if kind == "snow":
		for d in _drops:
			var r := 1.0 if d.z < 0.8 else 2.0
			draw_rect(Rect2(floorf(d.x), floorf(d.y), r, r), SNOW_COLOR)
		return
	var size := _size()
	var level := intensity()
	var full := Rect2(Vector2.ZERO, size)
	draw_rect(full, Color(GLOOM_COLOR, GLOOM_COLOR.a * level))
	var color := rain_color
	color.a = minf(1.0, color.a * lerpf(0.75, 1.3, level))
	for at in _splashes:
		draw_rect(Rect2(at.x - 1.0, at.y, 1, 1), color)
		draw_rect(Rect2(at.x + 1.0, at.y, 1, 1), color)
		draw_rect(Rect2(at.x, at.y - 1.0, 1, 1), color)
	# Todos os pingos numa chamada só.
	var slant := -3.0 - 4.0 * speed_factor + 9.0 * wind
	var stretch := lerpf(0.6, 1.5, level)
	var lines := PackedVector2Array()
	for i in drop_count(size):
		var d := _drops[i]
		var tail := Vector2(-slant, -6.0 - 4.0 * d.z) * stretch
		lines.append(Vector2(d.x, d.y))
		lines.append(Vector2(d.x, d.y) + tail)
	if not lines.is_empty():
		draw_multiline(lines, color, 1.0)
	var flash := storm.flash() if storm else 0.0
	if flash > 0.0:
		draw_rect(full, Color(FLASH_COLOR, FLASH_COLOR.a * flash))
