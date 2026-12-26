extends TestCase
## Períodos do dia e a transição entre eles.


func test_todo_periodo_tem_nome_e_o_proximo_fecha_o_ciclo() -> void:
	var order := DayTime.ids()
	assert_eq(order, ["morning", "day", "afternoon", "night"])
	for id in order:
		assert_true(DayTime.display_name(id) != id, "sem nome: " + id)
	assert_eq(DayTime.next("night"), "morning")
	assert_eq(DayTime.next("afternoon"), "night")


func test_sorteio_e_deterministico() -> void:
	var seen := {}
	for seed_value in 200:
		var p := DayTime.pick(seed_value)
		assert_eq(p, DayTime.pick(seed_value), "mesma semente, mesmo período")
		assert_eq(p.to, p.from, "quem muda o período é o SkyChange")
		seen[p.from] = true
	assert_eq(seen.size(), 4)
	assert_eq(DayTime.pick(5, "night").from, "night", "clima noite larga à noite")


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
