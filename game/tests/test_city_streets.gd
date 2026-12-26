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


## Um jogador na rua, da posição [param from_x], com o volante em [param steer]
## por [param ticks] tiques. Guarda em [param events] o que ele pegou.
func _along_curb(from_x: float, steer: float, ticks: int, events: Array) -> CarPhysics:
	var track := _track()
	CityCurb.install(track, RandomNumberGenerator.new(), 0, 600, CityStreets.FRONT)
	var car := CarPhysics.new()
	car.position = 10.0 * Track.SEGMENT_LENGTH
	car.x = from_x
	car.speed = CarPhysics.MAX_SPEED
	car.gearbox.gear = car.gearbox.gear_count()
	var input := CarInput.new()
	input.accelerate = 1.0
	input.steer = steer
	for i in ticks:
		car.update(DT, input, track, 0.0)
		if car.jolted:
			events.append(car.jolt_kind)
	return car


func test_encostar_no_meio_fio_raspa_e_freia() -> void:
	var free := _along_curb(0.5, 0.0, 60, [])
	var events := []
	var scraping := _along_curb(0.98, 0.0, 60, events)
	assert_eq(scraping.curb, CityCurb.SCRAPE)
	assert_eq(events, [], "encostar de leve não é batida")
	assert_true(scraping.speed < free.speed - CarPhysics.MAX_SPEED * 0.15)


func test_subir_na_calcada_bate_e_pune_mais() -> void:
	var events := []
	var car := _along_curb(0.8, 1.0, 60, events)
	assert_eq(events, ["curb_touch", "curb"])
	assert_eq(car.curb, CityCurb.SIDEWALK)
	assert_true(car.damage > 0.0 and not car.is_tumbling())
	assert_true(car.speed < CarPhysics.MAX_SPEED * 0.65)


func test_descer_da_calcada_nao_machuca() -> void:
	var events := []
	var car := _along_curb(1.05, -1.0, 40, events)
	assert_eq(events, ["curb_drop"])
	assert_eq(car.damage, 0.0)
	assert_eq(car.curb, CityCurb.NONE)


func test_calcada_tem_os_dois_tipos_de_bueiro() -> void:
	var kinds := {}
	for seg in Championship.load_file().build_track(0, 0).segments:
		for drain: Array in seg.get("drains", []):
			kinds[drain[1]] = true
	assert_eq(kinds.size(), 2)
