extends TestCase

const FPS := 60.0


func test_entrega_termina_e_pode_ser_pulada() -> void:
	var scene := NewCarCutscene.new("vento", false)
	assert_near(scene.curtain_open(), 0.0, 0.001, "começa com a cortina fechada")
	for i in 60:
		scene.tick(1.0 / FPS)
	assert_true(not scene.finished(), "1 s ainda não é o fim")
	assert_near(scene.light(), 0.0, 0.001, "o carro ainda está no escuro")
	scene.skip()
	assert_true(scene.finished(), "START pula para o fim")
	assert_near(scene.curtain_open(), 1.0)
	assert_near(scene.light(), 1.0)
	assert_true(scene.headlights_on())


func test_carro_da_a_volta_completa_e_continua_girando() -> void:
	var scene := NewCarCutscene.new("faisca", false)
	scene.skip()
	var seen := {}
	for i in int(NewCarCutscene.TURN_TIME * FPS) + 1:
		scene.tick(1.0 / FPS)
		seen[scene.car_frame()] = true
	assert_eq(seen.size(), int(NewCarCutscene.meta().frames))


func test_qualidades_vem_da_ficha_do_carro() -> void:
	var rows := NewCarCutscene.new("trovao", false).stats()
	assert_eq(rows.size(), CarPicker.STATS.size())
	assert_near(rows[0][1], (float(Cars.get_car("trovao").top) - 0.8) / 0.4)


func test_folhas_batem_com_as_medidas() -> void:
	var meta := NewCarCutscene.meta()
	var frames := int(meta.frames)
	var columns := int(meta.columns)
	for model: String in CarSprite.meta().models:
		var tex := load(NewCarCutscene.CAR_PATH % model) as Texture2D
		assert_eq(tex.get_width(), int(meta.frame[0]) * columns, model)
		assert_eq(tex.get_height(), int(meta.frame[1]) * ceili(frames / float(columns)), model)
		assert_eq(meta.lamps[model].size(), frames, model)
		assert_eq(meta.lamps[model][frames / 2].size(), 2, "faróis à vista de frente")
	assert_true(ResourceLoader.exists("res://assets/audio/sfx/drumroll.wav"))
	assert_true(ResourceLoader.exists("res://assets/audio/music/new_car.wav"))
