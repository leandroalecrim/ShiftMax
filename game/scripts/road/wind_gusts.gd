class_name WindGusts
extends RefCounted
## Ventania de uma corrida: rajadas que vêm e passam. Uma só por corrida, como a
## [RainStorm].
##
## O vento sopra para um ponto fixo do mapa ([member toward]), sorteado a cada
## corrida. Como a pista vira, para quem dirige ele vem ora da esquerda, ora da
## direita, de frente, por trás ou na diagonal (veja [method local]).

const CALM := 0.35  ## Vento entre as rajadas (fração do máximo).
const GAP := Vector2(1.5, 4.0)  ## Segundos de vento fraco.
const HOLD := Vector2(0.8, 2.2)  ## Segundos de rajada.
const RATE := 0.9  ## Variação da força por segundo.

var level := 0.0  ## Quanto venta (0 a 1), pelo clima; muda durante a corrida.
var toward := Vector2.RIGHT  ## Para onde sopra, no mapa da pista ([MiniMap]).
var _ways := PackedVector2Array()  ## Para onde a pista aponta em cada segmento.
var _force := CALM
var _target := CALM
var _left := 1.0
var _rng := RandomNumberGenerator.new()


func _init(seed_value: int) -> void:
	_rng.seed = seed_value
	toward = Vector2.from_angle(_rng.randf() * TAU)


## Usa o traçado de [param track], como desenhado no mapa.
func set_track(track: Track) -> void:
	var path := MiniMap.compute_path(track)
	_ways.resize(path.size())
	for i in path.size():
		_ways[i] = (path[(i + 1) % path.size()] - path[i]).normalized()


## Direção do vento para quem está no segmento [param index]: x é o lado para
## onde empurra (+1 direita) e y, +1 pelas costas e -1 de frente.
func local(index: int) -> Vector2:
	if _ways.is_empty():
		return Vector2(1.0, 0.0)
	var way := _ways[index % _ways.size()]
	return Vector2(toward.dot(Vector2(-way.y, way.x)), toward.dot(way))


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


## Força das rajadas (0 a 1). O vento fraco entre elas não empurra para o lado.
func gust() -> float:
	return level * clampf(inverse_lerp(CALM, 1.0, _force), 0.0, 1.0)
