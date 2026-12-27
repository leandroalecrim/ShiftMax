extends TestCase

const DT := 1.0 / 60.0


func test_ai_completes_test_track_lap_on_the_road() -> void:
	var track := Track.load_json("res://data/tracks/teste.json")
	var race := Race.new(track, 1)
	var rival := race.add_rival("IA", Color.RED, 1.0, 0.9, 0.5, 7)
	race.setup_grid()
	race.state = Race.State.RUNNING
	var offroad_frames := 0
	for i in int(60.0 / DT):
		race.update(DT, {})
		if rival.car.offroad:
			offroad_frames += 1
		if rival.finished:
			break
	assert_true(rival.finished, "a IA deve completar a volta")
	assert_true(
		offroad_frames < 30, "a IA quase não deve sair da pista (%d quadros)" % offroad_frames
	)


func test_ai_changes_lane_to_pass_slower_car() -> void:
	var track := Track.new()
	track.add_section(0, 400, 0, 0.0, 0.0)
	var race := Race.new(track)
	var fast := race.add_rival("Rápido", Color.RED, 1.0, 1.0, 0.0, 1)
	var slow := race.add_rival("Lento", Color.RED, 1.0, 1.0, 0.0, 2)
	var length := track.length()
	fast.place(1000.0, 0.0, length)
	slow.place(1000.0 + 6 * Track.SEGMENT_LENGTH, 0.0, length)
	fast.ai.target_x = 0.0
	fast.car.speed = CarPhysics.MAX_SPEED
	slow.car.speed = CarPhysics.MAX_SPEED * 0.3
	fast.ai.think(fast, race.racers, track, DT)
	assert_true(absf(fast.ai.target_x) > 0.1, "deve escolher outra faixa")


func test_ai_changes_lane_to_pass_lapped_car() -> void:
	var track := Track.new()
	track.add_section(0, 400, 0, 0.0, 0.0)
	var race := Race.new(track)
	var fast := race.add_rival("Rápido", Color.RED, 1.0, 1.0, 0.0, 1)
	var lapped := race.add_rival("Retardatário", Color.RED, 1.0, 1.0, 0.0, 2)
	var length := track.length()
	fast.place(1000.0, 0.0, length)
	lapped.place(1000.0 + 6 * Track.SEGMENT_LENGTH, 0.0, length)
	fast.lap = 3
	fast.ai.target_x = 0.0
	fast.car.speed = CarPhysics.MAX_SPEED
	lapped.car.speed = CarPhysics.MAX_SPEED * 0.3
	fast.ai.think(fast, race.racers, track, DT)
	assert_true(absf(fast.ai.target_x) > 0.1, "deve desviar do retardatário")


func test_ai_brakes_before_tight_curve() -> void:
	var track := Track.new()
	track.add_section(0, 20, 0, 0.0, 0.0)
	track.add_section(0, 100, 0, 6.0, 0.0)
	var racer := Racer.new()
	racer.ai = RivalAI.new(0.9, 0.0)
	racer.car.position = 5 * Track.SEGMENT_LENGTH
	racer.car.speed = CarPhysics.MAX_SPEED
	var input := racer.ai.think(racer, [racer], track, DT)
	assert_true(input.brake > 0.0, "deve frear antes da curva fechada")


func test_ai_weaves_smoothly_across_the_road() -> void:
	var track := Track.new()
	track.add_section(0, 2000, 0, 0.0, 0.0)
	var race := Race.new(track)
	var rival := race.add_rival("IA", Color.RED, 1.0, 0.9, 0.5, 3)
	rival.place(1000.0, 0.0, track.length())
	rival.car.speed = CarPhysics.MAX_SPEED * 0.8
	race.state = Race.State.RUNNING
	var min_x := INF
	var max_x := -INF
	var last_vx := 0.0
	var max_accel := 0.0
	var last_x := rival.car.x
	for i in int(20.0 / DT):
		race.update(DT, {})
		var vx := (rival.car.x - last_x) / DT
		if i > 0:
			max_accel = maxf(max_accel, absf(vx - last_vx) / DT)
		last_vx = vx
		last_x = rival.car.x
		min_x = minf(min_x, rival.car.x)
		max_x = maxf(max_x, rival.car.x)
	assert_true(max_x - min_x > 0.8, "deve ziguezaguear pela pista (%.2f)" % (max_x - min_x))
	assert_true(absf(min_x) < 0.9 and absf(max_x) < 0.9, "deve ficar dentro da pista")
	assert_true(max_accel < 3.0, "sem trancos laterais (%.2f)" % max_accel)


func test_autopilot_holds_its_line() -> void:
	var track := Track.new()
	track.add_section(0, 400, 0, 0.0, 0.0)
	var race := Race.new(track)
	var racer := race.add_rival("Auto", Color.RED, 1.0, 0.9, 0.0, 5)
	racer.ai.weave = false
	racer.ai.target_x = 0.3
	racer.place(1000.0, 0.3, track.length())
	racer.car.speed = CarPhysics.MAX_SPEED * 0.6
	race.state = Race.State.RUNNING
	for i in int(5.0 / DT):
		race.update(DT, {})
	assert_near(racer.car.x, 0.3, 0.05, "o piloto automático não ziguezagueia")
