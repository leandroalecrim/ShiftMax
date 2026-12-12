extends Control
## Tela de título e menus: campeonato, corrida rápida (pista, clima,
## jogadores, carros) e opções. Uma estrada animada roda ao fundo.
##
## Cima/baixo escolhe, esquerda/direita muda valores, Enter/Start/A confirma e
## Esc/B volta.

enum Screen { TITLE, MAIN, QUICK, CARS, OPTIONS, CONTROLS }

const RACE := "res://scenes/race.tscn"
const CHAMPIONSHIP := "res://scenes/championship.tscn"
const TEXT := Color("ffffff")
const DIM := Color(1, 1, 1, 0.6)
const ACCENT := Color("ffb000")
const SHADE := Color(0.03, 0.05, 0.12, 0.72)
const LOGO_SHADOW := Color("c2410c")
const MAIN_OPTIONS: Array[String] = ["CAMPEONATO", "CORRIDA RÁPIDA", "OPÇÕES", "SAIR"]
const QUICK_ROWS := 5  ## Jogadores, pista, clima, continuar, voltar.
## Música, efeitos, câmbio J1/J2, vibração, tela cheia, controles J1/J2, voltar.
const OPTION_ROWS := 9
const ACTION_NAMES := {
	"accelerate": "Acelerar",
	"brake": "Frear",
	"left": "Esquerda",
	"right": "Direita",
	"nitro": "Nitro",
	"gear_up": "Marcha +",
	"gear_down": "Marcha -",
}
const BG_SPEED := 9000.0

var screen := Screen.TITLE
var selected := 0
var pickers: Array[CarPicker] = []
var picking := 0  ## Jogador escolhendo o carro (índice).
var controls_player := 1
var controls_col := 0  ## 0 = teclado, 1 = controle.
var capturing := false  ## Esperando a nova tecla ou botão.
var _time := 0.0
var _road: RoadRenderer
var _track: Track
var _z := 0.0


func _ready() -> void:
	Session.quit_career()
	InputSetup.devices_changed.connect(queue_redraw)
	Audio.play_music("title")
	_setup_background()


func _setup_background() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	_road = RoadRenderer.new()
	layer.add_child(_road)
	_track = Session.championship.build_track(5, 1)
	_road.set_palette(Session.championship.theme_for(5).get("palette", {}))
	_road.apply_weather(Weather.get_weather("clear"))


func _process(delta: float) -> void:
	_time += delta
	_z = fposmod(_z + BG_SPEED * delta, _track.length())
	var seg := _track.find_segment(_z)
	_road.update_view(_track, _z, sin(_time * 0.4) * 0.5, _time * 0.02 + seg.curve * 0.0)
	if screen == Screen.CARS:
		pickers[picking].tick(delta)
	queue_redraw()


func _go(next: Screen, row := 0) -> void:
	screen = next
	selected = row


func _unhandled_input(event: InputEvent) -> void:
	if not (
		event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion
	):
		return
	if not event.is_pressed() or event.is_echo():
		return
	if capturing:
		_capture(event)
		_mark_handled()
		return
	Audio.menu_sound(event)
	match screen:
		Screen.TITLE:
			if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_start"):
				_go(Screen.MAIN)
		Screen.MAIN:
			_list_input(event, _main_options().size(), _main_confirm, func(): _go(Screen.TITLE))
		Screen.QUICK:
			if not _list_input(event, QUICK_ROWS, _quick_confirm, func(): _go(Screen.MAIN, 1)):
				_quick_change(event)
		Screen.CARS:
			_cars_input(event)
		Screen.OPTIONS:
			if not _list_input(event, OPTION_ROWS, _options_confirm, _options_back):
				_options_change(event)
		Screen.CONTROLS:
			var rows := InputSetup.ACTIONS.size() + 2
			if not _list_input(event, rows, _controls_confirm, _controls_back):
				if _dir(event) != 0:
					controls_col = 1 - controls_col
	_mark_handled()


## Navegação comum de listas. Devolve true se tratou o evento.
func _list_input(event: InputEvent, count: int, confirm: Callable, back: Callable) -> bool:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_start"):
		confirm.call()
	elif event.is_action_pressed("ui_cancel"):
		back.call()
	elif event.is_action_pressed("ui_up"):
		selected = wrapi(selected - 1, 0, count)
	elif event.is_action_pressed("ui_down"):
		selected = wrapi(selected + 1, 0, count)
	else:
		return false
	return true


func _dir(event: InputEvent) -> int:
	if event.is_action_pressed("ui_left"):
		return -1
	if event.is_action_pressed("ui_right"):
		return 1
	return 0


## No navegador não existe "sair".
func _main_options() -> Array[String]:
	if OS.has_feature("web"):
		return MAIN_OPTIONS.slice(0, 3)
	return MAIN_OPTIONS


func _main_confirm() -> void:
	match selected:
		0:
			InputSetup.configure(1)
			get_tree().change_scene_to_file(CHAMPIONSHIP)
		1:
			_go(Screen.QUICK)
		2:
			_go(Screen.OPTIONS)
		3:
			get_tree().quit()


func _quick_confirm() -> void:
	if selected == 3:
		InputSetup.configure(Session.quick_players)
		pickers.clear()
		for i in Session.quick_players:
			var picker := CarPicker.new(i + 1, Session.quick_cars[i], Settings.manual_gearbox[i])
			pickers.append(picker)
		picking = 0
		_go(Screen.CARS)
	elif selected == 4:
		_go(Screen.MAIN, 1)
	else:
		_quick_change_by(1)


func _quick_change(event: InputEvent) -> void:
	var d := _dir(event)
	if d != 0:
		_quick_change_by(d)


func _quick_change_by(d: int) -> void:
	match selected:
		0:
			Session.quick_players = 2 if Session.quick_players == 1 else 1
			InputSetup.configure(Session.quick_players)
		1:
			Session.quick_track = wrapi(Session.quick_track + d, 0, Session.quick_track_count())
		2:
			var ids: Array[String] = ["random"]
			ids.append_array(Weather.ids())
			Session.quick_weather = ids[wrapi(ids.find(Session.quick_weather) + d, 0, ids.size())]


func _cars_input(event: InputEvent) -> void:
	var picker := pickers[picking]
	picker.alt_color = picking == 1 and picker.car_id() == pickers[0].car_id()
	match picker.handle(event):
		"done":
			Session.quick_cars[picking] = picker.car_id()
			Settings.manual_gearbox[picking] = picker.manual
			picking += 1
			if picking >= pickers.size():
				Settings.save()
				get_tree().change_scene_to_file(RACE)
		"back":
			if picking == 0:
				_go(Screen.QUICK, 3)
			else:
				picking -= 1
	if picking < pickers.size():
		var current := pickers[picking]
		current.alt_color = picking == 1 and current.car_id() == pickers[0].car_id()


func _options_confirm() -> void:
	if selected == OPTION_ROWS - 1:
		_options_back()
	elif selected == 6 or selected == 7:
		controls_player = selected - 5
		controls_col = 0
		_go(Screen.CONTROLS)
	else:
		_options_change_by(1)


func _controls_confirm() -> void:
	var actions := InputSetup.ACTIONS
	if selected < actions.size():
		capturing = true
	elif selected == actions.size():
		Settings.reset_bindings(controls_player)
		Settings.save()
	else:
		_controls_back()


func _controls_back() -> void:
	Settings.save()
	_go(Screen.OPTIONS, 5 + controls_player)


## Grava a tecla (coluna teclado) ou o botão (coluna controle) apertado.
## Esc cancela.
func _capture(event: InputEvent) -> void:
	if event is InputEventKey and event.physical_keycode == KEY_ESCAPE:
		capturing = false
		Audio.play("menu_back")
		return
	var action: String = InputSetup.ACTIONS[selected]
	if controls_col == 0 and event is InputEventKey:
		Settings.bind(controls_player, action, int(event.physical_keycode), false)
	elif controls_col == 1 and event is InputEventJoypadButton:
		Settings.bind(controls_player, action, event.button_index, true)
	else:
		return
	capturing = false
	Audio.play("menu_ok")


func _options_back() -> void:
	Settings.save()
	_go(Screen.MAIN, 2)


func _options_change(event: InputEvent) -> void:
	var d := _dir(event)
	if d != 0:
		_options_change_by(d)


func _options_change_by(d: int) -> void:
	match selected:
		0:
			Settings.music_volume = clampf(snappedf(Settings.music_volume + d * 0.1, 0.1), 0.0, 1.0)
		1:
			Settings.sfx_volume = clampf(snappedf(Settings.sfx_volume + d * 0.1, 0.1), 0.0, 1.0)
		2, 3:
			var i := selected - 2
			Settings.manual_gearbox[i] = not Settings.manual_gearbox[i]
		4:
			Settings.rumble = not Settings.rumble
		5:
			Settings.fullscreen = not Settings.fullscreen
	Settings.apply()


# --- Desenho ---------------------------------------------------------------


func _draw() -> void:
	var size := get_viewport_rect().size
	if screen != Screen.TITLE:
		draw_rect(Rect2(Vector2.ZERO, size), SHADE)
	match screen:
		Screen.TITLE:
			_draw_title(size)
		Screen.MAIN:
			_draw_logo(size, 44, 26)
			_draw_list(size, _main_options(), 100)
		Screen.QUICK:
			_draw_quick(size)
		Screen.CARS:
			var title := "JOGADOR %d - ESCOLHA O CARRO" % (picking + 1)
			pickers[picking].draw(self, size, title)
		Screen.OPTIONS:
			_draw_options(size)
		Screen.CONTROLS:
			_draw_controls(size)


func _draw_title(size: Vector2) -> void:
	draw_rect(Rect2(0, 0, size.x, 92), Color(SHADE, 0.35))
	_draw_logo(size, 62, 40)
	_center(Vector2(size.x / 2, 82), "CORRIDA ARCADE PELO MUNDO", 8, TEXT)
	if fmod(_time, 1.0) < 0.65:
		_center(Vector2(size.x / 2, 150), "PRESSIONE START", 12, ACCENT)
	var version := "v%s" % ProjectSettings.get_setting("application/config/version", "")
	_text(Vector2(4, size.y - 4), version, 7, DIM)


func _draw_logo(size: Vector2, y: float, font_size: int) -> void:
	var tilt := Vector2(2, 2)
	_center(Vector2(size.x / 2, y) + tilt, "SHIFT MAX", font_size, LOGO_SHADOW)
	_center(Vector2(size.x / 2, y), "SHIFT MAX", font_size, ACCENT)


func _draw_list(size: Vector2, items: Array, top: float) -> void:
	for i in items.size():
		var sel := i == selected
		var label: String = ("> %s <" if sel else "%s") % items[i]
		_center(Vector2(size.x / 2, top + i * 18), label, 12, ACCENT if sel else DIM)


func _draw_rows(size: Vector2, rows: Array, top: float) -> void:
	for i in rows.size():
		var sel := i == selected
		var row: Array = rows[i]
		var color := ACCENT if sel else TEXT
		if row.size() == 1:
			_center(Vector2(size.x / 2, top + i * 17 + 6), row[0], 10, ACCENT if sel else DIM)
			continue
		_text(Vector2(40, top + i * 17), row[0], 9, color)
		var value: String = ("<  %s  >" if sel else "%s") % row[1]
		_text(Vector2(140, top + i * 17), value, 9, color)


func _draw_quick(size: Vector2) -> void:
	_center(Vector2(size.x / 2, 26), "CORRIDA RÁPIDA", 16, ACCENT)
	var weather := (
		"Aleatório"
		if Session.quick_weather == "random"
		else Weather.display_name(Session.quick_weather)
	)
	var rows := [
		["Jogadores", str(Session.quick_players)],
		["Pista", Session.quick_track_label(Session.quick_track)],
		["Clima", weather],
		["CONTINUAR"],
		["VOLTAR"],
	]
	_draw_rows(size, rows, 60)
	var y := 160.0
	for player in range(1, Session.quick_players + 1):
		var device: String = InputSetup.device_label(player)
		_center(Vector2(size.x / 2, y), "J%d: %s" % [player, device], 8, DIM)
		y += 12


func _draw_options(size: Vector2) -> void:
	_center(Vector2(size.x / 2, 26), "OPÇÕES", 16, ACCENT)
	var rows := [
		["Música", "%d%%" % roundi(Settings.music_volume * 100)],
		["Efeitos", "%d%%" % roundi(Settings.sfx_volume * 100)],
		["Câmbio J1", "MANUAL" if Settings.manual_gearbox[0] else "AUTOMÁTICO"],
		["Câmbio J2", "MANUAL" if Settings.manual_gearbox[1] else "AUTOMÁTICO"],
		["Vibração", "LIGADA" if Settings.rumble else "DESLIGADA"],
		["Tela cheia", "SIM" if Settings.fullscreen else "NÃO"],
		["Controles J1", "configurar"],
		["Controles J2", "configurar"],
		["VOLTAR"],
	]
	_draw_rows(size, rows, 50)


func _draw_controls(size: Vector2) -> void:
	_center(Vector2(size.x / 2, 20), "CONTROLES - JOGADOR %d" % controls_player, 12, ACCENT)
	var cols := [150.0, 240.0]
	_text(Vector2(cols[0], 38), "TECLADO", 8, ACCENT if controls_col == 0 else DIM)
	_text(Vector2(cols[1], 38), "CONTROLE", 8, ACCENT if controls_col == 1 else DIM)
	var actions := InputSetup.ACTIONS
	for i in actions.size():
		var y := 54.0 + i * 15
		var sel := i == selected
		var action: String = actions[i]
		_text(Vector2(30, y), ACTION_NAMES[action], 9, ACCENT if sel else TEXT)
		var values := [
			InputSetup.key_label(controls_player, action),
			InputSetup.pad_label(controls_player, action),
		]
		for c in 2:
			var active := sel and c == controls_col
			var label: String = values[c]
			if active and capturing:
				label = "aperte..."
				if fmod(_time, 0.6) > 0.3:
					label = ""
			_text(Vector2(cols[c], y), label, 8, ACCENT if active else DIM)
	var y2 := 54.0 + actions.size() * 15 + 6
	var reset_sel := selected == actions.size()
	_center(Vector2(size.x / 2, y2), "RESTAURAR PADRÃO", 9, ACCENT if reset_sel else DIM)
	var back_sel := selected == actions.size() + 1
	_center(Vector2(size.x / 2, y2 + 15), "VOLTAR", 9, ACCENT if back_sel else DIM)
	var hint := (
		"Aperte a nova tecla ou botão (Esc cancela)"
		if capturing
		else "←→ teclado/controle   START troca"
	)
	_center(Vector2(size.x / 2, size.y - 6), hint, 7, DIM)


func _text(pos: Vector2, text: String, font_size: int, color: Color) -> void:
	draw_string(ThemeDB.fallback_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _center(pos: Vector2, text: String, font_size: int, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(
		font, pos - Vector2(w / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color
	)


## A cena pode ter saído da árvore (troca de cena) durante o tratamento.
func _mark_handled() -> void:
	if is_inside_tree():
		get_viewport().set_input_as_handled()
