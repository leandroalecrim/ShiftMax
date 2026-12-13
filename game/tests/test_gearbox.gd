extends TestCase

const DT := 1.0 / 60.0
const PLAYER_Z := 840.0


func _track() -> Track:
	var track := Track.new()
	track.add_section(0, 2000, 0, 0.0, 0.0)
	return track


func _full_throttle(up := false, down := false) -> CarInput:
	var input := CarInput.new()
	input.accelerate = 1.0
	input.gear_up = up
	input.gear_down = down
	return input


## Tempo (s) até chegar a [param fraction] da velocidade máxima.
func _time_to(car: CarPhysics, fraction: float, manual_shift: bool) -> float:
	var track := _track()
	var t := 0.0
	while car.speed < CarPhysics.MAX_SPEED * fraction and t < 30.0:
		var gb := car.gearbox
		var shift := manual_shift and car.speed >= gb.gear_top_speed(CarPhysics.MAX_SPEED) * 0.99
		car.update(DT, _full_throttle(shift), track, PLAYER_Z)
		t += DT
	return t


func test_auto_shifts_up_to_top_gear() -> void:
	var car := CarPhysics.new()
	var t := _time_to(car, 0.99, false)
	assert_eq(car.gearbox.gear, 5)
	assert_true(
		t > 8.0 and t < 12.0, "0 a 99%% entre 8 e 12 s, como na referência (foi %.2f s)" % t
	)


func test_auto_shifts_down_when_slowing() -> void:
	var car := CarPhysics.new()
	_time_to(car, 0.99, false)
	var brake := CarInput.new()
	brake.brake = 1.0
	for i in 60:
		car.update(DT, brake, _track(), PLAYER_Z)
	assert_true(car.gearbox.gear < 5, "deve reduzir ao frear")


func test_manual_stays_in_gear_without_shifting() -> void:
	var car := CarPhysics.new()
	car.gearbox.mode = Gearbox.Mode.MANUAL
	for i in 600:
		car.update(DT, _full_throttle(), _track(), PLAYER_Z)
	assert_eq(car.gearbox.gear, 1)
	assert_near(car.speed, CarPhysics.MAX_SPEED * Gearbox.GEAR_TOP[0], 1.0, "limitado pela 1ª")


func test_manual_well_shifted_beats_auto() -> void:
	var auto := CarPhysics.new()
	var manual := CarPhysics.new()
	manual.gearbox.mode = Gearbox.Mode.MANUAL
	var t_auto := _time_to(auto, 0.99, false)
	var t_manual := _time_to(manual, 0.99, true)
	assert_true(t_manual < t_auto, "manual %.2f s deve vencer auto %.2f s" % [t_manual, t_auto])


func test_downshift_brakes_with_engine() -> void:
	var car := CarPhysics.new()
	car.gearbox.mode = Gearbox.Mode.MANUAL
	car.gearbox.gear = 5
	car.speed = CarPhysics.MAX_SPEED
	car.update(DT, _full_throttle(false, true), _track(), PLAYER_Z)
	assert_eq(car.gearbox.gear, 4)
	for i in 120:
		car.update(DT, _full_throttle(), _track(), PLAYER_Z)
	assert_true(car.speed <= CarPhysics.MAX_SPEED * Gearbox.GEAR_TOP[3] + 1.0)


func test_no_acceleration_while_shifting() -> void:
	var gb := Gearbox.new()
	gb.mode = Gearbox.Mode.MANUAL
	gb.update(DT, 0.0, 1000.0, true, false)
	assert_true(gb.is_shifting())
	assert_eq(gb.accel_factor(100.0, 1000.0), 0.0)


func test_rpm_is_normalized() -> void:
	var gb := Gearbox.new()
	assert_near(gb.rpm(0.0, 1000.0), 0.12)
	assert_near(gb.rpm(300.0, 1000.0), 1.0)
