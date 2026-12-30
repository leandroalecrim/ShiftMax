extends TestCase
## Largada invertida pela chegada da corrida anterior.


func _order(player: String, place: int) -> Array:
	var names := []
	for i in 19:
		names.append("R%02d" % i)
	names.insert(place - 1, player)
	return names


## Quem chegou em 1º larga em 20º, o 2º em 19º e assim por diante.
func test_next_grid_reverses_the_last_finish() -> void:
	var c := Championship.load_file()
	var s := CareerState.new_career(c)
	assert_eq(StartGrid.player_place(s), 20, "primeira corrida do estado: atrás")
	assert_true(StartGrid.order_for(s).is_empty())
	for place: int in [1, 2, 3, 20]:
		s.start_region()
		s.apply_race_result(c, _order(s.player_name, place))
		assert_eq(StartGrid.player_place(s), 21 - place)
	var race := Race.new(Track.load_json("res://data/tracks/teste.json"), 1)
	race.add_player(s.player_name, Color.BLUE, 0.0)
	for name: String in s.last_results.filter(func(n: String) -> bool: return n != s.player_name):
		race.add_rival(name, Color.RED, 1.0, 0.9, 0.5)
	race.setup_grid(StartGrid.order_for(s))
	var grid := race.standings().map(func(r: Racer) -> String: return r.name)
	assert_eq(grid, StartGrid.order_for(s), "todos invertidos")
	assert_eq(race.position_of(race.racers[0]), 1, "último lugar larga na pole")
	s.start_region()
	assert_eq(StartGrid.player_place(s), 20)
