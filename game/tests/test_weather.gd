extends TestCase


func test_all_weathers_have_grip_for_both_tires() -> void:
	var ids := Weather.ids()
	for id in ["clear", "hot_sun", "cloudy", "rain", "storm", "snow", "fog", "night"]:
		assert_true(id in ids, "clima %s existe" % id)
	for id in ids:
		var g: Dictionary = Weather.get_weather(id).grip
		assert_true(g.has("dry") and g.has("rain"), "aderência de %s" % id)


func test_unknown_weather_falls_back_to_clear() -> void:
	assert_eq(Weather.get_weather("granizo").id, "clear")


func test_right_tire_grips_more() -> void:
	for id in Weather.ids():
		var dry_car := CarPhysics.new()
		var rain_car := CarPhysics.new()
		rain_car.rain_tires = true
		for car in [dry_car, rain_car]:
			car.set_weather(Weather.get_weather(id))
		var right := rain_car if Weather.is_wet(id) else dry_car
		var wrong := dry_car if Weather.is_wet(id) else rain_car
		assert_true(right.current_grip() > wrong.current_grip(), "pneu certo em %s" % id)


func test_wrong_tire_slides_more_in_curve() -> void:
	var track := Track.new()
	track.add_section(0, 300, 0, 4.0, 0.0)
	var slides := []
	for rain in [true, false]:
		var car := CarPhysics.new()
		car.set_weather(Weather.get_weather("rain"))
		car.rain_tires = rain
		car.speed = CarPhysics.MAX_SPEED * 0.8
		for i in 30:
			car.update(1.0 / 60.0, CarInput.new(), track, 0.0)
		slides.append(absf(car.x))
	assert_true(slides[1] > slides[0] * 1.2, "pneu de seco escorrega mais na chuva")


func test_pick_is_deterministic_and_respects_weights() -> void:
	var weights := [["clear", 1], ["snow", 3]]
	assert_eq(Weather.pick(weights, 123), Weather.pick(weights, 123))
	assert_eq(Weather.pick([["night", 1]], 5), "night")
	assert_eq(Weather.pick([], 5), "clear")
	var snow := 0
	for i in 400:
		if Weather.pick(weights, i) == "snow":
			snow += 1
	assert_true(snow > 240 and snow < 360, "~75%% neve (%d de 400)" % snow)


func test_championship_has_varied_weather() -> void:
	var c := Championship.load_file()
	var seen := {}
	for ri in c.region_count():
		for ki in c.races_per_region():
			var id := c.weather_for(ri, ki)
			assert_true(id in Weather.ids(), "clima válido: %s" % id)
			seen[id] = true
	assert_true(seen.size() >= 5, "pelo menos 5 climas no campeonato (%d)" % seen.size())


func test_ai_stays_on_road_in_snow() -> void:
	var c := Championship.load_file()
	var track := c.build_track(4, 3)
	var race := Race.new(track, 1)
	var rival := race.add_rival("IA", Color.RED, 1.0, 0.9, 0.5, 7)
	rival.car.set_weather(Weather.get_weather("snow"))
	rival.car.rain_tires = true
	race.setup_grid()
	race.state = Race.State.RUNNING
	var offroad := 0
	for i in int(150.0 * 60.0):
		race.update(1.0 / 60.0, {})
		if rival.car.offroad:
			offroad += 1
		if rival.finished:
			break
	assert_true(rival.finished, "IA completa a volta na neve")
	assert_true(offroad < 60, "IA na pista na neve (%d quadros fora)" % offroad)


func test_clima_combinado_soma_os_dois() -> void:
	var rain := Weather.get_weather("rain")
	var both := Weather.get_weather("rain_wind")
	assert_eq([both.wind, both.particles, both.grip], [1.0, "rain", rain.grip])
	assert_true(both.has("storm") and Weather.is_wet("rain_wind"))
	var misty := Weather.get_weather("rain_fog")
	assert_true(misty.fog.density > rain.fog.density and misty.grip == rain.grip)
	assert_true(not rain.has("wind"), "o clima simples não muda")
	assert_eq(Audio.mood_for("storm_wind", "day"), "storm")
	assert_eq(
		Rivals.conditions({}, "rain_fog", {"from": "day", "to": "day"}),
		["rain", "fog"] as Array[String]
	)


func test_campeonato_tem_climas_combinados() -> void:
	var champ := Championship.load_file()
	var mixed := {}
	for ri in champ.region_count():
		for ki in champ.races_per_region():
			var id := champ.weather_for(ri, ki)
			assert_eq(id, champ.weather_for(ri, ki), "sempre o mesmo")
			if Weather.parts(id).size() > 1:
				mixed[id] = mixed.get(id, 0) + 1
	assert_true(mixed.size() >= 4, "combinados: %s" % mixed)
