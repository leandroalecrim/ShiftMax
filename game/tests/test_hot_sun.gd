extends TestCase


func _grip(weather_id: String, rain_tires: bool) -> float:
	var car := CarPhysics.new()
	car.set_weather(Weather.get_weather(weather_id))
	car.rain_tires = rain_tires
	return car.current_grip()


func test_asfalto_quente_segura_menos_que_o_sol_comum() -> void:
	assert_true(_grip("hot_sun", false) < _grip("clear", false), "pneu de seco")
	assert_true(_grip("hot_sun", false) > _grip("rain", false), "bem mais que na chuva")
	assert_true(_grip("hot_sun", true) < _grip("clear", true), "pneu de chuva")
	assert_true(not Weather.is_wet("hot_sun"), "pede pneu de seco")


func test_so_o_sol_forte_tem_calor_e_ele_some_a_noite() -> void:
	var road := RoadRenderer.new()
	for id in Weather.ids():
		road.set_look({}, Weather.get_weather(id), {"from": "day"})
		assert_eq(road.heat_level(), 1.0 if "hot_sun" in Weather.parts(id) else 0.0, id)
	road.set_look({}, Weather.get_weather("hot_sun"), {"from": "afternoon", "to": "night"})
	assert_eq(road.heat_level(), 1.0)
	road.set_time_blend(1.0)
	assert_eq(road.heat_level(), 0.0)
	road.free()


func test_sol_ofusca_mais_de_frente() -> void:
	assert_eq(HotSun.glare_at(160.0, 320.0), 1.0)
	assert_true(HotSun.glare_at(240.0, 320.0) < 1.0)
	assert_eq(HotSun.glare_at(-60.0, 320.0), 0.0)
	# Largada: sol à direita do centro, dentro da tela; depois dá a volta.
	assert_eq(HotSun.sun_x(0.0, 320.0), 224.0)
	var lap := 320.0 * HotSun.SUN_LOOP / HotSun.SUN_PARALLAX
	assert_true(absf(HotSun.sun_x(lap, 320.0) - 224.0) < 0.1)


func test_miragem_so_aparece_ao_longe_e_dentro_da_pista() -> void:
	var pools := 0
	for index in 1000:
		assert_eq(HotSun.mirage(index, HotSun.MIRAGE_NEAR), Vector3.ZERO)
		var far := HotSun.mirage(index, HotSun.MIRAGE_FULL)
		if far.z > 0.0:
			pools += 1
			assert_true(far.x >= -1.0 and far.x < far.y and far.y <= 1.0, "segmento %d" % index)
	assert_true(pools > 100 and pools < 600, "poças espaçadas (%d)" % pools)


func test_letreiro_da_largada_diz_sol_forte_de_dia_e_ceu_limpo_a_noite() -> void:
	assert_eq(GridCutscene.condition_text("hot_sun", "day"), "Dia - Sol forte")
	assert_eq(GridCutscene.condition_text("hot_sun", "night"), "Noite - Céu limpo")
	assert_eq(GridCutscene.icon_for("hot_sun", "night"), "w_night")


func test_cidades_quentes_tem_sol_forte() -> void:
	var c := Championship.load_file()
	var hot := []
	for ri in c.region_count():
		for ki in c.races_per_region():
			if Weather.parts(c.weather_for(ri, ki))[0] == "hot_sun":
				hot.append(String(c.race(ri, ki).name))
	var northeast := ["Petrolina", "Juazeiro do Norte", "Canoa Quebrada", "Jericoacoara"]
	for city: String in northeast + ["Mateiros", "Santarém", "Sinop", "Corumbá"]:
		assert_true(city in hot, city)
