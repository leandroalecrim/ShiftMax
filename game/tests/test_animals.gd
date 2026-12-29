extends TestCase
## Bichos de cada região: nenhum é atropelado.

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


func test_todo_bicho_aparece_em_alguma_corrida() -> void:
	var champ := Championship.load_file()
	var seen := {}
	for region in champ.region_count():
		for i in champ.races_per_region():
			for item in champ.build_track(region, i).hazards:
				seen[item.kind] = true
	for kind: String in RoadHazard.ANIMALS:
		assert_true(seen.has(kind), kind)


func test_nenhum_bicho_e_atropelado_nem_por_quem_mira_nele() -> void:
	for kind: String in RoadHazard.ANIMALS:
		var track := _track()
		var animal := RoadHazard.add(track, kind, 90, 0.25)
		var race := _race(track)
		var car := race.racers[0].car
		var reach: float = animal.half + CarPhysics.CAR_WIDTH / 2.0
		var length := track.length()
		for i in int(2.0 / DT):
			# Segue o bicho até quase em cima dele, também fora da pista.
			if race.racers[0].z(length) < 84.0 * Track.SEGMENT_LENGTH:
				car.x = animal.x
			var before := race.racers[0].z(length) < 90.0 * Track.SEGMENT_LENGTH
			_drive(race, DT * 1.01)
			if before and race.racers[0].z(length) >= 90.0 * Track.SEGMENT_LENGTH:
				assert_true(absf(animal.x - car.x) >= reach, "%s escapou" % kind)
		assert_eq(car.damage, 0.0, kind)
		assert_true(not car.is_tumbling(), kind)


func test_bicho_em_cima_do_carro_salta_e_o_carro_freia_sem_dano() -> void:
	var track := _track()
	var animal := RoadHazard.add(track, "buffalo", 20, 0.25)
	var race := _race(track)
	var me := race.racers[0]
	me.place(20.0 * Track.SEGMENT_LENGTH - 50.0, 0.25, track.length())
	me.save_previous()
	me.car.position += 100.0
	me.car.speed = CarPhysics.MAX_SPEED
	RoadHazard.touch(track, me)
	assert_true(absf(animal.x - me.car.x) > animal.half + CarPhysics.CAR_WIDTH / 2.0)
	assert_near(me.car.speed, CarPhysics.MAX_SPEED * RoadHazard.ANIMAL_KEEP)
	assert_eq(me.car.damage, 0.0)
	assert_true(not me.car.crashed)


func test_bicho_da_beira_foge_de_quem_sai_da_pista() -> void:
	for kind: String in ShyAnimals.KINDS:
		var track := _track()
		track.add_scenery(90, kind, 1.5)
		var obj: Dictionary = track.segments[90].scenery.back()
		var race := _race(track, 1.5)
		var car := race.racers[0].car
		for i in int(4.0 / DT):
			car.x = 1.5
			_drive(race, DT * 1.01)
		assert_true(race.racers[0].z(track.length()) > 91.0 * Track.SEGMENT_LENGTH, kind)
		assert_true(obj.offset > 1.5 + CarPhysics.CAR_WIDTH / 2.0, "%s fugiu" % kind)
		assert_eq(car.damage, 0.0, kind)
		ShyAnimals.reset(track)
		assert_near(obj.offset, 1.5)
