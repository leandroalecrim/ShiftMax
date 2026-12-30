extends TestCase

const SettingsScript := preload("res://scripts/ui/settings.gd")
const SessionScript := preload("res://scripts/championship/session.gd")


func test_cars_have_distinct_profiles() -> void:
	var ids := Cars.ids()
	assert_true(ids.size() >= 3, "pelo menos 3 carros")
	assert_eq(Cars.get_car("nao-existe").id, ids[0])
	var a := CarPhysics.new()
	var b := CarPhysics.new()
	Cars.apply(a, "trovao")
	Cars.apply(b, "faisca")
	assert_true(a.power > b.power, "Trovão é mais veloz")
	assert_true(b.accel_mult > a.accel_mult, "Faísca acelera mais")
	assert_true(b.grip > a.grip, "Faísca segura mais")


func test_car_stacks_with_upgrades() -> void:
	var c := Championship.load_file()
	var catalog := Upgrades.load_file()
	var s := CareerState.new_career(c, 0, "trovao")
	s.upgrades["engine"] = 1
	var car := CarPhysics.new()
	s.apply_to_car(catalog, car)
	assert_near(car.power, catalog.value("engine", 1) * float(Cars.get_car("trovao").top))


func test_career_keeps_car_in_save() -> void:
	var c := Championship.load_file()
	var s := CareerState.new_career(c, 0, "faisca")
	var copy := CareerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_eq(copy.car_id, "faisca")
	copy.restore_checkpoint()
	assert_eq(copy.car_id, "faisca")


func test_so_o_carro_inicial_vem_liberado() -> void:
	assert_eq(Cars.DEFAULT_ID, "brasa")
	assert_eq(Cars.price_of(Cars.DEFAULT_ID), 0)
	for id in Cars.ids():
		if id != Cars.DEFAULT_ID:
			assert_true(Cars.price_of(id) > 0, "carro sem preço: " + id)
	var s := CareerState.new_career(Championship.load_file(), 0)
	assert_eq(s.car_id, Cars.DEFAULT_ID)
	assert_eq(s.owned_cars, [Cars.DEFAULT_ID] as Array[String])


func test_compra_de_carro_na_concessionaria() -> void:
	var s := CareerState.new_career(Championship.load_file(), 0)
	var price := Cars.price_of("vento")
	s.money = price - 1
	assert_true(not Dealer.take_car(s, "vento"), "comprou sem dinheiro")
	assert_eq(s.car_id, Cars.DEFAULT_ID)
	s.money = price + 10
	assert_true(Dealer.take_car(s, "vento"))
	assert_eq(s.money, 10)
	assert_eq(s.car_id, "vento")
	assert_true(Dealer.take_car(s, Cars.DEFAULT_ID))
	assert_true(Dealer.take_car(s, "vento"), "voltar a um carro comprado é de graça")
	assert_eq(s.money, 10)
	var copy := CareerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_true("vento" in copy.owned_cars)


func test_carro_novo_vem_sem_custo_de_reparo() -> void:
	var champ := Championship.load_file()
	var s := CareerState.new_career(champ, 0)
	s.damage = 0.6
	assert_true(not Dealer.take_car(s, "vento"), "sem dinheiro")
	assert_near(s.damage, 0.6)
	s.money = Cars.price_of("vento")
	assert_true(Dealer.take_car(s, "vento"))
	assert_eq(s.repair_cost(champ), 0, "o carro novo não tem o que reparar")
	s.damage = 0.2
	var copy := CareerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_true(Dealer.take_car(copy, Cars.DEFAULT_ID))
	assert_near(copy.damage, 0.6, 0.001, "o antigo guarda o dano, também no save")
	assert_true(Dealer.take_car(copy, Cars.DEFAULT_ID), "escolher o carro em uso")
	assert_near(copy.damage, 0.6, 0.001)
	assert_true(Dealer.take_car(copy, "vento"))
	assert_near(copy.damage, 0.2, 0.001)


func test_save_antigo_mantem_o_carro_escolhido() -> void:
	var s := CareerState.from_dict({"car_id": "trovao", "money": 100})
	assert_eq(s.car_id, "trovao")
	assert_true("trovao" in s.owned_cars)
	assert_true(not "faisca" in s.owned_cars)


func test_settings_roundtrip() -> void:
	var settings = SettingsScript.new()
	settings.music_volume = 0.3
	settings.manual_gearbox[0] = true
	settings.rumble = false
	var other = SettingsScript.new()
	other.from_dict(JSON.parse_string(JSON.stringify(settings.to_dict())))
	assert_near(other.music_volume, 0.3)
	assert_eq(other.manual_gearbox[0], true)
	assert_eq(other.rumble, false)
	assert_eq(other.gearbox_mode(1), Gearbox.Mode.MANUAL)
	assert_eq(other.gearbox_mode(2), Gearbox.Mode.AUTO)
	settings.free()
	other.free()


func test_quick_race_lists_test_track_and_all_championship_races() -> void:
	var session = SessionScript.new()
	session._ready()
	assert_eq(session.quick_track_count(), 65)
	assert_eq(session.quick_track_label(0), "Circuito de Teste")
	assert_eq(session.quick_track_label(1), "Bahia (BA) - Salvador")
	assert_eq(session.quick_track_ref(64), [15, 3] as Array[int])
	session.quick_track = 5
	assert_true(session.quick_build_track().segments.size() > 100)
	session.quick_weather = "fog"
	assert_eq(session.quick_resolve_weather(), "fog")
	session.free()


func test_settings_keep_bindings() -> void:
	var settings = SettingsScript.new()
	settings.key_bindings["1"]["nitro"] = KEY_N
	settings.pad_bindings["2"]["brake"] = JOY_BUTTON_Y
	var other = SettingsScript.new()
	other.from_dict(JSON.parse_string(JSON.stringify(settings.to_dict())))
	assert_eq(other.key_bindings["1"]["nitro"], KEY_N)
	assert_eq(other.pad_bindings["2"]["brake"], JOY_BUTTON_Y)
	other.from_dict({"key_bindings": "lixo"})
	assert_true(other.key_bindings["1"].is_empty(), "dado inválido vira padrão")
	settings.free()
	other.free()


func _press(menu: GarageMenu, action: String) -> GarageMenu.Result:
	if not InputMap.has_action("ui_start"):
		InputMap.add_action("ui_start")
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	return menu.handle(ev)


func _garage(money := 0) -> GarageMenu:
	var champ := Championship.load_file()
	var career := CareerState.new_career(champ, 0)
	career.money = money
	return GarageMenu.new(Upgrades.load_file(), career, champ)


func test_oficina_compra_direto_da_lista() -> void:
	var menu := _garage(20000)
	assert_eq(menu.row_id(), GarageMenu.REPAIR, "começa no reparo")
	assert_eq(_press(menu, "ui_accept"), GarageMenu.Result.DENIED, "carro inteiro")
	menu.select(menu.rows.find("engine"))
	assert_eq(menu.row_id(), "engine")
	assert_eq(menu.action(), ["COMPRAR $20.000", true])
	assert_eq(_press(menu, "ui_accept"), GarageMenu.Result.DONE)
	assert_eq(menu.career.upgrade_level("engine"), 1)
	assert_eq(menu.career.money, 0)
	assert_eq(menu.action(), ["FALTAM $40.000", false])
	assert_eq(_press(menu, "ui_accept"), GarageMenu.Result.DENIED)
	assert_eq(menu.career.upgrade_level("engine"), 1)
	menu.career.upgrades["engine"] = 3
	menu.career.money = 999999
	assert_eq(menu.action(), ["NO MÁXIMO", false])
	assert_eq(_press(menu, "ui_accept"), GarageMenu.Result.DENIED)
	assert_eq(menu.career.money, 999999)


func test_oficina_lista_da_a_volta_e_sai() -> void:
	var menu := _garage()
	_press(menu, "ui_up")
	assert_eq(menu.row_id(), GarageMenu.BACK, "de cima vai para o fim")
	assert_eq(_press(menu, "ui_accept"), GarageMenu.Result.BACK)
	_press(menu, "ui_down")
	assert_eq(menu.row_id(), GarageMenu.REPAIR)
	assert_eq(_press(menu, "ui_cancel"), GarageMenu.Result.BACK)
	menu.handle(InputEventKey.new(), Vector2i.DOWN)
	assert_eq(menu.row_id(), GarageMenu.TIRES, "WASD também anda")


func test_oficina_troca_o_pneu_de_graca() -> void:
	var menu := _garage()
	menu.select(menu.rows.find(GarageMenu.TIRES))
	var automatic := menu.rain_tires()
	assert_eq(automatic, Weather.is_wet(menu.weather()), "começa no pneu do clima")
	assert_eq(_press(menu, "ui_accept"), GarageMenu.Result.SWAPPED)
	assert_true(menu.tires_swapped and menu.rain_tires() != automatic)
	assert_eq(_press(menu, "ui_left"), GarageMenu.Result.SWAPPED, "esquerda também troca")
	assert_eq(menu.rain_tires(), automatic)
	assert_eq(menu.career.money, 0)
	assert_true(menu.change_odds() >= 0.0 and menu.change_odds() <= 1.0)


func test_oficina_conserta_o_que_o_dinheiro_paga() -> void:
	var menu := _garage(1000)
	menu.career.damage = 0.5
	assert_eq(menu.action(), ["REPARAR $1.000", true])
	assert_eq(_press(menu, "ui_accept"), GarageMenu.Result.DONE)
	assert_eq(menu.career.money, 0)
	assert_true(menu.career.damage > 0.0 and menu.career.damage < 0.5)
	assert_eq(menu.action()[1], false)


func test_pintura_navega_na_cartela() -> void:
	var menu := _garage(5000)
	menu.select(menu.rows.find(GarageMenu.PAINT))
	assert_eq(_press(menu, "ui_accept"), GarageMenu.Result.NONE)
	assert_true(menu.picking and menu.color == 0, "entra na pintura atual")
	_press(menu, "ui_right")
	_press(menu, "ui_down")
	assert_eq(menu.color, GarageMenu.PAINT_COLS + 1)
	assert_eq(_press(menu, "ui_accept"), GarageMenu.Result.DONE)
	assert_eq(Dealer.paint_of(menu.career), Paints.ids()[menu.color])
	assert_eq(_press(menu, "ui_accept"), GarageMenu.Result.DENIED, "já está com ela")
	assert_eq(menu.career.money, 5000 - Paints.price_of("azul"))
	for i in 10:
		_press(menu, "ui_down")
		_press(menu, "ui_right")
	assert_eq(menu.color, Paints.ids().size() - 1, "para no canto da cartela")
	_press(menu, "ui_cancel")
	assert_true(not menu.picking)
	assert_eq(menu.paint_id(), Dealer.paint_of(menu.career), "fora dela mostra a atual")
	_press(menu, "ui_right")
	assert_true(menu.picking, "direita também entra")
	_press(menu, "ui_left")
	_press(menu, "ui_left")
	assert_true(not menu.picking, "esquerda na primeira coluna sai")


func test_oficina_mostra_o_efeito_de_cada_nivel() -> void:
	var catalog := Upgrades.load_file()
	assert_eq(GarageView.effect(catalog, "engine", 0), "0%")
	assert_eq(GarageView.effect(catalog, "engine", 2), "+16%")
	assert_eq(GarageView.effect(catalog, "nitro", 1), "4 cargas")
	assert_eq(GarageView.effect(catalog, "body", 0), "0%")
	assert_eq(GarageView.effect(catalog, "body", 1), "-30%")


func test_pintura_cobra_e_fica_no_carro() -> void:
	var s := CareerState.new_career(Championship.load_file(), 0)
	var price := Paints.price_of("azul")
	s.money = price - 1
	assert_true(not Dealer.paint_car(s, "azul"), "pintou sem dinheiro")
	assert_eq(Dealer.car_color(s), Cars.color_of("brasa"))
	s.money = price * 2 + Cars.price_of("vento")
	assert_true(Dealer.paint_car(s, "azul"))
	assert_true(not Dealer.paint_car(s, "azul"), "cobrou duas vezes a mesma cor")
	assert_true(not Dealer.paint_car(s, "nao-existe"))
	assert_eq(s.money, price + Cars.price_of("vento"))
	assert_true(Dealer.take_car(s, "vento"))
	assert_eq(Dealer.car_color(s), Cars.color_of("vento"), "a pintura é de cada carro")
	assert_eq(Dealer.car_color(s, "brasa"), Paints.color_of("azul", "brasa"))
	var copy := CareerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_eq(Dealer.car_color(copy, "brasa"), Paints.color_of("azul", "brasa"), "pintura no save")
	Dealer.take_car(s, "brasa")
	s.money = 0
	assert_true(Dealer.paint_car(s, Paints.FACTORY), "a cor de fábrica é de graça")
	assert_eq(Dealer.car_color(s), Cars.color_of("brasa"))


func test_pintura_em_save_antigo_ou_desconhecida() -> void:
	var s := CareerState.from_dict({"car_id": "trovao"})
	assert_eq(Dealer.car_color(s), Cars.color_of("trovao"))
	s = CareerState.from_dict({"car_id": "trovao", "paints": {"trovao": "sumiu"}})
	assert_eq(Dealer.car_color(s), Cars.color_of("trovao"))


func test_pintura_volta_com_o_checkpoint() -> void:
	var s := CareerState.new_career(Championship.load_file(), 0)
	var money := s.money
	assert_true(Dealer.paint_car(s, "roxo"))
	s.restore_checkpoint()
	assert_eq(Dealer.paint_of(s), Paints.FACTORY)
	assert_eq(s.money, money)


func test_artes_da_oficina_cobrem_todas_as_pecas() -> void:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GarageView.PARTS_META))
	for id in Upgrades.load_file().ids():
		assert_true(meta.rows.has(id), "sem ilustração: " + id)
		assert_true(int(meta.levels) > Upgrades.load_file().max_level(id), "níveis: " + id)
	var side := load(GarageView.SIDE_PATH) as Texture2D
	assert_eq(side.get_height(), int(GarageView.SIDE_FRAME.y) * CarSprite.model_count())
