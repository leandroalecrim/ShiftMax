extends TestCase
## Ordem dos estados na campanha: alterna as regiões do país.

const AREAS := {
	"nordeste": ["ba", "pe", "ce", "ma"],
	"norte": ["to", "pa", "am"],
	"centro_oeste": ["mt", "ms", "go"],
	"sudeste": ["mg", "rj", "sp"],
	"sul": ["pr", "sc", "rs"],
}


func _champ() -> Championship:
	return Championship.load_file()


func _area(id: String) -> String:
	for area: String in AREAS:
		if id in AREAS[area]:
			return area
	return ""


## Save de antes da ordem alternada: sem `route`, nem no checkpoint.
func _old_save(c: Championship, region: int, race: int) -> CareerState:
	var s := CareerState.new_career(c)
	s.region_index = region
	s.start_region()
	s.race_index = race
	var d := s.to_dict()
	d.erase("route")
	d.checkpoint.erase("route")
	return CareerState.from_dict(JSON.parse_string(JSON.stringify(d)))


func _win(c: Championship, s: CareerState) -> void:
	while not s.is_region_complete(c):
		s.apply_race_result(c, [s.player_name])
	assert_true(s.finish_region(c))


func test_route_alternates_areas() -> void:
	var c := _champ()
	var sorted := c.route.duplicate()
	sorted.sort()
	var ids := c.region_ids()
	ids.sort()
	assert_eq(sorted, ids, "cada estado aparece uma vez")
	assert_eq(_area(c.route[0]), "nordeste")
	for i in range(1, c.route.size()):
		assert_true(_area(c.route[i]) != _area(c.route[i - 1]), "%s repete" % c.route[i])


func test_campaign_visits_all_states_with_rising_rivals() -> void:
	var c := _champ()
	var s := CareerState.new_career(c)
	var seen: Array[String] = []
	var power := 0.0
	while not s.champion:
		seen.append(String(c.region(s.region_index).id))
		var scale := c.rival_power_scale(c.stage_of(s))
		assert_true(scale > power, "rivais mais fortes a cada estado")
		power = scale
		_win(c, s)
	assert_eq(seen, c.route)


func test_old_save_keeps_progress() -> void:
	var c := _champ()
	# Bahia e Pernambuco vencidos, nenhuma corrida no Ceará: vai para o Paraná.
	var s := _old_save(c, 2, 0)
	c.adopt_route(s)
	assert_eq(s.route.slice(0, 3), ["ba", "pe", "pr"] as Array[String])
	assert_eq(String(c.region(s.region_index).id), "pr")
	assert_eq(c.stage_of(s), 2)
	assert_eq(s.route.size(), c.region_count())
	# No meio do Ceará: termina o Ceará primeiro.
	s = _old_save(c, 2, 2)
	c.adopt_route(s)
	assert_eq(String(c.region(s.region_index).id), "ce")
	assert_eq(s.race_index, 2)
	s.restore_checkpoint()
	assert_eq(String(c.region(s.region_index).id), "ce")
	assert_eq(c.stage_of(s), 2)
	_win(c, s)
	assert_eq(String(c.region(s.region_index).id), "pr")


func test_save_keeps_its_route() -> void:
	var c := _champ()
	var s := CareerState.new_career(c)
	_win(c, s)
	var copy := CareerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	c.adopt_route(copy)
	assert_eq(copy.route, c.route)
	assert_eq(copy.region_index, s.region_index)


## Cada estado tem quatro quantidades de voltas, de 2 a 6, e um estado não
## começa com a mesma quantidade com que o anterior terminou.
func test_laps_vary_between_races() -> void:
	var c := _champ()
	var seen := {}
	var last := 0
	for id: String in c.route:
		var laps := []
		for race: Dictionary in c.region(c.index_of(id)).races:
			assert_true(not int(race.laps) in laps, "voltas repetidas em %s" % id)
			laps.append(int(race.laps))
			seen[int(race.laps)] = true
		assert_true(laps[0] != last, "%s repete as voltas da corrida anterior" % id)
		last = laps[-1]
	var values := seen.keys()
	values.sort()
	assert_eq(values, [2, 3, 4, 5, 6])
