extends TestCase

const DT := 1.0 / 60.0
const PLAYER_Z := 840.0


func _straight_track() -> Track:
	var track := Track.new()
	track.add_section(0, 500, 0, 0.0, 0.0)
	return track


func _curve_track(curve: float) -> Track:
	var track := Track.new()
	track.add_section(0, 500, 0, curve, 0.0)
	return track


func _input(accelerate := 0.0, brake := 0.0, steer := 0.0, nitro := false) -> CarInput:
	var input := CarInput.new()
	input.accelerate = accelerate
	input.brake = brake
	input.steer = steer
	input.nitro = nitro
	return input


func _run(car: CarPhysics, track: Track, input: CarInput, seconds: float) -> void:
	for i in int(seconds / DT):
		car.update(DT, input, track, PLAYER_Z)


func test_accelerates_up_to_max_speed() -> void:
	var car := CarPhysics.new()
	var track := _straight_track()
	_run(car, track, _input(1.0), 1.0)
	assert_true(car.speed > 0.0, "deve ganhar velocidade")
	_run(car, track, _input(1.0), 14.0)
	assert_near(car.speed, CarPhysics.MAX_SPEED, 30.0)
	assert_eq(car.speed_kmh(), 212)


func test_coasting_and_braking_slow_down() -> void:
	var car := CarPhysics.new()
	var track := _straight_track()
	car.speed = CarPhysics.MAX_SPEED
	_run(car, track, _input(), 1.0)
	var coasting := car.speed
	assert_true(coasting < CarPhysics.MAX_SPEED)
	_run(car, track, _input(0.0, 1.0), 0.5)
	assert_true(car.speed < coasting - CarPhysics.MAX_SPEED * 0.28, "freio deve ser forte")


func test_centrifugal_force_pushes_outward() -> void:
	var car := CarPhysics.new()
	car.speed = CarPhysics.MAX_SPEED
	_run(car, _curve_track(4.0), _input(1.0), 0.5)
	assert_true(car.x < 0.0, "curva à direita empurra para a esquerda")
	var slow := CarPhysics.new()
	slow.speed = CarPhysics.MAX_SPEED / 3.0
	_run(slow, _curve_track(4.0), _input(), 0.5)
	assert_true(absf(slow.x) < absf(car.x), "efeito cresce com a velocidade")


func test_offroad_limits_speed() -> void:
	var car := CarPhysics.new()
	car.x = 2.0
	car.speed = CarPhysics.MAX_SPEED
	_run(car, _straight_track(), _input(1.0), 3.0)
	assert_true(car.offroad)
	assert_true(car.speed < CarPhysics.MAX_SPEED * 0.75, "grama deve segurar o carro")


func test_nitro_uses_charge_and_boosts() -> void:
	var car := CarPhysics.new()
	car.gearbox.gear = car.gearbox.gear_count()
	var track := _straight_track()
	car.speed = CarPhysics.MAX_SPEED
	car.update(DT, _input(1.0, 0.0, 0.0, true), track, PLAYER_Z)
	assert_eq(car.nitro_charges, CarPhysics.DEFAULT_NITRO_CHARGES - 1)
	assert_true(car.is_nitro_active())
	car.update(DT, _input(1.0, 0.0, 0.0, true), track, PLAYER_Z)
	assert_eq(car.nitro_charges, CarPhysics.DEFAULT_NITRO_CHARGES - 1, "não acumula ativo")
	_run(car, track, _input(1.0), 2.5)
	assert_true(car.speed > CarPhysics.MAX_SPEED * 1.15, "nitro passa da velocidade máxima")
	_run(car, track, _input(1.0), 6.0)
	assert_true(not car.is_nitro_active())
	assert_near(car.speed, CarPhysics.MAX_SPEED, 1.0, "volta ao normal após o nitro")


func test_no_nitro_without_charges() -> void:
	var car := CarPhysics.new()
	car.nitro_charges = 0
	car.update(DT, _input(1.0, 0.0, 0.0, true), _straight_track(), PLAYER_Z)
	assert_true(not car.is_nitro_active())


func test_crash_into_solid_scenery() -> void:
	var track := _straight_track()
	for i in track.segments.size():
		track.add_scenery(i, "tree", 1.6)
	var car := CarPhysics.new()
	car.x = 1.6
	car.speed = CarPhysics.MAX_SPEED
	car.update(DT, _input(1.0), track, PLAYER_Z)
	assert_true(car.crashed)
	assert_near(car.speed, CarPhysics.MAX_SPEED * CarPhysics.CRASH_SPEED_KEEP, 200.0)
	assert_true(car.nudge < 0.0, "escorrega para o lado da pista")


func _crash_at(impact: float, offset := 1.6, car_x := 1.6) -> CarPhysics:
	var track := _straight_track()
	for i in track.segments.size():
		track.add_scenery(i, "tree", offset)
	var car := CarPhysics.new()
	car.x = car_x
	car.speed = CarPhysics.MAX_SPEED * impact
	car.update(DT, _input(1.0), track, PLAYER_Z)
	return car


func test_fast_head_on_crash_flips_the_car() -> void:
	var car := _crash_at(0.95)
	assert_true(car.crashed)
	assert_eq(car.tumble, CarPhysics.Tumble.FLIP)
	assert_true(car.tumble_dir < 0.0, "gira para o lado da pista")
	assert_near(car.damage, CarPhysics.FLIP_DAMAGE, 0.0001, "capotagem dá mais dano")


func test_crash_outcome_by_speed() -> void:
	assert_eq(_crash_at(0.5).tumble, CarPhysics.Tumble.NONE, "lenta: só tranco")
	assert_near(_crash_at(0.5).damage, CarPhysics.DAMAGE_PER_CRASH, 0.0001)
	assert_eq(_crash_at(0.65, -1.6, -1.6).tumble, CarPhysics.Tumble.SPIN)
	assert_true(_crash_at(0.65, -1.6, -1.6).tumble_dir > 0.0)
	assert_eq(_crash_at(0.83).tumble, CarPhysics.Tumble.SPIN_LONG)


func test_graze_never_flips() -> void:
	# Pega só a ponta do obstáculo: no máximo o rodopio curto.
	var reach := (CarPhysics.CAR_WIDTH + SceneryCatalog.width_in_road_units("tree")) / 2.0
	var car := _crash_at(0.95, 1.6, 1.6 - reach + 0.02)
	assert_true(car.crashed)
	assert_eq(car.tumble, CarPhysics.Tumble.SPIN)


func test_tumble_takes_away_control_then_ends() -> void:
	var car := CarPhysics.new()
	var impact := 0.95
	car.speed = CarPhysics.MAX_SPEED * impact * CarPhysics.CRASH_SPEED_KEEP
	car.start_tumble(impact, 1.0)
	_run(car, _straight_track(), _input(1.0, 0.0, 1.0), CarPhysics.FLIP_TIME * 0.5)
	assert_near(car.steer, 0.0, 0.0001, "sem volante durante a capotagem")
	_run(car, _straight_track(), _input(1.0), CarPhysics.FLIP_TIME * 0.5 - DT)
	assert_near(
		car.speed, CarPhysics.MAX_SPEED * impact * CarPhysics.FLIP_KEEP, 300.0, "sobra ~37%"
	)
	_run(car, _straight_track(), _input(1.0), 0.1)
	assert_true(not car.is_tumbling())


func test_bush_is_not_solid() -> void:
	var track := _straight_track()
	for i in track.segments.size():
		track.add_scenery(i, "bush", 1.6)
	var car := CarPhysics.new()
	car.x = 1.6
	car.speed = CarPhysics.MAX_SPEED
	car.update(DT, _input(1.0), track, PLAYER_Z)
	assert_true(not car.crashed)


func test_lateral_position_is_clamped() -> void:
	var car := CarPhysics.new()
	car.speed = CarPhysics.MAX_SPEED
	_run(car, _straight_track(), _input(1.0, 0.0, -1.0), 5.0)
	assert_true(car.x >= -CarPhysics.X_LIMIT)


func test_steering_ramps_in_and_out_smoothly() -> void:
	var track := Track.new()
	track.add_section(0, 400, 0, 0.0, 0.0)
	var car := CarPhysics.new()
	car.speed = CarPhysics.MAX_SPEED * 0.8
	var dt := 1.0 / 60.0
	car.update(dt, _input(1.0, 0.0, 1.0), track, 0.0)
	assert_true(car.steer < 0.1, "o volante não salta para o fim (%.2f)" % car.steer)
	for i in 30:
		car.update(dt, _input(1.0, 0.0, 1.0), track, 0.0)
	assert_true(car.steer < 1.0, "leva mais de meio segundo, como na referência")
	for i in 3:
		car.update(dt, _input(1.0, 0.0, 1.0), track, 0.0)
	assert_near(car.steer, 1.0, 0.001, "chega ao fim em ~0,53 s")
	car.update(dt, _input(1.0), track, 0.0)
	assert_true(car.steer > 0.9, "solta devagar também")


func test_side_push_is_gradual() -> void:
	var track := Track.new()
	track.add_section(0, 400, 0, 0.0, 0.0)
	var car := CarPhysics.new()
	car.speed = CarPhysics.MAX_SPEED * 0.5
	car.push_sideways(0.06)
	var dt := 1.0 / 60.0
	car.update(dt, _input(1.0), track, 0.0)
	assert_true(car.x > 0.0 and car.x < 0.02, "o empurrão não teleporta (%.3f)" % car.x)
	for i in 60:
		car.update(dt, _input(1.0), track, 0.0)
	assert_near(car.x, 0.06, 0.01, "assenta perto do deslocamento pedido")


func test_offroad_slows_down_to_reference_limit() -> void:
	var track := _straight_track()
	var car := CarPhysics.new()
	car.x = 1.3
	car.speed = CarPhysics.MAX_SPEED
	var input := _input(1.0)
	for i in int(10.0 / DT):
		car.update(DT, input, track, PLAYER_Z)
	assert_true(car.offroad)
	assert_near(car.speed_percent(), 0.56, 0.03, "fora da pista para em ~56% da máxima")


func test_nitro_top_speed_matches_reference() -> void:
	var track := _straight_track()
	var car := CarPhysics.new()
	car.gearbox.gear = car.gearbox.gear_count()
	car.speed = CarPhysics.MAX_SPEED
	var input := _input(1.0, 0.0, 0.0, true)
	for i in int(2.9 / DT):
		car.update(DT, input, track, PLAYER_Z)
		input.nitro = false
	assert_near(car.speed_kmh(), 263, 3, "nitro leva de 212 a ~263 km/h")


func test_acceleration_curve_matches_reference() -> void:
	var track := Track.new()
	track.add_section(0, 3000, 0, 0.0, 0.0)
	var car := CarPhysics.new()
	var t := 0.0
	while car.speed_percent() < 0.76 and t < 20.0:
		car.update(DT, _input(1.0), track, PLAYER_Z)
		t += DT
	assert_true(t > 4.0 and t < 5.0, "0 a 76%% em ~4,5 s, como na referência (%.2f)" % t)


func test_curve_holds_speed_down() -> void:
	var car := CarPhysics.new()
	car.gearbox.gear = car.gearbox.gear_count()
	car.speed = CarPhysics.MAX_SPEED
	var track := _curve_track(6.0)
	for i in int(3.0 / DT):
		car.x = 0.0  # Segura o carro na pista: só a curva freia.
		car.update(DT, _input(1.0), track, PLAYER_Z)
	assert_near(car.speed_percent(), 0.75, 0.03, "curva fechada segura em ~75%")
	assert_near(CarPhysics.corner_factor(0.0), 1.0, 0.0001)
