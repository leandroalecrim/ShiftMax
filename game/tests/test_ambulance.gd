extends TestCase
## Atropelamento na faixa de pedestres e o socorro na volta seguinte.

const DT := 1.0 / 60.0


func _street(seed_value := 3) -> Track:
	var race := {"seed": seed_value, "length": 1500, "hilliness": 0.0, "streets": [2, 400]}
	return TrackGenerator.generate(race, {})


func _race(track: Track, at: float, x := 0.0) -> Race:
	var race := Race.new(track, 3)
	var player := race.add_player("P", Color.BLUE, 840.0)
	race.setup_grid()
	race.state = Race.State.RUNNING
	player.place(at, x, track.length())
	player.car.speed = CarPhysics.MAX_SPEED
	player.car.gearbox.gear = player.car.gearbox.gear_count()
	return race


## Corrida em que o jogador acabou de passar por cima da primeira pessoa.
func _hit(track: Track, speed := 1.0) -> Race:
	var person: Dictionary = track.crossings[0].people[0]
	var race := _race(track, (person.index - 1) * Track.SEGMENT_LENGTH)
	var racer := race.racers[0]
	racer.car.speed = CarPhysics.MAX_SPEED * speed
	person.x = 0.02
	person.running = true
	racer.save_previous()
	racer.car.position += 2.0 * Track.SEGMENT_LENGTH
	RoadCrossing.touch(track, racer)
	return race


func _drive(race: Race, segments: int) -> void:
	var car := race.racers[0].car
	for i in segments:
		car.x = 0.0
		car.speed = CarPhysics.MAX_SPEED
		race.update(DT, {race.racers[0]: CarInput.new()})


func test_em_cheio_e_em_alta_atropela() -> void:
	var track := _street()
	var race := _hit(track)
	assert_eq(race.racers[0].people_hit, 1)
	assert_eq(race.racers[0].car.jolt_kind, RoadCrossing.HIT)
	assert_true(race.racers[0].car.speed < CarPhysics.MAX_SPEED * 0.5)
	assert_true(track.crossings[0].has("rescue"))


func test_devagar_ou_rival_so_da_susto() -> void:
	assert_eq(_hit(_street(), 0.4).racers[0].people_hit, 0)
	var track := _street()
	var racer := Racer.new()
	racer.car.speed = CarPhysics.MAX_SPEED
	assert_true(not RoadCrossing._is_hit(racer, 0.0))
	racer.is_player = true
	assert_true(RoadCrossing._is_hit(racer, 0.0))
	racer.finished = true
	assert_true(not RoadCrossing._is_hit(racer, 0.0))
	assert_true(not track.crossings[0].has("rescue"))


## Um jogador que mira nas pessoas o tempo todo ainda erra quase sempre.
func test_continua_dificil_atropelar() -> void:
	var tries := 0
	var hits := 0
	for seed_value in 5:
		var track := _street(seed_value)
		for crossing in track.crossings:
			for start: float in [-0.5, 0.0, 0.5]:
				var race := _race(track, (crossing.index - 110) * Track.SEGMENT_LENGTH, start)
				var racer := race.racers[0]
				var person: Dictionary = crossing.people[0]
				for i in int(2.1 / DT):
					racer.car.speed = CarPhysics.MAX_SPEED
					var input := CarInput.new()
					if person.running:
						input.steer = clampf((person.x - racer.car.x) * 8.0, -1.0, 1.0)
					race.update(DT, {racer: input})
				tries += 1
				hits += mini(racer.people_hit, 1)
	print("  mirando: %d de %d" % [hits, tries])
	assert_true(hits > 0, "é possível")
	assert_true(hits < tries * 0.25, "%d de %d" % [hits, tries])


func test_ambulancia_vem_na_volta_seguinte_e_vai_embora() -> void:
	var track := _street()
	var before := []
	for seg in track.segments:
		before.append(seg.scenery.size())
	var race := _hit(track)
	var crossing := track.crossings[0]
	var person: Dictionary = crossing.people[0]
	var at: int = crossing.rescue.index
	assert_true(at >= 0)
	assert_true(not track.segments[at].has("rescue"), "só chega sem ninguém olhando")
	_drive(race, 60)
	assert_true(track.segments[at].has("rescue") and person.has("away"))
	assert_eq(crossing.rescue.time, 0.0)
	_drive(race, track.segments.size() - 90)
	assert_true(crossing.rescue.time > 0.5, "o socorro começou")
	_drive(race, 120)
	assert_true(not crossing.has("rescue") and not track.segments[at].has("rescue"))
	assert_true(person.has("away"), "não atravessa mais")
	for i in track.segments.size():
		assert_eq(track.segments[i].scenery.size(), before[i])
	RoadCrossing.reset(track)
	assert_true(not person.has("away") and not person.has("hurt"))


func test_recomecar_tira_a_ambulancia() -> void:
	var track := _street()
	var race := _hit(track)
	_drive(race, 60)
	race.setup_grid()
	for seg in track.segments:
		assert_true(not seg.has("rescue"))
		for obj in seg.scenery:
			assert_true(not obj.has("rescue"))


func test_toda_faixa_do_campeonato_tem_lugar_para_a_ambulancia() -> void:
	var champ := Championship.load_file()
	var total := 0
	var without := 0
	for region in champ.region_count():
		for i in champ.races_per_region():
			var track := champ.build_track(region, i)
			for crossing in track.crossings:
				total += 1
				without += 1 if Ambulance.find_spot(track, crossing.index, 1.0).x < 0 else 0
	assert_true(total > 0)
	assert_eq(without, 0, "de %d faixas" % total)


func test_multa_nao_deixa_o_saldo_negativo() -> void:
	var champ := Championship.load_file()
	var career := CareerState.new_career(champ, 0)
	career.money = 500
	var order := ["A", "B", career.player_name]
	var result := career.apply_race_result(champ, order, 0.0, 0, RoadCrossing.FINE)
	assert_eq(result.fine, RoadCrossing.FINE)
	assert_eq(career.money, 500 + champ.prize_for(3) - RoadCrossing.FINE)
	career.money = 0
	var last := []
	for i in 19:
		last.append("R%d" % i)
	result = career.apply_race_result(champ, last + [career.player_name], 0.0, 0, 4000)
	assert_eq(result.fine, 0)
	assert_eq(career.money, 0)
