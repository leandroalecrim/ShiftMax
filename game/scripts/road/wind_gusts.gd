class_name WindGusts
extends RefCounted
## Ventania de uma corrida: rajadas que vêm e passam, sempre do mesmo lado, e
## empurram os carros de leve. Uma só por corrida, como a [RainStorm].

const CALM := 0.35  ## Vento entre as rajadas (fração do máximo).
const GAP := Vector2(1.5, 4.0)  ## Segundos de vento fraco.
const HOLD := Vector2(0.8, 2.2)  ## Segundos de rajada.
const RATE := 0.9  ## Variação da força por segundo.

var level := 0.0  ## Quanto venta (0 a 1), pelo clima; muda durante a corrida.
var side := 1.0  ## Para onde sopra (+1 direita, -1 esquerda).
var _force := CALM
var _target := CALM
var _left := 1.0
var _rng := RandomNumberGenerator.new()


func _init(seed_value: int) -> void:
	_rng.seed = seed_value
	side = 1.0 if _rng.randf() < 0.5 else -1.0


func step(dt: float) -> void:
	_force = move_toward(_force, _target, RATE * dt)
	_left -= dt
	if _left > 0.0:
		return
	if _target > CALM:
		_target = CALM
		_left = _rng.randf_range(GAP.x, GAP.y)
	else:
		_target = _rng.randf_range(0.75, 1.0)
		_left = _rng.randf_range(HOLD.x, HOLD.y)


## Força do vento agora (0 a 1).
func strength() -> float:
	return _force * level


## Empurrão nos carros (-1 a 1). O vento fraco entre as rajadas não empurra.
func push() -> float:
	return side * level * clampf(inverse_lerp(CALM, 1.0, _force), 0.0, 1.0)
