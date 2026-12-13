class_name PauseMenu
extends Control
## Pausa da corrida: continuar, recomeçar (só na corrida rápida) e sair.
## Funciona com a árvore pausada.

signal resumed
signal restart_requested
signal quit_requested

const SHADE := Color(0.02, 0.03, 0.08, 0.7)
const ACCENT := Color("ff8052")
const DIM := Color(1, 1, 1, 0.6)

var options: Array[String] = ["CONTINUAR", "RECOMEÇAR", "SAIR"]
var selected := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func open(can_restart: bool) -> void:
	options.assign(["CONTINUAR", "RECOMEÇAR", "SAIR"] if can_restart else ["CONTINUAR", "SAIR"])
	selected = 0
	visible = true
	get_tree().paused = true
	queue_redraw()


func close() -> void:
	visible = false
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_pressed() or event.is_echo():
		return
	Audio.menu_sound(event)
	if event.is_action_pressed("ui_cancel"):
		close()
		resumed.emit()
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_start"):
		var choice := options[selected]
		close()
		match choice:
			"CONTINUAR":
				resumed.emit()
			"RECOMEÇAR":
				restart_requested.emit()
			"SAIR":
				quit_requested.emit()
	elif event.is_action_pressed("ui_up"):
		selected = wrapi(selected - 1, 0, options.size())
	elif event.is_action_pressed("ui_down"):
		selected = wrapi(selected + 1, 0, options.size())
	else:
		return
	_mark_handled()
	queue_redraw()


func _draw() -> void:
	var size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, size), SHADE)
	var font := ThemeDB.fallback_font
	_center(font, Vector2(size.x / 2, size.y / 2 - 30), "PAUSA", 18, ACCENT)
	for i in options.size():
		var sel := i == selected
		var label := ("> %s <" if sel else "%s") % options[i]
		_center(font, Vector2(size.x / 2, size.y / 2 + i * 16), label, 11, ACCENT if sel else DIM)


func _center(font: Font, pos: Vector2, text: String, font_size: int, color: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(
		font, pos - Vector2(w / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color
	)


## A cena pode ter saído da árvore (troca de cena) durante o tratamento.
func _mark_handled() -> void:
	if is_inside_tree():
		get_viewport().set_input_as_handled()
