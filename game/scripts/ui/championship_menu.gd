extends Control
## Telas do campeonato entre as corridas: slots, boxes (opções), próxima
## corrida, oficina, concessionária, resultado, classificação, fim de região
## e campeão.
##
## Cima/baixo (setas ou WASD) escolhe, esquerda/direita alterna, Enter/Start/A
## confirma e Esc/B volta. Nos boxes o mouse também escolhe e confirma. Todo
## o estado fica em `Session.career`; esta tela só mostra e chama as regras.

enum Screen { SLOTS, CAR, PITS, HUB, GARAGE, DEALER, RESULT, STANDINGS, REGION_END, CHAMPION }

const RACE := "res://scenes/race.tscn"
const MAIN_MENU := "res://scenes/main_menu.tscn"
const GLOBE_PATH := "res://assets/ui/globe.png"  ## tools/art/make_globe.py
const GLOBE_RISE := 0.9  ## Segundos para o globo subir ao entrar na troca de país.
const RESULT_PATTERN_PATH := "res://assets/ui/result_pattern.png"  ## tools/art/make_ui.py
const RESULT_EDGE := Color("6fe3ff")  ## Contorno ciano dos painéis do resultado.
const RESULT_TOP := Color("2448c8")  ## Azul-royal no alto dos painéis.
const RESULT_BOTTOM := Color("0a1658")  ## Azul-escuro embaixo.
const BG := Color("101216")
const PANEL := Color(0, 0, 0, 0.35)
const TEXT := UiKit.ICE
const DIM := Color(1, 1, 1, 0.55)
const ACCENT := Color("ff8052")  # vermelho-alaranjado claro, legível no escuro
const GOOD := Color("7ee081")
const BAD := Color("ff6b6b")
const PIT_OPTIONS: Array[String] = ["CORRER", "PNEUS", "OFICINA", "CARROS", "SAIR"]
const PIT_TIRES := 1  ## Índice da opção PNEUS (esquerda/direita alterna).
## WASD também navega nos menus do campeonato (setas já vêm em ui_*).
const WASD := {
	KEY_W: Vector2i.UP, KEY_S: Vector2i.DOWN, KEY_A: Vector2i.LEFT, KEY_D: Vector2i.RIGHT
}

var screen := Screen.SLOTS
var selected := 0
var slot_new_game := false  ## No slot com save: false = continuar, true = novo.
var region_qualified := false
var region_place := 0
var region_name := ""
var picker: CarPicker
var _new_slot := 0
var _time := 0.0
var _screen_time := 0.0  ## Segundos desde a última troca de tela.
var _pano := Backdrop.new()
var _pano_key := ""
var _pano_scenery: Array = []  ## [tipo, x, base, k] do panorama.
var _track_path := PackedVector2Array()
var _pit_rects: Array[Rect2] = []  ## Botões dos boxes, em coordenadas do conteúdo.
var _content_offset := Vector2.ZERO  ## Deslocamento do conteúdo centrado na tela.


func _ready() -> void:
	InputSetup.configure(1)
	Audio.play_music("title")
	if not Session.in_championship():
		_go(Screen.SLOTS)
	elif not Session.last_result.is_empty():
		_go(Screen.RESULT)
	else:
		_go_hub_or_region_end()


func _go(next: Screen) -> void:
	screen = next
	selected = 0
	_screen_time = 0.0
	slot_new_game = false
	queue_redraw()


func _go_hub_or_region_end() -> void:
	var c := Session.career
	if c.champion:
		_go(Screen.CHAMPION)
	elif c.is_region_complete(Session.championship):
		_close_region()
	else:
		_go(Screen.PITS)


## Calcula a classificação final, depois avança ou volta ao checkpoint (e salva).
func _close_region() -> void:
	var c := Session.career
	region_name = String(Session.current_region().name)
	region_place = c.player_region_place()
	region_qualified = c.is_qualified(Session.championship)
	Session.close_region()
	_go(Screen.REGION_END)


func _process(delta: float) -> void:
	_time += delta
	_screen_time += delta
	if screen in [Screen.PITS, Screen.HUB, Screen.GARAGE, Screen.SLOTS, Screen.RESULT]:
		queue_redraw()
	if screen == Screen.REGION_END and _screen_time < GLOBE_RISE + 0.1:
		queue_redraw()
	if screen in [Screen.CAR, Screen.DEALER]:
		picker.tick(delta)
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo():
		Audio.menu_sound(event)
		if _wasd(event) != Vector2i.ZERO and screen not in [Screen.CAR, Screen.DEALER]:
			Audio.play("menu_move")
	if screen == Screen.CAR:
		_car_input(event)
		_mark_handled()
		return
	if screen == Screen.DEALER:
		_dealer_input(event)
		_mark_handled()
		return
	if screen == Screen.PITS and event is InputEventMouse:
		if _pit_mouse(event):
			_mark_handled()
		return
	var dir := _wasd(event)
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_start"):
		_confirm()
	elif event.is_action_pressed("ui_cancel"):
		_back()
	elif event.is_action_pressed("ui_up") or dir == Vector2i.UP:
		_move(-1)
	elif event.is_action_pressed("ui_down") or dir == Vector2i.DOWN:
		_move(1)
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") or dir.x != 0:
		if screen == Screen.SLOTS and selected < CareerState.SLOT_COUNT:
			slot_new_game = not slot_new_game
			queue_redraw()
		elif screen == Screen.PITS and selected == PIT_TIRES:
			_toggle_tires()
	else:
		return
	_mark_handled()


## O Control recebe o mouse antes de _unhandled_input (mouse_filter STOP).
func _gui_input(event: InputEvent) -> void:
	if screen == Screen.PITS and event is InputEventMouse and _pit_mouse(event):
		accept_event()


## Direção de W/A/S/D num aperto de tecla (ZERO para o resto).
static func _wasd(event: InputEvent) -> Vector2i:
	if event is InputEventKey and event.pressed and not event.echo:
		return WASD.get(event.physical_keycode, Vector2i.ZERO)
	return Vector2i.ZERO


## Mouse nos boxes: passar por cima escolhe, clicar confirma (em PNEUS,
## clicar alterna). Devolve true se o evento caiu num botão.
func _pit_mouse(event: InputEventMouse) -> bool:
	var at := get_local_mouse_position() - _content_offset
	for i in _pit_rects.size():
		if not _pit_rects[i].grow(2).has_point(at):
			continue
		if i != selected:
			selected = i
			Audio.play("menu_move")
			queue_redraw()
		if (
			event is InputEventMouseButton
			and event.pressed
			and event.button_index == MOUSE_BUTTON_LEFT
		):
			Audio.play("menu_ok")
			_confirm()
		return true
	return false


func _move(dir: int) -> void:
	var count := 0
	match screen:
		Screen.SLOTS:
			count = CareerState.SLOT_COUNT + 1
		Screen.PITS:
			count = PIT_OPTIONS.size()
		Screen.GARAGE:
			count = Session.catalog.categories.size() + 2
	if count > 0:
		selected = wrapi(selected + dir, 0, count)
		slot_new_game = false
		queue_redraw()


func _confirm() -> void:
	match screen:
		Screen.SLOTS:
			if selected >= CareerState.SLOT_COUNT:
				_back()
			elif CareerState.has_save(selected) and not slot_new_game:
				Session.continue_career(selected)
				_go_hub_or_region_end()
			else:
				_new_slot = selected
				picker = CarPicker.new(1, Cars.DEFAULT_ID, Settings.manual_gearbox[0])
				picker.owned = [Cars.DEFAULT_ID]
				_go(Screen.CAR)
		Screen.PITS:
			match selected:
				0:
					_go(Screen.HUB)
				PIT_TIRES:
					_toggle_tires()
				2:
					_go(Screen.GARAGE)
				3:
					_open_dealer()
				4:
					_exit_to_menu()
		Screen.HUB:
			get_tree().change_scene_to_file(RACE)
		Screen.GARAGE:
			_garage_confirm()
		Screen.RESULT:
			Session.last_result = {}
			_go(Screen.STANDINGS)
		Screen.STANDINGS:
			_go_hub_or_region_end()
		Screen.REGION_END:
			_go_hub_or_region_end()
		Screen.CHAMPION:
			_exit_to_menu()


func _back() -> void:
	match screen:
		Screen.GARAGE:
			_go(Screen.PITS)
			selected = 2
		Screen.HUB:
			_go(Screen.PITS)
		Screen.SLOTS, Screen.PITS:
			_exit_to_menu()


func _car_input(event: InputEvent) -> void:
	match picker.handle(event):
		"done":
			Settings.manual_gearbox[0] = picker.manual
			Settings.save()
			Session.start_career(_new_slot, picker.car_id())
			_go(Screen.PITS)
		"back":
			_go(Screen.SLOTS)
			selected = _new_slot
		_:
			queue_redraw()


## Concessionária: a mesma vitrine da escolha de carro, começando no carro
## em uso. Confirmar compra o carro (se der) ou passa a usar um já comprado.
func _open_dealer() -> void:
	var c := Session.career
	picker = CarPicker.new(1, c.car_id, Settings.manual_gearbox[0])
	picker.dealer = true
	picker.owned = c.owned_cars.duplicate()
	_sync_dealer()
	_go(Screen.DEALER)


func _sync_dealer() -> void:
	picker.owned = Session.career.owned_cars.duplicate()
	picker.dealer_money = Session.career.money
	picker.dealer_current = Session.career.car_id


func _dealer_input(event: InputEvent) -> void:
	var c := Session.career
	match picker.handle(event):
		"done":
			var id := picker.car_id()
			var bought := not id in c.owned_cars
			if Dealer.take_car(c, id):
				Audio.play("coin" if bought else "menu_ok")
			else:
				picker.deny()
				Audio.play("beep", 0.6)
			c.save()
			_sync_dealer()
		"back":
			_go(Screen.PITS)
			selected = 3
	queue_redraw()


func _toggle_tires() -> void:
	Session.rain_tires = not Session.rain_tires
	queue_redraw()


func _exit_to_menu() -> void:
	Session.quit_career()
	get_tree().change_scene_to_file(MAIN_MENU)


func _garage_confirm() -> void:
	var c := Session.career
	var cats := Session.catalog.categories
	if selected < cats.size():
		if c.buy_upgrade(Session.catalog, String(cats[selected].id)):
			Audio.play("coin")
	elif selected == cats.size():
		if c.repair(Session.championship) > 0:
			Audio.play("coin")
	else:
		_back()
		return
	c.save()
	queue_redraw()


# --- Desenho ---------------------------------------------------------------


func _draw() -> void:
	var full := get_viewport_rect().size
	if screen == Screen.REGION_END:
		_draw_globe_backdrop(full)
	elif screen == Screen.RESULT:
		_draw_result_backdrop(full)
	else:
		UiKit.background(self, full, _time)
	var size := UiKit.begin_content(self, full)
	_content_offset = Display.center_offset(full, size)
	match screen:
		Screen.SLOTS:
			_draw_slots(size)
		Screen.CAR:
			picker.draw(self, size, "NOVO CAMPEONATO - ESCOLHA O CARRO")
		Screen.PITS:
			_draw_pits(size)
		Screen.HUB:
			_draw_hub(size)
		Screen.GARAGE:
			_draw_garage(size)
		Screen.DEALER:
			picker.draw(self, size, "CONCESSIONÁRIA")
		Screen.RESULT:
			_draw_result(size)
		Screen.STANDINGS:
			_draw_standings(size)
		Screen.REGION_END:
			_draw_region_end(size)
		Screen.CHAMPION:
			_draw_champion(size)
	UiKit.end_content(self)


func _draw_slots(size: Vector2) -> void:
	UiKit.logo(self, size.x / 2, 6, true)
	UiKit.plate(self, Vector2(size.x / 2, 40), "CAMPEONATO", 16)
	_center(Vector2(size.x / 2, 62), "Escolha um slot de salvamento", 8, UiKit.DIM)
	var champ := Session.championship
	for i in CareerState.SLOT_COUNT:
		var y := 76.0 + i * 34
		var sel := i == selected
		var rect := Rect2(34, y, size.x - 68, 26)
		UiKit.panel(self, rect)
		if sel:
			draw_rect(rect, Color(UiKit.BAR_TOP, 0.5))
			draw_rect(Rect2(rect.position, Vector2(3, rect.size.y)), UiKit.SELECT)
		var color := ACCENT if sel else TEXT
		var save := CareerState.load_slot(i)
		var tx := rect.position.x + 10
		if save == null:
			_text(Vector2(tx, y + 16), "SLOT %d  -  novo jogo" % (i + 1), 8, color)
			continue
		var region: String = champ.region(save.region_index).name
		var info := (
			"CAMPEÃO!"
			if save.champion
			else "%s, corrida %d/4" % [region, mini(save.race_index + 1, 4)]
		)
		_text(Vector2(tx, y + 11), "SLOT %d  %s" % [i + 1, info], 8, color)
		_text(Vector2(tx, y + 22), money(save.money), 8, GOOD)
		if sel:
			var action := "< NOVO JOGO >" if slot_new_game else "< CONTINUAR >"
			_text(Vector2(rect.end.x - 8, y + 22) - Vector2(_width(action), 0), action, 8, ACCENT)
	var back := Rect2(size.x / 2 - 50, 182, 100, 14)
	UiKit.bar(self, back, "VOLTAR", selected == CareerState.SLOT_COUNT, _time)
	_center(Vector2(size.x / 2, size.y - 6), "Salva sozinho a cada corrida", 8, UiKit.DIM)


func _width(text: String) -> float:
	return PixelFont.get_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x


func _draw_hub(size: Vector2) -> void:
	var c := Session.career
	var champ := Session.championship
	var region := Session.current_region()
	var race := Session.current_race()
	_draw_panorama(Rect2(0, 0, size.x, 72))
	var region_label := "REGIÃO %d/%d" % [c.region_index + 1, champ.region_count()]
	PixelFont.draw_outlined(self, Vector2(6, 11), region_label, 8, UiKit.WHITE)
	PixelFont.draw_outlined(self, Vector2(size.x - 6, 11), money(c.money), 8, GOOD, 1)
	var dmg := "DANO %d%%" % roundi(c.damage * 100)
	PixelFont.draw_outlined(self, Vector2(size.x - 6, 22), dmg, 8, _damage_color(), 1)
	# Mapa da pista atual.
	var map_box := Rect2(10, 84, 104, 112)
	UiKit.panel(self, map_box, "PISTA")
	_draw_track_map(map_box.grow(-10))
	# Placas e dados da corrida.
	var right_x := 216.0
	UiKit.plate(self, Vector2(right_x, 88), String(region.name).to_upper(), 16)
	var race_label := "%d. %s" % [c.race_index + 1, String(race.name)]
	UiKit.plate(self, Vector2(right_x, 108), race_label, 8)
	var km := int(race.length) * Track.SEGMENT_LENGTH / 100000.0
	var info_y := 124.0
	var course := ("%d × %.1f km" % [int(race.laps), km]).replace(".", ",")
	UiKit.bold(self, Vector2(132, info_y), "VOLTAS", 8, TEXT)
	UiKit.bold(self, Vector2(300, info_y), course, 8, TEXT, 1)
	UiKit.bold(self, Vector2(132, info_y + 10), "HORÁRIO", 8, TEXT)
	UiKit.bold(self, Vector2(300, info_y + 10), DayTime.label(Session.current_period()), 8, TEXT, 1)
	UiKit.bold(self, Vector2(132, info_y + 20), "CORRIDA", 8, TEXT)
	for i in champ.races_per_region():
		var pip := Rect2(258 + i * 11, info_y + 13, 8, 7)
		draw_rect(pip.grow(1), UiKit.INK)
		var color := UiKit.BAR_BOTTOM
		if i < c.race_index:
			color = GOOD
		elif i == c.race_index:
			color = ACCENT if fmod(_time, 0.8) < 0.5 else ACCENT.darkened(0.4)
		draw_rect(pip, color)
	var place := c.player_region_place()
	var pts := int(c.points.get(c.player_name, 0))
	var points := "%dº  %d pts" % [place, pts] if pts > 0 else "-"
	UiKit.bold(self, Vector2(132, info_y + 30), "PONTOS", 8, TEXT)
	UiKit.bold(self, Vector2(300, info_y + 30), points, 8, TEXT, 1)
	# Clima e pneus.
	var weather := Session.current_weather()
	_info_box(Rect2(132, 167, 82, 30), "CLIMA", "w_" + weather, Weather.display_name(weather))
	var tire_icon := "wet_tires" if Session.rain_tires else "dry_tires"
	_info_box(
		Rect2(224, 167, 82, 30), "PNEUS", tire_icon, "CHUVA" if Session.rain_tires else "SECO"
	)
	var blink := fmod(_time, 1.0) < 0.6
	PixelFont.draw_outlined(
		self,
		Vector2(size.x / 2, size.y - 5),
		"START / ENTER: correr   ESC: voltar aos boxes",
		8,
		ACCENT if blink else UiKit.DIM,
		0
	)


## Boxes: entre a classificação e a próxima corrida. Opções à esquerda e um
## resumo (dinheiro, dano, clima e pneus) à direita.
func _draw_pits(size: Vector2) -> void:
	var c := Session.career
	var champ := Session.championship
	UiKit.plate(self, Vector2(size.x / 2, 18), "BOXES", 16)
	var region := String(Session.current_region().name).to_upper()
	var next := (
		"Próxima: %d. %s - %s" % [c.race_index + 1, String(Session.current_race().name), region]
	)
	_center(Vector2(size.x / 2, 42), next, 8, TEXT)
	_pit_rects.clear()
	for i in PIT_OPTIONS.size():
		var rect := Rect2(28, 56 + i * 26, 120, 18)
		_pit_rects.append(rect)
		var label := PIT_OPTIONS[i]
		if i == PIT_TIRES:
			label = "PNEUS: %s" % ("CHUVA" if Session.rain_tires else "SECO")
		UiKit.bar(self, rect, label, i == selected, _time)
	var info := Rect2(176, 56, 122, 104)
	UiKit.panel(self, info, "EQUIPE")
	var rows := [
		["REGIÃO", "%d/%d" % [c.region_index + 1, champ.region_count()], TEXT],
		["CORRIDA", "%d/%d" % [c.race_index + 1, champ.races_per_region()], TEXT],
		["DINHEIRO", money(c.money), GOOD],
		["DANO", "%d%%" % roundi(c.damage * 100), _damage_color()],
	]
	var y := info.position.y + 14
	for row in rows:
		PixelFont.draw_outlined(self, Vector2(info.position.x + 8, y), row[0], 8, UiKit.DIM)
		PixelFont.draw_outlined(self, Vector2(info.end.x - 8, y), row[1], 8, row[2], 1)
		y += 12
	var weather := Session.current_weather()
	_info_box(
		Rect2(info.position.x + 6, y + 4, info.size.x - 12, 30),
		"CLIMA",
		"w_" + weather,
		Weather.display_name(weather)
	)
	var tip := "Termine a região entre os %d primeiros" % champ.qualify_position()
	PixelFont.draw_outlined(self, Vector2(size.x / 2, size.y - 16), tip, 8, UiKit.DIM, 0)
	PixelFont.draw_outlined(
		self,
		Vector2(size.x / 2, size.y - 5),
		"Setas / WASD / mouse escolhem - ENTER confirma",
		8,
		UiKit.DIM,
		0
	)


## Caixa com título, ícone 24x24 e legenda.
func _info_box(rect: Rect2, title: String, icon_id: String, caption: String) -> void:
	UiKit.panel(self, rect, title)
	UiKit.icon(self, icon_id, rect.position + Vector2(5, 4))
	PixelFont.draw_outlined(
		self, Vector2(rect.position.x + 33, rect.position.y + 19), caption, 8, TEXT
	)


## Panorama da região: céu e serras da paleta do tema e do clima previsto,
## com objetos de cenário do tema em duas fileiras.
func _draw_panorama(rect: Rect2) -> void:
	var c := Session.career
	var key := "%d-%d" % [c.region_index, c.race_index]
	if key != _pano_key:
		_build_panorama(rect, key)
	var ground_y := rect.end.y - 16
	draw_texture(_pano.sky, rect.position)
	var shift := _time * 4.0
	Backdrop.draw_layer(self, _pano.far, ground_y, shift * 0.5, rect.size.x)
	Backdrop.draw_layer(self, _pano.near, ground_y, shift, rect.size.x)
	var grass: Color = _pano_scenery[0] if not _pano_scenery.is_empty() else GOOD
	draw_rect(Rect2(rect.position.x, ground_y, rect.size.x, rect.end.y - ground_y), grass)
	draw_rect(Rect2(rect.position.x, ground_y + 6, rect.size.x, 3), Color("55565e"))
	for i in range(1, _pano_scenery.size()):
		var obj: Array = _pano_scenery[i]
		var x := fposmod(float(obj[1]) - shift * float(obj[3]) * 120.0, rect.size.x + 60.0) - 30.0
		SceneryCatalog.draw(self, obj[0], x, obj[2], obj[3])
	Tint.reset()
	draw_rect(Rect2(rect.position.x, rect.end.y, rect.size.x, 2), UiKit.INK)
	draw_rect(Rect2(rect.position.x, rect.end.y - 1, rect.size.x, 1), UiKit.ACCENT)


func _build_panorama(rect: Rect2, key: String) -> void:
	_pano_key = key
	var theme := Session.current_theme()
	var road := RoadRenderer.new()
	road.set_theme_style(theme)
	road.set_look(
		theme.get("palette", {}),
		Weather.get_weather(Session.current_weather()),
		Session.current_period()
	)
	var palette := road.palette
	var fog := road.fog_color
	road.free()
	var horizon := int(rect.size.y - 16)
	_pano.build(
		Vector2i(rect.size), horizon, palette, 0.0, fog, hash(key), theme.get("backdrop", "")
	)
	var types: Array = []
	for entry: Array in theme.get("scenery", [["tree", 1]]):
		if entry[0] in ["post", "sign_left", "sign_right"]:
			continue
		for n in int(entry[1]):
			types.append(entry[0])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	_pano_scenery = [palette.grass_dark]
	var ground := rect.end.y - 16
	for row in 2:
		var k := 0.006 if row == 0 else 0.011
		var base := ground + (3.0 if row == 0 else 14.0)
		for i in 7:
			var type: String = types[rng.randi() % types.size()] if not types.is_empty() else "tree"
			var x := i * (rect.size.x + 60.0) / 7.0 + rng.randf_range(-12, 12)
			_pano_scenery.append([type, x, base, k])
	_track_path = MiniMap.compute_path(Session.current_track())


## Desenho do traçado da pista dentro de [param box].
func _draw_track_map(box: Rect2) -> void:
	if _track_path.is_empty():
		return
	var bounds := Rect2(_track_path[0], Vector2.ZERO)
	for p in _track_path:
		bounds = bounds.expand(p)
	var scale := minf(box.size.x / maxf(bounds.size.x, 1.0), box.size.y / maxf(bounds.size.y, 1.0))
	var offset := box.position + (box.size - bounds.size * scale) / 2.0
	var pts := PackedVector2Array()
	for p in _track_path:
		pts.append(((p - bounds.position) * scale + offset).round())
	pts.append(pts[0])
	draw_polyline(pts, UiKit.INK, 5.0)
	draw_polyline(pts, Color("55565e"), 3.0)
	draw_polyline(pts, UiKit.WHITE, 1.0)
	# Largada piscando e carro dando a volta.
	draw_rect(Rect2(pts[0] - Vector2(3, 2), Vector2(6, 4)), UiKit.INK)
	draw_rect(Rect2(pts[0] - Vector2(2, 1), Vector2(4, 2)), ACCENT)
	var idx := int(_time * 40.0) % (pts.size() - 1)
	draw_rect(Rect2(pts[idx] - Vector2(2, 2), Vector2(5, 5)), UiKit.INK)
	draw_rect(Rect2(pts[idx] - Vector2(1, 1), Vector2(3, 3)), UiKit.SELECT)


## Ícone de 14×10 px do clima, com canto superior esquerdo em [param at].
func _weather_icon(at: Vector2, id: String) -> void:
	var sun := Color("ffd23f")
	var cloud := Color("c9d1d9")
	match id:
		"clear":
			draw_circle(at + Vector2(7, 5), 4.5, sun)
		"night":
			draw_circle(at + Vector2(7, 5), 4.5, Color("f2f0d0"))
			draw_circle(at + Vector2(9, 3.5), 4.0, BG)
		"fog":
			for k in 3:
				draw_rect(Rect2(at.x + k, at.y + 1 + k * 3.5, 13 - k, 1.5), cloud)
		_:
			if id == "cloudy":
				draw_circle(at + Vector2(10, 3), 3.0, sun)
			draw_circle(at + Vector2(5, 5), 3.5, cloud)
			draw_circle(at + Vector2(9, 4), 4.0, cloud)
			draw_rect(Rect2(at.x + 2, at.y + 5, 11, 3.5), cloud)
			if id == "rain" or id == "storm":
				for k in 3:
					var x := at.x + 4 + k * 3
					draw_line(Vector2(x, at.y + 10), Vector2(x - 1, at.y + 13), Color("7fb2ff"))
			if id == "storm":
				var bolt := PackedVector2Array(
					[
						at + Vector2(8, 8),
						at + Vector2(6, 12),
						at + Vector2(8, 12),
						at + Vector2(7, 15)
					]
				)
				draw_polyline(bolt, sun, 1.0)
			if id == "snow":
				for k in 3:
					draw_rect(Rect2(at.x + 3 + k * 3.5, at.y + 11 + (k % 2), 1.5, 1.5), Color.WHITE)


func _draw_garage(size: Vector2) -> void:
	var c := Session.career
	var cat := Session.catalog
	UiKit.plate(self, Vector2(size.x / 2, 14), "OFICINA", 16)
	PixelFont.draw_outlined(self, Vector2(size.x - 6, 12), money(c.money), 8, GOOD, 1)
	var items: Array[String] = []
	for entry: Dictionary in cat.categories:
		items.append(String(entry.name).to_upper())
	items.append("REPARO")
	items.append("VOLTAR")
	for i in items.size():
		var rect := Rect2(12, 34 + i * 18, 112, 13)
		UiKit.bar(self, rect, items[i], i == selected, _time)
	var box := Rect2(138, 36, 170, 146)
	if selected < cat.categories.size():
		_draw_part_card(box, cat.categories[selected])
	elif selected == cat.categories.size():
		_draw_repair_card(box)
	else:
		UiKit.panel(self, box, "VOLTAR")
		UiKit.icon(self, "back", box.get_center() - Vector2(24, 24), 2)
	PixelFont.draw_outlined(self, Vector2(size.x / 2, size.y - 6), _garage_hint(), 8, UiKit.DIM, 0)


## Cartão da peça: ícone grande, nível atual e um cartão por melhoria com o
## preço (comprado, próximo da fila ou ainda bloqueado).
func _draw_part_card(box: Rect2, entry: Dictionary) -> void:
	var c := Session.career
	var cat := Session.catalog
	var id := String(entry.id)
	var level := c.upgrade_level(id)
	var top := cat.max_level(id)
	UiKit.panel(self, box, String(entry.name).to_upper())
	UiKit.icon(self, id, box.position + Vector2(8, 10), 2)
	UiKit.bold(self, Vector2(box.position.x + 64, box.position.y + 22), "NÍVEL", 8, TEXT)
	UiKit.bold(
		self, Vector2(box.position.x + 64, box.position.y + 40), "%d/%d" % [level, top], 16, TEXT
	)
	var price := cat.next_price(id, level)
	var status := "COMPLETO" if price < 0 else ("COMPRAR " + money(price))
	var color := UiKit.DIM if price < 0 else (GOOD if price <= c.money else BAD)
	UiKit.bold(self, Vector2(box.position.x + 64, box.position.y + 56), status, 8, color)
	# Cartões de melhoria.
	var card_w := 36.0
	var gap := (box.size.x - 12 - card_w * top) / maxf(top - 1, 1)
	for k in top:
		var card := Rect2(box.position.x + 6 + k * (card_w + gap), box.position.y + 72, card_w, 64)
		var owned := k < level
		var is_next := k == level
		var edge := (
			UiKit.ICE if owned else (UiKit.SELECT if is_next else UiKit.BAR_EDGE.darkened(0.5))
		)
		draw_rect(card.grow(2), UiKit.INK)
		draw_rect(card.grow(1), edge)
		draw_rect(Rect2(card.position, Vector2(card.size.x, 30)), UiKit.BAR_TOP)
		draw_rect(
			Rect2(card.position + Vector2(0, 30), Vector2(card.size.x, card.size.y - 30)),
			UiKit.BAR_BOTTOM
		)
		UiKit.icon(self, id, card.position + Vector2(6, 4))
		if not owned and not is_next:
			draw_rect(card, Color(0, 0, 0, 0.5))
		var label := "+%d" % (k + 1)
		PixelFont.draw_outlined(
			self, Vector2(card.get_center().x, card.position.y + 40), label, 8, TEXT, 0
		)
		var cost := cat.next_price(id, k)
		var cost_label := "✓" if owned else "$%dk" % roundi(cost / 1000.0)
		var cost_color := GOOD if owned else (ACCENT if is_next else UiKit.DIM)
		PixelFont.draw_outlined(
			self, Vector2(card.get_center().x, card.position.y + 55), cost_label, 8, cost_color, 0
		)


func _draw_repair_card(box: Rect2) -> void:
	var c := Session.career
	UiKit.panel(self, box, "REPARO")
	UiKit.icon(self, "repair", box.position + Vector2(8, 10), 2)
	UiKit.bold(self, Vector2(box.position.x + 64, box.position.y + 22), "DANO", 8, TEXT)
	UiKit.bold(
		self,
		Vector2(box.position.x + 64, box.position.y + 40),
		"%d%%" % roundi(c.damage * 100),
		16,
		_damage_color()
	)
	var bar := Rect2(box.position.x + 10, box.position.y + 80, box.size.x - 20, 10)
	draw_rect(bar.grow(1), UiKit.INK)
	draw_rect(bar, UiKit.BAR_BOTTOM)
	draw_rect(
		Rect2(bar.position, Vector2(ceilf(bar.size.x * c.damage), bar.size.y)), _damage_color()
	)
	var cost := c.repair_cost(Session.championship)
	var label := "NADA A CONSERTAR" if cost == 0 else "CONSERTAR " + money(cost)
	UiKit.bold(
		self,
		Vector2(box.get_center().x, box.position.y + 112),
		label,
		8,
		GOOD if cost <= c.money else BAD,
		0
	)


func _garage_hint() -> String:
	var cats := Session.catalog.categories
	if selected >= cats.size():
		return "Dano reduz a velocidade máxima"
	var hints := {
		"engine": "Mais velocidade máxima e aceleração",
		"gearbox": "Aceleração mais forte",
		"dry_tires": "Segura melhor nas curvas no seco",
		"wet_tires": "Segura melhor na chuva e na neve",
		"nitro": "Mais cargas de nitro por corrida",
		"body": "Recebe menos dano nas batidas",
	}
	return hints.get(String(cats[selected].id), "")


## Resultado da corrida: painel com jogador, posição, pontos e prêmio e, logo
## abaixo, uma faixa com a situação na classificação da região.
func _draw_result(size: Vector2) -> void:
	var r := Session.last_result
	var c := Session.career
	var race := Session.championship.race(c.region_index, c.race_index - 1)
	var place := int(r.get("place", 0))
	var points := int(r.get("points", 0))
	var cx := size.x / 2
	_center(Vector2(cx, 44), String(race.name).to_upper(), 10, TEXT)

	var top := Rect2(cx - 120, 62, 240, 46)
	_result_panel(top, 3)
	var left := top.position.x + 12
	var right := top.end.x - 12
	var line1 := top.position.y + 18
	var line2 := top.position.y + 38
	var name := "JOGADOR 1"
	UiKit.bold_outlined(self, Vector2(left, line1), name, 15, TEXT)
	var pos_text := RaceOverlay.ordinal(place) if place > 0 else "-"
	UiKit.bold_outlined(self, Vector2(right, line1), pos_text, 15, TEXT, 1)
	# Reticências do nome até a posição, como numa ficha.
	var dots_from := left + UiKit.text_width(name, 15) + 5
	var dots_to := right - UiKit.text_width(pos_text, 15) - 6
	var x := dots_from
	while x < dots_to:
		draw_rect(Rect2(Vector2(x, line1 - 2).floor(), Vector2(2, 2)), TEXT)
		draw_rect(Rect2(Vector2(x + 2, line1 - 2).floor(), Vector2(1, 2)), UiKit.INK)
		x += 5
	var pts := "%d PONTO" % points if points == 1 else "%d PONTOS" % points
	UiKit.bold_outlined(self, Vector2(left, line2), pts, 15, TEXT)
	UiKit.bold_outlined(self, Vector2(right, line2), money(int(r.get("prize", 0))), 15, TEXT, 1)

	var band := Rect2(cx - 104, top.end.y + 8, 208, 22)
	_result_panel(band, 2)
	UiKit.bold_outlined(self, Vector2(cx, band.position.y + 16), result_status(), 15, TEXT, 0)

	_center(Vector2(cx, band.end.y + 18), "Saldo: %s" % money(c.money), 9, TEXT)
	_center(Vector2(cx, size.y - 10), "START / ENTER: continuar", 8, ACCENT)


## Frase da faixa de baixo: na última corrida da região diz se classificou;
## antes disso, se a posição atual na região já classificaria.
func result_status() -> String:
	var c := Session.career
	var champ := Session.championship
	var qualified := c.is_qualified(champ)
	if c.is_region_complete(champ):
		return "VOCÊ SE CLASSIFICOU" if qualified else "NÃO SE CLASSIFICOU"
	return "VOCÊ ESTÁ CLASSIFICADO" if qualified else "FORA DA CLASSIFICAÇÃO"


## Painel azul do resultado: contorno preto e ciano, degradê azul-royal para
## azul-escuro e faixas inclinadas claras e escuras por dentro.
func _result_panel(rect: Rect2, stripes: int) -> void:
	rect = Rect2(rect.position.round(), rect.size.round())
	draw_rect(rect.grow(3), UiKit.INK)
	draw_rect(rect.grow(2), RESULT_EDGE)
	draw_rect(rect.grow(1), RESULT_EDGE.darkened(0.45))
	var rows := int(rect.size.y)
	for i in rows:
		var col := RESULT_TOP.lerp(RESULT_BOTTOM, float(i) / maxf(1.0, rows - 1.0))
		draw_rect(Rect2(rect.position + Vector2(0, i), Vector2(rect.size.x, 1)), col)
	var box := PackedVector2Array(
		[
			rect.position,
			Vector2(rect.end.x, rect.position.y),
			rect.end,
			Vector2(rect.position.x, rect.end.y)
		]
	)
	var h := rect.size.y
	var slant := h * 0.8
	# Faixas largas inclinadas, alternando um azul mais claro e um mais escuro.
	for i in stripes:
		var x0 := rect.position.x + rect.size.x * (0.12 + 0.8 * i / maxf(1.0, stripes - 0.5))
		var w := 14.0 + 10.0 * (i % 2)
		var tone := Color(0.45, 0.65, 1.0, 0.16) if i % 2 == 0 else Color(0.0, 0.02, 0.12, 0.45)
		_clipped(
			box,
			[
				Vector2(x0, rect.position.y),
				Vector2(x0 + w, rect.position.y),
				Vector2(x0 + w - slant, rect.end.y),
				Vector2(x0 - slant, rect.end.y)
			],
			tone
		)
	# Chevrons escuros no canto direito e um filete claro na borda de cima.
	for k in 3:
		var x := rect.end.x - 10 - k * 7
		_clipped(
			box,
			[
				Vector2(x, rect.position.y + 3),
				Vector2(x + 3, rect.position.y + 3),
				Vector2(x - 2, rect.position.y + h / 2),
				Vector2(x + 3, rect.end.y - 3),
				Vector2(x, rect.end.y - 3),
				Vector2(x - 5, rect.position.y + h / 2)
			],
			Color(0.0, 0.02, 0.1, 0.5)
		)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 1)), Color(0.7, 0.85, 1.0, 0.35))


func _clipped(box: PackedVector2Array, shape: Array, color: Color) -> void:
	for piece in Geometry2D.intersect_polygons(PackedVector2Array(shape), box):
		draw_colored_polygon(piece, color)


## Fundo do resultado: preto com o nome do jogo repetido em azul-escuro,
## correndo devagar para a esquerda.
func _draw_result_backdrop(full: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, full), Color.BLACK)
	var tile := UiKit.texture(RESULT_PATTERN_PATH)
	var step := tile.get_size()
	var y := 0.0
	while y < full.y:
		var x := -fposmod(_time * 8.0, step.x)
		while x < full.x:
			draw_texture(tile, Vector2(x, y).floor())
			x += step.x
		y += step.y


func _draw_standings(size: Vector2) -> void:
	UiKit.panel(self, Rect2(22, 12, size.x - 44, size.y - 36))
	var c := Session.career
	var region := Session.current_region()
	var races := Session.championship.races_per_region()
	_center(
		Vector2(size.x / 2, 20), "CLASSIFICAÇÃO - %s" % String(region.name).to_upper(), 10, ACCENT
	)
	_center(Vector2(size.x / 2, 32), "Após a corrida %d de %d" % [c.race_index, races], 8, DIM)
	var rows := c.region_standings()
	var top := Session.championship.qualify_position()
	var player_place := c.player_region_place()
	var y := 50.0
	for i in mini(10, rows.size()):
		_standing_row(size, y, i + 1, rows[i], top)
		y += 12
	if player_place > 10:
		_standing_row(size, y, player_place, rows[player_place - 1], top)
	_center(Vector2(size.x / 2, size.y - 10), "START / ENTER: continuar", 8, ACCENT)


func _standing_row(size: Vector2, y: float, place: int, row: Array, top: int) -> void:
	var is_player: bool = row[0] == Session.career.player_name
	var color := ACCENT if is_player else (TEXT if place <= top else DIM)
	if place == top:
		draw_line(Vector2(60, y + 3), Vector2(size.x - 60, y + 3), Color(1, 1, 1, 0.25))
	_text(Vector2(70, y), "%2d. %s" % [place, row[0]], 9, color)
	_text(Vector2(size.x - 90, y), "%d pts" % int(row[1]), 9, color)


func _draw_region_end(size: Vector2) -> void:
	var c := Session.career
	if region_qualified:
		_center(Vector2(size.x / 2, 40), "CLASSIFICADO!", 22, GOOD)
		_center(Vector2(size.x / 2, 62), "%dº lugar em %s" % [region_place, region_name], 10, TEXT)
		if not c.champion:
			var next := String(Session.current_region().name)
			_center(Vector2(size.x / 2, 86), "Próxima região: %s" % next, 11, ACCENT)
			_center(Vector2(size.x / 2, 100), "Checkpoint salvo.", 8, DIM)
	else:
		_center(Vector2(size.x / 2, 40), "NÃO CLASSIFICOU", 20, BAD)
		_center(Vector2(size.x / 2, 62), "%dº lugar em %s" % [region_place, region_name], 10, TEXT)
		_center(
			Vector2(size.x / 2, 82),
			"Precisa ficar entre os %d primeiros." % Session.championship.qualify_position(),
			9,
			TEXT
		)
		_center(Vector2(size.x / 2, 98), "Voltando ao checkpoint: início da região,", 8, DIM)
		_center(Vector2(size.x / 2, 109), "com o dinheiro e os upgrades de antes.", 8, DIM)
	_center(Vector2(size.x / 2, size.y - 10), "START / ENTER: continuar", 8, ACCENT)


## Fundo da troca de país: espaço preto e o topo do globo recortado na base
## da tela, subindo devagar quando a tela abre.
func _draw_globe_backdrop(full: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, full), UiKit.INK)
	var globe := UiKit.texture(GLOBE_PATH)
	var t := clampf(_screen_time / GLOBE_RISE, 0.0, 1.0)
	var rise := (1.0 - t) * (1.0 - t) * 40.0
	var pos := Vector2(
		floorf((full.x - globe.get_width()) / 2.0), full.y - globe.get_height() + rise
	)
	draw_texture(globe, pos.floor())


func _draw_champion(size: Vector2) -> void:
	UiKit.panel(self, Rect2(22, 12, size.x - 44, size.y - 36))
	var c := Session.career
	_center(Vector2(size.x / 2, 70), "CAMPEÃO MUNDIAL!", 22, ACCENT)
	_center(Vector2(size.x / 2, 100), "Você venceu as 16 regiões.", 10, TEXT)
	_center(Vector2(size.x / 2, 124), "Saldo final: %s" % money(c.money), 10, GOOD)
	_center(Vector2(size.x / 2, size.y - 10), "START / ENTER: voltar ao menu", 8, ACCENT)


# --- Utilidades -------------------------------------------------------------


static func money(value: int) -> String:
	return CarPicker.money(value)


func _damage_color() -> Color:
	var d := Session.career.damage
	return GOOD if d < 0.05 else (ACCENT if d < 0.5 else BAD)


func _short(name: String) -> String:
	return name if name.length() <= 12 else name.left(11) + "."


func _text(pos: Vector2, text: String, font_size: int, color: Color) -> void:
	if font_size >= 15:
		UiKit.bold(self, pos, text, font_size, color)
	else:
		PixelFont.draw_outlined(self, pos, text, font_size, color)


func _center(pos: Vector2, text: String, font_size: int, color: Color) -> void:
	if font_size >= 15:
		UiKit.bold(self, pos, text, font_size, color, 0)
	else:
		PixelFont.draw_outlined(self, pos, text, font_size, color, 0)


## A cena pode ter saído da árvore (troca de cena) durante o tratamento.
func _mark_handled() -> void:
	if is_inside_tree():
		get_viewport().set_input_as_handled()
