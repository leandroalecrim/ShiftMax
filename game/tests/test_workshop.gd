extends TestCase
## Cenário da oficina: a mecânica, a peça marcada no carro e a arte.


func _view(money := 0) -> GarageView:
	var champ := Championship.load_file()
	var career := CareerState.new_career(champ, 0, Cars.DEFAULT_ID)
	career.money = money
	return GarageView.new(GarageMenu.new(Upgrades.load_file(), career, champ))


func test_mecanica_explica_e_responde() -> void:
	var view := _view(1000)
	assert_eq(view.pitch(), "Está tudo em ordem aqui")
	view.menu.career.damage = 0.5
	assert_eq(view.pitch(), GarageView.HINTS.repair)
	view.work()
	assert_eq(view.pitch(), "Pronto, ficou no capricho!")
	view.tick(GarageView.WORK_TIME)
	assert_eq(view.pitch(), GarageView.HINTS.repair)
	view.menu.select(view.menu.rows.find("engine"))
	view.tick(0.1)
	assert_eq(view.pitch(), GarageView.HINTS.engine)
	view.deny()
	assert_eq(view.pitch(), "Com esse saldo não dá")
	view.menu.select(view.menu.rows.find("nitro"))
	view.tick(0.1)
	assert_eq(view.pitch(), GarageView.HINTS.nitro, "outra gaveta, outra conversa")
	view.menu.career.upgrades["nitro"] = view.menu.catalog.max_level("nitro")
	assert_eq(view.pitch(), "Melhor que isso não tem")
	view.menu.select(view.menu.rows.find(GarageMenu.BACK))
	assert_eq(view.pitch(), "Boa corrida!")


func test_falas_e_nomes_cabem_na_tela_4_3() -> void:
	var texts: Array = GarageView.HINTS.values()
	texts.append_array(
		[
			"Pronto, ficou no capricho!",
			"Está tudo em ordem aqui",
			"Melhor que isso não tem",
			"Com esse saldo não dá",
			"Boa corrida!",
			"Chance de chover: %d%%",
			"Pode parar de chover: %d%%"
		]
	)
	var view := _view()
	# Do armário até a margem da direita, menos as bordas do balão.
	var room := Display.BASE.x - GarageView.LIST.end.x - 9 - 14 - 4
	for code: String in Lang.NAMES:
		Lang.code = code
		for text: String in texts:
			var said := Lang.t(text).replace("%d%%", "100%")
			assert_true(UiKit.text_width(said, 8) <= room, "%s: %s" % [code, text])
		for id in view.menu.rows:
			var end := 11 + UiKit.text_width(view.menu.row_name(id), 8)
			var limit := GarageView.PIPS_X if id != GarageMenu.PAINT else 120.0
			assert_true(end <= limit, "%s: %s" % [code, view.menu.row_name(id)])
	Lang.code = Lang.DEFAULT


func test_toda_peca_tem_lugar_marcado_no_carro() -> void:
	var car := Rect2(-Workshop.CAR_ANCHOR, Workshop.CAR_SIZE)
	for car_id in Cars.ids():
		for part in Upgrades.load_file().ids() + [GarageMenu.REPAIR, GarageMenu.TIRES]:
			var spots := Workshop.spots(car_id, part)
			assert_true(not spots.is_empty(), "%s sem lugar" % part)
			for spot in spots:
				assert_true(car.encloses(spot), "%s fora do %s" % [part, car_id])


func test_clique_na_gaveta_e_no_botao() -> void:
	var view := _view(20000)
	view._row_rects.assign([Rect2(9, 36, 144, 15), Rect2(9, 53, 144, 15)])
	view._action_rect = Rect2(165, 190, 143, 19)
	assert_eq(view.click(Vector2(20, 60)), GarageMenu.Result.NONE)
	assert_eq(view.menu.row_id(), GarageMenu.TIRES)
	assert_eq(view.click(Vector2(200, 200)), GarageMenu.Result.SWAPPED)


func test_arte_da_oficina_bate_com_as_medidas() -> void:
	var cars := load(Workshop.CAR_PATH) as Texture2D
	assert_eq(cars.get_size(), Workshop.CAR_SIZE * Vector2(1, CarSprite.model_count()))
	var mechanic := load(Workshop.MECHANIC_PATH) as Texture2D
	assert_eq(mechanic.get_size(), Workshop.MECHANIC_SIZE * Vector2(Workshop.Pose.size(), 1))
	assert_eq((load(Workshop.WALL_PATH) as Texture2D).get_size(), Workshop.WALL_SIZE)
	var props := Rect2(Vector2.ZERO, (load(Workshop.PROPS_PATH) as Texture2D).get_size())
	for id: String in Workshop.PROPS:
		assert_true(props.encloses(Workshop.PROPS[id]), id)
