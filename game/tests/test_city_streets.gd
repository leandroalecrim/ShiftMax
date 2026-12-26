extends TestCase
## Ruas das cidades: prédios, calçada, lombada, bueiro aberto e obra.

const DT := 1.0 / 60.0


func _track(segments := 600) -> Track:
	var track := Track.new()
	track.track_name = "Reta"
	track.add_section(0, segments, 0, 0.0, 0.0)
	return track


## Um jogador atravessa [param kind] a [param speed] (fração da máxima).
func _cross(kind: String, speed: float, x := 0.25) -> CarPhysics:
	var track := _track()
	RoadHazard.add(track, kind, 6, 0.0 if kind == RoadHazard.BUMP else 0.25)
	var race := Race.new(track, 3)
	var player := race.add_player("P", Color.BLUE, 840.0)
	race.setup_grid()
	race.state = Race.State.RUNNING
	player.place(0.0, x, track.length())
	player.car.speed = CarPhysics.MAX_SPEED * speed
	player.car.gearbox.gear = player.car.gearbox.gear_count()
	for i in 24:
		race.update(DT, {player: CarInput.new()})
	assert_true(player.z(track.length()) > 11.0 * Track.SEGMENT_LENGTH, "passou por %s" % kind)
	return player.car


func test_lombada_so_pune_quem_passa_correndo() -> void:
	for x: float in [-0.75, 0.25]:
		var fast := _cross(RoadHazard.BUMP, 1.0, x)
		assert_true(fast.damage > 0.0)
		assert_true(fast.speed < CarPhysics.MAX_SPEED * 0.9)
		assert_true(not fast.is_tumbling())
	assert_eq(_cross(RoadHazard.BUMP, 0.5).damage, 0.0)


func test_bueiro_aberto_pega_so_a_faixa_dele() -> void:
	assert_true(_cross(RoadHazard.MANHOLE, 1.0).speed < CarPhysics.MAX_SPEED * 0.85)
	assert_eq(_cross(RoadHazard.MANHOLE, 1.0, -0.25).damage, 0.0)


func test_bueiro_fechado_so_faz_barulho() -> void:
	var car := _cross(RoadHazard.LID, 1.0)
	assert_eq(car.jolt_kind, RoadHazard.LID)
	assert_eq(car.damage, 0.0)
	assert_near(car.speed, _cross(RoadHazard.LID, 1.0, -0.75).speed, 1.0, "não freia")
	var track := _track()
	RoadHazard.add(track, RoadHazard.LID, 6, 0.25)
	assert_true(RoadHazard.ahead(track, 0, 20, 0.25).is_empty(), "rival não desvia")


func test_cada_bueiro_tem_seu_som() -> void:
	for jolt: Array in EngineSound.JOLTS.values():
		assert_true(ResourceLoader.exists(Audio.SFX_DIR + jolt[0] + ".wav"), jolt[0])


func test_obra_freia_sem_capotar() -> void:
	var car := _cross(RoadHazard.ROADWORK, 1.0)
	assert_true(car.damage > 0.0)
	assert_true(not car.is_tumbling())


func test_cidades_com_predios_longe_da_pista_e_obstaculos_de_rua() -> void:
	var champ := Championship.load_file()
	var cities := 0
	for region in champ.region_count():
		for i in champ.races_per_region():
			var plan: Array = champ.race(region, i).get("streets", [])
			if plan.is_empty():
				continue
			cities += 1
			var track := champ.build_track(region, i)
			var buildings := 0
			for seg in track.segments:
				if not seg.has("street"):
					continue
				for obj in seg.scenery:
					var half := SceneryCatalog.width_in_road_units(obj.type) / 2.0
					if SceneryCatalog.is_solid(obj.type):
						assert_true(absf(obj.offset) - half > 1.1, "%s na pista" % obj.type)
					if SceneryCatalog.TYPES[obj.type].h > 1700.0:
						buildings += 1
			assert_true(buildings > 40, "%s: %d prédios" % [track.track_name, buildings])
			for item in track.hazards:
				if item.kind in RoadHazard.URBAN:
					assert_true(track.segments[item.index].has("street"), item.kind)
	assert_eq(cities, 18)


func test_ruas_iguais_a_cada_vez() -> void:
	var champ := Championship.load_file()
	var a := champ.build_track(0, 0)
	var b := champ.build_track(0, 0)
	for k in a.segments.size():
		assert_eq(a.segments[k].scenery, b.segments[k].scenery)
