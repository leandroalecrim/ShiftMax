extends TestCase
## Cenários próprios de cada pista do campeonato.


func _champ() -> Championship:
	return Championship.load_file()


## Fundos de cada estado que já tem pistas e cenários por cidade, na ordem do campeonato.
func _backdrops() -> Array[GDScript]:
	var ne: GDScript = BackdropNordeste
	var no: GDScript = BackdropNorte
	var co: GDScript = BackdropCentroOeste
	var se: GDScript = BackdropSudeste
	var su: GDScript = BackdropSul
	return [ne, ne, ne, ne, no, no, no, co, co, co, se, se, se, su, su, su]


## Largada, relevo e curvas dos traçados por cidade (tools/tracks/make_layouts.py).
func test_city_layouts_are_playable() -> void:
	var c := _champ()
	for region in _backdrops().size():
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


func test_city_races_have_own_scenery() -> void:
	var c := _champ()
	var used := {}
	for region in _backdrops().size():
		for index in c.races_per_region():
			var theme := c.theme_for(region, index)
			var label := String(c.race(region, index).name)
			assert_true(theme.backdrop in _backdrops()[region].STYLES, "fundo de %s" % label)
			assert_true(not used.has(theme._comment), "tema repetido em %s" % label)
			used[theme._comment] = true
			for entry in theme.scenery:
				assert_true(SceneryCatalog.TYPES.has(entry[0]), "%s em %s" % [entry[0], label])


func test_region_backdrops_have_two_layers() -> void:
	var palette := {}
	for key in ["hills_far", "hills_near", "sky_top", "sky_horizon"]:
		palette[key] = Color("7f9e98")
	var styles := {}
	for region: GDScript in _backdrops():
		for style: String in region.STYLES:
			styles[style] = true
	for style: String in styles:
		var b := Backdrop.new()
		b.build(Vector2i(320, 224), 90, palette, 0.0, Color.WHITE, 7, style)
		for layer: Texture2D in [b.far, b.near]:
			assert_eq(layer.get_width(), Backdrop.TILE_W)
			assert_true(layer.get_height() > 6, style)
