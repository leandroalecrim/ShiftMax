class_name RaceHud
extends Control
## HUD do carro: velocidade, marcha, conta-giros, nitro, dano e fora da pista.
## Posição, voltas, tempos e mini-mapa ficam em [RaceOverlay] e [MiniMap].

const TEXT := Color("ffffff")
const TEXT_SHADOW := Color(0, 0, 0, 0.6)
const NITRO_FULL := Color("ffb000")
const NITRO_ACTIVE := Color("ff5a1f")
const NITRO_EMPTY := Color(1, 1, 1, 0.2)
const RPM_BG := Color(0, 0, 0, 0.4)
const RPM_LOW := Color("4cd964")
const RPM_HIGH := Color("ff3b30")
const DAMAGE_OK := Color("4cd964")
const DAMAGE_BAD := Color("ff3b30")

var _kmh := 0
var _charges := 0
var _max_charges := 0
var _nitro_active := false
var _offroad := false
var _gear := 1
var _manual := false
var _rpm := 0.0
var _damage := 0.0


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
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var size := get_viewport_rect().size
	_text(font, Vector2(size.x - 70, 20), "%3d km/h" % _kmh, 12)
	_text(font, Vector2(size.x - 70, 34), "%s %d" % ["MAN" if _manual else "AUT", _gear], 10)
	draw_rect(Rect2(size.x - 34, 26, 28, 6), RPM_BG)
	var rpm_color := RPM_HIGH if _rpm > 0.95 else RPM_LOW
	draw_rect(Rect2(size.x - 34, 26, 28 * _rpm, 6), rpm_color)
	_text(font, Vector2(size.x - 70, 46), "DANO", 7)
	draw_rect(Rect2(size.x - 44, 40, 38, 5), RPM_BG)
	draw_rect(Rect2(size.x - 44, 40, 38 * _damage, 5), DAMAGE_OK.lerp(DAMAGE_BAD, _damage))
	for i in _max_charges:
		var color := NITRO_EMPTY
		if i < _charges:
			color = NITRO_FULL
		elif i == _charges and _nitro_active:
			color = NITRO_ACTIVE
		draw_rect(Rect2(6 + i * 11, 8, 8, 10), color)
	_text(font, Vector2(6, 30), "NITRO", 8)
	if _offroad:
		_text(font, Vector2(size.x / 2.0 - 22, 40), "FORA DA PISTA", 8)


func _text(font: Font, pos: Vector2, text: String, font_size: int) -> void:
	draw_string(
		font, pos + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, TEXT_SHADOW
	)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, TEXT)
