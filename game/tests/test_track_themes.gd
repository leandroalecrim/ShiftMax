extends TestCase
## Cenários próprios de cada pista do campeonato.


func _champ() -> Championship:
	return Championship.load_file()


func test_belem_has_rain_city_scenery() -> void:
	var c := _champ()
	var theme := c.theme_for(5, 2)
	assert_eq(theme.get("backdrop", ""), "rain_city")
	assert_eq(c.weather_for(5, 2), "rain")
	assert_eq(DayTime.for_theme(theme, 1111, "rain").to, "day")
	for seg in c.build_track(5, 2).segments:
		for obj in seg.scenery:
			if not obj.type in ["sign_left", "sign_right"]:
				assert_true(obj.offset > 0.0, "decoração só à direita")


func test_pelotas_has_gray_flats_scenery() -> void:
	var c := _champ()
	var theme := c.theme_for(15, 1)
	assert_eq(theme.get("backdrop", ""), "plain")
	assert_eq(c.weather_for(15, 1), "cloudy")
	var lamps := 0
	for seg in c.build_track(15, 1).segments:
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


func test_pelotas_follows_drawn_layout() -> void:
	var t := _champ().build_track(15, 1)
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


func test_curitiba_has_steel_city_scenery() -> void:
	var c := _champ()
	var theme := c.theme_for(13, 3)
	assert_eq(theme.get("backdrop", ""), "city_strip")
	assert_eq(c.weather_for(13, 3), "clear")
	var marks := 0
	for seg in c.build_track(13, 3).segments:
		for obj in seg.scenery:
			if obj.type == "post_pair":
				marks += 1
				assert_true(obj.offset < 0.0, "marcadores só à esquerda")
	assert_true(marks > 5, "marcadores (%d)" % marks)


func test_curitiba_follows_drawn_layout() -> void:
	var t := _champ().build_track(13, 3)
	assert_eq(t.segments.size(), 1600)
	var turn := 0.0
	var sharpest := 0.0
	for seg in t.segments:
		turn += float(seg.turn)
		sharpest = maxf(sharpest, absf(seg.curve))
	assert_near(turn, TAU, 0.05)
	assert_true(sharpest < TrackGenerator.MAX_CURVE, "grampo jogável (%.1f)" % sharpest)


func test_sao_paulo_is_a_figure_eight() -> void:
	var c := _champ()
	assert_eq(c.theme_for(12, 3).get("backdrop", ""), "metro")
	var t := c.build_track(12, 3)
	var turn := 0.0
	for seg in t.segments:
		turn += float(seg.turn)
	assert_near(turn, 0.0, 0.05)  # o traçado se cruza: a volta soma 0°
	var path := MiniMap.compute_path(t)
	assert_true(path[0].distance_to(path[-1]) < 2.0, "minimapa fecha o circuito")


func test_gramado_has_treeline_scenery() -> void:
	var c := _champ()
	var theme := c.theme_for(15, 2)
	assert_eq(theme.get("backdrop", ""), "treeline")
	assert_eq(c.weather_for(15, 2), "clear")
	var cones := 0
	var left := 0
	for seg in c.build_track(15, 2).segments:
		for obj in seg.scenery:
			if obj.type == "cone_marker":
				cones += 1
				assert_true(obj.offset > 0.0, "marcadores brancos e vermelhos só à direita")
			elif obj.type == "bush" and obj.offset < 0.0:
				left += 1
	assert_true(cones > 5, "marcadores (%d)" % cones)
	assert_true(left > 5, "arbustos à esquerda (%d)" % left)
	var t := c.build_track(15, 2)
	assert_eq(t.segments.size(), 1600)
	assert_near(t.map_heading, 0.0, 0.3)  # largada indo para a direita no desenho
	var turn := 0.0
	for seg in t.segments:
		turn += float(seg.turn)
	assert_near(turn, TAU, 0.05)
	var path := MiniMap.compute_path(t)
	assert_true(path[0].distance_to(path[-1]) < 2.0, "minimapa fecha o circuito")


func test_sao_joaquim_has_snow_peaks_scenery() -> void:
	var c := _champ()
	assert_eq(c.theme_for(14, 1).get("backdrop", ""), "snow_peaks")
	assert_eq(c.weather_for(14, 1), "clear")
	var t := c.build_track(14, 1)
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


## Largada, relevo e curvas dos traçados do Nordeste (tools/tracks/make_layouts.py).
func test_northeast_layouts_are_playable() -> void:
	var c := _champ()
	for region in 4:
		for index in c.races_per_region():
			var race := c.race(region, index)
			var label := String(race.name)
			assert_true(race.has("layout"), "traçado desenhado: %s" % label)
			var t := c.build_track(region, index)
			var turn := 0.0
			var bends := 0.0
			for seg in t.segments:
				turn += float(seg.turn)
				bends += absf(seg.turn)
			assert_near(turn, TAU, 0.05)
			# Um anel soma 360 graus: aqui há sempre reentrâncias e grampos.
			assert_true(bends > deg_to_rad(560.0), "%s simples (%.0f)" % [label, rad_to_deg(bends)])
			var path := MiniMap.compute_path(t)
			assert_true(path[0].distance_to(path[-1]) < 2.0, "minimapa fecha em %s" % label)
			for i in range(t.segments.size() - 100, t.segments.size()):
				assert_true(absf(t.segments[i].curve) < 5.0, "grid em curva: %s" % label)


func test_northeast_races_have_own_scenery() -> void:
	var c := _champ()
	var used := {}
	for region in 4:
		for index in c.races_per_region():
			var theme := c.theme_for(region, index)
			var label := String(c.race(region, index).name)
			assert_true(theme.backdrop in BackdropNordeste.STYLES, "fundo de %s" % label)
			assert_true(not used.has(theme._comment), "tema repetido em %s" % label)
			used[theme._comment] = true
			for entry in theme.scenery:
				assert_true(SceneryCatalog.TYPES.has(entry[0]), "%s em %s" % [entry[0], label])


func test_northeast_backdrops_have_two_layers() -> void:
	var palette := {}
	for key in ["hills_far", "hills_near", "sky_top", "sky_horizon"]:
		palette[key] = Color("7f9e98")
	for style: String in BackdropNordeste.STYLES:
		var b := Backdrop.new()
		b.build(Vector2i(320, 224), 90, palette, 0.0, Color.WHITE, 7, style)
		for layer: Texture2D in [b.far, b.near]:
			assert_eq(layer.get_width(), Backdrop.TILE_W)
			assert_true(layer.get_height() > 6, style)
