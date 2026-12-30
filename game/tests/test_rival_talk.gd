extends TestCase
## Balões de fala dos rivais nas ultrapassagens.

const DT := 1.0 / 60.0

var _race: Race
var _player: Racer
var _rival: Racer
var _talk: RivalTalk


func _start(pilot := "R") -> void:
	var track := Track.new()
	track.add_section(0, 300, 0, 0.0, 0.0)
	_race = Race.new(track, 3)
	_player = _race.add_player("P", Color.BLUE, 0.0)
	_rival = _race.add_rival(pilot, Color.RED, 0.9, 0.9, 0.5)
	_talk = RivalTalk.new()
	_talk.size = Vector2(320, 224)
	_race.state = Race.State.RUNNING
	_race.clock = 30.0
	_put(5000.0, 4800.0)


## Põe o jogador e o rival na pista e passa [param seconds].
func _put(player: float, rival: float, seconds := DT) -> void:
	_player.place(player, 0.0, _race.track.length())
	_rival.place(rival, 0.4, _race.track.length())
	for i in roundi(seconds / DT):
		_race.clock += DT
		_talk.update_from(_race, _player, DT)


func test_who_passes_the_player_speaks() -> void:
	_start()
	assert_true(not _talk.is_active(), "parado atrás não fala")
	_put(5000.0, 5200.0)
	assert_true(_talk.is_active())
	assert_true(_talk.text in RivalTalk.lines_of("R", "pass"), _talk.text)
	_put(5000.0, 5200.0, RivalTalk.DURATION + 0.1)
	assert_true(not _talk.is_active(), "some sozinho")
	_talk.free()


func test_side_by_side_is_not_a_pass_yet() -> void:
	_start()
	_put(5000.0, 5000.0)
	assert_true(not _talk.is_active(), "lado a lado")
	_put(5000.0, 5200.0)
	assert_true(_talk.text in RivalTalk.lines_of("R", "pass"), _talk.text)
	_talk.free()


func test_who_is_passed_speaks_too_in_the_own_style() -> void:
	var pilot: Dictionary = Rivals.locals("ba")[0]
	_start(pilot.name)
	_put(5000.0, 5200.0, 60.0)
	_put(5400.0, 5200.0)
	assert_true(_talk.is_active())
	assert_true(_talk.text in RivalTalk.lines()[pilot.style]["passed"], _talk.text)
	_talk.free()


func test_swapping_places_does_not_repeat_the_balloon() -> void:
	_start()
	var count := 0
	var was := false
	for i in 60:
		_put(5000.0, 5200.0 if i % 2 == 0 else 4800.0, 0.25)
		count += int(_talk.is_active() and not was)
		was = _talk.is_active()
	assert_eq(count, 1)
	_talk.free()


func test_silent_at_the_start_and_far_away() -> void:
	_start()
	_race.clock = 1.0
	_put(5000.0, 5200.0)
	assert_true(not _talk.is_active(), "todos juntos na largada")
	_race.clock = 30.0
	_put(5000.0, 9000.0)
	_put(12000.0, 9000.0)
	assert_true(not _talk.is_active(), "longe demais")
	_talk.free()


func test_every_style_has_lines_that_fit() -> void:
	var styles: Array = Rivals.states().styles.keys() + [RivalTalk.NO_STYLE]
	for style: String in styles:
		for event: String in ["pass", "passed"]:
			var options: Array = RivalTalk.lines()[style][event]
			assert_true(options.size() >= 3, style)
			for line: String in options:
				for code: String in Lang.NAMES:
					Lang.code = code
					assert_true(UiKit.text_width(line, 8) <= 170, "%s: %s" % [code, line])
	Lang.code = Lang.DEFAULT
