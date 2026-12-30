extends Control
## Telas do campeonato entre as corridas: slots, boxes (opções), próxima
## corrida, oficina, concessionária (com a entrega do carro novo,
## [NewCarCutscene]), resultado, classificação, pódio da região
## ([PodiumCutscene]) ou fim de campanha ([CampaignEndCutscene], quando não se
## classifica), fim de região (com a viagem ao próximo estado, [TravelCutscene]),
## adversários do estado ([RivalsView]), escolha de um estado vencido para
## repetir ([ReplayView]) e a cena de campeão ([ChampionCutscene]).
##
## Cima/baixo (setas ou WASD) escolhe, esquerda/direita alterna, Enter/Start/A
## confirma e Esc/B volta. Nos boxes e na oficina o mouse também serve. Todo
## o estado fica em `Session.career`; esta tela só mostra e chama as regras.

enum Screen {
	SLOTS,
	CAR,
	PITS,
	HUB,
	GARAGE,
	DEALER,
	NEW_CAR,
	RESULT,
	STANDINGS,
	PODIUM,
	CAMPAIGN_END,
	REGION_END,
	TRAVEL,
	RIVALS,
	CHAMPION,
	REPLAY,
}

const RACE := "res://scenes/race.tscn"
const MAIN_MENU := "res://scenes/main_menu.tscn"
const MAP_FADE := 0.6  ## Segundos para o mapa clarear ao entrar no fim da região.
const RESULT_SIGN := Vector2(252, 76)  ## Placa do resultado da corrida.
const TEXT := UiKit.ICE
## Música de cada tela; as outras usam a dos boxes. Vazio: a própria cena
## escolhe a hora da música.
const SCREEN_SONGS := {
	Screen.NEW_CAR: "",
	Screen.PODIUM: "podium",
	Screen.CAMPAIGN_END: "campaign_end",
	Screen.REGION_END: "travel",
	Screen.TRAVEL: "travel",
	Screen.CHAMPION: "champion",
}
## Telas que passam na garagem de concreto e a altura do piso em cada uma.
const LOT_FLOORS := {
	Screen.PITS: 152.0,
	Screen.HUB: 73.0,
}
const PIT_OPTIONS: Array[String] = ["CORRER", "OFICINA", "CARROS", "RIVAIS", "REPETIR", "SAIR"]
const PIT_GARAGE := 1
const PIT_DEALER := 2
const PIT_RIVALS := 3
const PIT_REPLAY := 4
const PIT_EXIT := 5
const PIT_ARROWS: Array[String] = ["up", "tune", "right", "right", "right", "exit"]
const PIT_BAR := Vector2(150, 20)  ## Tamanho das placas dos boxes.
const PIT_STEP := 27.0  ## Distância vertical entre as placas.
const PIT_TOP := 44.0
## Telas que se redesenham a cada quadro sem ter uma cena própria.
const REDRAWN := [
	Screen.PITS,
	Screen.HUB,
	Screen.GARAGE,
	Screen.SLOTS,
	Screen.RESULT,
	Screen.STANDINGS,
	Screen.RIVALS,
	Screen.REPLAY,
]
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
var replayed := ""  ## Estado repetido que acabou de terminar; vazio na campanha.
var picker: CarPicker
var garage: GarageMenu
var garage_view: GarageView
var cutscene: ChampionCutscene
var podium: PodiumCutscene  ## Só existe enquanto o pódio está na tela.
var travel: TravelCutscene
var new_car: NewCarCutscene  ## Só existe durante a entrega de um carro.
var campaign_end: CampaignEndCutscene  ## Só existe durante a cena.
var _new_slot := 0
var _from_pits := false  ## Os adversários foram abertos pelos boxes.
var _time := 0.0
var _screen_time := 0.0  ## Segundos desde a última troca de tela.
var _pano := Backdrop.new()
var _pano_key := ""
var _pano_clouds := SkyClouds.new()
var _pano_colors := {}
var _pano_scenery: Array = []  ## [tipo, x, base, k] do panorama.
var _track_path := PackedVector2Array()
var _pit_rects: Array[Rect2] = []  ## Botões dos boxes, em coordenadas do conteúdo.
var _content_offset := Vector2.ZERO  ## Deslocamento do conteúdo centrado na tela.


func _ready() -> void:
	InputSetup.configure(1)
	if not Session.in_championship():
		_go(Screen.SLOTS)
	elif not Session.last_result.is_empty():
		_go(Screen.RESULT)
	else:
		_go_hub_or_region_end()


func _exit_tree() -> void:
	TouchControls.tap_anywhere = false
	TouchControls.direct_touch = false


func _go(next: Screen) -> void:
	screen = next
	TouchControls.tap_anywhere = (
		next in [Screen.NEW_CAR, Screen.PODIUM, Screen.TRAVEL, Screen.CAMPAIGN_END, Screen.RIVALS]
	)
	TouchControls.direct_touch = next == Screen.GARAGE
	selected = 0
	_from_pits = false
	_screen_time = 0.0
	slot_new_game = false
	var song: String = SCREEN_SONGS.get(next, "garage")
	if not song.is_empty():
		Audio.play_music(song, next != Screen.CAMPAIGN_END)
	if next == Screen.CHAMPION:
		cutscene = ChampionCutscene.new(Session.career, Session.championship)
	elif next == Screen.TRAVEL:
		travel = TravelCutscene.new(region_name, Session.championship, Session.career)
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
	region_name = Championship.label_of(Session.current_region())
	region_place = c.player_region_place()
	region_qualified = c.is_qualified(Session.championship)
	replayed = String(Session.current_region().id) if Replay.active(c) else ""
	if region_qualified:
		podium = PodiumCutscene.new(c, Session.championship)
	elif replayed.is_empty():
		campaign_end = CampaignEndCutscene.new(c, Session.championship)
	Session.close_region()
	if region_qualified:
		_go(Screen.PODIUM)
	elif not replayed.is_empty():
		_go(Screen.REGION_END)
	else:
		_go(Screen.CAMPAIGN_END)


## Primeiro START mostra o fim da cena; o segundo segue para o fim de região.
func _advance_campaign_end() -> void:
	if not campaign_end.finished():
		campaign_end.skip()
		return
	campaign_end = null
	Audio.stop_sfx()
	_go(Screen.REGION_END)


## O mesmo para o pódio.
func _advance_podium() -> void:
	if not podium.finished():
		podium.skip()
		return
	podium = null
	_go(Screen.REGION_END)


func _process(delta: float) -> void:
	_time += delta
	_screen_time += delta
	if screen in REDRAWN:
		queue_redraw()
	if screen == Screen.GARAGE:
		garage_view.tick(delta)
	if screen == Screen.REGION_END:
		queue_redraw()
	if screen in [Screen.CAR, Screen.DEALER]:
		picker.tick(delta)
		queue_redraw()
	if screen == Screen.PODIUM:
		podium.tick(delta)
		queue_redraw()
	if screen == Screen.NEW_CAR:
		new_car.tick(delta)
		queue_redraw()
	if screen == Screen.CAMPAIGN_END:
		campaign_end.tick(delta)
		queue_redraw()
	if screen == Screen.CHAMPION:
		cutscene.tick(delta)
		queue_redraw()
	if screen == Screen.TRAVEL:
		travel.tick(delta)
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
	if event is InputEventMouse and screen in [Screen.PITS, Screen.GARAGE, Screen.REPLAY]:
		if _mouse(event):
			_mark_handled()
		return
	if screen == Screen.GARAGE:
		_garage_done(garage.handle(event, _wasd(event)))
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
		elif screen == Screen.RIVALS:
			selected = 1 - selected
		elif screen == Screen.REPLAY:
			var left := event.is_action_pressed("ui_left") or dir == Vector2i.LEFT
			selected = ReplayView.step(selected, Vector2i.LEFT if left else Vector2i.RIGHT)
	else:
		return
	_mark_handled()


## O Control recebe o mouse antes de _unhandled_input (mouse_filter STOP).
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse and _mouse(event):
		accept_event()


## Mouse nas telas que o aceitam. Devolve true se o evento foi usado.
func _mouse(event: InputEventMouse) -> bool:
	if screen in [Screen.PITS, Screen.REPLAY]:
		return _pit_mouse(event)
	var button := event as InputEventMouseButton
	if screen != Screen.GARAGE or button == null or not button.pressed:
		return false
	var at := button.position
	# O toque num botão da tela também chega como clique do mouse.
	var on_touch_button := TouchControls.shown and TouchControls.button_at(at) != ""
	if button.button_index != MOUSE_BUTTON_LEFT or on_touch_button:
		return false
	Audio.play("menu_move")
	_garage_done(garage_view.click(at - _content_offset))
	return true


## Direção de W/A/S/D num aperto de tecla (ZERO para o resto).
static func _wasd(event: InputEvent) -> Vector2i:
	if event is InputEventKey and event.pressed and not event.echo:
		return WASD.get(event.physical_keycode, Vector2i.ZERO)
	return Vector2i.ZERO


## Mouse nos boxes e na escolha do estado a repetir: passar por cima
## escolhe, clicar confirma. Devolve true se o evento caiu num botão.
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
	if screen == Screen.REPLAY:
		selected = ReplayView.step(selected, Vector2i(0, dir))
		return
	var count := 0
	match screen:
		Screen.SLOTS:
			count = CareerState.SLOT_COUNT + 1
		Screen.PITS:
			count = PIT_OPTIONS.size()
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
				if Session.career.champion:
					_go(Screen.REPLAY)  # A cena de campeão só passa na conquista.
				else:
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
				PIT_GARAGE:
					garage = GarageMenu.new(Session.catalog, Session.career, Session.championship)
					garage.tires_swapped = Session.tires_swapped
					garage_view = GarageView.new(garage)
					_go(Screen.GARAGE)
				PIT_DEALER:
					_open_dealer()
				PIT_RIVALS:
					_go(Screen.RIVALS)
					_from_pits = true
				PIT_REPLAY:
					_go(Screen.REPLAY)
				PIT_EXIT:
					_exit_to_menu()
		Screen.HUB:
			get_tree().change_scene_to_file(RACE)
		Screen.NEW_CAR:
			_advance_new_car()
		Screen.RESULT:
			Session.last_result = {}
			_go(Screen.STANDINGS)
		Screen.STANDINGS:
			_go_hub_or_region_end()
		Screen.PODIUM:
			_advance_podium()
		Screen.CAMPAIGN_END:
			_advance_campaign_end()
		Screen.REGION_END:
			if not replayed.is_empty():
				replayed = ""
				_go(Screen.REPLAY)
			elif region_qualified and not Session.career.champion:
				_go(Screen.TRAVEL)
			else:
				_go_hub_or_region_end()
		Screen.TRAVEL:
			if travel.finished():
				_go(Screen.RIVALS)
			else:
				travel.skip()
		Screen.RIVALS:
			_leave_rivals()
		Screen.CHAMPION:
			if cutscene.finished():
				_go(Screen.REPLAY)
			else:
				cutscene.skip()
		Screen.REPLAY:
			_confirm_replay()


## Estado vencido: começa a repetição. Botão de baixo: volta à campanha, aos
## boxes ou, com a campanha terminada, ao menu principal.
func _confirm_replay() -> void:
	var c := Session.career
	if selected < c.route.size():
		if Replay.start(c, Session.championship, c.route[selected]):
			_save_replay()
			_go(Screen.RIVALS)
		else:
			Audio.play("beep", 0.6)
	elif ReplayView.returns_to_campaign(c):
		Replay.stop(c)
		_save_replay()
		_go(Screen.PITS)
	else:
		_back()


func _save_replay() -> void:
	Session.last_result = {}
	Session.tires_swapped = false
	Session.career.save()


func _back() -> void:
	match screen:
		Screen.HUB:
			_go(Screen.PITS)
		Screen.PODIUM, Screen.TRAVEL, Screen.CAMPAIGN_END, Screen.RIVALS:
			_confirm()
		Screen.REPLAY:
			if Session.career.champion:
				_exit_to_menu()
			else:
				_go(Screen.PITS)
				selected = PIT_REPLAY
		Screen.SLOTS, Screen.PITS:
			_exit_to_menu()


func _car_input(event: InputEvent) -> void:
	match picker.handle(event):
		"done":
			Settings.manual_gearbox[0] = picker.manual
			Settings.save()
			Session.start_career(_new_slot, picker.car_id())
			_go(Screen.RIVALS)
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
	for id in picker.owned:
		picker.body_colors[id] = Dealer.car_color(Session.career, id)
		var parts := [Dealer.parts_of(Session.career, id), Session.catalog.full_level()]
		picker.parts[id] = Lang.t("PEÇAS %d/%d") % parts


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
			if bought and c.car_id == id:
				_deliver(id)
		"back":
			_go(Screen.PITS)
			selected = PIT_DEALER
	queue_redraw()


## Entrega do carro recém-comprado; no fim volta para a concessionária.
func _deliver(id: String) -> void:
	new_car = NewCarCutscene.new(id)
	_go(Screen.NEW_CAR)


## Primeiro START mostra o fim da cena; o segundo volta à concessionária.
func _advance_new_car() -> void:
	if not new_car.finished():
		new_car.skip()
		return
	new_car = null
	_go(Screen.DEALER)


## Aberta pelos boxes, a tela dos adversários volta para a mesma opção.
## Da primeira página (os da casa) segue antes para a dos rivais de fora.
func _leave_rivals() -> void:
	if selected == RivalsView.Page.HOME:
		selected = RivalsView.Page.GUESTS
		return
	var option := PIT_RIVALS if _from_pits else 0
	_go(Screen.PITS)
	selected = option


func _exit_to_menu() -> void:
	Session.quit_career()
	get_tree().change_scene_to_file(MAIN_MENU)


## Oficina: som, save ou saída conforme o que o comando fez.
func _garage_done(result: GarageMenu.Result) -> void:
	match result:
		GarageMenu.Result.BACK:
			_go(Screen.PITS)
			selected = PIT_GARAGE
		GarageMenu.Result.DONE:
			garage_view.work()
			Audio.play("coin")
			Session.career.save()
		GarageMenu.Result.SWAPPED:
			Session.tires_swapped = garage.tires_swapped
			garage_view.work()
			Audio.play("menu_ok")
		GarageMenu.Result.DENIED:
			garage_view.deny()
			Audio.play("beep", 0.6)
	queue_redraw()


# --- Desenho ---------------------------------------------------------------


func _draw() -> void:
	var full := get_viewport_rect().size
	if screen == Screen.REGION_END:
		_draw_map_backdrop(full)
	elif screen in LOT_FLOORS:
		MenuBackdrop.lot(self, full, _content_top(full) + LOT_FLOORS[screen])
	elif screen == Screen.GARAGE:
		Workshop.backdrop(self, full, _content_top(full))
	elif screen in [Screen.CAR, Screen.DEALER]:
		Showroom.backdrop(self, full, _content_top(full), _time)
	elif screen == Screen.NEW_CAR:
		new_car.draw_backdrop(self, full)
	elif screen == Screen.CAMPAIGN_END:
		campaign_end.draw_backdrop(self, full)
	elif screen == Screen.CHAMPION:
		cutscene.draw_backdrop(self, full)
	elif screen == Screen.PODIUM:
		podium.draw_backdrop(self, full)
	elif screen == Screen.TRAVEL:
		travel.draw_backdrop(self, full)
	else:
		MenuBackdrop.road(self, full, _time, full.x / 2, full.x / 2)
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
			garage_view.draw(self, size)
		Screen.DEALER:
			picker.draw(self, size, "CONCESSIONÁRIA")
		Screen.NEW_CAR:
			new_car.draw(self, size)
		Screen.RESULT:
			_draw_result(size)
		Screen.STANDINGS:
			StandingsView.draw(self, size, Session.career, Session.championship)
		Screen.RIVALS:
			var now := Rivals.conditions(
				Session.current_race(), Session.current_weather(), Session.current_period()
			)
			RivalsView.draw(self, size, Session.career, Session.championship, now, selected)
		Screen.PODIUM:
			podium.draw(self, size)
		Screen.CAMPAIGN_END:
			campaign_end.draw(self, size)
		Screen.REGION_END:
			_draw_region_end(size)
		Screen.TRAVEL:
			travel.draw(self, size)
		Screen.CHAMPION:
			cutscene.draw(self, size)
		Screen.REPLAY:
			_pit_rects = ReplayView.draw(self, size, Session.career, Session.championship, selected)
	UiKit.end_content(self)
	if screen == Screen.CHAMPION:
		cutscene.draw_front(self, full)
	elif screen == Screen.PODIUM:
		podium.draw_front(self, full)
	elif screen == Screen.NEW_CAR:
		new_car.draw_front(self, full)


func _draw_slots(size: Vector2) -> void:
	UiKit.logo(self, size.x / 2, 6, true)
	UiKit.plate(self, Vector2(size.x / 2, 49), "CAMPEONATO", 16, UiKit.Sign.BLUE)
	var champ := Session.championship
	for i in CareerState.SLOT_COUNT:
		var y := 68.0 + i * 37
		var sel := i == selected
		var rect := Rect2(34, y, size.x - 68, 30)
		var kind := UiKit.Sign.YELLOW if sel else UiKit.Sign.GREEN
		UiKit.board(self, rect, kind)
		var ink := UiKit.ink_on(kind)
		var save := CareerState.load_slot(i)
		var tx := rect.position.x + 12
		if save == null:
			UiKit.label(
				self, Vector2(tx, y + 19), Lang.t("SLOT %d  -  novo jogo") % (i + 1), 8, ink
			)
			continue
		champ.adopt_route(save)
		var region := Championship.label_of(champ.region(save.region_index))
		var info := (
			Lang.t("CAMPEÃO!")
			if save.champion
			else Lang.t("%s, corrida %d/4") % [region, mini(save.race_index + 1, 4)]
		)
		UiKit.label(self, Vector2(tx, y + 13), Lang.t("SLOT %d  %s") % [i + 1, info], 8, ink)
		UiKit.label(self, Vector2(tx, y + 24), money(save.money), 8, ink)
		if sel:
			var action := "< NOVO JOGO >" if slot_new_game else "< CONTINUAR >"
			UiKit.label(self, Vector2(rect.end.x - 12, y + 24), action, 8, ink, 1)
	var back := Rect2(size.x / 2 - 50, 184, 100, 14)
	UiKit.bar(self, back, "VOLTAR", selected == CareerState.SLOT_COUNT)
	UiKit.hint(self, Vector2(size.x / 2, size.y - 6), "Salva sozinho a cada corrida")


func _draw_hub(size: Vector2) -> void:
	var c := Session.career
	var champ := Session.championship
	var region := Session.current_region()
	var race := Session.current_race()
	# O panorama vai de ponta a ponta, também nas telas largas.
	draw_set_transform(Vector2(0, _content_offset.y))
	_draw_panorama(Rect2(0, 0, get_viewport_rect().size.x, 72))
	draw_set_transform(_content_offset)
	var region_label := Lang.t("ESTADO %d/%d") % [champ.stage_of(c) + 1, champ.region_count()]
	if Replay.active(c):
		region_label = Lang.t("REPETIÇÃO")
	PixelFont.draw_outlined(self, Vector2(6, 11), region_label, 8, UiKit.WHITE)
	PixelFont.draw_outlined(self, Vector2(size.x - 6, 11), money(c.money), 8, UiKit.GOOD, 1)
	var dmg := Lang.t("DANO %d%%") % roundi(c.damage * 100)
	PixelFont.draw_outlined(self, Vector2(size.x - 6, 22), dmg, 8, _damage_color(), 1)
	var left := floorf((size.x - 304.0) / 2.0)
	# Mapa da pista atual, numa placa cor de asfalto.
	var map_box := Rect2(left, 84, 106, 116)
	UiKit.panel(self, map_box, "PISTA", UiKit.Sign.ASPHALT)
	_draw_track_map(map_box.grow(-12))
	# Placa do lugar e dados da corrida.
	var box := Rect2(left + 116, 79, 188, 86)
	UiKit.board(self, box)
	HighwayShield.draw(self, box.position + Vector2(27, 24), String(region.id))
	var name_x := box.position.x + 54
	var state := Championship.label_of(region).to_upper()
	var big := UiKit.text_width(state, 16) <= box.end.x - name_x - 6
	UiKit.label(self, Vector2(name_x, 98), state, 16 if big else 8, TEXT)
	var race_label := "%d. %s" % [c.race_index + 1, String(race.name)]
	UiKit.label(self, Vector2(name_x, 111), race_label, 8, UiKit.YELLOW)
	var km := int(race.length) * Track.SEGMENT_LENGTH / 100000.0
	var course := "%d × %s km" % [int(race.laps), Lang.decimal(km)]
	var place := c.player_region_place()
	var pts := int(c.points.get(c.player_name, 0))
	var when := Session.current_period()
	var rows := [
		["VOLTAS", course],
		["HORÁRIO", DayTime.full_name(String(when.from), DayTime.darkness_of(when))],
		["PONTOS", "%s  %d pts" % [Lang.ordinal(place), pts] if pts > 0 else "-"],
		["LARGADA", Lang.ordinal(StartGrid.player_place(c))],
	]
	for i in rows.size():
		var y := 132.0 + i * 9
		UiKit.label(self, Vector2(box.position.x + 10, y), rows[i][0], 8, UiKit.MIST)
		UiKit.label(self, Vector2(box.end.x - 10, y), rows[i][1], 8, TEXT, 1)
	# Um traço por corrida do estado, como a faixa da pista.
	for i in champ.races_per_region():
		var color := UiKit.GREEN_DARK
		if i < c.race_index or (i == c.race_index and fmod(_time, 0.8) < 0.5):
			color = UiKit.YELLOW
		draw_rect(Rect2(name_x + i * 14, 116, 10, 3), color)
	# Clima e pneus.
	var weather := Session.current_weather()
	# O nome de um clima combinado ocupa as duas linhas da caixa.
	var joint := Lang.t(" e ")
	var words := Weather.display_name(weather).split(joint)
	var mixed := words.size() > 1
	_info_box(
		Rect2(left + 116, 171, 90, 30),
		words[0] if mixed else "CLIMA",
		"w_" + weather,
		joint.strip_edges() + " " + words[1] if mixed else words[0]
	)
	var rain := Session.uses_rain_tires()
	var tire_icon := "wet_tires" if rain else "dry_tires"
	var tire_title := "PNEUS" if Session.tires_swapped else "PNEUS AUTO"
	_info_box(Rect2(left + 210, 171, 94, 30), tire_title, tire_icon, "CHUVA" if rain else "SECO")
	var hint := "START / ENTER: correr   ESC: voltar aos boxes"
	UiKit.hint(self, Vector2(size.x / 2, size.y - 6), hint)


## Boxes: entre a classificação e a próxima corrida. À esquerda, a placa da
## próxima corrida (estado, clima e dano) sobre o carro do jogador; à direita,
## uma placa de destino para cada opção.
func _draw_pits(size: Vector2) -> void:
	var c := Session.career
	var region := Session.current_region()
	MenuBackdrop.title(self, "BOXES")
	UiKit.money_sign(self, size.x - 9, 7, money(c.money))
	var bar_x := size.x - PIT_BAR.x - 12
	var board := Rect2(9, 38, bar_x - 9 - 14, 84)
	var middle := board.get_center().x
	MenuBackdrop.parking(self, middle - 56, middle + 56, LOT_FLOORS[Screen.PITS] + 4, 206)
	for x: float in [board.position.x + 14, board.end.x - 18]:
		MenuBackdrop.post(self, x, board.end.y - 4, LOT_FLOORS[Screen.PITS])
	UiKit.board(self, board)
	HighwayShield.draw(self, board.position + Vector2(27, 25), String(region.id))
	var x := board.position.x + 53
	# Na tela 4:3 a placa é estreita: o nome comprido dá lugar à sigla.
	var state := Championship.label_of(region)
	if UiKit.text_width(state, 8) > board.end.x - x - 6:
		state = String(region.id).to_upper()
	UiKit.label(self, Vector2(x, 55), state, 8, UiKit.MIST)
	UiKit.label(self, Vector2(x, 67), String(Session.current_race().name), 8, TEXT)
	var races := Session.championship.races_per_region()
	var stage := Lang.t("Corrida %d/%d") % [c.race_index + 1, races]
	UiKit.label(self, Vector2(x, 79), stage, 8, UiKit.YELLOW)
	draw_rect(Rect2(board.position.x + 9, 88, board.size.x - 18, 1), TEXT)
	var weather := Session.current_weather()
	# O nome de um clima combinado não cabe ao lado do rótulo.
	var rows := [
		["CLIMA" if Weather.parts(weather).size() == 1 else "", Weather.display_name(weather)],
		["DANO", "%d%%" % roundi(c.damage * 100)]
	]
	for i in rows.size():
		var y := 101.0 + i * 12
		UiKit.label(self, Vector2(board.position.x + 10, y), rows[i][0], 8, UiKit.MIST)
		UiKit.label(self, Vector2(board.end.x - 10, y), rows[i][1], 8, TEXT, 1)
	CarSprite.draw(
		self, middle, 196, 1.1, Dealer.car_color(c), 0.0, false, -1.0, Cars.model_of(c.car_id)
	)
	_pit_rects.clear()
	var last := PIT_TOP + PIT_OPTIONS.size() * PIT_STEP
	for post_x: float in [bar_x + 18, bar_x + PIT_BAR.x - 22]:
		MenuBackdrop.post(self, post_x, PIT_TOP + 8, last + 6)
	for i in PIT_OPTIONS.size():
		var rect := Rect2(Vector2(bar_x, PIT_TOP + i * PIT_STEP), PIT_BAR)
		_pit_rects.append(rect)
		UiKit.bar(self, rect, PIT_OPTIONS[i], i == selected, true, PIT_ARROWS[i])
	var hint := "↑↓ escolhe   ENTER confirma"
	UiKit.hint(self, Vector2(size.x / 2, size.y - 6), hint)


## Caixa com título, ícone 24x24 e legenda.
func _info_box(rect: Rect2, title: String, icon_id: String, caption: String) -> void:
	UiKit.board(self, rect)
	UiKit.icon(self, icon_id, rect.position + Vector2(5, 3))
	UiKit.label(self, rect.position + Vector2(32, 13), title, 8, UiKit.MIST)
	UiKit.label(self, rect.position + Vector2(32, 24), caption, 8, TEXT)


## Panorama da região: céu e serras da paleta do tema e do clima previsto,
## com objetos de cenário do tema em duas fileiras.
func _draw_panorama(rect: Rect2) -> void:
	var c := Session.career
	var key := "%d-%d-%d" % [c.region_index, c.race_index, int(rect.size.x)]
	if key != _pano_key:
		_build_panorama(rect, key)
	var ground_y := rect.end.y - 16
	draw_texture(_pano.sky, rect.position)
	var shift := _time * 4.0
	var cover := float(Weather.get_weather(Session.current_weather()).get("clouds", 0.0))
	var sky := Vector2(rect.size.x, ground_y - rect.position.y)
	_pano_clouds.draw(self, rect.position, sky, cover, _pano_colors, shift, _time)
	Backdrop.draw_layer(self, _pano.far, ground_y, shift * 0.5, rect.size.x)
	Backdrop.draw_layer(self, _pano.near, ground_y, shift, rect.size.x)
	var grass: Color = _pano_scenery[0] if not _pano_scenery.is_empty() else UiKit.GREEN
	draw_rect(Rect2(rect.position.x, ground_y, rect.size.x, rect.end.y - ground_y), grass)
	draw_rect(Rect2(rect.position.x, ground_y + 6, rect.size.x, 3), Color("55565e"))
	for i in range(1, _pano_scenery.size()):
		var obj: Array = _pano_scenery[i]
		var x := fposmod(float(obj[1]) - shift * float(obj[3]) * 120.0, rect.size.x + 60.0) - 30.0
		SceneryCatalog.draw(self, obj[0], x, obj[2], obj[3])
	Tint.reset()
	draw_rect(Rect2(rect.position.x, rect.end.y, rect.size.x, 2), UiKit.INK)
	draw_rect(Rect2(rect.position.x, rect.end.y - 1, rect.size.x, 1), UiKit.YELLOW)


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
	_pano_colors = palette
	_pano_clouds.sow(hash(key))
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
	draw_rect(Rect2(pts[0] - Vector2(2, 1), Vector2(4, 2)), UiKit.YELLOW)
	var idx := int(_time * 40.0) % (pts.size() - 1)
	draw_rect(Rect2(pts[idx] - Vector2(2, 2), Vector2(5, 5)), UiKit.INK)
	draw_rect(Rect2(pts[idx] - Vector2(1, 1), Vector2(3, 3)), UiKit.ACCENT)


func _draw_result(size: Vector2) -> void:
	var r := Session.last_result
	var c := Session.career
	var race := Session.championship.race(c.region_index, c.race_index - 1)
	var place := int(r.get("place", 0))
	var points := int(r.get("points", 0))
	var cx := size.x / 2
	var region := Session.championship.region(c.region_index)
	var top := Rect2(Vector2(cx - RESULT_SIGN.x / 2.0, 36), RESULT_SIGN)
	for x: float in [top.position.x + 24, top.end.x - 32]:
		MenuBackdrop.post(self, x, top.end.y - 6, 190, 8)
	UiKit.board(self, top)
	HighwayShield.draw(self, top.position + Vector2(28, 25), String(region.id))
	UiKit.label(self, top.position + Vector2(56, 20), String(race.name).to_upper(), 16, TEXT)
	UiKit.label(self, top.position + Vector2(56, 34), Championship.label_of(region), 8, UiKit.MIST)
	draw_rect(Rect2(top.position + Vector2(9, 48), Vector2(top.size.x - 18, 1)), TEXT)
	var line := top.position.y + 65
	var pos_text := RaceOverlay.ordinal(place) if place > 0 else "-"
	var pts := Lang.t("%d PONTO") % points if points == 1 else Lang.t("%d PONTOS") % points
	UiKit.label(self, Vector2(top.position.x + 13, line), pos_text, 16, UiKit.YELLOW)
	UiKit.label(self, Vector2(cx, line), pts, 16, TEXT, 0)
	var prize := money(int(r.get("prize", 0)))
	UiKit.label(self, Vector2(top.end.x - 13, line), prize, 16, TEXT, 1)

	var qualified := c.is_qualified(Session.championship)
	var kind := UiKit.Sign.YELLOW if qualified else UiKit.Sign.RED
	UiKit.plate(self, Vector2(cx, 132), result_status(), 16, kind)
	var bonus := int(r.get("bonus", 0))
	var balance := Lang.t("Saldo: %s") % money(c.money)
	if bonus > 0:
		balance = Lang.t("Moedas da pista: +%s   %s") % [money(bonus), balance]
	UiKit.plate(self, Vector2(cx, 157), balance, 8, UiKit.Sign.BLUE)
	var fine := int(r.get("fine", 0))
	if fine > 0:
		var text := Lang.t("Multa por atropelamento: %s") % money(-fine)
		UiKit.plate(self, Vector2(cx, 179), text, 8, UiKit.Sign.RED)
	UiKit.hint(self, Vector2(cx, size.y - 6), "START / ENTER: continuar")


## Frase da faixa de baixo: na última corrida da região diz se classificou;
## antes disso, se a posição atual na região já classificaria.
func result_status() -> String:
	var c := Session.career
	var champ := Session.championship
	var qualified := c.is_qualified(champ)
	if c.is_region_complete(champ):
		return "VOCÊ SE CLASSIFICOU" if qualified else "NÃO SE CLASSIFICOU"
	return "VOCÊ ESTÁ CLASSIFICADO" if qualified else "FORA DA CLASSIFICAÇÃO"


func _draw_region_end(size: Vector2) -> void:
	var c := Session.career
	var lines: Array[String] = [Lang.t("%s lugar - %s") % [Lang.ordinal(region_place), region_name]]
	var top := Session.championship.qualify_position()
	if not replayed.is_empty():
		if not region_qualified:
			lines.append(Lang.t("Precisa ficar entre os %d primeiros.") % top)
		lines.append("Dinheiro e upgrades mantidos.")
	elif not region_qualified:
		lines.append(Lang.t("Precisa ficar entre os %d primeiros.") % top)
		lines.append("Voltando ao início do estado, com o")
		lines.append("dinheiro e os upgrades de antes.")
	elif not c.champion:
		lines.append(Lang.t("Próximo estado: %s") % Championship.label_of(Session.current_region()))
		lines.append("Checkpoint salvo.")
	var cx := size.x / 2
	var box := Rect2(cx - 120, 24, 240, 26 + lines.size() * 13)
	UiKit.board(self, box, UiKit.Sign.GREEN if region_qualified else UiKit.Sign.ASPHALT)
	var title := "CLASSIFICADO!" if region_qualified else "NÃO CLASSIFICOU"
	var kind := UiKit.Sign.YELLOW if region_qualified else UiKit.Sign.RED
	UiKit.plate(self, Vector2(cx, 26), title, 16, kind)
	for i in lines.size():
		var color := TEXT if i == 0 else UiKit.MIST
		if region_qualified and i == 1:
			color = UiKit.YELLOW
		UiKit.label(self, Vector2(cx, 52 + i * 13), lines[i], 8, color, 0)
	UiKit.hint(self, Vector2(cx, size.y - 6), "START / ENTER: continuar")


## Fundo do fim de região: mapa do Brasil com a câmera no estado disputado.
## Ele e os anteriores ficam dourados se o jogador se classificou.
func _draw_map_backdrop(full: Vector2) -> void:
	var c := Session.career
	var here := Session.championship.stage_of(c)
	if region_qualified and not c.champion:
		here -= 1
	var done := c.route.slice(0, here + (1 if region_qualified else 0))
	var id := c.route[here]
	if not replayed.is_empty():
		done = Replay.states(c, Session.championship)
		id = replayed
	BrazilMap.draw(self, full, BrazilMap.center(id), done, id, _screen_time)
	var dark := 1.0 - clampf(_screen_time / MAP_FADE, 0.0, 1.0)
	if dark > 0.0:
		draw_rect(Rect2(Vector2.ZERO, full), Color(UiKit.INK, dark))


# --- Utilidades -------------------------------------------------------------


static func money(value: int) -> String:
	return CarPicker.money(value)


func _damage_color() -> Color:
	var damage := Session.career.damage
	return UiKit.GOOD if damage < 0.05 else (UiKit.YELLOW if damage < 0.5 else UiKit.BAD)


## Topo do conteúdo de altura base, centrado na tela.
static func _content_top(full: Vector2) -> float:
	return Display.center_offset(full, Display.BASE).y


## A cena pode ter saído da árvore (troca de cena) durante o tratamento.
func _mark_handled() -> void:
	if is_inside_tree():
		get_viewport().set_input_as_handled()
