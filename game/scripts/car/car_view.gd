class_name CarView
extends Node2D
## Desenha o carro do jogador visto de trás, na base da tela.

const PLAYER_COLOR := Color("1e9bd7")
## Escala do desenho para a largura na tela bater com a dos rivais na mesma
## distância (CAR_WIDTH × ROAD_WIDTH × escala da projeção no carro do jogador).
const SCALE := 1.1

var color := PLAYER_COLOR
var _steer := 0.0
var _braking := false
var _nitro := false
var _bounce := 0.0
var _time := 0.0


## Atualiza a animação a partir do estado da física.
func update_from(car: CarPhysics, braking: bool, delta: float) -> void:
	_time += delta
	_steer = lerpf(_steer, car.steer, minf(delta * 10.0, 1.0))
	_braking = braking
	_nitro = car.is_nitro_active()
	var shake := 1.5 if car.offroad else 0.6
	if car.crashed:
		shake = 3.0
	_bounce = 0.0
	if car.speed > 1.0:
		_bounce = roundf(sin(_time * 40.0) * shake * car.speed_percent())
	queue_redraw()


func _draw() -> void:
	var size := get_viewport_rect().size
	var flame := _time if _nitro else -1.0
	CarSprite.draw(
		self, roundf(size.x / 2.0), size.y - 6.0 + _bounce, SCALE, color, _steer, _braking, flame
	)
