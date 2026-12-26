extends TestCase


func _champ() -> Championship:
	return Championship.load_file()


func _order(player: String, place: int) -> Array:
	var names := []
	for i in 20:
		names.append("R%02d" % i)
	names.insert(place - 1, player)
	names.resize(20)
	return names


func test_data_has_16_regions_with_4_races() -> void:
	var c := _champ()
	assert_eq(c.region_count(), 16)
	for i in c.region_count():
		assert_eq(c.region(i).races.size(), c.races_per_region())
		assert_true(c.themes.has(c.region(i).theme), "tema existe: %s" % c.region(i).theme)


func test_points_and_prizes_by_place() -> void:
	var c := _champ()
	assert_eq(c.points_for(1), 25)
	assert_eq(c.points_for(10), 6)
	assert_eq(c.points_for(15), 1)
	assert_eq(c.points_for(16), 0)
	assert_eq(c.qualify_position(), 10)
	assert_true(c.prize_for(1) > c.prize_for(2), "1º ganha mais que 2º")
	assert_eq(c.prize_for(0), 0)


func test_rivals_get_stronger_each_region() -> void:
	var c := _champ()
	assert_near(c.rival_power_scale(0), 0.9)
	assert_true(c.rival_power_scale(0, 1) > c.rival_power_scale(0, 0), "a cada corrida")
	assert_true(c.rival_power_scale(15) > c.rival_power_scale(1), "fica mais difícil")


func test_generator_is_deterministic() -> void:
	var c := _champ()
	var a := c.build_track(3, 2)
	var b := c.build_track(3, 2)
	assert_eq(a.segments.size(), b.segments.size())
	for i in range(0, a.segments.size(), 37):
		assert_near(a.segments[i].curve, b.segments[i].curve)
		assert_near(a.segments[i].y2, b.segments[i].y2)


func test_generated_tracks_close_and_match_length() -> void:
	var c := _champ()
	for ri in c.region_count():
		for ki in c.races_per_region():
			var t := c.build_track(ri, ki)
			var target := int(c.race(ri, ki).length)
			assert_true(
				absi(t.segments.size() - target) < 120,
				"%s: %d segmentos" % [c.race(ri, ki).name, t.segments.size()]
			)
			assert_near(t.segments[-1].y2, 0.0, 0.5)


func test_race_result_adds_points_and_prize() -> void:
	var c := _champ()
	var s := CareerState.new_career(c)
	var money := s.money
	var r := s.apply_race_result(c, _order(s.player_name, 2), 0.3)
	assert_eq(r.place, 2)
	assert_eq(r.prize, c.prize_for(2))
	assert_eq(s.money, money + c.prize_for(2))
	assert_eq(s.points[s.player_name], c.points_for(2))
	assert_eq(s.points["R00"], c.points_for(1))
	assert_eq(s.race_index, 1)
	assert_near(s.damage, 0.3)


func test_qualified_player_advances_region() -> void:
	var c := _champ()
	var s := CareerState.new_career(c)
	for i in 4:
		s.apply_race_result(c, _order(s.player_name, 3))
	assert_true(s.is_region_complete(c))
	assert_eq(s.player_region_place(), 3)
	assert_true(s.finish_region(c), "3º lugar classifica")
	assert_eq(s.region_index, 1)
	assert_eq(s.race_index, 0)
	assert_true(s.points.is_empty(), "pontos zeram na nova região")
	# O 10º ainda classifica.
	var t := CareerState.new_career(c)
	for i in 4:
		t.apply_race_result(c, _order(t.player_name, 10))
	assert_eq(t.player_region_place(), 10)
	assert_true(t.finish_region(c), "10º lugar classifica")


func test_failed_region_restores_checkpoint() -> void:
	var c := _champ()
	var s := CareerState.new_career(c)
	var start_money := s.money
	var catalog := Upgrades.load_file()
	for i in 4:
		s.apply_race_result(c, _order(s.player_name, 11))
	s.money += 20000
	assert_true(s.buy_upgrade(catalog, "nitro"), "compra com o dinheiro da região")
	assert_true(s.finish_region(c) == false, "11º não classifica")
	assert_eq(s.region_index, 0)
	assert_eq(s.race_index, 0)
	assert_eq(s.money, start_money)
	assert_eq(s.upgrade_level("nitro"), 0)
	assert_true(s.points.is_empty())


func test_winning_last_region_makes_champion() -> void:
	var c := _champ()
	var s := CareerState.new_career(c)
	s.region_index = c.region_count() - 1
	s.start_region()
	for i in 4:
		s.apply_race_result(c, _order(s.player_name, 1))
	assert_true(s.finish_region(c))
	assert_true(s.champion)


func test_save_roundtrip_keeps_checkpoint() -> void:
	var c := _champ()
	var s := CareerState.new_career(c, 2)
	s.apply_race_result(c, _order(s.player_name, 1), 0.5)
	s.upgrades["engine"] = 2
	var copy := CareerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_eq(copy.slot, 2)
	assert_eq(copy.money, s.money)
	assert_eq(copy.race_index, 1)
	assert_eq(copy.upgrade_level("engine"), 2)
	assert_eq(copy.points[s.player_name], c.points_for(1))
	assert_near(copy.damage, 0.5)
	copy.restore_checkpoint()
	assert_eq(copy.race_index, 0)
	assert_eq(copy.money, int(c.rules.starting_money))


func test_save_file_roundtrip() -> void:
	var c := _champ()
	var s := CareerState.new_career(c, 2)
	s.money = 4321
	assert_true(s.save())
	var loaded := CareerState.load_slot(2)
	assert_true(loaded != null)
	assert_eq(loaded.money, 4321)
	DirAccess.remove_absolute(CareerState.save_path(2))
	assert_true(not CareerState.has_save(2))


func test_repair_spends_money() -> void:
	var c := _champ()
	var s := CareerState.new_career(c)
	s.damage = 0.5
	var cost := s.repair_cost(c)
	assert_eq(cost, int(c.rules.repair_cost_full) / 2)
	s.money = cost
	assert_eq(s.repair(c), cost)
	assert_near(s.damage, 0.0)
	assert_eq(s.money, 0)


func test_partial_repair_when_short_of_money() -> void:
	var c := _champ()
	var s := CareerState.new_career(c)
	s.damage = 1.0
	s.money = int(c.rules.repair_cost_full) / 4
	s.repair(c)
	assert_near(s.damage, 0.75, 0.01)
	assert_eq(s.money, 0)


func test_upgrades_apply_to_car() -> void:
	var catalog := Upgrades.load_file()
	var car := CarPhysics.new()
	var levels := {}
	for id in catalog.ids():
		levels[id] = catalog.max_level(id)
	catalog.apply_to_car(car, levels)
	assert_true(car.power > 1.0)
	assert_true(car.accel_mult > 1.0)
	assert_true(car.grip > 1.0)
	assert_true(car.wet_grip > 1.0)
	assert_true(car.armor > 0.0)
	assert_eq(car.nitro_charges, car.nitro_capacity)
	assert_true(car.nitro_capacity > CarPhysics.DEFAULT_NITRO_CHARGES)


func test_buy_upgrade_needs_money_and_stops_at_max() -> void:
	var catalog := Upgrades.load_file()
	var s := CareerState.new()
	s.money = 0
	assert_true(not s.buy_upgrade(catalog, "engine"), "sem dinheiro")
	s.money = 1000000
	for i in catalog.max_level("engine"):
		assert_true(s.buy_upgrade(catalog, "engine"))
	assert_true(not s.buy_upgrade(catalog, "engine"), "já no máximo")
	assert_eq(s.upgrade_level("engine"), catalog.max_level("engine"))


func test_ai_drives_generated_tracks_on_the_road() -> void:
	var c := _champ()
	# Pistas mais sinuosas de algumas regiões.
	for ref in [[0, 1], [3, 1], [3, 3], [8, 3], [14, 3]]:
		var track := c.build_track(ref[0], ref[1])
		var race := Race.new(track, 1)
		var rival := race.add_rival("IA", Color.RED, c.rival_power_scale(ref[0]), 0.9, 0.5, 7)
		race.setup_grid()
		race.state = Race.State.RUNNING
		var offroad := 0
		for i in int(120.0 * 60.0):
			race.update(1.0 / 60.0, {})
			if rival.car.offroad:
				offroad += 1
			if rival.finished:
				break
		var label: String = c.race(ref[0], ref[1]).name
		assert_true(rival.finished, "IA completa a volta em %s" % label)
		assert_true(offroad < 60, "IA na pista em %s (%d quadros fora)" % [label, offroad])


func test_porto_alegre_has_harbor_scenery() -> void:
	var c := _champ()
	var theme := c.theme_for(15, 3)
	assert_eq(theme.get("backdrop", ""), "harbor")
	assert_true(theme.get("grass_detail", false), "gramado com tufos")
	# As outras corridas da região continuam com o tema da região.
	assert_eq(c.theme_for(0, 0), c.theme_for(0))
	var track := c.build_track(15, 3)
	var types := {}
	var count := 0
	for seg in track.segments:
		for obj in seg.scenery:
			if obj.type in ["shrub", "bush", "shrub_dry", "tire_stack"]:
				types[obj.type] = true
				count += 1
	assert_eq(types.size(), 4, "arbustos grandes e pequenos e pilhas de pneus")
	# Bem espaçados: no máximo um objeto a cada 9 segmentos por lado, em média.
	assert_true(count <= track.segments.size() * 2 / 9, "decoração espaçada (%d)" % count)
	for type in types:
		assert_true(SceneryCatalog.TYPES.has(type), "sprite existe: %s" % type)


func test_chapada_has_mesa_scenery() -> void:
	var c := _champ()
	var theme := c.theme_for(7, 2)
	assert_eq(theme.get("backdrop", ""), "mesa")
	assert_true(theme.get("dirt_detail", false), "laterais de terra")
	assert_eq(c.theme_for(0, 0), c.theme_for(0))
	var found := {}
	for seg in c.build_track(7, 2).segments:
		for obj in seg.scenery:
			found[obj.type] = true
	for type in ["tire_stack", "rock", "post_dark"]:
		assert_true(found.has(type), "tem %s" % type)
		assert_true(SceneryCatalog.TYPES.has(type), "sprite existe: %s" % type)


func test_belo_horizonte_has_midnight_scenery() -> void:
	var c := _champ()
	var theme := c.theme_for(10, 3)
	assert_eq(theme.get("backdrop", ""), "midnight")
	assert_eq(c.weather_for(10, 3), "night")
	var period := DayTime.for_theme(theme, 1074, "night")
	assert_eq(period.from, "night")
	assert_eq(period.to, "night", "fica noite a corrida toda")
	assert_eq(c.theme_for(0, 0), c.theme_for(0))
	var count := 0
	for seg in c.build_track(10, 3).segments:
		for obj in seg.scenery:
			if obj.type == "tire_stack_gray":
				count += 1
				assert_true(obj.offset > 0.0, "pneus só à direita")
			assert_true(obj.type != "post", "sem balizadores")
	assert_true(count > 5, "pilhas de pneus (%d)" % count)
	assert_true(SceneryCatalog.TYPES.has("tire_stack_gray"))


func test_races_follow_drawn_layout() -> void:
	_check_layout(15, 3, -PI / 2.0)  # Porto Alegre: largada para cima
	_check_layout(7, 2, PI)  # Chapada dos Guimarães: largada para a esquerda
	_check_layout(10, 3, 0.0)  # Belo Horizonte: largada para a direita
	_check_layout(5, 2, -PI / 2.0)  # Belém: largada para cima
	_check_layout(0, 0, PI * 0.76)  # Salvador: largada descendo a orla


## Pista com traçado desenhado: largada reta na direção [param heading] do
## desenho, voltas somando 360°, curvas jogáveis e circuito fechado.
func _check_layout(region: int, race_index: int, heading: float) -> void:
	var c := _champ()
	var t := c.build_track(region, race_index)
	assert_eq(t.segments.size(), int(c.race(region, race_index).length))
	for i in TrackGenerator.START_STRAIGHT:
		assert_near(t.segments[i].curve, 0.0)
	assert_near(absf(wrapf(t.map_heading - heading, -PI, PI)), 0.0, 0.2)
	var turn := 0.0
	var sharpest := 0.0
	for seg in t.segments:
		turn += float(seg.turn)
		sharpest = maxf(sharpest, absf(seg.curve))
	assert_near(turn, TAU, 0.05)
	assert_true(sharpest < 7.0, "curva mais fechada jogável (%.1f)" % sharpest)
	assert_near(t.segments[-1].y2, 0.0, 0.5)
