extends Control
## Tela de título e menus: campeonato, corrida rápida (pista, clima,
## jogadores, carros) e opções. Uma estrada animada roda ao fundo.
##
## Cima/baixo escolhe, esquerda/direita muda valores, Enter/Start/A confirma e
## Esc/B volta.

enum Screen { TITLE, MAIN, QUICK, CARS, OPTIONS, CONTROLS }

const RACE := "res://scenes/race.tscn"
const CHAMPIONSHIP := "res://scenes/championship.tscn"
const TEXT := UiKit.ICE
const DIM := Color(1, 1, 1, 0.6)
const ACCENT := Color("ff8052")  # vermelho-alaranjado claro, legível no escuro
const SHADE := Color(0.03, 0.05, 0.12, 0.72)
const MENU_PATTERN_PATH := "res://assets/ui/menu_pattern.png"  ## tools/art/make_ui.py
const MENU_GOLD := Color("ffd23c")  ## Borda da caixa e opção escolhida.
const MENU_OUTLINE := Color("0c1a5c")  ## Contorno azul-escuro das opções.
const MENU_TITLE_H := 70.0  ## Altura da faixa do título (sem padrão atrás).
const MAIN_OPTIONS: Array[String] = ["CAMPEONATO", "CORRIDA RÁPIDA", "OPÇÕES", "SAIR"]
const QUICK_ROWS := 5  ## Jogadores, pista, clima, continuar, voltar.
## Música, efeitos, câmbio J1/J2, vibração, tela cheia, efeitos de tela,
## controles J1/J2, voltar.
const OPTION_ROWS := 11
const ACTION_NAMES := {
	"accelerate": "Acelerar",
	"brake": "Frear",
	"left": "Esquerda",
	"right": "Direita",
	"nitro": "Nitro",
	"gear_up": "Marcha +",
	"gear_down": "Marcha -",
}

var screen := Screen.TITLE
var selected := 0
var pickers: Array[CarPicker] = []
var picking := 0  ## Jogador escolhendo o carro (índice).
var controls_player := 1
var controls_col := 0  ## 0 = teclado, 1 = controle.
var capturing := false  ## Esperando a nova tecla ou botão.
var _time := 0.0
var _title_time := 0.0  ## Tempo desde que a tela de título apareceu.


func _ready() -> void:
	Session.quit_career()
	InputSetup.devices_changed.connect(queue_redraw)
	Audio.play_music("title")


func _process(delta: float) -> void:
	_time += delta
	_title_time += delta
	if screen == Screen.CARS:
		pickers[picking].tick(delta)
	queue_redraw()


func _go(next: Screen, row := 0) -> void:
	if next == Screen.TITLE:
		_title_time = 0.0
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
	elif selected == 8 or selected == 9:
		controls_player = selected - 7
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
	_go(Screen.OPTIONS, 7 + controls_player)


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
	Settings.apply()


# --- Desenho ---------------------------------------------------------------


func _draw() -> void:
	var full := get_viewport_rect().size
	if screen == Screen.TITLE:
		_draw_title_back(full)
	elif screen == Screen.MAIN:
		_draw_main_back(full)
	else:
		UiKit.background(self, full, _time)
	var size := UiKit.begin_content(self, full)
	match screen:
		Screen.TITLE:
			_draw_title(size)
		Screen.MAIN:
			UiKit.logo(self, size.x / 2, 18)
			_draw_main_box(size, _main_options())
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
	var t := clampf(_title_time / 0.7, 0.0, 1.0)
	var ease_out := 1.0 - pow(1.0 - t, 3.0)
	var logo_x := lerpf(-size.x, size.x / 2, ease_out)
	UiKit.logo(self, logo_x, 62)
	if t >= 1.0:
		if fmod(_title_time, 1.0) < 0.65:
			UiKit.bold(self, Vector2(size.x / 2, 154), "PRESSIONE START", 16, TEXT, 0)
	var credits := [
		"JOGO ORIGINAL DE CÓDIGO ABERTO",
		"FEITO COM GODOT ENGINE",
	]
	for i in credits.size():
		_center(Vector2(size.x / 2, 194 + i * 11), credits[i], 8, UiKit.DIM)


## Fundo do menu principal: preto e, abaixo do título, o logotipo repetido em
## azul-marinho com linhas técnicas, cruzes e miras, descendo devagar.
func _draw_main_back(full: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, full), Color.BLACK)
	var tile := UiKit.texture(MENU_PATTERN_PATH)
	var step := tile.get_size()
	var top := Display.center_offset(full).y + MENU_TITLE_H
	var x0 := fposmod(floorf((full.x - step.x) / 2.0), step.x) - step.x
	var y := top - step.y + fposmod(_time * 6.0, step.y)
	while y < full.y:
		var x := x0
		while x < full.x:
			# Corta a fileira que passa por cima da faixa do título.
			var cut := maxf(0.0, top - y)
			if cut < step.y:
				var src := Rect2(0, cut, step.x, step.y - cut)
				draw_texture_rect_region(tile, Rect2(Vector2(x, y + cut).floor(), src.size), src)
			x += step.x
		y += step.y


## Caixa central do menu principal: fundo preto, borda fina amarela e as
## opções em branco com contorno azul-escuro (a escolhida em amarelo).
func _draw_main_box(size: Vector2, items: Array) -> void:
	var row_h := 22.0
	var box_h := items.size() * row_h + 16
	var box := Rect2(size.x / 2 - 90, floorf(84 + (128 - box_h) / 2.0), 180, box_h)
	draw_rect(box, Color.BLACK)
	draw_rect(box, MENU_GOLD, false, 1.0)
	for i in items.size():
		var base := box.position.y + 8 + i * row_h + 16
		var sel := i == selected
		var color := MENU_GOLD if sel else TEXT
		UiKit.bold_outlined(
			self, Vector2(size.x / 2, base), items[i], 16, color, 0, 1, MENU_OUTLINE
		)
		if sel and fmod(_time, 0.6) < 0.4:
			var w := UiKit.text_width(items[i], 16)
			var cy := base - 5
			for side in [-1, 1]:
				var tip := Vector2(size.x / 2 + side * (w / 2 + 8), cy)
				draw_colored_polygon(
					PackedVector2Array(
						[tip, tip + Vector2(side * 5, -4), tip + Vector2(side * 5, 4)]
					),
					MENU_GOLD
				)


## Lista de botões em barra, centrada.
func _draw_list(size: Vector2, items: Array, top: float) -> void:
	for i in items.size():
		var rect := Rect2(size.x / 2 - 100, top + i * 26, 200, 18)
		UiKit.bar(self, rect, items[i], i == selected, _time)


## Linhas "rótulo: valor" dentro de uma moldura; linhas de um item só viram
## botões em barra abaixo dela.
func _draw_rows(size: Vector2, rows: Array, top: float, title := "") -> void:
	var fields := rows.filter(func(r: Array) -> bool: return r.size() > 1)
	var row_h := 14.0 if fields.size() > 9 else 15.0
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
