extends TestCase

const DT := 1.0 / 60.0


func test_damage_reduces_top_speed() -> void:
	var track := Track.new()
	track.add_section(0, 3000, 0, 0.0, 0.0)
	var car := CarPhysics.new()
	car.damage = 1.0
	var input := CarInput.new()
	input.accelerate = 1.0
	for i in int(15.0 / DT):
		car.update(DT, input, track, 840.0)
	var expected := CarPhysics.MAX_SPEED * (1.0 - CarPhysics.DAMAGE_SPEED_LOSS)
	assert_near(car.speed, expected, 1.0)


func test_crash_adds_damage_scaled_by_speed() -> void:
	var track := Track.new()
	track.add_section(0, 100, 0, 0.0, 0.0)
	for i in track.segments.size():
		track.add_scenery(i, "tree", 1.6)
	var fast := CarPhysics.new()
	fast.x = 1.6
	fast.speed = CarPhysics.MAX_SPEED
	fast.update(DT, CarInput.new(), track, 840.0)
	var slow := CarPhysics.new()
	slow.x = 1.6
	slow.speed = CarPhysics.MAX_SPEED * 0.2
	slow.update(DT, CarInput.new(), track, 840.0)
	assert_true(fast.damage > slow.damage)
	assert_true(slow.damage >= CarPhysics.DAMAGE_PER_CRASH)


func test_armor_and_cap() -> void:
	var car := CarPhysics.new()
	car.armor = 0.5
	car.add_damage(0.4)
	assert_near(car.damage, 0.2)
	car.add_damage(10.0)
	assert_near(car.damage, 1.0)


func test_lap_times_are_recorded() -> void:
	var r := Racer.new()
	r.lap = 1
	r.record_lap(0.5)  # Saída do grid: só inicia a volta.
	assert_near(r.best_lap_time, 0.0)
	r.lap = 2
	r.record_lap(20.5)
	assert_near(r.last_lap_time, 20.0)
	assert_near(r.best_lap_time, 20.0)
	r.lap = 3
	r.record_lap(39.5)
	assert_near(r.last_lap_time, 19.0)
	assert_near(r.best_lap_time, 19.0)
	assert_near(r.current_lap_time(41.0), 1.5)


func test_minimap_path_is_closed() -> void:
	var track := Track.load_json("res://data/tracks/teste.json")
	var path := MiniMap.compute_path(track)
	assert_eq(path.size(), track.segments.size())
	var step := path[1].distance_to(path[0])
	assert_true(path[-1].distance_to(path[0]) < step * 3.0, "o traçado deve fechar")
