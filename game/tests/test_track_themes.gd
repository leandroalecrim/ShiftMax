extends TestCase
## Cenários próprios de cada pista do campeonato.


func _champ() -> Championship:
	return Championship.load_file()


func test_fourth_race_has_rain_city_scenery() -> void:
	var c := _champ()
	var theme := c.theme_for(0, 3)
	assert_eq(theme.get("backdrop", ""), "rain_city")
	assert_eq(c.weather_for(0, 3), "rain")
	assert_eq(DayTime.for_theme(theme, 1111, "rain").to, "day")
	for seg in c.build_track(0, 3).segments:
		for obj in seg.scenery:
			assert_true(obj.offset > 0.0, "decoração só à direita")


func test_fifth_race_has_gray_flats_scenery() -> void:
	var c := _champ()
	var theme := c.theme_for(1, 0)
	assert_eq(theme.get("backdrop", ""), "plain")
	assert_eq(c.weather_for(1, 0), "cloudy")
	var lamps := 0
	for seg in c.build_track(1, 0).segments:
		for obj in seg.scenery:
			if obj.type == "lamp_arm":
				lamps += 1
				assert_true(obj.offset > 0.0, "postes só à direita")
			else:
				assert_true(obj.offset < 0.0, "vegetação só à esquerda")
	assert_true(lamps > 5, "postes (%d)" % lamps)
	assert_true(SceneryCatalog.TYPES.has("lamp_arm"))
