extends TestCase
## Desafio de um rival no fim de um estado ([Challenge]).

const RIVAL := "Lindalva Lima"  ## De Mossoró (RN).


func _champ() -> Championship:
	return Championship.load_file()


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	return rng


## Estado encerrado com o jogador em [param place].
func _finished(c: Championship, place := 1) -> CareerState:
	var s := CareerState.new_career(c)
	var order := RivalGarage.grid(s, c).map(func(e: Dictionary) -> String: return e.name)
	order.insert(place - 1, s.player_name)
	while not s.is_region_complete(c):
		s.apply_race_result(c, order)
	return s


## Carreira no estado seguinte, com o desafio de [constant RIVAL] à espera.
func _challenged(c: Championship) -> CareerState:
	var s := _finished(c)
	var options := Challenge.options(s, c)
	s.finish_region(c)
	for option in options:
		if option.rival == RIVAL:
			s.challenge = option
	assert_true(Challenge.active(s))
	return s


func _reload(s: CareerState) -> CareerState:
	return CareerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))


func test_pistas_em_todos_os_estados_fora_da_campanha() -> void:
	var c := _champ()
	var book := Challenge.book()
	assert_eq(book.region_count(), 11)
	for entry: Dictionary in Rivals.national().rivals:
		assert_true(book.index_of(entry.state) >= 0, "sem pista em %s" % entry.state)
	for i in book.region_count():
		var label := String(book.race(i, 0).name)
		assert_eq(c.index_of(book.region(i).id), -1, "%s está na campanha" % label)
		assert_true(HighwayShield.HIGHWAYS.has(book.region(i).id), label)
		assert_true(Weather.ids().has(book.weather_for(i, 0)), label)
		assert_eq(book.theme_for(i, 0).is_empty(), false, label)


func test_tracados_sao_jogaveis() -> void:
	var book := Challenge.book()
	for i in book.region_count():
		var race := book.race(i, 0)
		var label := String(race.name)
		var t := book.build_track(i, 0)
		var turn := 0.0
		var scenery := {}
		for seg in t.segments:
			turn += float(seg.turn)
			for obj in seg.scenery:
				scenery[obj.type] = int(scenery.get(obj.type, 0)) + 1
				if SceneryCatalog.is_solid(obj.type):
					var half := SceneryCatalog.width_in_road_units(obj.type) / 2.0
					assert_true(
						absf(obj.offset) - half > 1.0, "%s na pista: %s" % [obj.type, label]
					)
		assert_near(turn, TAU, 0.05, label)
		for k in range(t.segments.size() - 100, t.segments.size()):
			assert_true(absf(t.segments[k].curve) < 5.0, "grid em curva: %s" % label)
		for entry in book.theme_for(i, 0).scenery:
			assert_true(SceneryCatalog.TYPES.has(entry[0]), "%s em %s" % [entry[0], label])
		for entry: Array in race.get("landmarks", []):
			assert_eq(scenery.get(entry[0], 0), 1, "%s em %s" % [entry[0], label])
		var works := {}
		for seg in t.segments:
			if seg.has("works"):
				works[seg.works.from] = true
		assert_eq(works.size(), race.get("works", []).size(), "túneis e pontes de %s" % label)


func test_so_desafia_quem_ficou_atras() -> void:
	var c := _champ()
	var s := _finished(c, 4)
	var standings := s.region_standings().map(func(row: Array) -> String: return row[0])
	var options := Challenge.options(s, c)
	assert_true(options.size() > 0)
	for option in options:
		assert_true(standings.find(option.rival) > 3, option.rival)
		assert_eq(option.state, Rivals.home_of(option.rival))
	s.challenged = [options[0].state]
	for option in Challenge.options(s, c):
		assert_true(option.state != options[0].state, "estado repetido")


func test_volta_a_valer_depois_de_correr_em_todos() -> void:
	var c := _champ()
	var s := _challenged(c)
	s.challenged = Challenge.book().region_ids()
	Challenge.settle(s, c, [s.player_name, RIVAL])
	assert_eq(s.challenged, ["rn"] as Array[String])


func test_o_desafio_nem_sempre_vem() -> void:
	var c := _champ()
	var options := Challenge.options(_finished(c), c)
	var rng := _rng()
	var count := 0
	for i in 400:
		var s := CareerState.new_career(c)
		Challenge.roll(s, options, rng)
		count += int(Challenge.active(s))
	assert_near(count / 400.0, float(Challenge.book().rules.chance), 0.08)
	var none: Array[Dictionary] = []
	var alone := CareerState.new_career(c)
	Challenge.roll(alone, none, rng)
	assert_true(not Challenge.active(alone))


func test_vencer_paga_metade_do_primeiro_lugar() -> void:
	var c := _champ()
	var s := _challenged(c)
	var money := s.money
	var stage := c.stage_of(s)
	var r := Challenge.settle(s, c, [s.player_name, RIVAL], 0.2, 500)
	assert_eq(r.prize, 6000)
	assert_eq(s.money, money + 6500)
	assert_near(s.damage, 0.2)
	assert_eq(c.stage_of(s), stage, "a campanha não anda")
	assert_eq(s.race_index, 0)
	assert_true(s.points.is_empty())
	assert_true(not Challenge.active(s))


func test_perder_custa_o_mesmo_valor_e_o_checkpoint_guarda() -> void:
	var c := _champ()
	var s := _challenged(c)
	s.money = 20000
	var r := Challenge.settle(s, c, [RIVAL, s.player_name])
	assert_eq(r.prize, -6000)
	assert_eq(s.money, 14000)
	s.apply_race_result(c, [s.player_name])
	s.restore_checkpoint()
	assert_eq(s.money, 14000, "não se classificar não devolve o dinheiro")
	assert_eq(s.challenged, ["rn"] as Array[String])
	assert_eq(s.race_index, 0)


func test_saldo_nao_fica_negativo() -> void:
	var c := _champ()
	var s := _challenged(c)
	s.money = 1500
	assert_eq(Challenge.loss(s, c), 1500)
	var r := Challenge.settle(s, c, [RIVAL, s.player_name], 0.0, 0, 2000)
	assert_eq(r.prize, -1500)
	assert_eq(r.fine, 0)
	assert_eq(s.money, 0)


func test_recusar_nao_muda_nada() -> void:
	var c := _champ()
	var s := _challenged(c)
	var money := s.money
	Challenge.decline(s)
	assert_true(not Challenge.active(s))
	assert_eq(s.money, money)
	assert_true(s.challenged.is_empty())


func test_proxima_corrida_e_a_do_desafio() -> void:
	var c := _champ()
	var s := _reload(_challenged(c))
	assert_eq(String(s.challenge.rival), RIVAL)
	var venue := Challenge.venue(s, c)
	var at := Challenge.place(s)
	assert_eq(String(venue.race(at[0], at[1]).name), "Natal")
	assert_true(StartGrid.order_for(s).is_empty())
	var grid := Rivals.grid_for(c, at, "windy", {}, s)
	assert_eq(grid.size(), 1)
	assert_eq(grid[0].name, RIVAL)
	assert_true(not grid[0].upgrades.is_empty(), "usa as peças que comprou")
	Challenge.decline(s)
	assert_eq(Challenge.venue(s, c), c)
	assert_eq(Challenge.place(s), [s.region_index, 0] as Array[int])


func test_na_repeticao_a_campanha_continua_onde_parou() -> void:
	var c := _champ()
	var s := CareerState.new_career(c)
	s.region_index = c.index_of(s.route[2])
	s.start_region()
	s.apply_race_result(c, [s.player_name, "X"])
	Replay.start(s, c, s.route[0])
	var order := RivalGarage.grid(s, c).map(func(e: Dictionary) -> String: return e.name)
	order.push_front(s.player_name)
	while not s.is_region_complete(c):
		s.apply_race_result(c, order)
	var options := Challenge.options(s, c)
	s.finish_region(c)
	s.challenge = options[0]
	assert_true(s.challenge.replay)
	assert_eq(String(s.challenge.from), s.route[0])
	assert_true(StartGrid.order_for(s).is_empty(), "o rival larga na frente")
	Challenge.settle(s, c, [s.player_name, options[0].rival])
	assert_eq(c.stage_of(s), 2)
	assert_eq(s.race_index, 1)


func test_falas_e_nomes_cabem_na_tela() -> void:
	for code: String in Lang.NAMES:
		Lang.code = code
		for text: String in Challenge.data().lines.offer:
			assert_true(UiKit.text_width(text, 8) + 14 <= 151, "%s: %s" % [code, text])
	Lang.code = Lang.DEFAULT
