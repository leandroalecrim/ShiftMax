class_name CarView
extends Node2D
## Desenha o carro do jogador visto de trás, na base da tela.
##
## Arte provisória feita com formas simples; os sprites originais entram no M5.

const BODY := Color("1e9bd7")
const BODY_SHADE := Color("17739f")
const GLASS := Color("1d2a3a")
const GLASS_SHINE := Color("3c5674")
const TIRE := Color("1a1a1a")
const LIGHT_OFF := Color("8a1c1c")
const LIGHT_ON := Color("ff3b30")
const SHADOW := Color(0, 0, 0, 0.35)
const FLAME_OUTER := Color("ff8a00")
const FLAME_INNER := Color("ffe14d")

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
	var cx := roundf(size.x / 2.0)
	var by := size.y - 6.0 + _bounce
	var lean := _steer * 3.0

	draw_rect(Rect2(cx - 38, size.y - 8, 76, 6), SHADOW)
	if _nitro:
		_draw_flames(cx, by)
	draw_rect(Rect2(cx - 36, by - 14, 12, 14), TIRE)
	draw_rect(Rect2(cx + 24, by - 14, 12, 14), TIRE)
	_poly(
		[
			Vector2(cx - 34, by - 6),
			Vector2(cx + 34, by - 6),
			Vector2(cx + 33 + lean * 0.3, by - 22),
			Vector2(cx - 33 + lean * 0.3, by - 22),
		],
		BODY
	)
	draw_rect(Rect2(cx - 34, by - 9, 68, 3), BODY_SHADE)
	_poly(
		[
			Vector2(cx - 25 + lean * 0.5, by - 22),
			Vector2(cx + 25 + lean * 0.5, by - 22),
			Vector2(cx + 16 + lean, by - 34),
			Vector2(cx - 16 + lean, by - 34),
		],
		BODY_SHADE
	)
	_poly(
		[
			Vector2(cx - 21 + lean * 0.5, by - 23),
			Vector2(cx + 21 + lean * 0.5, by - 23),
			Vector2(cx + 14 + lean, by - 32),
			Vector2(cx - 14 + lean, by - 32),
		],
		GLASS
	)
	draw_line(
		Vector2(cx - 10 + lean, by - 31), Vector2(cx - 16 + lean * 0.5, by - 24), GLASS_SHINE, 2.0
	)
	var light := LIGHT_ON if _braking else LIGHT_OFF
	draw_rect(Rect2(cx - 31, by - 19, 11, 4), light)
	draw_rect(Rect2(cx + 20, by - 19, 11, 4), light)
	draw_rect(Rect2(cx - 35 + lean * 0.3, by - 27, 70, 3), BODY_SHADE)
	draw_rect(Rect2(cx - 28 + lean * 0.3, by - 25, 3, 3), BODY_SHADE)
	draw_rect(Rect2(cx + 25 + lean * 0.3, by - 25, 3, 3), BODY_SHADE)


func _draw_flames(cx: float, by: float) -> void:
	var flicker := 3.0 + sin(_time * 60.0) * 2.0
	for side in [-12.0, 12.0]:
		var fx: float = cx + side
		_poly(
			[
				Vector2(fx - 4, by - 7),
				Vector2(fx + 4, by - 7),
				Vector2(fx, by + 4 + flicker),
			],
			FLAME_OUTER
		)
		_poly(
			[Vector2(fx - 2, by - 7), Vector2(fx + 2, by - 7), Vector2(fx, by + flicker)],
			FLAME_INNER
		)


func _poly(points: Array, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), color)
