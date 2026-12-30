extends TestCase
## Peças e classificação dos rivais da campanha.


func _champ() -> Championship:
	return Championship.load_file()


## Ordem de chegada com os rivais da corrida atual e o jogador em 3º.
func _finish(s: CareerState, c: Championship) -> Array:
	var order := RivalGarage.grid(s, c).map(func(e: Dictionary) -> String: return e.name)
	order.insert(2, s.player_name)
	return order


func _win_state(s: CareerState, c: Championship) -> void:
	while not s.is_region_complete(c):
		s.apply_race_result(c, _finish(s, c))
	assert_true(s.finish_region(c))


func _reload(s: CareerState) -> CareerState:
	return CareerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))


func test_levels_follow_the_money_and_never_go_back() -> void:
	assert_eq(RivalGarage.levels(0), {})
	assert_eq(RivalGarage.levels(20000), {"engine": 1})
	assert_eq(RivalGarage.levels(12000, ["dry_tires"]), {"dry_tires": 1})
	var parts := RivalGarage.catalog()
	for style: Dictionary in Rivals.states().styles.values():
		for id: String in style.shop:
			assert_true(id in parts.ids(), id)
		var before := {}
		for money in range(0, 500000, 5000):
			var now := RivalGarage.levels(money, style.shop)
			for id: String in before:
				assert_true(int(now[id]) >= int(before[id]), "%s a $%d" % [id, money])
			before = now
		for id in parts.ids():
			assert_eq(before[id], parts.max_level(id), id)


func test_rivals_buy_parts_with_their_prizes() -> void:
	var c := _champ()
	var s := CareerState.new_career(c)
	for entry: Dictionary in RivalGarage.grid(s, c):
		assert_eq(entry.upgrades, {}, "todos começam de fábrica")
	var leader: String = _finish(s, c)[0]
	s.apply_race_result(c, _finish(s, c))
	s.apply_race_result(c, _finish(s, c))
	assert_eq(RivalGarage.earned(s, c, leader), c.prize_for(1) * 2)
	assert_true(not RivalGarage.levels_of(s, c, leader).is_empty(), leader)
	assert_true(not s.rival_money.has(s.player_name))


func test_qualified_rivals_go_on_with_their_parts() -> void:
	var c := _champ()
	var s := CareerState.new_career(c)
	var order := _finish(s, c)
	var money := {}
	while not s.is_region_complete(c):
		s.apply_race_result(c, order)
	for pilot: String in order.slice(0, 10):
		if pilot != s.player_name:
			money[pilot] = RivalGarage.earned(s, c, pilot)
	assert_true(s.finish_region(c))
	s = _reload(s)
	var state := String(c.region(s.region_index).id)
	var grid := RivalGarage.grid(s, c)
	var names := grid.map(func(e: Dictionary) -> String: return e.name)
	assert_eq(names.size(), Rivals.FIELD)
	assert_eq(names.filter(func(n: String) -> bool: return Rivals.is_local(state, n)).size(), 6)
	for pilot: String in money:
		assert_true(pilot in names, "%s se classificou" % pilot)
		assert_eq(RivalGarage.earned(s, c, pilot), money[pilot], pilot)
	for pilot: String in order.slice(10):
		if pilot in names:
			assert_eq(RivalGarage.earned(s, c, pilot), RivalGarage.allowance(s, c), pilot)
	assert_eq(StartGrid.player_place(s), 20)


func test_losing_the_state_brings_the_rivals_back_as_they_were() -> void:
	var c := _champ()
	var s := CareerState.new_career(c)
	_win_state(s, c)
	var guests := s.guests.duplicate()
	var money := s.rival_money.duplicate()
	while not s.is_region_complete(c):
		var order := _finish(s, c)
		order.erase(s.player_name)
		order.append(s.player_name)
		s.apply_race_result(c, order)
	assert_true(not s.finish_region(c))
	assert_eq(s.guests, guests)
	assert_eq(s.rival_money, money)


func test_replay_keeps_the_campaign_rivals_apart() -> void:
	var c := _champ()
	var s := CareerState.new_career(c)
	_win_state(s, c)
	s.apply_race_result(c, _finish(s, c))
	var guests := s.guests.duplicate()
	var money := s.rival_money.duplicate()
	assert_true(Replay.start(s, c, s.route[0]))
	assert_true(s.guests.is_empty())
	assert_eq(RivalGarage.grid(s, c)[0].upgrades, {}, "o estado repetido volta ao começo")
	s = _reload(s)
	_win_state(s, c)
	assert_eq(s.guests, guests)
	assert_eq(s.rival_money, money)


## Campanha inteira: grid completo, sem nome repetido nem cores que se confundem.
func test_the_whole_campaign_has_full_and_distinct_grids() -> void:
	var c := _champ()
	var s := CareerState.new_career(c)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	while not s.champion:
		var grid := RivalGarage.grid(s, c)
		var label := String(c.region(s.region_index).id)
		var names := {}
		for entry: Dictionary in grid:
			names[entry.name] = true
		assert_eq(names.size(), Rivals.FIELD, label)
		for id in Cars.ids():
			var mine := Cars.color_of(id)
			var seen: Array = [mine]
			for color in Rivals.colors(grid, [mine]):
				assert_true(not RivalColors.is_too_close(color, seen), "%s: %s" % [label, color])
				seen.append(color)
		while not s.is_region_complete(c):
			var order := names.keys()
			for i in range(order.size() - 1, 0, -1):
				var k := rng.randi_range(0, i)
				var held: String = order[i]
				order[i] = order[k]
				order[k] = held
			order.push_front(s.player_name)
			s.apply_race_result(c, order)
		s.finish_region(c)


func test_parts_reach_the_car() -> void:
	var c := _champ()
	var s := CareerState.new_career(c)
	var pilot: String = _finish(s, c)[0]
	s.rival_money[pilot] = 1000000
	var race := Race.new(Track.new(), 1)
	var grid := RivalGarage.grid(s, c)
	race.add_rivals(grid, 19, 0, 0.9)
	assert_near(race.racers[0].car.power, grid[0].power * 0.9 * 1.24)
	assert_near(race.racers[1].car.power, grid[1].power * 0.9)
	assert_eq(race.racers[0].car.nitro_charges, 6)
	assert_true(race.racers[0].car.accel_mult > race.racers[1].car.accel_mult)


func test_old_save_keeps_the_usual_rivals() -> void:
	var c := _champ()
	var s := CareerState.new_career(c)
	var old := s.to_dict()
	old.erase("guests")
	old.erase("rival_money")
	old.region_index = c.index_of(c.route[3])
	s = CareerState.from_dict(JSON.parse_string(JSON.stringify(old)))
	var names := RivalGarage.grid(s, c).map(func(e: Dictionary) -> String: return e.name)
	assert_eq(names, Rivals.grid(c.route[3]).map(func(e: Dictionary) -> String: return e.name))
	assert_true(not RivalGarage.levels_of(s, c, names[0]).is_empty(), "já trazem peças")


## A tela RIVAIS guarda o que mostra, mas acompanha a campanha.
func test_rivals_screen_follows_the_career() -> void:
	var c := _champ()
	var s := CareerState.new_career(c, 0)
	RivalsView._field_of(s, c)
	var field := RivalsView._field_of(s, c)
	assert_true(is_same(field, RivalsView._field_of(s, c)), "nada mudou: não monta de novo")
	assert_eq(field.faces.size(), field.grid.size())
	_win_state(s, c)
	var next := RivalsView._field_of(s, c)
	assert_eq(next.grid, RivalGarage.grid(s, c), "estado novo, rivais novos")
	assert_true(next.grid != field.grid)
	for i in next.grid.size():
		assert_eq(next.faces[i], Avatars.of(s, c, next.grid[i].name))
