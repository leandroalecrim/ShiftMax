extends TestCase


func test_section_creates_expected_segment_count() -> void:
	var track := Track.new()
	track.add_section(10, 20, 10, 4.0, 0.0)
	assert_eq(track.segments.size(), 40)


func test_curve_eases_in_and_out() -> void:
	var track := Track.new()
	track.add_section(10, 20, 10, 4.0, 0.0)
	assert_near(track.segments[0].curve, 0.0)
	assert_near(track.segments[15].curve, 4.0)
	assert_true(track.segments[-1].curve < 1.0, "a curva deve terminar perto de zero")


func test_hill_reaches_target_height() -> void:
	var track := Track.new()
	track.add_section(10, 20, 10, 0.0, 20.0)
	assert_near(track.segments[-1].y2, 20.0 * Track.SEGMENT_LENGTH)


func test_segments_are_continuous() -> void:
	var track := Track.new()
	track.add_section(10, 10, 10, 2.0, 15.0)
	track.add_section(10, 10, 10, -3.0, -5.0)
	for i in range(1, track.segments.size()):
		assert_near(track.segments[i].y1, track.segments[i - 1].y2)


func test_close_loop_returns_to_ground_level() -> void:
	var track := Track.new()
	track.add_section(10, 10, 10, 0.0, 12.0)
	track.close_loop()
	assert_near(track.segments[-1].y2, 0.0)


func test_find_segment_wraps_around() -> void:
	var track := Track.new()
	track.add_section(0, 50, 0, 0.0, 0.0)
	assert_eq(track.find_segment(0.0).index, 0)
	assert_eq(track.find_segment(track.length() + Track.SEGMENT_LENGTH * 3.5).index, 3)
	assert_eq(track.find_segment(-Track.SEGMENT_LENGTH * 0.5).index, 49)


func test_scenery_repeat_rule() -> void:
	var track := (
		Track
		. from_dict(
			{
				"sections": [{"hold": 30}],
				"scenery": [{"from": 0, "to": 29, "every": 10, "type": "post", "offset": 1.2}],
			}
		)
	)
	var with_scenery := track.segments.filter(func(s): return not s.scenery.is_empty())
	assert_eq(with_scenery.size(), 3)
	assert_eq(track.segments[10].scenery[0].type, "post")


func test_test_track_file_loads() -> void:
	var track := Track.load_json("res://data/tracks/teste.json")
	assert_true(track != null, "pista de teste deve carregar")
	assert_true(track.segments.size() > 500)
	assert_near(track.segments[-1].y2, 0.0, 1.0, "circuito deve fechar na altura 0")
