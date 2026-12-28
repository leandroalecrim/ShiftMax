extends TestCase
## Pisos e obstáculos típicos de cada lugar.

const DT := 1.0 / 60.0


func _track(segments := 600) -> Track:
	var track := Track.new()
	track.track_name = "Reta"
	track.add_section(0, segments, 0, 0.0, 0.0)
	return track


## Corrida só com um jogador já a toda, na linha [param x].
func _race(track: Track, x := 0.25) -> Race:
	var race := Race.new(track, 3)
	var player := race.add_player("P", Color.BLUE, 840.0)
	race.setup_grid()
	race.state = Race.State.RUNNING
	player.place(0.0, x, track.length())
	player.car.speed = CarPhysics.MAX_SPEED
	player.car.gearbox.gear = player.car.gearbox.gear_count()
	return race


func _drive(race: Race, seconds: float) -> void:
	var input := CarInput.new()
	input.accelerate = 1.0
	for i in int(seconds / DT):
		race.update(DT, {race.racers[0]: input})


func test_corridas_usam_pisos_e_obstaculos_que_existem() -> void:
	var champ := Championship.load_file()
	for region in champ.region_count():
		var special := 0
		for i in champ.races_per_region():
			var race := champ.race(region, i)
			for entry: Array in race.get("surfaces", []):
				assert_true(RoadSurface.KINDS.has(entry[0]), str(entry))
			for entry: Array in race.get("hazards", []):
				assert_true(RoadHazard.is_known(entry[0]), str(entry))
			if race.has("surfaces") or race.has("hazards"):
				special += 1
		assert_eq(special, champ.races_per_region(), champ.region(region).name)


func test_mesma_pista_mesmos_obstaculos_longe_da_largada() -> void:
	var champ := Championship.load_file()
	for region in champ.region_count():
		var track := champ.build_track(region, 1)
		assert_eq(champ.build_track(region, 1).hazards, track.hazards)
		for item in track.hazards:
			assert_true(item.index >= RoadHazard.FIRST)
			assert_true(item.index + item.size <= track.segments.size() - RoadHazard.LAST)


func test_sempre_sobra_faixa_livre() -> void:
	var champ := Championship.load_file()
	for region in champ.region_count():
		for i in champ.races_per_region():
			var track := champ.build_track(region, i)
			for item in track.hazards:
				var free := RoadHazard.LANES.filter(func(x): return not RoadHazard.blocks(item, x))
				assert_true(free.size() >= 1, "%s: %s" % [track.track_name, item.kind])


func test_buraco_tira_velocidade_so_de_quem_passa_em_cima() -> void:
	for x: float in [0.25, -0.25]:
		var track := _track()
		RoadHazard.add(track, RoadHazard.POTHOLE, 30, 0.25)
		var race := _race(track, x)
		_drive(race, 0.8)
		var car := race.racers[0].car
		assert_eq(car.damage > 0.0, x > 0.0)
		assert_eq(car.speed < CarPhysics.MAX_SPEED * 0.97, x > 0.0)


func test_bicho_foge_antes_do_carro_chegar_e_depois_volta() -> void:
	for kind: String in RoadHazard.ANIMALS:
		var track := _track()
		var animal := RoadHazard.add(track, kind, 90, 0.25)
		var race := _race(track)
		_drive(race, 1.7)
		assert_true(race.racers[0].z(track.length()) > 91.0 * Track.SEGMENT_LENGTH)
		assert_true(absf(animal.x) > 1.0, "%s saiu da pista" % kind)
		assert_eq(race.racers[0].car.damage, 0.0, kind)
		race.racers[0].car.speed = 0.0
		for i in int(12.0 / DT):
			RoadHazard.step(track, race.racers, DT)
		assert_true(absf(animal.x) < 1.0, "%s voltou" % kind)


func test_bicho_anda_com_as_pernas_e_para_na_beira() -> void:
	var track := _track()
	var animal := RoadHazard.add(track, "donkey", 200, -0.5)
	var nobody: Array[Racer] = []
	var seen := {}
	for i in int(1.0 / RoadHazard.GAIT_WALK / DT) + 1:
		RoadHazard.step(track, nobody, DT)
		seen[RoadHazard.pose(animal)] = true
	assert_eq(seen.size(), RoadHazard.GAIT_FRAMES, "uma passada mostra todos os quadros")
	animal.scared = 1.0
	animal.x = RoadHazard.VERGE
	assert_eq(RoadHazard.pose(animal), "")
	assert_eq(RoadHazard.pose(RoadHazard.add(track, "old_sofa", 210, 0.25)), "")


func test_bicho_nao_se_assusta_com_carro_longe() -> void:
	var track := _track()
	var animal := RoadHazard.add(track, "capybara", 200, 0.25)
	var race := _race(track)
	_drive(race, 0.5)
	assert_eq(animal.scared, 0.0)


func test_batida_no_bicho_so_tira_velocidade() -> void:
	var track := _track()
	var animal := RoadHazard.add(track, "zebu", 6, 0.25)  # Perto demais para fugir.
	var race := _race(track)
	_drive(race, 0.3)
	var car := race.racers[0].car
	assert_true(animal.safe > 0.0, "bateu")
	assert_true(not car.is_tumbling())
	assert_true(car.speed < CarPhysics.MAX_SPEED * 0.8)


func test_bichos_na_escala_do_carro() -> void:
	var car := CarPhysics.CAR_WIDTH * Track.ROAD_WIDTH
	for kind: String in RoadHazard.ANIMALS:
		var width: float = SceneryCatalog.TYPES[kind].w
		assert_true(width > car * 0.35 and width < car * 1.35, kind)


func test_coisas_largadas_tiram_velocidade_sem_capotar() -> void:
	for kind: String in RoadDebris.KINDS:
		var track := _track()
		var item := RoadHazard.add(track, kind, 40, 0.25)
		var race := _race(track)
		_drive(race, 0.8)
		var car := race.racers[0].car
		assert_eq(car.tumble, CarPhysics.Tumble.NONE, kind)
		assert_true(car.damage > 0.0, kind)
		assert_true(item.has("gone"), kind)
		RoadHazard.reset(track)
		assert_true(not item.has("gone"), "volta na corrida seguinte")


func test_destruido_nao_volta_na_volta_seguinte() -> void:
	for kind: String in RoadDebris.KINDS.keys() + [RoadHazard.ROADWORK]:
		var track := _track(200)
		RoadHazard.add(track, kind, 40, 0.25)
		var race := _race(track)
		_drive(race, 0.8)
		var car := race.racers[0].car
		assert_true(car.damage > 0.0, kind)
		assert_true(RoadDebris.CHIPS.has(kind), kind)
		var damage := car.damage
		var lap: int = race.racers[0].lap
		_drive(race, 12.0)
		assert_true(race.racers[0].lap > lap, "deu a volta")
		assert_eq(car.damage, damage, kind)
		assert_true(RoadHazard.ahead(track, 30, 20, 0.25).is_empty(), "rival não desvia")


func test_obstaculos_combinam_com_o_chao_e_ficam_espacados() -> void:
	var champ := Championship.load_file()
	for region in champ.region_count():
		for i in champ.races_per_region():
			var track := champ.build_track(region, i)
			var starts: Array[int] = []
			for item in track.hazards:
				starts.append(item.index)
				var earth := RoadSurface.is_earth(track.segments[item.index])
				if item.kind in [RoadHazard.MANHOLE, RoadHazard.LID, RoadHazard.BUMP]:
					assert_true(not earth, "%s: %s na terra" % [track.track_name, item.kind])
				if item.kind == RoadHazard.WASHBOARD:
					assert_true(earth, track.track_name)
				if item.kind == RoadHazard.POTHOLE:
					assert_eq(item.earth, earth, track.track_name)
				for k in range(item.index, item.index + item.size):
					assert_true(not track.segments[k].has("cracks"), track.track_name)
			starts.sort()
			for k in range(1, starts.size()):
				assert_true(starts[k] - starts[k - 1] >= RoadHazard.GAP, track.track_name)


func test_lombada_mais_alta_pula_mais_em_alta_velocidade() -> void:
	var order := SpeedBump.KINDS.keys()
	order.sort_custom(func(a, b): return SpeedBump.KINDS[a].height < SpeedBump.KINDS[b].height)
	var last := 0.0
	for variant: String in order:
		var item := {}
		SpeedBump.set_variant(item, variant)
		var fast := SpeedBump.power(item, 1.0)
		assert_true(fast > last, variant)
		assert_true(SpeedBump.power(item, 0.4) < fast * 0.7, "%s devagar" % variant)
		assert_eq(SpeedBump.damage(item, 0.5), 0.0)
		last = fast


func test_pombas_levantam_voo_e_voltam() -> void:
	var track := _track()
	for seg in track.segments:
		seg["street"] = true
	Pigeons.install(track, 1)
	assert_true(track.flocks.size() >= 4)
	var flock: Dictionary = track.flocks[0]
	assert_eq(flock.fly, -1.0)
	var race := _race(track)
	_drive(race, flock.index / 60.0 + 0.1)
	assert_true(flock.fly > 0.0, "voou antes de o carro chegar")
	assert_eq(race.racers[0].car.damage, 0.0)
	race.racers[0].car.speed = 0.0
	for i in int((Pigeons.BACK + 1.0) / DT):
		Pigeons.step(track, race.racers, DT)
	assert_eq(flock.fly, -1.0, "voltou")


func test_lama_segura_e_agua_tira_aderencia() -> void:
	var track := _track()
	RoadHazard.add(track, "mud", 30, 0.25)
	var race := _race(track)
	_drive(race, 0.6)
	assert_true(race.racers[0].car.speed < CarPhysics.MAX_SPEED * 0.92)
	var car := CarPhysics.new()
	car.x = 0.25
	var wet := _track()
	RoadHazard.add(wet, "puddle", 0, 0.25)
	car.position = 3 * Track.SEGMENT_LENGTH
	car.update(DT, CarInput.new(), wet, 0.0)
	assert_eq(car.patch, "puddle")
	assert_near(car.current_grip(), RoadHazard.PATCHES.puddle.grip)


func test_terra_e_mais_lenta_e_escorrega_mais() -> void:
	var track := _track()
	RoadSurface.install(track, [["dirt"]])
	var race := _race(track)
	_drive(race, 4.0)
	var car := race.racers[0].car
	assert_eq(car.surface, "dirt")
	assert_true(RoadSurface.is_loose(car))
	assert_near(car.speed_percent(), RoadSurface.KINDS.dirt.speed, 0.02)
	assert_near(car.current_grip(), RoadSurface.KINDS.dirt.grip)


func test_trechos_deixam_asfalto_na_largada_e_ponte_cobre_a_terra() -> void:
	var track := _track(1000)
	RoadSurface.install(track, [["dirt", 2, 200], ["wood", 2, 16]])
	assert_true(not track.segments[0].has("surface"))
	assert_true(not track.segments[-1].has("surface"))
	var count := {}
	for seg in track.segments:
		var id: String = seg.get("surface", "")
		count[id] = count.get(id, 0) + 1
	assert_eq(count.wood, 32)
	assert_eq(count.dirt, 400 - 32)


func test_rival_desvia() -> void:
	var track := _track()
	for i in 8:
		RoadHazard.add(track, "old_sofa", 80 + i * 60, RoadHazard.LANES[i % 4])
	var race := Race.new(track, 2)
	var rival := race.add_rival("R", Color.RED, 1.0, 0.9, 0.0)
	race.setup_grid()
	race.state = Race.State.RUNNING
	for i in 60 * 14:
		race.update(DT, {})
	assert_true(rival.z(track.length()) > 0.0)
	assert_near(rival.car.damage, 0.0, 0.001, "nenhum sofá")


func test_recomecar_devolve_os_bichos() -> void:
	var track := _track()
	var animal := RoadHazard.add(track, "donkey", 40, -0.25)
	animal.scared = 3.0
	animal.x = 2.0
	_race(track)
	assert_near(animal.x, -0.25)
	assert_eq(animal.scared, 0.0)
