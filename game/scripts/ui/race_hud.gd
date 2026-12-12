class_name RaceHud
extends Control
## HUD do carro: conta-giros em arco com velocidade, marcha, nitro, dano e
## aviso de fora da pista. Posição, voltas, tempos e mini-mapa ficam em
## [RaceOverlay] e [MiniMap].

const TEXT := Color("ffffff")
const ACCENT := Color("ffc21a")
const OUTLINE := Color("101018")
const ARC_OFF := Color("2a2f3d")
const ARC_GREEN := Color("39d353")
const ARC_YELLOW := Color("ffd23f")
const ARC_RED := Color("ff3b30")
const NITRO_FULL := Color("3fa9ff")
const NITRO_SHINE := Color("bfe6ff")
const NITRO_ACTIVE := Color("ff7a1f")
const NITRO_EMPTY := Color("2a2f3d")
const DAMAGE_OK := Color("39d353")
const DAMAGE_BAD := Color("ff3b30")
const SEGMENTS := 16
const ARC_FROM := deg_to_rad(205.0)
const ARC_TO := deg_to_rad(-25.0)
const R_IN := 21.0
const R_OUT := 29.0

var _kmh := 0
var _charges := 0
var _max_charges := 0
var _nitro_active := false
var _offroad := false
var _gear := 1
var _manual := false
var _rpm := 0.0
var _damage := 0.0
var _blink := 0.0


func update_from(car: CarPhysics, max_charges: int) -> void:
	_kmh = car.speed_kmh()
	_charges = car.nitro_charges
	_max_charges = max_charges
	_nitro_active = car.is_nitro_active()
	_offroad = car.offroad
	_gear = car.gearbox.gear
	_manual = car.gearbox.mode == Gearbox.Mode.MANUAL
	_rpm = car.rpm()
	_damage = car.damage
	_blink = fmod(Time.get_ticks_msec() / 1000.0, 0.5)
	queue_redraw()


func _draw() -> void:
	var size := get_viewport_rect().size
	var center := Vector2(size.x - 36, size.y - 17)
	_draw_tach(center)
	PixelFont.draw_outlined(self, center + Vector2(1, -5), str(_kmh), 20, TEXT, 0)
	PixelFont.draw_outlined(self, center + Vector2(0, 5), "km/h", 8, ACCENT, 0)
	_draw_damage(Rect2(center.x - 16, center.y + 9, 32, 3))
	_draw_gear(Vector2(center.x - 58, center.y - 22))
	_draw_nitro(Vector2(center.x - 58, center.y + 4))
	if _offroad and _blink < 0.3:
		PixelFont.draw_outlined(self, Vector2(size.x / 2.0, 48), "FORA DA PISTA", 8, ARC_RED, 0)


## Arco de segmentos: verde, amarelo e vermelho perto do giro máximo.
func _draw_tach(center: Vector2) -> void:
	var lit := roundi(_rpm * SEGMENTS)
	var step := (ARC_TO - ARC_FROM) / SEGMENTS
	for i in SEGMENTS:
		var a0 := ARC_FROM + step * (i + 0.12)
		var a1 := ARC_FROM + step * (i + 0.88)
		var color := ARC_OFF
		if i < lit:
			color = ARC_GREEN
			if i >= SEGMENTS - 3:
				color = ARC_RED
			elif i >= SEGMENTS - 6:
				color = ARC_YELLOW
		var outer := R_OUT + (1.0 if i >= SEGMENTS - 3 else 0.0)
		var quad := PackedVector2Array(
			[
				_polar(center, a0, R_IN),
				_polar(center, a0, outer),
				_polar(center, a1, outer),
				_polar(center, a1, R_IN)
			]
		)
		var border := PackedVector2Array(
			[
				_polar(center, a0 - 0.03, R_IN - 1),
				_polar(center, a0 - 0.03, outer + 1),
				_polar(center, a1 + 0.03, outer + 1),
				_polar(center, a1 + 0.03, R_IN - 1)
			]
		)
		draw_colored_polygon(border, OUTLINE)
		draw_colored_polygon(quad, color)
		if color != ARC_OFF:
			# Brilho na borda externa dá volume ao segmento aceso.
			draw_line(
				_polar(center, a0, outer - 1), _polar(center, a1, outer - 1), color.lightened(0.45)
			)


func _polar(center: Vector2, angle: float, radius: float) -> Vector2:
	return center + Vector2(cos(angle), -sin(angle)) * radius


func _draw_gear(pos: Vector2) -> void:
	var box := Rect2(pos, Vector2(18, 20))
	draw_rect(box.grow(1), OUTLINE)
	draw_rect(box, Color("1c2130"))
	draw_rect(Rect2(box.position, Vector2(box.size.x, 1)), Color("3a4258"))
	PixelFont.draw_outlined(self, pos + Vector2(9, 8), "MAN" if _manual else "AUT", 5, ACCENT, 0)
	PixelFont.draw_outlined(self, pos + Vector2(10, 21), str(_gear), 16, TEXT, 0)


## Garrafas de nitro: cheias, em uso (laranja) e vazias.
func _draw_nitro(pos: Vector2) -> void:
	for i in _max_charges:
		var color := NITRO_EMPTY
		if i < _charges:
			color = NITRO_FULL
		elif i == _charges and _nitro_active:
			color = NITRO_ACTIVE
		var x := pos.x + (i % 3) * 7
		var y := pos.y + (i / 3) * 11
		draw_rect(Rect2(x - 1, y - 1, 7, 11), OUTLINE)
		draw_rect(Rect2(x + 1, y, 3, 1), color.lightened(0.2))
		draw_rect(Rect2(x, y + 1, 5, 8), color)
		if color != NITRO_EMPTY:
			draw_rect(
				Rect2(x + 1, y + 2, 1, 5), NITRO_SHINE if color == NITRO_FULL else Color.WHITE
			)
			draw_rect(Rect2(x + 3, y + 2, 1, 6), color.darkened(0.3))


func _draw_damage(rect: Rect2) -> void:
	draw_rect(rect.grow(1), OUTLINE)
	draw_rect(rect, ARC_OFF)
	if _damage > 0.0:
		var c := DAMAGE_OK.lerp(DAMAGE_BAD, _damage)
		draw_rect(Rect2(rect.position, Vector2(ceilf(rect.size.x * _damage), rect.size.y)), c)
