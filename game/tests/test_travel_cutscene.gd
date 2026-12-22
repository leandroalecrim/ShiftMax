extends TestCase


func test_viagem_chega_ao_cartao_e_pode_ser_pulada() -> void:
	var c := Championship.load_file()
	var scene := TravelCutscene.new("EUA", c, 1, false)
	for i in 60:
		scene.tick(1.0 / 60.0)
	assert_true(not scene.finished(), "1 s ainda não é o fim")
	scene.skip()
	assert_true(scene.finished(), "confirmar pula para o cartão")
	var other := TravelCutscene.new("EUA", c, 1, false)
	for i in int(TravelCutscene.END * 60.0) + 1:
		other.tick(1.0 / 60.0)
	assert_true(other.finished(), "a cena termina sozinha")


func test_sons_da_viagem_existem_e_estao_em_ordem() -> void:
	var last := 0.0
	for cue: Array in TravelCutscene.CUES:
		assert_true(float(cue[0]) >= last, "fora de ordem: %s" % [cue])
		last = cue[0]
		assert_true(ResourceLoader.exists("res://assets/audio/sfx/%s.wav" % cue[1]), str(cue[1]))
	assert_true(last <= TravelCutscene.END)


func test_aviao_cruza_a_tela() -> void:
	var c := Championship.load_file()
	var scene := TravelCutscene.new("EUA", c, 1, false)
	var margin := TravelCutscene.PLANE_SIZE.x / 2.0
	assert_true(scene.plane_position(400, 120).x < -120 - margin, "começa fora da tela larga")
	scene.time = (TravelCutscene.PLANE_CRUISE + TravelCutscene.PLANE_LEAVE) / 2.0
	var x := scene.plane_position(320).x
	assert_true(x > 100 and x < 220, "no meio da cena está no centro")
	scene.time = TravelCutscene.PLANE_GONE
	assert_true(scene.plane_position(400, 120).x > 520 + margin, "termina fora da tela larga")


func test_todo_pais_tem_cartao_postal() -> void:
	var c := Championship.load_file()
	var cards := TravelCutscene._read(TravelCutscene.POSTCARDS_META)
	var marks: Dictionary = TravelCutscene._read(TravelCutscene.LANDMARKS_META).panels
	var card_sheet := load(TravelCutscene.POSTCARDS_PATH) as Texture2D
	var area := Rect2(Vector2.ZERO, card_sheet.get_size())
	for i in c.region_count():
		var region := c.region(i)
		assert_true(cards.has(region.id), "sem cartão: %s" % region.id)
		assert_true(marks.has(region.id), "sem marco: %s" % region.id)
		assert_true(area.encloses(TravelCutscene._rect(cards[region.id])), str(region.id))
		var title := UiKit.text_width(String(region.name).to_upper(), 32)
		assert_true(title <= TravelCutscene.CARD_SIZE.x - 8, "nome não cabe: %s" % region.name)
		var line := "Primeira parada: %s" % c.race(i, 0).name
		assert_true(UiKit.text_width(line, 8) <= TravelCutscene.CARD_SIZE.x - 8, line)


## O giro não pode passar do fim da faixa de nuvens, e parado o globo tem de
## ser o mesmo da tela "CLASSIFICADO!" (fora o contorno, nas 3 primeiras linhas, e a
## sombra das 2 últimas, cortadas na imagem original).
func test_globo_gira_dentro_da_faixa() -> void:
	var land := (load(TravelCutscene.LAND_PATH) as Texture2D).get_image()
	var sea := (load(TravelCutscene.SEA_PATH) as Texture2D).get_image()
	assert_true(TravelCutscene.SPIN_DISTANCE + sea.get_width() <= land.get_width())
	var globe := (load("res://assets/ui/globe.png") as Texture2D).get_image()
	var different := 0
	for x in range(60, 452):
		var top := TravelCutscene.globe_top(x)
		for y in range(top + 3, sea.get_height() - 2):
			var color := land.get_pixel(x, y - top)
			if color.a == 0.0:
				color = sea.get_pixel(x, y)
			if not color.is_equal_approx(globe.get_pixel(x, y)):
				different += 1
	assert_true(different == 0, "%d pixels diferentes do globo original" % different)
