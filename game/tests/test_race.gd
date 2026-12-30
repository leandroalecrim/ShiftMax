extends TestCase

const DT := 1.0 / 60.0


func _track(segments := 300) -> Track:
	var track := Track.new()
	track.add_section(0, segments, 0, 0.0, 0.0)
	track.laps = 2
	return track


func _full() -> CarInput:
	var input := CarInput.new()
	input.accelerate = 1.0
	return input


func test_grid_puts_player_last_behind_line() -> void:
	var race := Race.new(_track())
	var player := race.add_player("P", Color.BLUE, 840.0)
	for i in 5:
		race.add_rival("R%d" % i, Color.RED, 0.9, 0.9, 0.5, i)
	race.setup_grid()
	var length := race.track.length()
	for r in race.racers:
		assert_true(r.distance(length) < 0.0, "%s deve largar atrás da linha" % r.name)
		assert_eq(r.lap, 0)
	assert_eq(race.position_of(player), 6, "jogador larga em último")


func test_countdown_holds_cars() -> void:
	var race := Race.new(_track())
	var player := race.add_player("P", Color.BLUE, 840.0)
	race.setup_grid()
	var start := player.distance(race.track.length())
	for i in int(2.0 / DT):
		race.update(DT, {player: _full()})
	assert_eq(race.state, Race.State.COUNTDOWN)
	assert_near(player.distance(race.track.length()), start)
	for i in int(1.5 / DT):
		race.update(DT, {player: _full()})
	assert_eq(race.state, Race.State.RUNNING)


func test_laps_and_finish() -> void:
	var race := Race.new(_track(200), 2)
	var player := race.add_player("P", Color.BLUE, 840.0)
	race.setup_grid()
	var seen_lap_one := false
	for i in int(60.0 / DT):
		race.update(DT, {player: _full()})
		seen_lap_one = seen_lap_one or player.lap == 1
		if race.state == Race.State.FINISHED:
			break
	assert_true(seen_lap_one)
	assert_true(player.finished, "deve terminar 2 voltas")
	assert_eq(race.state, Race.State.FINISHED)
	assert_true(race.clock > 0.0 and absf(player.finish_time - race.clock) < 0.1)


func test_position_and_leader_match_the_standings() -> void:
	var race := Race.new(_track())
	for i in 6:
		var r := race.add_player("J%d" % i, Color.BLUE, 0.0)
		r.lap = 1 + i % 3
		r.car.position = (i * 37 % 11) * 900.0
	race.racers[2].finished = true
	race.racers[4].finished = true
	race.finish_order.assign([race.racers[4], race.racers[2]])
	for state in 2:
		var order := race.standings()
		assert_eq(race.leader(), order[0])
		for r in race.racers:
			assert_eq(race.position_of(r), order.find(r) + 1, r.name)
		for r in race.racers:
			r.finished = false
		race.finish_order.clear()


func test_standings_order_by_distance() -> void:
	var race := Race.new(_track())
	var a := race.add_rival("A", Color.RED, 1.0, 1.0, 0.0)
	var b := race.add_rival("B", Color.RED, 1.0, 1.0, 0.0)
	var length := race.track.length()
	a.place(1000.0, 0.0, length)
	b.place(3000.0, 0.0, length)
	assert_eq(race.standings()[0], b)
	assert_eq(race.position_of(a), 2)


func test_rear_end_collision_slows_car_behind() -> void:
	var race := Race.new(_track())
	var behind := race.add_rival("Atrás", Color.RED, 1.0, 1.0, 0.0)
	var ahead := race.add_rival("Frente", Color.RED, 1.0, 1.0, 0.0)
	var length := race.track.length()
	behind.place(1000.0, 0.0, length)
	ahead.place(1000.0 + Track.SEGMENT_LENGTH, 0.0, length)
	behind.car.speed = CarPhysics.MAX_SPEED
	ahead.car.speed = CarPhysics.MAX_SPEED * 0.5
	race._resolve_car_collisions(length)
	assert_near(behind.car.speed, CarPhysics.MAX_SPEED * Race.BUMP_SPEED_KEEP)
	assert_true(behind.car.crashed)


func test_lapped_car_still_collides() -> void:
	var race := Race.new(_track())
	var leader := race.add_player("Líder", Color.BLUE, 840.0)
	var lapped := race.add_rival("Retardatário", Color.RED, 1.0, 1.0, 0.0)
	var length := race.track.length()
	# No meio da reta e com a linha de chegada entre os dois.
	for start: float in [1000.0, length - Track.SEGMENT_LENGTH / 2.0]:
		for laps_behind: int in [1, 2]:
			race._bump_timer.clear()
			leader.place(start, 0.0, length)
			lapped.place(fposmod(start + Track.SEGMENT_LENGTH, length), 0.0, length)
			leader.lap = 4
			lapped.lap = 4 - laps_behind
			leader.car.crashed = false
			leader.car.speed = CarPhysics.MAX_SPEED
			lapped.car.speed = CarPhysics.MAX_SPEED * 0.5
			race._resolve_car_collisions(length)
			assert_near(leader.car.speed, CarPhysics.MAX_SPEED * Race.BUMP_SPEED_KEEP)
			assert_true(leader.car.crashed, "líder bate no retardatário")
			assert_near(lapped.car.speed, CarPhysics.MAX_SPEED * 0.5)


func test_lapped_car_hits_leader_ahead() -> void:
	var race := Race.new(_track())
	var leader := race.add_player("Líder", Color.BLUE, 840.0)
	var lapped := race.add_rival("Retardatário", Color.RED, 1.0, 1.0, 0.0)
	var length := race.track.length()
	lapped.place(1000.0, 0.0, length)
	leader.place(1000.0 + Track.SEGMENT_LENGTH, 0.0, length)
	leader.lap = 3
	lapped.car.speed = CarPhysics.MAX_SPEED
	leader.car.speed = CarPhysics.MAX_SPEED * 0.5
	race._resolve_car_collisions(length)
	assert_near(lapped.car.speed, CarPhysics.MAX_SPEED * Race.BUMP_SPEED_KEEP)
	assert_eq(race.position_of(leader), 1, "a classificação continua contando voltas")


func test_repeated_bumps_do_not_stack_damage() -> void:
	var race := Race.new(_track())
	var behind := race.add_rival("Atrás", Color.RED, 1.0, 1.0, 0.0)
	var ahead := race.add_rival("Frente", Color.RED, 1.0, 1.0, 0.0)
	var length := race.track.length()
	behind.place(1000.0, 0.0, length)
	ahead.place(1000.0 + Track.SEGMENT_LENGTH, 0.0, length)
	ahead.car.speed = CarPhysics.MAX_SPEED * 0.5
	for i in 10:
		behind.car.speed = CarPhysics.MAX_SPEED
		race._resolve_car_collisions(length)
	assert_near(behind.car.damage, Race.BUMP_DAMAGE, 0.0001, "um dano por encostada")


func test_side_by_side_cars_do_not_collide() -> void:
	var race := Race.new(_track())
	var a := race.add_rival("A", Color.RED, 1.0, 1.0, 0.0)
	var b := race.add_rival("B", Color.RED, 1.0, 1.0, 0.0)
	var length := race.track.length()
	a.place(1000.0, -0.6, length)
	b.place(1100.0, 0.6, length)
	a.car.speed = CarPhysics.MAX_SPEED
	race._resolve_car_collisions(length)
	assert_near(a.car.speed, CarPhysics.MAX_SPEED)


func test_rubber_band_is_bounded() -> void:
	var race := Race.new(_track())
	var player := race.add_player("P", Color.BLUE, 840.0)
	var rival := race.add_rival("R", Color.RED, 0.9, 1.0, 0.0)
	var length := race.track.length()
	player.place(50000.0, 0.0, length)
	rival.place(0.0, 0.0, length)
	race._apply_rubber_band()
	assert_near(rival.car.power, 0.9 * (1.0 + Race.RUBBER_BAND))


func test_rivals_load_from_file() -> void:
	var race := Race.new(_track())
	race.add_rivals(Rivals.grid(""), 19)
	assert_eq(race.racers.size(), 19)
	assert_true(race.racers[0].ai != null)


func test_two_players_race_until_both_finish() -> void:
	var race := Race.new(_track(150), 1)
	var p1 := race.add_player("J1", Color.BLUE, 840.0)
	var p2 := race.add_player("J2", Color.GREEN, 840.0)
	race.setup_grid()
	assert_eq(race.position_of(p2), 2, "jogador 2 larga atrás do 1")
	var slow := CarInput.new()
	slow.accelerate = 0.5
	var finished_first := false
	for i in int(120.0 / DT):
		race.update(DT, {p1: _full(), p2: slow})
		if p1.finished and not p2.finished:
			finished_first = true
			assert_eq(race.state, Race.State.RUNNING, "espera o jogador 2")
		if race.state == Race.State.FINISHED:
			break
	assert_true(finished_first)
	assert_true(p2.finished)
	assert_eq(race.state, Race.State.FINISHED)
	assert_eq(race.standings()[0], p1)


func test_desenho_interpola_entre_tiques_sem_voltar_na_linha() -> void:
	var r := Racer.new()
	var length := 1000.0
	r.car.position = 990.0
	r.car.x = 0.0
	r.save_previous()
	r.car.position = 10.0  # Cruzou a linha de chegada neste tique.
	r.car.x = 0.4
	assert_near(r.render_position(0.0, length), 990.0)
	assert_near(r.render_position(0.5, length), 0.0)
	assert_near(r.render_position(1.0, length), 10.0)
	assert_near(r.render_x(0.25), 0.1)


func test_update_guarda_posicao_anterior_para_o_desenho() -> void:
	var race := Race.new(_track())
	var player := race.add_player("P1", Color.RED, 0.0)
	race.setup_grid()
	race.state = Race.State.RUNNING
	var length := race.track.length()
	var before := player.car.position
	race.update(DT, {player: _full()})
	race.update(DT, {player: _full()})
	var mid := player.render_position(0.5, length)
	assert_true(mid > before, "interpolado deve ficar à frente do início")
	assert_true(mid < player.car.position, "e atrás da posição atual")
