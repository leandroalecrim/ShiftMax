extends TestCase


func test_mostra_os_primeiros() -> void:
	assert_eq(RaceResultView.places(3, 20, 5), [1, 2, 3, 4, 5] as Array[int])


func test_jogador_atras_fica_na_ultima_linha() -> void:
	assert_eq(RaceResultView.places(13, 20, 5), [1, 2, 3, 4, 13] as Array[int])


func test_poucos_carros() -> void:
	assert_eq(RaceResultView.places(2, 2, 10), [1, 2] as Array[int])


func test_nome_da_cidade_cabe_na_placa() -> void:
	var champ := Championship.load_file()
	for i in champ.region_count():
		for j in champ.races_per_region():
			var info := {"place": champ.race(i, j).name, "region": champ.region(i).name}
			var text := RaceResultView.subtitle(info)
			assert_true(UiKit.text_width(text, 8) <= RaceResultView.SUBTITLE_W, text)
