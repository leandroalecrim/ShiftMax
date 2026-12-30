extends TestCase

const FPS := 60.0


func test_abertura_chega_ao_fim_sozinha() -> void:
	var scene := IntroCutscene.new(false)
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


func test_conta_giros_cai_na_troca_de_marcha() -> void:
	var shift := IntroCutscene.SHIFT_AT - IntroCutscene.DIAL_AT
	assert_near(IntroCutscene.rpm_at(shift - 0.01), 1.0)
	assert_true(IntroCutscene.rpm_at(shift + 0.12) < 0.6, "a rotação cai na marcha nova")
	assert_true(IntroCutscene.rpm_at(shift + 0.5) > 0.7, "e volta a subir")


func test_folhas_da_abertura_batem_com_as_medidas() -> void:
	var cars := load(IntroCutscene.CARS_PATH) as Texture2D
	assert_eq(cars.get_width(), int(IntroCutscene.CAR_FRAME.x) * IntroCutscene.CAR_PHASES)
	assert_eq(cars.get_height(), int(IntroCutscene.CAR_FRAME.y) * CarSprite.model_count())
	var wheel := load(IntroCutscene.WHEEL_PATH) as Texture2D
	assert_eq(wheel.get_width(), int(IntroCutscene.WHEEL_SIZE) * IntroCutscene.WHEEL_FRAMES)
