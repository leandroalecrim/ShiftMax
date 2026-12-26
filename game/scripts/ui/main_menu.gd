extends Control
## Abertura, tela de título e menus: campeonato, corrida rápida (pista, clima,
## jogadores, carros) e opções. Uma estrada animada roda ao fundo.
##
## Cima/baixo escolhe, esquerda/direita muda valores, Enter/Start/A confirma e
## Esc/B volta.

enum Screen { INTRO, TITLE, MAIN, QUICK, CARS, OPTIONS, CONTROLS }

const RACE := "res://scenes/race.tscn"
const CHAMPIONSHIP := "res://scenes/championship.tscn"
const TEXT := UiKit.ICE
const DIM := Color(1, 1, 1, 0.6)
const ACCENT := Color("ff8052")  # vermelho-alaranjado claro, legível no escuro
const SHADE := Color(0.03, 0.05, 0.12, 0.72)
const MAIN_OPTIONS: Array[String] = ["CAMPEONATO", "CORRIDA RÁPIDA", "OPÇÕES", "SAIR"]
const QUICK_ROWS := 5  ## Jogadores, pista, clima, continuar, voltar.
## Música, efeitos, câmbio J1/J2, vibração, tela cheia, efeitos de tela,
## controles J1/J2, voltar.
const OPTION_ROWS := 12
const LOGO_Y := 62.0  ## Topo do logotipo na tela de título.
const ACTION_NAMES := {
	"accelerate": "Acelerar",
	"brake": "Frear",
	"left": "Esquerda",
	"right": "Direita",
	"nitro": "Nitro",
	"gear_up": "Marcha +",
	"gear_down": "Marcha -",
}

## A abertura só passa uma vez: voltar de uma corrida vai direto ao título.
static var _intro_seen := false

var screen := Screen.TITLE
var selected := 0
var pickers: Array[CarPicker] = []
var picking := 0  ## Jogador escolhendo o carro (índice).
var controls_player := 1
var controls_col := 0  ## 0 = teclado, 1 = controle.
var capturing := false  ## Esperando a nova tecla ou botão.
var _time := 0.0
var _title_time := 0.0  ## Tempo desde que a tela de título apareceu.
var _intro: IntroCutscene  ## Só existe enquanto a abertura toca.
var _arriving := false  ## O título veio do clarão da abertura: logo já no lugar.


func _ready() -> void:
	Session.quit_career()
	InputSetup.devices_changed.connect(queue_redraw)
	if _intro_seen:
		Audio.play_music("title")
	else:
		_start_intro()


func _exit_tree() -> void:
	TouchControls.tap_anywhere = false


func _start_intro() -> void:
	_intro_seen = true
	_intro = IntroCutscene.new()
	_go(Screen.INTRO)
	TouchControls.tap_anywhere = true
	Audio.play_music("intro", false)


## Vai para o título: pelo clarão, no fim da cena, ou direto, se pulou.
func _end_intro(skipped: bool) -> void:
	_intro = null
	TouchControls.tap_anywhere = false
	_go(Screen.TITLE)
	_arriving = not skipped
	Audio.play_music("title")


func _process(delta: float) -> void:
	_time += delta
	if screen == Screen.INTRO:
		_intro.tick(delta)
		if _intro.finished():
			_end_intro(false)
		queue_redraw()
		return
	_title_time += delta
	if screen == Screen.CARS:
		pickers[picking].tick(delta)
	queue_redraw()


func _go(next: Screen, row := 0) -> void:
	if next == Screen.TITLE:
		_title_time = 0.0
		_arriving = false
	screen = next
	selected = row


func _unhandled_input(event: InputEvent) -> void:
	# InputEventAction vem dos botões de toque (TouchControls).
	if not (
		event is InputEventKey
		or event is InputEventJoypadButton
		or event is InputEventJoypadMotion
		or event is InputEventAction
	):
		return
	if not event.is_pressed() or event.is_echo():
		return
	if screen == Screen.INTRO:
		# Qualquer tecla ou botão pula; o analógico parado não conta.
		if not event is InputEventJoypadMotion:
			_end_intro(true)
			_mark_handled()
		return
	if capturing and event is InputEventAction:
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
		# Na corrida rápida valem os carros comprados em qualquer campeonato.
		var owned := Cars.unlocked_anywhere()
		for i in Session.quick_players:
			var car: String = (
				Session.quick_cars[i] if Session.quick_cars[i] in owned else Cars.DEFAULT_ID
			)
			var picker := CarPicker.new(i + 1, car, Settings.manual_gearbox[i])
			picker.owned = owned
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
	elif selected == 9 or selected == 10:
		controls_player = selected - 8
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
	_go(Screen.OPTIONS, 8 + controls_player)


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
		6:
			Settings.screen_fx = wrapi(Settings.screen_fx + d, 0, ScreenFx.NAMES.size())
		7:
			Settings.screen_format = wrapi(Settings.screen_format + d, 0, 3)
		8:
			Settings.high_detail = not Settings.high_detail
	Settings.apply()


# --- Desenho ---------------------------------------------------------------


func _draw() -> void:
	var full := get_viewport_rect().size
	if screen == Screen.INTRO:
		_intro.draw(self, full)
		return
	if screen == Screen.TITLE:
		_draw_title_back(full)
	else:
		UiKit.background(self, full, _time)
	var size := UiKit.begin_content(self, full)
	match screen:
		Screen.TITLE:
			_draw_title(size)
		Screen.MAIN:
			UiKit.logo(self, size.x / 2, 24)
			_draw_list(size, _main_options(), 84)
		Screen.QUICK:
			_draw_quick(size)
		Screen.CARS:
			var title := "JOGADOR %d - ESCOLHA O CARRO" % (picking + 1)
			pickers[picking].draw(self, size, title)
		Screen.OPTIONS:
			_draw_options(size)
		Screen.CONTROLS:
			_draw_controls(size)
	UiKit.end_content(self)
	if screen == Screen.TITLE:
		var version := "v%s" % ProjectSettings.get_setting("application/config/version", "")
		PixelFont.draw_outlined(self, Vector2(full.x - 5, full.y - 4), version, 8, UiKit.DIM, 1)
		if _arriving:
			var logo_y := Display.center_offset(full, Vector2(size.x, size.y)).y + LOGO_Y + 19
			IntroCutscene.draw_arrival(self, full, Vector2(full.x / 2, logo_y), _title_time)


## Fundo da tela "pressione start": escuro, com linhas de velocidade.
func _draw_title_back(size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UiKit.INK)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 28:
		var y := floorf(rng.randf_range(4, size.y - 4))
		var speed := rng.randf_range(120, 420)
		var length := rng.randf_range(10, 50)
		var x := fposmod(rng.randf() * size.x * 2 - _time * speed, size.x + length) - length
		var c := Color("23272f") if i % 3 else Color("7a2410")
		draw_rect(Rect2(floorf(x), y, floorf(length), 1), c)


## Tela "pressione start": logotipo entrando da esquerda e créditos.
func _draw_title(size: Vector2) -> void:
	var t := 1.0 if _arriving else clampf(_title_time / 0.7, 0.0, 1.0)
	var ease_out := 1.0 - pow(1.0 - t, 3.0)
	var logo_x := lerpf(-size.x, size.x / 2, ease_out)
	UiKit.logo(self, logo_x, LOGO_Y)
	if t >= 1.0 and (not _arriving or _title_time >= IntroCutscene.ARRIVAL):
		if fmod(_title_time, 1.0) < 0.65:
			UiKit.bold(self, Vector2(size.x / 2, 154), "PRESSIONE START", 16, TEXT, 0)
	var credits := [
		"JOGO ORIGINAL DE CÓDIGO ABERTO",
		"FEITO COM GODOT ENGINE",
	]
	for i in credits.size():
		_center(Vector2(size.x / 2, 194 + i * 11), credits[i], 8, UiKit.DIM)


## Lista de botões em barra, centrada.
func _draw_list(size: Vector2, items: Array, top: float) -> void:
	for i in items.size():
		var rect := Rect2(size.x / 2 - 100, top + i * 26, 200, 18)
		UiKit.bar(self, rect, items[i], i == selected, _time)


## Linhas "rótulo: valor" dentro de uma moldura; linhas de um item só viram
## botões em barra abaixo dela.
func _draw_rows(size: Vector2, rows: Array, top: float, title := "") -> void:
	var fields := rows.filter(func(r: Array) -> bool: return r.size() > 1)
	var row_h := 13.0 if fields.size() > 10 else 14.0 if fields.size() > 9 else 15.0
	var box := Rect2(28, top, size.x - 56, fields.size() * row_h + 10)
	UiKit.panel(self, box, title)
	var y := box.position.y + 6
	var buttons_top := box.end.y + 12
	var b := 0
	for i in rows.size():
		var row: Array = rows[i]
		var sel := i == selected
		if row.size() == 1:
			var rect := Rect2(size.x / 2 - 60, buttons_top + b * 20, 120, 14)
			UiKit.bar(self, rect, row[0], sel, _time)
			b += 1
			continue
		if sel:
			draw_rect(
				Rect2(box.position.x + 2, y, box.size.x - 4, row_h - 2), Color(UiKit.BAR_TOP, 0.55)
			)
			draw_rect(Rect2(box.position.x + 2, y, 2, row_h - 2), UiKit.SELECT)
		var label_color := TEXT if sel else UiKit.DIM
		PixelFont.draw_outlined(self, Vector2(box.position.x + 10, y + 10), row[0], 8, label_color)
		var value: String = ("◂ %s ▸" if sel else "%s") % row[1]
		value = value.replace("◂", "<").replace("▸", ">")
		PixelFont.draw_outlined(
			self, Vector2(box.end.x - 10, y + 10), value, 8, ACCENT if sel else TEXT, 1
		)
		y += row_h


func _draw_quick(size: Vector2) -> void:
	UiKit.logo(self, size.x / 2, 6, true)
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
	_draw_rows(size, rows, 40, "CORRIDA RÁPIDA")
	var y := 168.0
	for player in range(1, Session.quick_players + 1):
		var device: String = InputSetup.device_label(player)
		PixelFont.draw_outlined(
			self, Vector2(size.x / 2, y), "J%d: %s" % [player, device], 8, DIM, 0
		)
		y += 12


func _draw_options(size: Vector2) -> void:
	UiKit.logo(self, size.x / 2, 6, true)
	var rows := [
		["Música", "%d%%" % roundi(Settings.music_volume * 100)],
		["Efeitos", "%d%%" % roundi(Settings.sfx_volume * 100)],
		["Câmbio J1", "MANUAL" if Settings.manual_gearbox[0] else "AUTOMÁTICO"],
		["Câmbio J2", "MANUAL" if Settings.manual_gearbox[1] else "AUTOMÁTICO"],
		["Vibração", "LIGADA" if Settings.rumble else "DESLIGADA"],
		["Tela cheia", "SIM" if Settings.fullscreen else "NÃO"],
		["Efeitos de tela", ScreenFx.NAMES[Settings.screen_fx]],
		["Formato de tela", Display.NAMES[Settings.screen_format]],
		["Definição", "ALTA" if Settings.high_detail else "CLÁSSICA"],
		["Controles J1", "configurar"],
		["Controles J2", "configurar"],
		["VOLTAR"],
	]
	_draw_rows(size, rows, 38, "OPÇÕES")


func _draw_controls(size: Vector2) -> void:
	UiKit.logo(self, size.x / 2, 4, true)
	var actions := InputSetup.ACTIONS
	var box := Rect2(14, 34, size.x - 28, actions.size() * 14 + 22)
	UiKit.panel(self, box, "CONTROLES - JOGADOR %d" % controls_player)
	var cols := [96.0, 206.0]
	var head_y := box.position.y + 14
	_text(Vector2(cols[0], head_y), "TECLADO", 8, ACCENT if controls_col == 0 else UiKit.DIM)
	_text(Vector2(cols[1], head_y), "CONTROLE", 8, ACCENT if controls_col == 1 else UiKit.DIM)
	for i in actions.size():
		var y := head_y + 14 + i * 14
		var sel := i == selected
		var action: String = actions[i]
		if sel:
			draw_rect(
				Rect2(box.position.x + 2, y - 10, box.size.x - 4, 13), Color(UiKit.BAR_TOP, 0.55)
			)
			draw_rect(Rect2(box.position.x + 2, y - 10, 2, 13), UiKit.SELECT)
		_text(Vector2(box.position.x + 10, y), ACTION_NAMES[action], 8, TEXT if sel else UiKit.DIM)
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
			_text(Vector2(cols[c], y), label, 8, ACCENT if active else TEXT)
	var y2 := box.end.y + 10
	UiKit.bar(
		self,
		Rect2(size.x / 2 - 70, y2, 140, 13),
		"RESTAURAR PADRÃO",
		selected == actions.size(),
		_time
	)
	UiKit.bar(
		self,
		Rect2(size.x / 2 - 70, y2 + 19, 140, 13),
		"VOLTAR",
		selected == actions.size() + 1,
		_time
	)
	var hint := (
		"Aperte a nova tecla ou botão (Esc cancela)"
		if capturing
		else "←→ teclado/controle   START troca"
	)
	_center(Vector2(size.x / 2, size.y - 6), hint, 8, UiKit.DIM)


func _text(pos: Vector2, text: String, font_size: int, color: Color) -> void:
	PixelFont.draw_outlined(self, pos, text, font_size, color)


func _center(pos: Vector2, text: String, font_size: int, color: Color) -> void:
	PixelFont.draw_outlined(self, pos, text, font_size, color, 0)


## A cena pode ter saído da árvore (troca de cena) durante o tratamento.
func _mark_handled() -> void:
	if is_inside_tree():
		get_viewport().set_input_as_handled()
