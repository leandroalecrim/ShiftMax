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
