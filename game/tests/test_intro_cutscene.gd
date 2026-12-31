extends TestCase

const FPS := 60.0


func test_abertura_chega_ao_fim_sozinha() -> void:
	var scene := IntroCutscene.new(Championship.load_file(), false)
	var frames := 0
	while not scene.finished() and frames < 3000:
		scene.tick(1.0 / FPS)
		frames += 1
	assert_near(frames / FPS, IntroCutscene.END, 0.05)


func test_sons_da_abertura_existem_e_estao_em_ordem() -> void:
	var last := 0.0
	for cue: Array in IntroCutscene.CUES:
		assert_true(float(cue[0]) >= last, "fora de ordem: %s" % [cue])
		last = cue[0]
		assert_true(ResourceLoader.exists("res://assets/audio/sfx/%s.wav" % cue[1]), str(cue[1]))
	assert_true(last <= IntroCutscene.END)
	var song: AudioStream = load("res://assets/audio/music/intro.ogg")
	assert_near(song.get_length(), IntroCutscene.END, 0.05)


func test_chamada_da_abertura_bate_com_o_campeonato() -> void:
	var c := Championship.load_file()
	var races := c.region_count() * c.races_per_region()
	assert_eq(IntroCutscene.LINES[0], "%d ESTADOS. %d CORRIDAS." % [c.region_count(), races])


func test_viagem_passa_por_todos_os_estados_da_campanha() -> void:
	var c := Championship.load_file()
	assert_eq(IntroCutscene.STATES, c.route.size())
	var cards := TravelCutscene.read_json(TravelCutscene.POSTCARDS_META)
	var panels: Dictionary = TravelCutscene.read_json(TravelCutscene.LANDMARKS_META).panels
	for i in c.route.size():
		var middle := IntroCutscene.ROAD_AT + (i + 0.5) * IntroCutscene.STEP
		assert_eq(IntroCutscene.stop_at(middle), i)
		assert_true(cards.has(c.route[i]) and panels.has(c.route[i]), c.route[i])
	assert_eq(IntroCutscene.stop_at(IntroCutscene.END), c.route.size() - 1)


func test_arte_da_abertura_bate_com_as_medidas() -> void:
	var cars := load(IntroCutscene.CARS_PATH) as Texture2D
	assert_eq(cars.get_width(), int(IntroCutscene.CAR_FRAME.x) * IntroCutscene.CAR_PHASES)
	assert_eq(cars.get_height(), int(IntroCutscene.CAR_FRAME.y) * CarSprite.model_count())
	var small := load(IntroCutscene.MAP_PATH) as Texture2D
	var big := load(BrazilMap.MAP_PATH) as Texture2D
	assert_eq(small.get_size(), (big.get_size() * IntroCutscene.MAP_SCALE).round())
	# Cada capital cai dentro do país.
	var image := small.get_image()
	for id: String in BrazilMap.meta():
		var at := Vector2i((BrazilMap.center(id) * IntroCutscene.MAP_SCALE).round())
		assert_true(image.get_pixelv(at).a > 0.5, id)
