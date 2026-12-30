extends TestCase


func test_champion_cutscene_runs_and_can_be_skipped() -> void:
	var c := Championship.load_file()
	var s := CareerState.new_career(c, 0, "brasa")
	s.champion = true
	var scene := ChampionCutscene.new(s, c, 7, false)
	assert_true(not scene.finished(), "a cena começa rodando")
	for i in 60:
		scene.tick(1.0 / 60.0)
	assert_true(not scene.finished(), "1 s ainda não é o fim")
	scene.skip()
	assert_true(scene.finished(), "confirmar pula para o fim")
	var rows := scene.stats()
	assert_eq(rows.size(), 4)
	assert_eq(String(rows[0][1]), "VOCÊ")
	assert_eq(String(rows[1][1]), "Brasa RS")
	assert_eq(String(rows[2][1]), "%d / %d" % [c.region_count(), c.region_count()])
	# Fogos e confete continuam depois do fim, sem crescer sem limite.
	for i in 600:
		scene.tick(1.0 / 60.0)
	assert_true(scene.finished())
