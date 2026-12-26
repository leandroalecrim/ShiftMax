extends TestCase


func _champ() -> Championship:
	return Championship.load_file()


func test_todo_estado_tem_seis_pilotos_completos() -> void:
	var names := {}
	for r: Dictionary in Rivals.national().rivals:
		names[r.name] = true
	var data := Rivals.states()
	var c := _champ()
	assert_eq(data.states.size(), c.region_count())
	for region: Dictionary in c.regions:
		var home := Rivals.locals(region.id)
		assert_eq(home.size(), data.slots.size(), region.id)
		for p: Dictionary in home:
			assert_true(not names.has(p.name), "nome repetido: %s" % p.name)
			names[p.name] = true
			assert_true(p.model in CarSprite.meta().models, p.name)
			assert_true(data.styles.has(p.style), p.name)
			assert_true(data.strengths.has(p.strong), p.name)


## Na tela mais estreita (320), nome, cidade e ponto forte cabem no cartão.
func test_textos_cabem_no_cartao() -> void:
	var card := (Display.BASE.x - RivalsView.SIDE * 2 - RivalsView.GAP.x) / RivalsView.COLUMNS
	var room := card - RivalsView.TEXT_X - 2
	for state: String in Rivals.states().states:
		for p: Dictionary in Rivals.locals(state):
			for text: String in [p.name, p.city, "+ " + Rivals.strength_name(p)]:
				assert_true(UiKit.text_width(text, 8) <= room, "não cabe: %s" % text)


func test_pilotos_do_campeonato_vem_de_estados_sem_corrida() -> void:
	var c := _champ()
	var campaign := c.regions.map(func(r): return String(r.id))
	for r: Dictionary in Rivals.national().rivals:
		assert_eq(String(r.state).length(), 2, r.name)
		assert_true(not r.state in campaign, "%s já tem pilotos da casa" % r.state)
		assert_true(not String(r.city).is_empty(), r.name)
	assert_eq(Rivals.home_of("ninguém"), "")


func test_pilotos_da_casa_tem_cores_distintas_entre_si() -> void:
	for state: String in Rivals.states().states:
		var seen := []
		for p: Dictionary in Rivals.locals(state):
			var color := Color(String(p.color))
			assert_true(not RivalColors.is_too_close(color, seen), "%s: %s" % [state, p.name])
			seen.append(color)


## Ninguém é forte numa condição que o estado não tem.
func test_ponto_forte_aparece_em_alguma_corrida_do_estado() -> void:
	var c := _champ()
	for r in c.region_count():
		var found := {}
		for i in c.races_per_region():
			var race := c.race(r, i)
			var weather := c.weather_for(r, i)
			var period := DayTime.for_theme(c.theme_for(r, i), int(race.seed), weather)
			for id in Rivals.conditions(race, weather, period):
				found[id] = true
		for p: Dictionary in Rivals.locals(c.region(r).id):
			assert_true(found.has(p.strong), "%s nunca corre com %s" % [p.name, p.strong])


func test_grid_junta_a_casa_e_o_campeonato() -> void:
	var grid := Rivals.grid("ba")
	assert_eq(grid.size(), Rivals.FIELD)
	assert_eq(grid.filter(func(e): return Rivals.is_local("ba", e.name)).size(), 6)
	assert_true(Rivals.is_local("ba", grid[0].name), "o mais forte é da casa")
	var names := {}
	for e: Dictionary in grid:
		names[e.name] = true
	assert_eq(names.size(), Rivals.FIELD, "sem repetir piloto")
	assert_eq(Rivals.grid("").size(), Rivals.FIELD)
	assert_true(not Rivals.is_local("pe", grid[0].name))


func test_dificuldade_nao_muda_com_os_pilotos() -> void:
	var total := func(state: String) -> float:
		return Rivals.grid(state).reduce(func(sum, e): return sum + e.power, 0.0) / Rivals.FIELD
	for state: String in Rivals.states().states:
		assert_near(total.call(state), total.call(""), 0.005)


func test_ponto_forte_da_potencia() -> void:
	var star: Dictionary = Rivals.locals("ba")[0]
	var dry: float = Rivals.grid("ba")[0].power
	var strong: float = Rivals.grid("ba", [star.strong])[0].power
	assert_near(strong, dry * (1.0 + Rivals.states().strong_bonus))


func test_estilo_chega_ao_piloto() -> void:
	var race := Race.new(Track.new(), 1)
	race.add_rivals(Rivals.grid("ba"), Rivals.FIELD)
	for i in Rivals.states().slots.size():
		var p: Dictionary = Rivals.locals("ba")[i]
		var style: Dictionary = Rivals.states().styles[p.style]
		var racer := race.racers[int(Rivals.states().slots[i])]
		assert_eq(racer.name, String(p.name))
		assert_near(racer.ai.skill, style.skill)
		assert_near(racer.ai.block, style.block)
		assert_near(racer.ai.weave_speed, style.weave)


func test_jogo_salvo_antigo_mantem_os_pontos() -> void:
	var c := _champ()
	var s := CareerState.new_career(c, 0)
	var order: Array = Rivals.national().rivals.map(func(e): return e.name)
	order.insert(4, s.player_name)
	s.apply_race_result(c, order)
	var before := s.region_standings().map(func(row): return row[1])
	Rivals.adopt_standings(s, "ba")
	var names := Rivals.grid("ba").map(func(e): return e.name)
	for row: Array in s.region_standings():
		assert_true(row[0] == s.player_name or row[0] in names, row[0])
	assert_eq(s.region_standings().map(func(row): return row[1]), before)
	assert_eq(s.player_region_place(), 5)
	var again := s.points.duplicate()
	Rivals.adopt_standings(s, "ba")
	assert_eq(s.points, again, "não mexe num jogo já atualizado")
