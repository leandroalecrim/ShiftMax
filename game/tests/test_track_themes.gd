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
			if not obj.type in ["sign_left", "sign_right"]:
				assert_true(obj.offset > 0.0, "decoração só à direita")


func test_fifth_race_has_gray_flats_scenery() -> void:
	var c := _champ()
	var theme := c.theme_for(1, 0)
	assert_eq(theme.get("backdrop", ""), "plain")
	assert_eq(c.weather_for(1, 0), "cloudy")
	var lamps := 0
	for seg in c.build_track(1, 0).segments:
		for obj in seg.scenery:
			if obj.type in ["sign_left", "sign_right"]:
				continue
			if obj.type == "lamp_arm":
				lamps += 1
				assert_true(obj.offset > 0.0, "postes só à direita")
			else:
				assert_true(obj.offset < 0.0, "vegetação só à esquerda")
	assert_true(lamps > 5, "postes (%d)" % lamps)
	assert_true(SceneryCatalog.TYPES.has("lamp_arm"))


func test_fifth_race_follows_drawn_layout() -> void:
	var t := _champ().build_track(1, 0)
	assert_eq(t.segments.size(), 1800)
	assert_near(t.map_heading, PI / 2.0, 0.3)  # largada descendo no desenho
	var turn := 0.0
	var sharpest := 0.0
	for seg in t.segments:
		turn += float(seg.turn)
		sharpest = maxf(sharpest, absf(seg.curve))
	assert_near(turn, TAU, 0.05)
	assert_true(sharpest < TrackGenerator.MAX_CURVE, "grampo jogável (%.1f)" % sharpest)
	# O grid (atrás da linha) fica na reta, só com o começo suave da curva.
	for i in range(t.segments.size() - 120, t.segments.size()):
		assert_true(absf(t.segments[i].curve) < 5.0, "grid sem curva fechada (%d)" % i)


func test_sixth_race_has_steel_city_scenery() -> void:
	var c := _champ()
	var theme := c.theme_for(1, 1)
	assert_eq(theme.get("backdrop", ""), "city_strip")
	assert_eq(c.weather_for(1, 1), "clear")
	var marks := 0
	for seg in c.build_track(1, 1).segments:
		for obj in seg.scenery:
			if obj.type == "post_pair":
				marks += 1
				assert_true(obj.offset < 0.0, "marcadores só à esquerda")
	assert_true(marks > 5, "marcadores (%d)" % marks)


func test_sixth_race_follows_drawn_layout() -> void:
	var t := _champ().build_track(1, 1)
	assert_eq(t.segments.size(), 1600)
	var turn := 0.0
	var sharpest := 0.0
	for seg in t.segments:
		turn += float(seg.turn)
		sharpest = maxf(sharpest, absf(seg.curve))
	assert_near(turn, TAU, 0.05)
	assert_true(sharpest < TrackGenerator.MAX_CURVE, "grampo jogável (%.1f)" % sharpest)


func test_seventh_race_is_a_figure_eight() -> void:
	var c := _champ()
	assert_eq(c.theme_for(1, 2).get("backdrop", ""), "metro")
	var t := c.build_track(1, 2)
	var turn := 0.0
	for seg in t.segments:
		turn += float(seg.turn)
	assert_near(turn, 0.0, 0.05)  # o traçado se cruza: a volta soma 0°
	var path := MiniMap.compute_path(t)
	assert_true(path[0].distance_to(path[-1]) < 2.0, "minimapa fecha o circuito")


func test_eighth_race_has_treeline_scenery() -> void:
	var c := _champ()
	var theme := c.theme_for(1, 3)
	assert_eq(theme.get("backdrop", ""), "treeline")
	assert_eq(c.weather_for(1, 3), "clear")
	var cones := 0
	var left := 0
	for seg in c.build_track(1, 3).segments:
		for obj in seg.scenery:
			if obj.type == "cone_marker":
				cones += 1
				assert_true(obj.offset > 0.0, "marcadores brancos e vermelhos só à direita")
			elif obj.type == "bush" and obj.offset < 0.0:
				left += 1
	assert_true(cones > 5, "marcadores (%d)" % cones)
	assert_true(left > 5, "arbustos à esquerda (%d)" % left)
	var t := c.build_track(1, 3)
	assert_eq(t.segments.size(), 1600)
	assert_near(t.map_heading, 0.0, 0.3)  # largada indo para a direita no desenho
	var turn := 0.0
	for seg in t.segments:
		turn += float(seg.turn)
	assert_near(turn, TAU, 0.05)
	var path := MiniMap.compute_path(t)
	assert_true(path[0].distance_to(path[-1]) < 2.0, "minimapa fecha o circuito")


func test_ninth_race_has_snow_peaks_scenery() -> void:
	var c := _champ()
	assert_eq(c.theme_for(2, 0).get("backdrop", ""), "snow_peaks")
	assert_eq(c.weather_for(2, 0), "clear")
	var t := c.build_track(2, 0)
	var rocks := 0
	for seg in t.segments:
		for obj in seg.scenery:
			if obj.type in ["sign_left", "sign_right"]:
				continue
			assert_true(obj.offset < 0.0, "pedras e marcadores só à esquerda")
			if obj.type == "snow_rock":
				rocks += 1
	assert_true(rocks > 5, "pedras nevadas (%d)" % rocks)
	assert_eq(t.segments.size(), 1600)
	assert_near(t.map_heading, -PI / 2.0, 0.3)  # largada subindo no desenho
	var turn := 0.0
	for seg in t.segments:
		turn += float(seg.turn)
	assert_near(turn, TAU, 0.05)
	var path := MiniMap.compute_path(t)
	assert_true(path[0].distance_to(path[-1]) < 2.0, "minimapa fecha o circuito")
