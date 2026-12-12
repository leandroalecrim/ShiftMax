class_name RaceHud
extends Control
## HUD mínimo do M1: velocidade, cargas de nitro e aviso de batida.
## O HUD completo (posição, volta, mini-mapa) é a E4-04.

const TEXT := Color("ffffff")
const TEXT_SHADOW := Color(0, 0, 0, 0.6)
const NITRO_FULL := Color("ffb000")
const NITRO_ACTIVE := Color("ff5a1f")
const NITRO_EMPTY := Color(1, 1, 1, 0.2)

var _kmh := 0
var _charges := 0
var _max_charges := 0
var _nitro_active := false
var _offroad := false


func update_from(car: CarPhysics, max_charges: int) -> void:
	_kmh = car.speed_kmh()
	_charges = car.nitro_charges
	_max_charges = max_charges
	_nitro_active = car.is_nitro_active()
	_offroad = car.offroad
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var size := get_viewport_rect().size
	_text(font, Vector2(size.x - 70, 20), "%3d km/h" % _kmh, 12)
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
