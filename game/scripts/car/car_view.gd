class_name CarView
extends Node2D
## Desenha o carro do jogador visto de trás, na base da tela.

const PLAYER_COLOR := Color("1e9bd7")
const SMOKE := Color(0.35, 0.35, 0.35, 0.6)
const SMOKE_FROM := 0.5  ## Dano a partir do qual sai fumaça.

var color := PLAYER_COLOR
## Escala do desenho; use [method RoadRenderer.player_car_scale] para bater com
## a largura dos rivais na mesma distância.
var car_scale := 1.1
var _steer := 0.0
var _braking := false
var _nitro := false
var _bounce := 0.0
var _time := 0.0
var _damage := 0.0


## Atualiza a animação a partir do estado da física.
func update_from(car: CarPhysics, braking: bool, delta: float) -> void:
	_time += delta
	_steer = lerpf(_steer, car.steer, minf(delta * 10.0, 1.0))
	_braking = braking
	_nitro = car.is_nitro_active()
	_damage = car.damage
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
		self,
		roundf(size.x / 2.0),
		size.y - 6.0 * car_scale + _bounce,
		car_scale,
		color,
		_steer,
		_braking,
		flame
	)
	if _damage >= SMOKE_FROM:
		_draw_smoke(size)


func _draw_smoke(size: Vector2) -> void:
	var puffs := int(remap(_damage, SMOKE_FROM, 1.0, 2.0, 5.0))
	for i in puffs:
		var t := fmod(_time * 1.5 + i / float(puffs), 1.0)
		var k := car_scale
		var pos := Vector2(
			size.x / 2.0 + sin(i * 2.3 + _time) * 10.0 * k, size.y - (40.0 + t * 30.0) * k
		)
		draw_circle(pos, (4.0 + t * 8.0) * k, Color(SMOKE, SMOKE.a * (1.0 - t)))
