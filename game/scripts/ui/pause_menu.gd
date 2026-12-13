class_name PauseMenu
extends Control
## Pausa da corrida: continuar, recomeçar (só na corrida rápida) e sair.
## Funciona com a árvore pausada.

signal resumed
signal restart_requested
signal quit_requested

const SHADE := Color(0.02, 0.03, 0.08, 0.25)
const TITLE := Color("ffd23f")
const PLATE := Color(0.02, 0.03, 0.08, 0.6)
const DIM := Color(1, 1, 1, 0.75)

var options: Array[String] = ["CONTINUAR", "RECOMEÇAR", "SAIR"]
var selected := 0
## Altura do horizonte na tela (definida pela corrida); 0 = meio da tela.
var horizon_y := 0.0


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
	# Leve escurecida: a corrida continua visível atrás do aviso.
	draw_rect(Rect2(Vector2.ZERO, size), SHADE)
	var cx := size.x / 2.0
	# "PAUSE" grande sobre o horizonte (o da visão de cima, na tela dividida).
	var horizon := horizon_y if horizon_y > 0.0 else size.y / 2.0
	UiKit.bold_outlined(self, Vector2(cx, horizon - 6), "PAUSE", 32, TITLE, 0, 2)
	var top := horizon + (14 if horizon < size.y * 0.35 else 22)
	var row := 12.0
	var plate := Rect2(cx - 52, top - 10, 104, options.size() * row + 6)
	draw_rect(plate.grow(1), Color(UiKit.INK, 0.8))
	draw_rect(plate, PLATE)
	for i in options.size():
		var sel := i == selected
		var label := ("> %s <" if sel else "%s") % options[i]
		var color := TITLE if sel else DIM
		PixelFont.draw_outlined(self, Vector2(cx, top + i * row), label, 8, color, 0)


## A cena pode ter saído da árvore (troca de cena) durante o tratamento.
func _mark_handled() -> void:
	if is_inside_tree():
		get_viewport().set_input_as_handled()
