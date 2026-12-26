extends TestCase

const DT := 1.0 / 60.0

var _race: Race
var _player: Racer
var _rival: Racer
var _notice: RaceNotice


## Jogador na volta 1, 1000 à frente do único rival, com a corrida andando.
func _start(laps := 3) -> void:
	var track := Track.new()
	track.add_section(0, 300, 0, 0.0, 0.0)
	_race = Race.new(track, laps)
	_player = _race.add_player("P", Color.BLUE, 0.0)
	_rival = _race.add_rival("R", Color.RED, 0.9, 0.9, 0.5)
	_player.place(5000.0, 0.0, track.length())
	_rival.place(4000.0, 0.0, track.length())
	_notice = RaceNotice.new()
	_run(DT)
	_race.state = Race.State.RUNNING
	_race.clock = 10.0


func _run(seconds: float) -> void:
	for i in roundi(seconds / DT):
		_notice.update_from(_race, _player, DT)


func _move_rival(distance: float) -> void:
	_rival.place(distance, 0.0, _race.track.length())


func test_nothing_while_position_holds() -> void:
	_start()
	_run(2.0)
	assert_eq(_notice.kind, RaceNotice.Kind.NONE)
	_notice.free()


func test_losing_and_gaining_position() -> void:
	_start()
	_move_rival(6000.0)
	_run(0.5)
	assert_eq(_notice.kind, RaceNotice.Kind.DOWN)
	assert_eq(_notice.title, "2º")
	_run(RaceNotice.POSITION_TIME)
	assert_eq(_notice.kind, RaceNotice.Kind.NONE, "some sozinho")
	_move_rival(4000.0)
	_run(0.5)
	assert_eq(_notice.kind, RaceNotice.Kind.UP)
	assert_eq(_notice.title, "1º")
	assert_eq(_notice.detail, "R", "mostra quem foi ultrapassado")
	_notice.free()


func test_quick_swaps_do_not_flicker() -> void:
	_start()
	for i in 10:
		_move_rival(6000.0 if i % 2 == 0 else 4000.0)
		_run(0.1)
		assert_eq(_notice.kind, RaceNotice.Kind.NONE)
	_notice.free()


func test_lap_comes_before_position() -> void:
	_start()
	_player.lap = 2
	_player.last_lap_time = 62.5
	_move_rival(_race.track.length() + 6000.0)
	_rival.lap = 2
	_run(0.5)
	assert_eq(_notice.title, "VOLTA 1 COMPLETA")
	assert_eq(_notice.detail, "1:02.50")
	_run(RaceNotice.LAP_TIME)
	assert_eq(_notice.kind, RaceNotice.Kind.DOWN, "a posição aparece depois da volta")
	_notice.free()


func test_crossing_line_again_does_not_repeat() -> void:
	_start()
	_player.lap = 2
	_run(RaceNotice.LAP_TIME + 0.1)
	_player.lap = 1
	_run(DT)
	_player.lap = 2
	_run(DT)
	assert_true(_notice.kind != RaceNotice.Kind.LAP)
	_notice.free()


func test_last_lap_and_finish() -> void:
	_start(2)
	_player.lap = 2
	_run(0.5)
	assert_eq(_notice.title, "ÚLTIMA VOLTA")
	_player.finished = true
	_run(DT)
	assert_eq(_notice.kind, RaceNotice.Kind.NONE, "o resultado substitui o aviso")
	_notice.free()


func test_first_crossing_from_grid_is_silent() -> void:
	_start()
	_player.lap = 0
	_run(DT)
	_player.lap = 1
	_run(DT)
	assert_eq(_notice.kind, RaceNotice.Kind.NONE)
	_notice.free()
