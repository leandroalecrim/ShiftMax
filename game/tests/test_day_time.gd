extends TestCase
## Períodos do dia e transição suave na última volta.


func test_todo_periodo_tem_nome_e_o_proximo_fecha_o_ciclo() -> void:
	var order := DayTime.ids()
	assert_eq(order, ["morning", "day", "afternoon", "night"])
	for id in order:
		assert_true(DayTime.display_name(id) != id, "sem nome: " + id)
	assert_eq(DayTime.next("night"), "morning")
	assert_eq(DayTime.next("afternoon"), "night")


func test_sorteio_e_deterministico_e_so_avanca_um_periodo() -> void:
	var changes := 0
	for seed_value in 200:
		var p := DayTime.pick(seed_value)
		assert_eq(p, DayTime.pick(seed_value), "mesma semente, mesmo período")
		if p.to != p.from:
			changes += 1
			assert_eq(p.to, DayTime.next(p.from))
	assert_true(changes > 40 and changes < 120, "transições: %d de 200" % changes)
	assert_eq(DayTime.pick(5, "night").from, "night", "clima noite larga à noite")


func test_transicao_so_acontece_na_ultima_volta() -> void:
	var length := 1000.0
	assert_eq(DayTime.blend(500.0, 3, length), 0.0)
	assert_eq(DayTime.blend(1999.0, 3, length), 0.0)
	assert_true(absf(DayTime.blend(2500.0, 3, length) - 0.5) < 0.001)
	assert_eq(DayTime.blend(3000.0, 3, length), 1.0)
	assert_eq(DayTime.blend(3500.0, 3, length), 1.0, "depois da chegada fica no fim")
	# Suave: começa e termina devagar.
	assert_true(DayTime.blend(2050.0, 3, length) < 0.01)


func test_mistura_chega_ao_visual_do_periodo_final() -> void:
	var clear := Weather.get_weather("clear")
	var road := RoadRenderer.new()
	road.set_look({}, clear, {"from": "night", "to": "night"})
	var night_sky: Color = road.palette.sky_top
	var night_fog := road.fog_density
	road.set_look({}, clear, {"from": "afternoon", "to": "night"})
	assert_true(road.night_level < 0.01)
	assert_true(road.headlight_level() < 0.01, "faróis apagados à tarde")
	road.set_time_blend(1.0)
	assert_true(road.palette.sky_top.is_equal_approx(night_sky))
	assert_true(absf(road.fog_density - night_fog) < 0.001)
	assert_true(absf(road.night_level - 1.0) < 0.001)
	assert_true(absf(road.headlight_level() - 1.0) < 0.001)
	road.set_time_blend(0.5)
	assert_true(road.night_level > 0.4 and road.night_level < 0.6)
	road.free()


func test_chuva_continua_cinza_de_manha() -> void:
	var road := RoadRenderer.new()
	var rain := Weather.get_weather("rain")
	road.set_look({}, rain, {"from": "morning", "to": "morning"})
	var sky: Color = road.palette.sky_top
	var rain_sky := Color(str(rain.palette.sky_top))
	assert_true(absf(sky.r - rain_sky.r) < 0.1 and absf(sky.b - rain_sky.b) < 0.1)
	road.free()
