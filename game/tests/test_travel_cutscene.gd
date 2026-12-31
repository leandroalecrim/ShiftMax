extends TestCase


## Carreira que acabou de chegar ao estado de número [param stage] da campanha.
func _career(c: Championship, stage: int) -> CareerState:
	var s := CareerState.new_career(c)
	s.region_index = c.index_of(c.route[stage])
	return s


func test_viagem_chega_ao_cartao_e_pode_ser_pulada() -> void:
	var c := Championship.load_file()
	var scene := TravelCutscene.new("Bahia", c, _career(c, 1), false)
	for i in 60:
		scene.tick(1.0 / 60.0)
	assert_true(not scene.finished(), "1 s ainda não é o fim")
	scene.skip()
	assert_true(scene.finished(), "confirmar pula para o cartão")
	var other := TravelCutscene.new("Bahia", c, _career(c, 1), false)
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


func test_aviao_voa_entre_as_capitais() -> void:
	var c := Championship.load_file()
	for to in range(1, c.region_count()):
		var from_id := c.route[to - 1]
		var from := String(c.region(c.index_of(from_id)).name)
		var scene := TravelCutscene.new(from, c, _career(c, to), false)
		assert_near(scene.plane_position().distance_to(BrazilMap.center(from_id)), 0.0)
		scene.time = TravelCutscene.PLANE_ARRIVE
		var goal := BrazilMap.center(c.route[to])
		assert_near(scene.plane_position().distance_to(goal), 0.0)


func test_todo_estado_tem_cartao_postal() -> void:
	var c := Championship.load_file()
	var cards := TravelCutscene.read_json(TravelCutscene.POSTCARDS_META)
	var marks: Dictionary = TravelCutscene.read_json(TravelCutscene.LANDMARKS_META).panels
	var card_sheet := load(TravelCutscene.POSTCARDS_PATH) as Texture2D
	var area := Rect2(Vector2.ZERO, card_sheet.get_size())
	for i in c.region_count():
		var region := c.region(i)
		assert_true(cards.has(region.id), "sem cartão: %s" % region.id)
		assert_true(marks.has(region.id), "sem marco: %s" % region.id)
		assert_true(BrazilMap.meta().has(region.id), "fora do mapa: %s" % region.id)
		assert_true(area.encloses(TravelCutscene.rect_of(cards[region.id])), str(region.id))
		var upper := String(region.name).to_upper()
		var title := UiKit.text_width(upper, TravelCutscene.title_size(upper))
		assert_true(title <= TravelCutscene.CARD_SIZE.x - 8, "nome não cabe: %s" % region.name)
		var line := "Primeira parada: %s" % c.race(i, 0).name
		assert_true(UiKit.text_width(line, 8) <= TravelCutscene.CARD_SIZE.x - 8, line)
