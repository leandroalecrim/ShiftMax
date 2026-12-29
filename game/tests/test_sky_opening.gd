extends TestCase
## O tempo abre no meio da corrida: aderência, lama e névoa.

const PERIOD := {"from": "day", "to": "day", "darkness": 0.5}


func _change(kind: String, weather: String) -> SkyChange:
	return SkyChange.roll({}, weather, PERIOD, 3, 9, kind)


func test_quando_abre_ninguem_perde_aderencia() -> void:
	for wet in ["rain", "storm", "rain_wind", "storm_wind", "rain_fog"]:
		var sky := _change("ease" if wet.begins_with("storm") else "open", wet)
		var last: Dictionary = sky.weather_now().grip
		for step in range(1, 21):
			sky.progress = step / 20.0
			var now: Dictionary = sky.weather_now().grip
			assert_true(now.rain >= last.rain and now.dry >= last.dry, "%s, %s" % [wet, now])
			last = now
		assert_near(last.dry, 1.0)


func test_a_lama_seca_quando_a_chuva_para() -> void:
	var track := Track.new()
	track.add_section(0, 900, 0, 0.0, 0.0)
	RoadSurface.install(track, [["dirt"]])
	RoadSurface.soak(track, 5)
	var bogs := track.hazards.size()
	RoadSurface.dry(track, func(index: int) -> bool: return index % 900 >= 400)
	assert_eq(track.segments[399].surface, "wet_dirt", "à vista, continua lama")
	assert_eq(track.segments[400].surface, "dirt")
	assert_true(track.hazards.size() < bogs)
	for h in track.hazards:
		for k in h.size:
			assert_true(h in track.segments[h.index + k].hazards, "atoleiro inteiro")
	var sky := _change("open", "rain")
	assert_true(not sky.dries())
	sky.progress = 1.0
	assert_true(sky.dries())
	assert_true(not _change("cloud", "clear").dries(), "nunca choveu")


func test_a_nevoa_se_desfaz_antes_de_o_ceu_clarear() -> void:
	for wet in ["rain", "fog", "rain_fog"]:
		var road := RoadRenderer.new()
		road.set_look({}, Weather.get_weather(wet), PERIOD, Weather.get_weather("clear"))
		var full := road.fog_density
		road.set_time_blend(0.5)
		assert_true(
			road.fog_density < full * 0.35, "%s: %.1f de %.1f" % [wet, road.fog_density, full]
		)
		road.set_time_blend(1.0)
		assert_near(road.fog_density, float(Weather.get_weather("clear").fog.density))
		road.free()
