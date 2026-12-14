class_name WeatherOverlay
extends Node2D
## Partículas do clima por cima da estrada: chuva, tempestade (com raios) e
## neve. Tudo em coordenadas de tela, sem texturas.

signal lightning

const RAIN_DROPS := 70
const STORM_DROPS := 120
const SNOW_FLAKES := 80
const RAIN_COLOR := Color(0.8, 0.85, 0.95, 0.45)
const SNOW_COLOR := Color(1, 1, 1, 0.85)

var kind := ""  ## "", "rain", "storm" ou "snow".
var rain_color := RAIN_COLOR  ## Cor dos pingos (o tema pode trocar).
var speed_factor := 0.0  ## 0 a 1: velocidade do carro, inclina a chuva.
var _drops: Array[Vector3] = []  ## x, y, fase/velocidade.
var _flash := 0.0
var _flash_timer := 4.0
var _rng := RandomNumberGenerator.new()


func setup(p_kind: String, seed_value := 1) -> void:
	kind = p_kind
	_rng.seed = seed_value
	_drops.clear()
	var count := 0
	match kind:
		"rain":
			count = RAIN_DROPS
		"storm":
			count = STORM_DROPS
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
	return get_viewport_rect().size if is_inside_tree() else Vector2(320, 224)


func step(dt: float) -> void:
	if _drops.is_empty():
		return
	var size := _size()
	var snow := kind == "snow"
	for i in _drops.size():
		var d := _drops[i]
		if snow:
			d.y += (25.0 + 35.0 * speed_factor) * d.z * dt
			d.x += sin(d.y * 0.05 + d.z * 10.0) * 12.0 * dt
		else:
			d.y += 320.0 * d.z * dt
			d.x -= 60.0 * (0.3 + speed_factor) * dt
		if d.y > size.y:
			d.y -= size.y
			d.x = _rng.randf() * size.x
		d.x = fposmod(d.x, size.x)
		_drops[i] = d
	if kind == "storm":
		_flash = maxf(0.0, _flash - dt * 3.0)
		_flash_timer -= dt
		if _flash_timer <= 0.0:
			_flash = 1.0
			lightning.emit()
			_flash_timer = _rng.randf_range(4.0, 9.0)
	queue_redraw()


func _draw() -> void:
	if kind == "snow":
		for d in _drops:
			var r := 1.0 if d.z < 0.8 else 2.0
			draw_rect(Rect2(floorf(d.x), floorf(d.y), r, r), SNOW_COLOR)
		return
	var slant := -3.0 - 4.0 * speed_factor
	for d in _drops:
		var length := 6.0 + 4.0 * d.z
		draw_line(Vector2(d.x, d.y), Vector2(d.x - slant, d.y - length), rain_color, 1.0)
	if _flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, _size()), Color(1, 1, 1, 0.5 * _flash))
