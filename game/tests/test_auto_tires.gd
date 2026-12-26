extends TestCase
## Pneu automático do campeonato e a troca feita pelo jogador.

const SessionScript := preload("res://scripts/championship/session.gd")
const TEST_SLOT := 98  ## Longe dos saves do jogador.


func _session() -> Node:
	var session = SessionScript.new()
	session._ready()
	session.career = CareerState.new_career(session.championship, TEST_SLOT)
	return session


func test_pneu_segue_o_clima_em_todas_as_corridas() -> void:
	var session := _session()
	var champ: Championship = session.championship
	var kinds := {}
	for region in champ.region_count():
		for race in champ.races_per_region():
			session.career.region_index = region
			session.career.race_index = race
			var wet := Weather.is_wet(champ.weather_for(region, race))
			kinds[wet] = true
			assert_eq(session.uses_rain_tires(), wet, "corrida %d/%d" % [region, race])
	assert_eq(kinds.size(), 2, "há corridas de seco e de chuva")
	session.free()


func test_jogador_troca_o_pneu_so_naquela_corrida() -> void:
	var session := _session()
	var automatic: bool = session.uses_rain_tires()
	session.tires_swapped = true
	assert_eq(session.uses_rain_tires(), not automatic, "troca vale na corrida")
	session.record_race([session.career.player_name], 0.0)
	assert_true(not session.tires_swapped, "a seguinte volta ao automático")
	DirAccess.remove_absolute(CareerState.save_path(TEST_SLOT))
	session.free()
