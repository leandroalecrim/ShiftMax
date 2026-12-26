extends TestCase
## Escuridão variável das noites e postes de energia.


func _night(darkness: float) -> Dictionary:
	return {"from": "night", "to": "night", "darkness": darkness}


func _poles(track: Track) -> int:
	var n := 0
	for seg in track.segments:
		for obj in seg.scenery:
			if obj.type == PowerLine.TYPE:
				n += 1
	return n


func _track() -> Track:
	return TrackGenerator.generate({"seed": 5, "length": 900}, {})


func test_escuridao_sorteada_e_fixa_pela_semente_e_cobre_a_faixa() -> void:
	var names := {}
	for seed_value in 100:
		var p := DayTime.pick(seed_value, "night")
		assert_eq(p.darkness, DayTime.pick(seed_value, "night").darkness)
		assert_true(p.darkness >= 0.0 and p.darkness <= 1.0)
		var name := DayTime.full_name("night", p.darkness)
		names[name] = names.get(name, 0) + 1
	for name: String in ["Noite clara", "Noite", "Noite escura"]:
		assert_true(names.get(name, 0) > 15, "%s: %d de 100" % [name, names.get(name, 0)])
	assert_true(DayTime.for_theme({"period": "night"}, 3).has("darkness"))
	assert_eq(DayTime.full_name("day", 1.0), "Dia")


func test_noite_mais_escura_tem_menos_luz_e_menos_alcance() -> void:
	var road := RoadRenderer.new()
	var last_dim := -1.0
	var last_fog := -1.0
	var last_sky := 2.0
	for darkness: float in [0.0, 0.5, 1.0]:
		road.set_look({}, Weather.get_weather("clear"), _night(darkness))
		assert_true(road.sprite_dim > last_dim and road.sprite_dim < 1.0)
		assert_true(road.fog_density > last_fog)
		assert_true(road.palette.sky_horizon.get_luminance() < last_sky)
		last_dim = road.sprite_dim
		last_fog = road.fog_density
		last_sky = road.palette.sky_horizon.get_luminance()
	road.free()


func test_escuridao_nao_muda_o_dia() -> void:
	var road := RoadRenderer.new()
	road.set_look({}, Weather.get_weather("clear"), {"from": "day", "darkness": 0.0})
	var grass: Color = road.palette.grass_light
	road.set_look({}, Weather.get_weather("clear"), {"from": "day", "darkness": 1.0})
	assert_eq(road.palette.grass_light, grass)
	road.free()


func test_mais_escuro_mais_postes_e_nenhum_de_dia() -> void:
	var track := _track()
	var last := 0
	for darkness: float in [0.0, 0.5, 1.0]:
		PowerLine.install(track, _night(darkness))
		assert_true(_poles(track) > last, "%d postes" % _poles(track))
		last = _poles(track)
	assert_eq(track.pole_sides.size(), 2, "noite escura: dois lados")
	PowerLine.install(track, {"from": "afternoon", "to": "night", "darkness": 0.5})
	assert_true(_poles(track) > 0, "anoitece no fim")
	PowerLine.install(track, {"from": "day", "to": "afternoon", "darkness": 1.0})
	assert_eq(_poles(track), 0)
	assert_true(not track.segments[0].has("wire"))


func test_rede_de_dia_so_onde_ha_poste() -> void:
	var champ := Championship.load_file()
	var day := {"from": "day", "to": "day", "darkness": 0.0}
	for region in champ.region_count():
		for i in champ.races_per_region():
			var track := champ.build_track(region, i)
			var place: String = champ.race(region, i).name
			PowerLine.install(track, day)
			var poles := 0
			for seg in track.segments:
				var here: Array = seg.scenery.filter(
					func(obj): return obj.type in [PowerLine.TYPE, PowerLine.ROAD_TYPE]
				)
				poles += here.size()
				assert_true(here.is_empty() or seg.has("wire"), "poste sem fio em %s" % place)
				if seg.has("wire") and track.power_line == "street":
					assert_true(seg.has("street"), "fio fora da rua em %s" % place)
				if seg.has("wire"):
					for obj in seg.scenery:
						assert_true(obj.offset != 0.0, "fio dentro da passagem em %s" % place)
			assert_eq(poles > 3, track.power_line != "", "%d postes em %s" % [poles, place])
			assert_true(track.segments.all(func(seg): return not seg.has("lamp_light")))
			PowerLine.install(track, _night(0.5))
			for seg in track.segments:
				assert_true(
					seg.scenery.all(func(obj): return obj.type != PowerLine.ROAD_TYPE),
					"à noite todo poste tem luz"
				)


func test_postes_iluminam_a_pista_com_trechos_escuros_entre_eles() -> void:
	var track := _track()
	PowerLine.install(track, _night(1.0))
	var lit := 0
	var dark := 0
	for seg in track.segments:
		var light: float = seg.get("lamp_light", 0.0)
		assert_eq(light > 0.0, seg.has("lamp_pools"))
		if light > 0.8:
			lit += 1
		elif light == 0.0:
			dark += 1
	assert_true(lit > 50 and dark > 50, "claros %d, escuros %d" % [lit, dark])
	var road := RoadRenderer.new()
	assert_true(road.shade_left(1.0) < road.shade_left(0.0))
	road.free()


func test_poste_bate_so_na_coluna() -> void:
	assert_true(SceneryCatalog.is_solid(PowerLine.TYPE))
	assert_true(SceneryCatalog.width_in_road_units(PowerLine.TYPE) < 0.1)


func test_letreiro_diz_se_a_noite_e_escura() -> void:
	assert_eq(GridCutscene.condition_text("clear", "night", 1.0), "Noite escura - Céu limpo")
	assert_eq(
		DayTime.label({"from": "afternoon", "to": "night", "darkness": 0.1}), "Tarde → Noite clara"
	)
