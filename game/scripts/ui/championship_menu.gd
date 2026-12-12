extends Control
## Telas do campeonato entre as corridas: slots, região, oficina, resultado,
## classificação, fim de região e campeão.
##
## Cima/baixo escolhe, esquerda/direita alterna, Enter/Start/A confirma e
## Esc/B volta. Todo o estado fica em `Session.career`; esta tela só mostra e
## chama as regras.

enum Screen { SLOTS, CAR, HUB, GARAGE, RESULT, STANDINGS, REGION_END, CHAMPION }

const RACE := "res://scenes/race.tscn"
const MAIN_MENU := "res://scenes/main_menu.tscn"
const BG := Color("14213d")
const PANEL := Color(0, 0, 0, 0.35)
const TEXT := Color("ffffff")
const DIM := Color(1, 1, 1, 0.55)
const ACCENT := Color("ffb000")
const GOOD := Color("7ee081")
const BAD := Color("ff6b6b")
const HUB_OPTIONS: Array[String] = ["CORRER", "PNEUS", "OFICINA", "SAIR"]

var screen := Screen.SLOTS
var selected := 0
var slot_new_game := false  ## No slot com save: false = continuar, true = novo.
var region_qualified := false
var region_place := 0
var region_name := ""
var picker: CarPicker
var _new_slot := 0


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
	slot_new_game = false
	queue_redraw()


func _go_hub_or_region_end() -> void:
	var c := Session.career
	if c.champion:
		_go(Screen.CHAMPION)
	elif c.is_region_complete(Session.championship):
		_close_region()
	else:
		_go(Screen.HUB)


## Calcula a classificação final, depois avança ou volta ao checkpoint (e salva).
func _close_region() -> void:
	var c := Session.career
	region_name = String(Session.current_region().name)
	region_place = c.player_region_place()
	region_qualified = c.is_qualified(Session.championship)
	Session.close_region()
	_go(Screen.REGION_END)


func _process(delta: float) -> void:
	if screen == Screen.CAR:
		picker.tick(delta)
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo():
		Audio.menu_sound(event)
	if screen == Screen.CAR:
		_car_input(event)
		_mark_handled()
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_start"):
		_confirm()
	elif event.is_action_pressed("ui_cancel"):
		_back()
	elif event.is_action_pressed("ui_up"):
		_move(-1)
	elif event.is_action_pressed("ui_down"):
		_move(1)
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		if screen == Screen.SLOTS and selected < CareerState.SLOT_COUNT:
			slot_new_game = not slot_new_game
			queue_redraw()
		elif screen == Screen.HUB and selected == 1:
			_toggle_tires()
	else:
		return
	_mark_handled()


func _move(dir: int) -> void:
	var count := 0
	match screen:
		Screen.SLOTS:
			count = CareerState.SLOT_COUNT + 1
		Screen.HUB:
			count = HUB_OPTIONS.size()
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
				_go(Screen.CAR)
		Screen.HUB:
			match selected:
				0:
					get_tree().change_scene_to_file(RACE)
				1:
					_toggle_tires()
				2:
					_go(Screen.GARAGE)
				3:
					_back()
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
			_go(Screen.HUB)
			selected = 2
		Screen.SLOTS, Screen.HUB:
			_exit_to_menu()


func _car_input(event: InputEvent) -> void:
	match picker.handle(event):
		"done":
			Settings.manual_gearbox[0] = picker.manual
			Settings.save()
			Session.start_career(_new_slot, picker.car_id())
			_go(Screen.HUB)
		"back":
			_go(Screen.SLOTS)
			selected = _new_slot
		_:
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
	var size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	match screen:
		Screen.SLOTS:
			_draw_slots(size)
		Screen.CAR:
			picker.draw(self, size, "NOVO CAMPEONATO - ESCOLHA O CARRO")
		Screen.HUB:
			_draw_hub(size)
		Screen.GARAGE:
			_draw_garage(size)
		Screen.RESULT:
			_draw_result(size)
		Screen.STANDINGS:
			_draw_standings(size)
		Screen.REGION_END:
			_draw_region_end(size)
		Screen.CHAMPION:
			_draw_champion(size)


func _draw_slots(size: Vector2) -> void:
	_center(Vector2(size.x / 2, 30), "CAMPEONATO", 18, ACCENT)
	_center(Vector2(size.x / 2, 46), "Escolha um slot de salvamento", 8, DIM)
	var champ := Session.championship
	for i in CareerState.SLOT_COUNT:
		var y := 72.0 + i * 30
		var sel := i == selected
		draw_rect(Rect2(30, y - 11, size.x - 60, 26), PANEL if not sel else Color(1, 1, 1, 0.12))
		var color := ACCENT if sel else TEXT
		var save := CareerState.load_slot(i)
		if save == null:
			_text(Vector2(38, y), "SLOT %d  -  novo jogo" % (i + 1), 9, color)
			continue
		var region: String = champ.region(save.region_index).name
		var info := (
			"CAMPEÃO!"
			if save.champion
			else "%s, corrida %d/4" % [region, mini(save.race_index + 1, 4)]
		)
		_text(Vector2(38, y), "SLOT %d  %s" % [i + 1, info], 9, color)
		var action := "< NOVO JOGO >" if slot_new_game and sel else "< CONTINUAR >"
		_text(Vector2(38, y + 11), money(save.money), 8, DIM)
		if sel:
			_text(Vector2(size.x - 110, y + 11), action, 8, ACCENT)
	var back_color := ACCENT if selected == CareerState.SLOT_COUNT else DIM
	_center(Vector2(size.x / 2, 172), "VOLTAR", 9, back_color)
	_center(Vector2(size.x / 2, size.y - 8), "Salva sozinho a cada corrida", 7, DIM)


func _draw_hub(size: Vector2) -> void:
	var c := Session.career
	var champ := Session.championship
	var region := Session.current_region()
	_text(Vector2(10, 18), "REGIÃO %d/%d" % [c.region_index + 1, champ.region_count()], 8, DIM)
	_text(Vector2(10, 34), String(region.name).to_upper(), 16, ACCENT)
	_text(Vector2(size.x - 90, 18), money(c.money), 10, GOOD)
	_text(Vector2(size.x - 90, 30), "Dano %d%%" % roundi(c.damage * 100), 8, _damage_color())
	draw_rect(Rect2(10, 44, 170, 74), PANEL)
	for i in champ.races_per_region():
		var r := champ.race(c.region_index, i)
		var y := 58.0 + i * 16
		var color := TEXT
		var mark := "  "
		if i < c.race_index:
			color = DIM
			mark = "✓ "
		elif i == c.race_index:
			color = ACCENT
			mark = "> "
		_text(Vector2(16, y), "%s%d. %s" % [mark, i + 1, r.name], 9, color)
		_text(Vector2(132, y), "%d voltas" % int(r.laps), 7, color if i == c.race_index else DIM)
	# Pontos da região até agora.
	draw_rect(Rect2(188, 44, size.x - 198, 74), PANEL)
	_text(Vector2(194, 56), "PONTOS", 8, DIM)
	var rows := c.region_standings()
	if rows.is_empty():
		_text(Vector2(194, 72), "Nenhuma corrida", 8, DIM)
		_text(Vector2(194, 84), "ainda", 8, DIM)
	for i in mini(4, rows.size()):
		var row: Array = rows[i]
		var color := ACCENT if row[0] == c.player_name else TEXT
		_text(Vector2(194, 70 + i * 11), "%d. %s" % [i + 1, _short(row[0])], 8, color)
		_text(Vector2(size.x - 28, 70 + i * 11), str(row[1]), 8, color)
	if not rows.is_empty() and c.player_region_place() > 4:
		var place := c.player_region_place()
		_text(Vector2(194, 114), "%d. %s" % [place, c.player_name], 8, ACCENT)
		_text(Vector2(size.x - 28, 114), str(c.points.get(c.player_name, 0)), 8, ACCENT)
	var weather := Session.current_weather()
	var forecast := "PREVISÃO: %s" % Weather.display_name(weather).to_upper()
	_weather_icon(Vector2(size.x / 2 - 68, 127), weather)
	_text(Vector2(size.x / 2 - 48, 134), forecast, 10, TEXT)
	for i in HUB_OPTIONS.size():
		var sel := i == selected
		var option := HUB_OPTIONS[i]
		if i == 1:
			option = "PNEUS: %s" % ("CHUVA" if Session.rain_tires else "SECO")
		var label := ("> %s <" if sel else "%s") % option
		_center(Vector2(size.x / 2, 152 + i * 15), label, 11, ACCENT if sel else DIM)
	var top := champ.qualify_position()
	_center(Vector2(size.x / 2, size.y - 4), "Termine a região entre os %d primeiros" % top, 7, DIM)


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
	_text(Vector2(10, 22), "OFICINA", 16, ACCENT)
	_text(Vector2(size.x - 90, 22), money(c.money), 10, GOOD)
	var y := 46.0
	for i in cat.categories.size():
		var entry: Dictionary = cat.categories[i]
		var id := String(entry.id)
		var level := c.upgrade_level(id)
		var top := cat.max_level(id)
		var sel := i == selected
		if sel:
			draw_rect(Rect2(8, y - 10, size.x - 16, 14), Color(1, 1, 1, 0.12))
		_text(Vector2(14, y), String(entry.name), 9, ACCENT if sel else TEXT)
		for k in top:
			var box := Rect2(120 + k * 12, y - 8, 9, 9)
			draw_rect(box, ACCENT if k < level else Color(1, 1, 1, 0.2))
		var price := cat.next_price(id, level)
		var label := "MÁX" if price < 0 else money(price)
		var color := DIM if price < 0 else (GOOD if price <= c.money else BAD)
		_text(Vector2(size.x - 70, y), label, 9, color)
		y += 16
	var repair_sel := selected == cat.categories.size()
	if repair_sel:
		draw_rect(Rect2(8, y - 10, size.x - 16, 14), Color(1, 1, 1, 0.12))
	_text(
		Vector2(14, y),
		"Reparo (dano %d%%)" % roundi(c.damage * 100),
		9,
		ACCENT if repair_sel else TEXT
	)
	var cost := c.repair_cost(Session.championship)
	_text(Vector2(size.x - 70, y), "-" if cost == 0 else money(cost), 9, _damage_color())
	y += 20
	var back_sel := selected == cat.categories.size() + 1
	_center(Vector2(size.x / 2, y), "VOLTAR", 10, ACCENT if back_sel else DIM)
	_center(Vector2(size.x / 2, size.y - 8), _garage_hint(), 7, DIM)


func _garage_hint() -> String:
	var cats := Session.catalog.categories
	if selected >= cats.size():
		return "Dano reduz a velocidade máxima. Sem dinheiro, conserta o que der."
	var hints := {
		"engine": "Mais velocidade máxima e aceleração",
		"gearbox": "Aceleração mais forte",
		"dry_tires": "Segura melhor nas curvas no seco",
		"wet_tires": "Segura melhor na chuva e na neve",
		"nitro": "Mais cargas de nitro por corrida",
		"body": "Recebe menos dano nas batidas",
	}
	return hints.get(String(cats[selected].id), "")


func _draw_result(size: Vector2) -> void:
	var r := Session.last_result
	var c := Session.career
	var race := Session.championship.race(c.region_index, c.race_index - 1)
	_center(Vector2(size.x / 2, 34), String(race.name).to_upper(), 12, DIM)
	var place := int(r.get("place", 0))
	_center(Vector2(size.x / 2, 80), "%dº LUGAR" % place, 28, ACCENT if place <= 3 else TEXT)
	_center(Vector2(size.x / 2, 112), "+%d pontos" % int(r.get("points", 0)), 12, TEXT)
	_center(Vector2(size.x / 2, 132), "+%s de prêmio" % money(int(r.get("prize", 0))), 12, GOOD)
	_center(Vector2(size.x / 2, 160), "Saldo: %s" % money(c.money), 9, DIM)
	_center(Vector2(size.x / 2, size.y - 10), "START / ENTER: continuar", 8, ACCENT)


func _draw_standings(size: Vector2) -> void:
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
		_center(Vector2(size.x / 2, 60), "CLASSIFICADO!", 22, GOOD)
		_center(Vector2(size.x / 2, 84), "%dº lugar em %s" % [region_place, region_name], 10, TEXT)
		if not c.champion:
			var next := String(Session.current_region().name)
			_center(Vector2(size.x / 2, 116), "Próxima região: %s" % next, 11, ACCENT)
			_center(Vector2(size.x / 2, 134), "Checkpoint salvo.", 8, DIM)
	else:
		_center(Vector2(size.x / 2, 60), "NÃO CLASSIFICOU", 20, BAD)
		_center(Vector2(size.x / 2, 84), "%dº lugar em %s" % [region_place, region_name], 10, TEXT)
		_center(
			Vector2(size.x / 2, 112),
			"Precisa ficar entre os %d primeiros." % Session.championship.qualify_position(),
			9,
			TEXT
		)
		_center(Vector2(size.x / 2, 130), "Voltando ao checkpoint: início da região,", 8, DIM)
		_center(Vector2(size.x / 2, 142), "com o dinheiro e os upgrades de antes.", 8, DIM)
	_center(Vector2(size.x / 2, size.y - 10), "START / ENTER: continuar", 8, ACCENT)


func _draw_champion(size: Vector2) -> void:
	var c := Session.career
	_center(Vector2(size.x / 2, 70), "CAMPEÃO MUNDIAL!", 22, ACCENT)
	_center(Vector2(size.x / 2, 100), "Você venceu as 16 regiões.", 10, TEXT)
	_center(Vector2(size.x / 2, 124), "Saldo final: %s" % money(c.money), 10, GOOD)
	_center(Vector2(size.x / 2, size.y - 10), "START / ENTER: voltar ao menu", 8, ACCENT)


# --- Utilidades -------------------------------------------------------------


static func money(value: int) -> String:
	var digits := str(absi(value))
	var out := ""
	while digits.length() > 3:
		out = "." + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return ("-$" if value < 0 else "$") + digits + out


func _damage_color() -> Color:
	var d := Session.career.damage
	return GOOD if d < 0.05 else (ACCENT if d < 0.5 else BAD)


func _short(name: String) -> String:
	return name if name.length() <= 12 else name.left(11) + "."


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
