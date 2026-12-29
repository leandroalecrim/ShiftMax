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


func test_cada_cidade_tem_algo_que_so_ela_tem() -> void:
	var champ := Championship.load_file()
	var seen := {}  # tipo -> cidades
	for region in champ.region_count():
		for i in champ.races_per_region():
			var track := champ.build_track(region, i)
			for seg in track.segments:
				for obj in seg.scenery:
					if SceneryCatalog.atlas_of(obj.type) != "":
						seen.get_or_add(obj.type, {})[track.track_name] = true
					if SceneryCatalog.is_solid(obj.type):
						var half := SceneryCatalog.width_in_road_units(obj.type) / 2.0
						var free := absf(obj.offset) - half
						assert_true(free > 1.0, "%s na pista de %s" % [obj.type, track.track_name])
	var cities := {}
	for type: String in seen:
		if SceneryCatalog.atlas_of(type) == "flora":
			continue  # Plantas do bioma se repetem entre cidades vizinhas.
		assert_eq(seen[type].size(), 1, "%s em mais de uma cidade" % type)
		cities[seen[type].keys()[0]] = true
	assert_eq(cities.size(), 64)
	for kind: String in RoadHazard.ANIMALS:
		seen[kind] = {}  # Atravessam a pista (veja RoadHazard).
	seen[PowerLine.ROAD_TYPE] = {}  # Entra só na corrida, com a hora do dia.
	for type: String in SceneryCatalog.TYPES:
		assert_true(SceneryCatalog.atlas_of(type) == "" or seen.has(type), "%s sem uso" % type)


func test_cada_cidade_tem_um_marco_ou_passagem() -> void:
	var champ := Championship.load_file()
	for region in champ.region_count():
		for i in champ.races_per_region():
			var race := champ.race(region, i)
			assert_true(race.has("passage") or race.has("landmarks"), race.name)
			for entry: Array in race.get("landmarks", []):
				var count := 0
				for seg in champ.build_track(region, i).segments:
					for obj in seg.scenery:
						count += 1 if obj.type == entry[0] else 0
				assert_eq(count, 1, "%s em %s" % [entry[0], race.name])


func test_cada_estado_tem_uma_passagem() -> void:
	var champ := Championship.load_file()
	for region in champ.region_count():
		var found := false
		for i in champ.races_per_region():
			found = found or champ.race(region, i).has("passage")
		assert_true(found, champ.region(region).name)


func test_passagem_so_bate_fora_do_vao() -> void:
	var gate := {"type": "white_arches", "offset": 0.0}
	var gap: float = SceneryCatalog.TYPES.white_arches.gap
	for x: float in [-1.0, -0.5, 0.0, 0.7, 1.0]:
		var hit := SceneryCatalog.hit_span(gate, x)
		assert_true(
			absf(x - hit.x) >= (CarPhysics.CAR_WIDTH + hit.y) / 2.0 - 0.1, "livre em %.1f" % x
		)
	for side: float in [-1.0, 1.0]:
		var hit := SceneryCatalog.hit_span(gate, side * (gap + 0.1))
		assert_true(absf(side * (gap + 0.1) - hit.x) < (CarPhysics.CAR_WIDTH + hit.y) / 2.0)


func test_casario_so_no_calcamento() -> void:
	var houses := 0
	for seg in Championship.load_file().build_track(0, 1).segments:
		for obj in seg.scenery:
			if obj.type.begins_with("townhouse"):
				houses += 1
				assert_eq(seg.get("surface", ""), "cobble")
	assert_true(houses > 30, "%d sobrados" % houses)


func test_ninguem_espera_dentro_da_passagem() -> void:
	var champ := Championship.load_file()
	for region in champ.region_count():
		for i in champ.races_per_region():
			var track := champ.build_track(region, i)
			for crossing: Dictionary in track.crossings:
				for k in range(crossing.index - 5, crossing.index + 10):
					for obj in track.segments[k].scenery:
						var wall: bool = SceneryCatalog.TYPES[obj.type].has("gap")
						assert_true(not wall, "%d/%d" % [region, i])
