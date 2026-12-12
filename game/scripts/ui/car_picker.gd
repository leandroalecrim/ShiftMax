class_name CarPicker
extends RefCounted
## Escolha de carro e câmbio de um jogador, usada pelo menu principal e pelo
## campeonato. Esquerda/direita troca o carro (ou o câmbio na segunda linha),
## cima/baixo troca a linha, confirmar avança e cancelar volta.

const TEXT := Color("ffffff")
const DIM := Color(1, 1, 1, 0.55)
const ACCENT := Color("ffb000")
const BAR_BG := Color(1, 1, 1, 0.15)
const STATS := [["Velocidade", "top"], ["Aceleração", "accel"], ["Aderência", "grip"]]

var player := 1
var car_index := 0
var manual := false
var row := 0  ## 0 = carro, 1 = câmbio.
var alt_color := false  ## Jogador 2 com o mesmo carro do 1 usa a cor alternativa.
var _time := 0.0


func _init(p_player := 1, car_id := Cars.DEFAULT_ID, p_manual := false) -> void:
	player = p_player
	car_index = maxi(0, Cars.ids().find(car_id))
	manual = p_manual


func car_id() -> String:
	return Cars.ids()[car_index]


## Devolve "done", "back" ou "" (continua escolhendo).
func handle(event: InputEvent) -> String:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_start"):
		return "done"
	if event.is_action_pressed("ui_cancel"):
		return "back"
	if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		row = 1 - row
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		var dir := -1 if event.is_action_pressed("ui_left") else 1
		if row == 0:
			car_index = wrapi(car_index + dir, 0, Cars.ids().size())
		else:
			manual = not manual
	return ""


func tick(delta: float) -> void:
	_time += delta


func draw(ci: CanvasItem, size: Vector2, title: String) -> void:
	var car := Cars.get_car(car_id())
	_center(ci, Vector2(size.x / 2, 18), title, 10, DIM)
	var name_color := ACCENT if row == 0 else TEXT
	_center(ci, Vector2(size.x / 2, 36), "<  %s  >" % String(car.name).to_upper(), 14, name_color)
	var bob := roundf(sin(_time * 3.0) * 1.0)
	CarSprite.draw(
		ci, size.x / 2, 98 + bob, 1.3, Cars.color_of(car_id(), alt_color), sin(_time) * 0.3
	)
	_center(ci, Vector2(size.x / 2, 116), String(car.description), 8, DIM)
	var y := 132.0
	for stat in STATS:
		var value := float(car.get(stat[1], 1.0))
		_text(ci, Vector2(70, y), stat[0], 8, TEXT)
		ci.draw_rect(Rect2(150, y - 7, 100, 6), BAR_BG)
		# 0,8 a 1,2 vira 0 a 100%.
		var fill := clampf((value - 0.8) / 0.4, 0.05, 1.0)
		ci.draw_rect(Rect2(150, y - 7, 100 * fill, 6), ACCENT)
		y += 13
	var gear_color := ACCENT if row == 1 else TEXT
	var gear := "MANUAL" if manual else "AUTOMÁTICO"
	_center(ci, Vector2(size.x / 2, 182), "CÂMBIO: <  %s  >" % gear, 10, gear_color)
	_center(ci, Vector2(size.x / 2, size.y - 8), "←→ troca   ↑↓ linha   START confirma", 7, DIM)


static func _text(ci: CanvasItem, pos: Vector2, text: String, font_size: int, color: Color) -> void:
	ci.draw_string(
		ThemeDB.fallback_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color
	)


static func _center(
	ci: CanvasItem, pos: Vector2, text: String, font_size: int, color: Color
) -> void:
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	ci.draw_string(
		font, pos - Vector2(w / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color
	)
