extends TestCase
## Repetição de estados já vencidos.


func _career(c: Championship, stage: int) -> CareerState:
	var s := CareerState.new_career(c)
	s.region_index = c.index_of(s.route[stage])
	s.start_region()
	return s


func _reload(s: CareerState) -> CareerState:
	return CareerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))


func _run_state(c: Championship, s: CareerState, order: Array) -> void:
	while not s.is_region_complete(c):
		s.apply_race_result(c, order)


func test_so_repete_estado_vencido() -> void:
	var c := Championship.load_file()
	var s := _career(c, 2)
	assert_eq(Replay.states(s, c), s.route.slice(0, 2))
	assert_true(not Replay.start(s, c, s.route[2]))
	assert_true(not Replay.active(s))
	assert_true(Replay.start(s, c, s.route[0]))
	assert_eq(Replay.states(s, c), s.route.slice(0, 2))


func test_campanha_volta_ao_ponto_em_que_parou() -> void:
	var c := Championship.load_file()
	var s := _career(c, 2)
	s.apply_race_result(c, [s.player_name, "X"])
	var points := s.points.duplicate()
	Replay.start(s, c, s.route[1])
	assert_eq(s.race_index, 0)
	assert_true(s.points.is_empty())
	s.apply_race_result(c, ["X", s.player_name])
	s = _reload(s)
	Replay.start(s, c, s.route[0])  # Trocar de estado não perde a campanha.
	_run_state(c, s, [s.player_name])
	var money := s.money
	assert_true(s.finish_region(c))
	s = _reload(s)
	assert_true(not Replay.active(s))
	assert_eq(c.stage_of(s), 2)
	assert_eq(s.race_index, 1)
	assert_eq(s.points, points)
	assert_eq(s.last_results, [s.player_name, "X"])
	assert_eq(s.money, money)
	s.restore_checkpoint()
	assert_eq(s.money, money, "o prêmio da repetição fica")
	assert_eq(s.race_index, 0)
	assert_eq(c.stage_of(s), 2)


func test_perder_a_repeticao_nao_tira_nada() -> void:
	var c := Championship.load_file()
	var s := _career(c, 1)
	Replay.start(s, c, s.route[0])
	var order: Array = range(c.qualify_position()).map(func(i: int) -> String: return "R%d" % i)
	_run_state(c, s, order + [s.player_name])
	var money := s.money
	assert_true(not s.finish_region(c))
	assert_eq(s.money, money)
	assert_eq(c.stage_of(s), 1)


func test_campeao_repete_todos_e_continua_campeao() -> void:
	var c := Championship.load_file()
	var s := _career(c, 15)
	_run_state(c, s, [s.player_name])
	s.finish_region(c)
	assert_true(s.champion)
	assert_true(Replay.start(s, c, s.route[15]))
	assert_true(not s.champion)
	assert_eq(Replay.states(s, c).size(), 16)
	s = _reload(s)
	_run_state(c, s, [s.player_name])
	assert_true(s.finish_region(c))
	assert_true(s.champion)


func test_navegacao_da_grade() -> void:
	assert_eq(ReplayView.step(0, Vector2i.LEFT), 3)
	assert_eq(ReplayView.step(7, Vector2i.RIGHT), 4)
	assert_eq(ReplayView.step(13, Vector2i.DOWN), 16)
	assert_eq(ReplayView.step(2, Vector2i.UP), 16)
	assert_eq(ReplayView.step(16, Vector2i.UP), 12)
	assert_eq(ReplayView.step(16, Vector2i.DOWN), 0)
