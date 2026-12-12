extends Control
## Seleção provisória de modo (a tela de título completa é a E8-01):
## campeonato (1 jogador) ou corrida rápida com 1 ou 2 jogadores.
##
## Cima/baixo escolhe; Start, Enter ou A confirma. Mostra o
## dispositivo de cada jogador e os botões do controle conectado.

const RACE := "res://scenes/race.tscn"
const CHAMPIONSHIP := "res://scenes/championship.tscn"
const BG := Color("14213d")
const TEXT := Color("ffffff")
const DIM := Color(1, 1, 1, 0.55)
const ACCENT := Color("ffb000")
const OPTIONS: Array[String] = ["CAMPEONATO", "CORRIDA - 1 JOGADOR", "CORRIDA - 2 JOGADORES"]

var selected := 0


func _ready() -> void:
	Session.quit_career()
	selected = InputSetup.player_count
	InputSetup.devices_changed.connect(queue_redraw)
	_preview()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_start"):
		InputSetup.configure(_player_count())
		get_tree().change_scene_to_file(CHAMPIONSHIP if selected == 0 else RACE)
		return
	var dir := 0
	if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_left"):
		dir = -1
	elif event.is_action_pressed("ui_down") or event.is_action_pressed("ui_right"):
		dir = 1
	if dir != 0:
		selected = wrapi(selected + dir, 0, OPTIONS.size())
		_preview()


## Mostra a distribuição de controles para a opção destacada.
func _preview() -> void:
	InputSetup.configure(_player_count())
	queue_redraw()


func _player_count() -> int:
	return 2 if selected == 2 else 1


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	_center(font, Vector2(size.x / 2, 40), "SHIFT MAX", 24, ACCENT)
	for i in OPTIONS.size():
		var color := ACCENT if i == selected else DIM
		var label := ("> %s <" if i == selected else "%s") % OPTIONS[i]
		_center(font, Vector2(size.x / 2, 72 + i * 16), label, 11, color)
	var y := 130.0
	for player in range(1, _player_count() + 1):
		var device: String = InputSetup.device_label(player)
		_center(font, Vector2(size.x / 2, y), "J%d: %s" % [player, device], 9, TEXT)
		_center(font, Vector2(size.x / 2, y + 11), _controls_hint(player), 7, DIM)
		y += 28
	_center(font, Vector2(size.x / 2, size.y - 8), "START / ENTER para correr", 8, DIM)


func _controls_hint(player: int) -> String:
	var pad: String = InputSetup.button_name(player, "accelerate")
	var keys := (
		"↑↓←→, Espaço nitro, , . marchas" if player == 1 else "WASD, Shift esq. nitro, Q E marchas"
	)
	if pad.is_empty():
		return keys
	return (
		"%s acelera, %s freia, %s nitro, %s/%s marchas"
		% [
			pad,
			InputSetup.button_name(player, "brake"),
			InputSetup.button_name(player, "nitro"),
			InputSetup.button_name(player, "gear_up"),
			InputSetup.button_name(player, "gear_down"),
		]
	)


func _center(font: Font, pos: Vector2, text: String, font_size: int, color: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(
		font, pos - Vector2(w / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color
	)
