extends TestCase
## Faixas de pedestres, rachaduras e o que a pista faz com o carro.

const DT := 1.0 / 60.0


func _street(seed_value := 3) -> Track:
	var race := {"seed": seed_value, "length": 1500, "hilliness": 0.0, "streets": [2, 400]}
	return TrackGenerator.generate(race, {})


func _straight() -> Track:
	var track := Track.new()
	track.track_name = "Reta"
	track.add_section(0, 600, 0, 0.0, 0.0)
	return track


func _race(track: Track, at: float, x: float) -> Race:
	var race := Race.new(track, 3)
	var player := race.add_player("P", Color.BLUE, 840.0)
	race.setup_grid()
	race.state = Race.State.RUNNING
	player.place(at, x, track.length())
	player.car.speed = CarPhysics.MAX_SPEED
	player.car.gearbox.gear = player.car.gearbox.gear_count()
	return race


func test_faixas_so_nas_ruas_e_longe_dos_obstaculos() -> void:
	var champ := Championship.load_file()
	var cities := 0
	for region in champ.region_count():
		for i in champ.races_per_region():
			var track := champ.build_track(region, i)
			assert_eq(track.crossings.size() > 0, champ.race(region, i).has("streets"))
			cities += 1 if track.crossings.size() > 0 else 0
			for crossing in track.crossings:
				for k in RoadCrossing.SIZE:
					var seg := track.segments[crossing.index + k]
					assert_true(seg.has("street") and not seg.has("hazards"))
	assert_true(cities >= 16, "%d cidades" % cities)


func test_pessoas_correm_e_nunca_sao_atropeladas() -> void:
	var ran := 0
	for seed_value in 6:
		var track := _street(seed_value)
		for crossing in track.crossings:
			for x: float in [-0.75, -0.25, 0.25, 0.75]:
				var from: float = (crossing.index - 200) * Track.SEGMENT_LENGTH
				var race := _race(track, from, x)
				var car := race.racers[0].car
				for i in int(4.0 / DT):
					car.x = x
					car.speed = CarPhysics.MAX_SPEED
					race.update(DT, {race.racers[0]: CarInput.new()})
					assert_true(car.jolt_kind != RoadCrossing.PERSON, "encostou")
					for person: Dictionary in crossing.people:
						ran += 1 if person.running and absf(person.x) < 0.9 else 0
	assert_true(ran > 300, "%d quadros com gente na pista" % ran)


func test_desviar_para_cima_da_pessoa_so_da_um_susto() -> void:
	var track := _street()
	var crossing := track.crossings[0]
	var person: Dictionary = crossing.people[0]
	var race := _race(track, (person.index - 1) * Track.SEGMENT_LENGTH, 0.0)
	# Raspando: em cheio seria atropelamento (veja test_ambulance.gd).
	person.x = 0.15
	person.running = true
	var racer := race.racers[0]
	var car := racer.car
	racer.save_previous()
	car.position += 2.0 * Track.SEGMENT_LENGTH
	RoadCrossing.touch(track, racer)
	assert_eq(car.jolt_kind, RoadCrossing.PERSON)
	assert_true(car.speed < CarPhysics.MAX_SPEED * 0.8)
	assert_eq(car.damage, 0.0)
	assert_true(absf(person.x) > 0.2, "saltou para longe")
	RoadCrossing.reset(track)
	assert_eq(person.x, person.home)


func test_poca_em_alta_faz_aquaplanar() -> void:
	for fast in [true, false]:
		var track := _straight()
		RoadHazard.add(track, "puddle", 20, 0.25)
		var race := _race(track, 0.0, 0.25)
		var car := race.racers[0].car
		car.speed = CarPhysics.MAX_SPEED * (1.0 if fast else 0.4)
		var most := 0.0
		for i in int(1.6 / DT):
			race.update(DT, {race.racers[0]: CarInput.new()})
			most = maxf(most, car.aqua)
		assert_eq(most > 0.0, fast)
		var slid := absf(car.x - 0.25)
		assert_true(slid < 0.25, "leve: %.2f" % slid)
		assert_eq(slid > 0.04, fast, "escorregou %.2f" % slid)


func test_lugar_seco_tem_mais_rachaduras() -> void:
	var counts := []
	for dryness: float in [0.0, 0.5, 1.0]:
		var track := TrackGenerator.generate({"seed": 4, "length": 1500, "dryness": dryness}, {})
		var cracked := 0
		for seg in track.segments:
			cracked += 1 if seg.has("cracks") else 0
			for crack: Array in seg.get("cracks", []):
				assert_true(crack[0] >= -0.001 and crack[2] <= 1.001, str(crack))
				assert_true(absf(crack[1]) <= 1.0 and absf(crack[3]) <= 1.0)
		counts.append(cracked)
	assert_true(counts[0] > 0 and counts[1] > counts[0] and counts[2] > counts[1], str(counts))


func test_terra_nao_racha() -> void:
	var race := {"seed": 4, "length": 1200, "dryness": 1.0, "surfaces": [["dirt"]]}
	for seg in TrackGenerator.generate(race, {}).segments:
		assert_true(not seg.has("cracks"))
