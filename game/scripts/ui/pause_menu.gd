class_name PauseMenu
extends Control
## Pausa da corrida: continuar, recomeçar (só na corrida rápida) e sair.
## Funciona com a árvore pausada.

signal resumed
signal restart_requested
signal quit_requested

const SHADE := Color(0.02, 0.03, 0.08, 0.25)
const BAR := Vector2(108, 14)  ## Placa de cada opção.
const STEP := 17.0

var options: Array[String] = ["CONTINUAR", "RECOMEÇAR", "SAIR"]
var selected := 0
## Altura do horizonte na tela (definida pela corrida); 0 = meio da tela.
var horizon_y := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## [param leave] é o texto da última opção, a de sair.
func open(can_restart: bool, leave := "SAIR") -> void:
	options.assign(["CONTINUAR", "RECOMEÇAR", leave] if can_restart else ["CONTINUAR", leave])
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
			_:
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
	# Placa "PAUSA" sobre o horizonte (o da visão de cima, na tela dividida).
	var horizon := horizon_y if horizon_y > 0.0 else size.y / 2.0
	var low := horizon < size.y * 0.35
	UiKit.plate(self, Vector2(cx, horizon - 14), "PAUSA", 16, UiKit.Sign.BLUE)
	var top := horizon + (4 if low else 12)
	for i in options.size():
		var rect := Rect2(Vector2(cx - BAR.x / 2.0, top + i * STEP), BAR)
		UiKit.bar(self, rect, options[i], i == selected)


## A cena pode ter saído da árvore (troca de cena) durante o tratamento.
func _mark_handled() -> void:
	if is_inside_tree():
		get_viewport().set_input_as_handled()
