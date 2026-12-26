extends TestCase
## Elementos típicos: a passagem do estado e o casario por piso.

const TYPICAL := {
	0: ["acaraje_stall", "sound_truck", "ribbon_span_a", "ribbon_span_b"],
	1: ["townhouse_ochre", "townhouse_green", "river_pool"],
	2: ["cacao_tree", "cacao_barge"],
	3: ["discovery_mark", "ribbon_fence"],
}


func test_cada_cidade_da_bahia_tem_o_que_e_seu() -> void:
	var champ := Championship.load_file()
	for race: int in TYPICAL:
		var found := {}
		for seg in champ.build_track(0, race).segments:
			for obj in seg.scenery:
				found[obj.type] = true
				if SceneryCatalog.is_solid(obj.type):
					var half := SceneryCatalog.width_in_road_units(obj.type) / 2.0
					assert_true(absf(obj.offset) - half > 1.0, "%s na pista" % obj.type)
		for type: String in TYPICAL[race]:
			assert_true(found.has(type), "%s na corrida %d" % [type, race])


func test_passagem_fica_na_rua_e_nao_bate() -> void:
	var track := Championship.load_file().build_track(0, 0)
	var at := []
	for seg in track.segments:
		for obj in seg.scenery:
			if obj.type.begins_with("ribbon_span"):
				at.append(seg.index)
				assert_eq(obj.offset, 0.0)
				assert_true(seg.has("street"), "fora da rua")
				assert_true(not SceneryCatalog.is_solid(obj.type))
	assert_eq(at.size(), 8)
	assert_eq(at[-1] - at[0], 42, "um trecho só")


func test_passagem_escolhe_a_reta() -> void:
	var track := Track.new()
	track.add_section(0, 200, 0, 3.0, 0.0)
	track.add_section(0, 80, 0, 0.0, 0.0)
	track.add_section(0, 200, 0, -3.0, 0.0)
	LocalScenery.install(track, {"passage": ["ribbons", 40]}, {})
	for seg in track.segments:
		if not seg.scenery.is_empty():
			assert_true(seg.index >= 200 and seg.index < 280, "segmento %d" % seg.index)


func test_monumento_aparece_uma_vez_por_volta() -> void:
	var count := 0
	for seg in Championship.load_file().build_track(0, 3).segments:
		for obj in seg.scenery:
			count += 1 if obj.type == "discovery_mark" else 0
	assert_eq(count, 1)


func test_casario_so_no_calcamento() -> void:
	var houses := 0
	for seg in Championship.load_file().build_track(0, 1).segments:
		for obj in seg.scenery:
			if obj.type.begins_with("townhouse"):
				houses += 1
				assert_eq(seg.get("surface", ""), "cobble")
	assert_true(houses > 30, "%d sobrados" % houses)
