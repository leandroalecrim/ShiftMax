extends TestCase
## Subidas e descidas: câmera, velocidade, rivais e relevo das pistas desenhadas.

const DT := 1.0 / 60.0
const PLAYER_Z := 840.0


## Ladeira longa e constante de inclinação [param slope].
func _slope_track(slope: float) -> Track:
	var track := Track.new()
	for i in 3000:
		track.add_section(0, 1, 0, 0.0, slope)
	return track


func _top_speed_on(slope: float) -> float:
	var track := _slope_track(slope)
	var car := CarPhysics.new()
	car.position = 10.0 * Track.SEGMENT_LENGTH
	car.speed = CarPhysics.MAX_SPEED * 0.9
	car.gearbox.gear = car.gearbox.gear_count()
	var input := CarInput.new()
	input.accelerate = 1.0
	for i in int(12.0 / DT):
		car.update(DT, input, track, PLAYER_Z)
	return car.speed_percent()


func test_slope_is_smooth_between_segments() -> void:
	var track := Track.new()
	track.add_section(0, 60, 0, 0.0, 0.0)
	track.add_section(0, 60, 0, 0.0, 15.0)
	assert_near(track.slope_at(20.0 * Track.SEGMENT_LENGTH), 0.0)
	assert_true(track.slope_at(90.0 * Track.SEGMENT_LENGTH) > 0.3, "sobe no meio da ladeira")
	var last := track.slope_at(50.0 * Track.SEGMENT_LENGTH)
	for i in 650:
		var now := track.slope_at((50.0 + i * 0.1) * Track.SEGMENT_LENGTH)
		assert_true(absf(now - last) < 0.01, "a inclinação não salta")
		last = now


func test_climb_slows_and_descent_helps() -> void:
	assert_near(_top_speed_on(0.0), 1.0, 0.02)
	assert_near(_top_speed_on(CarPhysics.HILL_MAX_SLOPE), 0.75, 0.02, "subida forte tira 25%")
	assert_near(_top_speed_on(2.0), 0.75, 0.02, "nunca tira mais que isso")
	assert_near(_top_speed_on(-CarPhysics.HILL_MAX_SLOPE), 1.06, 0.02, "descida ajuda 6%")
	var mild := _top_speed_on(0.2)
	assert_true(mild < 0.97 and mild > 0.9, "subida leve pesa pouco (%.2f)" % mild)


func test_climb_loses_momentum_gradually() -> void:
	var track := _slope_track(CarPhysics.HILL_MAX_SLOPE)
	var car := CarPhysics.new()
	car.position = 10.0 * Track.SEGMENT_LENGTH
	car.speed = CarPhysics.MAX_SPEED
	car.gearbox.gear = car.gearbox.gear_count()
	var input := CarInput.new()
	input.accelerate = 1.0
	for i in 15:
		car.update(DT, input, track, PLAYER_Z)
	assert_true(car.speed_percent() > 0.9, "o embalo segura no começo da subida")


func test_rivals_feel_hills_too() -> void:
	var speeds := []
	for slope: float in [-0.6, 0.0, 0.6]:
		var track := _slope_track(slope)
		var race := Race.new(track)
		var rival := race.add_rival("IA", Color.RED, 0.9, 0.9, 0.0, 3)
		rival.place(2000.0, 0.0, track.length())
		rival.car.speed = CarPhysics.MAX_SPEED * 0.8
		race.state = Race.State.RUNNING
		for i in int(12.0 / DT):
			race.update(DT, {})
		speeds.append(rival.car.speed_percent())
	assert_true(speeds[0] > speeds[1] + 0.03, "descida ajuda o rival (%s)" % [speeds])
	assert_true(speeds[2] < speeds[1] - 0.15, "subida segura o rival (%s)" % [speeds])


func test_camera_follows_the_slope() -> void:
	var pitches := []
	for slope: float in [-3.0, -0.3, 0.0, 0.3, 3.0]:
		var road := RoadRenderer.new()
		road._track = _slope_track(slope)
		road._position = 100.0 * Track.SEGMENT_LENGTH
		road._aim_camera()
		pitches.append(road._frame_pitch)
		# O chão sob o carro fica sempre no mesmo lugar: a base da tela.
		assert_near(road.ground_point(road.player_distance(), 0.0).y, 224.0, 0.5)
		if absf(slope) < 1.0:
			# E a estrada perto dele tem o desenho de uma pista plana.
			var near := road.ground_point(road.player_distance() * 2.0, 0.0).y
			assert_near(near, 168.0, 2.0, "metade do caminho até o horizonte")
		road.free()
	assert_true(pitches[1] < -20.0, "na descida o horizonte sobe")
	assert_near(pitches[2], 0.0)
	assert_true(pitches[3] > 20.0, "na subida o horizonte desce")
	var limit := 112.0 * RoadRenderer.PITCH_LIMIT
	assert_true(pitches[0] >= -limit and pitches[4] <= limit, "o fundo não sai da tela")


func test_drawn_tracks_have_hills_and_a_flat_grid() -> void:
	var champ := Championship.load_file()
	for n in 9:
		var track := champ.build_track(n / 4, n % 4)
		var count := track.segments.size()
		var steepest := 0.0
		var sloped := 0
		for seg in track.segments:
			var slope := absf(seg.y2 - seg.y1) / Track.SEGMENT_LENGTH
			steepest = maxf(steepest, slope)
			sloped += int(slope > 0.02)
			if seg.index >= count - TrackGenerator.GRID_FLAT:
				assert_near(slope, 0.0, 0.0001, "grid plano em %s" % track.track_name)
		var steep: Array = champ.race(n / 4, n % 4).get("steep", [])
		var limit := 0.6 if steep.is_empty() else float(steep[1]) + 0.05
		assert_true(steepest > 0.15 and steepest < limit, "%s: %.2f" % [track.track_name, steepest])
		assert_true(sloped > count * 0.35, "%s: %d de %d" % [track.track_name, sloped, count])
