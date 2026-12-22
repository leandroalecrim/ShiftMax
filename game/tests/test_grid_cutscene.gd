extends TestCase

const FPS := 60.0


func _scene(weather := "clear", period := "day") -> GridCutscene:
	return GridCutscene.new("Londres", "Grã-Bretanha", weather, period, false)


func test_pre_largada_dura_uns_tres_segundos() -> void:
	var scene := _scene()
	var frames := 0
	while not scene.finished() and frames < 3000:
		scene.tick(1.0 / FPS)
		frames += 1
	assert_near(frames / FPS, GridCutscene.END, 0.05)
	assert_true(GridCutscene.END < 4.0, "a cena se repete em toda corrida: precisa ser curta")


func test_start_pula_a_pre_largada() -> void:
	var scene := _scene()
	scene.tick(0.5)
	assert_true(not scene.finished())
	scene.skip()
	assert_true(scene.finished())


func test_camera_termina_na_camera_de_corrida() -> void:
	var scene := _scene()
	scene.skip()
	var shot := scene.shot()
	assert_near(shot.pull, 1.0)
	assert_near(shot.lift, 0.0)
	assert_near(shot.tilt, 0.0)
	assert_near(shot.pan, 0.0)
	assert_near(shot.lamps, 1.0)


func test_letreiro_mostra_horario_e_clima() -> void:
	assert_eq(GridCutscene.condition_text("rain", "day"), "Dia - Chuva")
	assert_eq(GridCutscene.condition_text("clear", "night"), "Noite - Céu limpo")
	assert_eq(GridCutscene.condition_text("night", "night"), "Noite - Céu limpo")
	assert_eq(GridCutscene.icon_for("clear", "night"), "w_night")
	for weather in Weather.ids():
		for period in DayTime.ids():
			assert_true(UiKit.has_icon(GridCutscene.icon_for(weather, period)), weather)


## Em ladeira a cena começa mais atrás, mas sempre na frente do jogador e
## recuando por várias filas.
func test_camera_comeca_no_grid_em_todas_as_pistas() -> void:
	var c := Championship.load_file()
	var target := Race.GRID_FIRST - 9.5 * Race.GRID_ROW_GAP - 839.0
	var near_pole := 0
	for region in c.region_count():
		for i in c.races_per_region():
			var track := c.build_track(region, i)
			var start := GridCutscene.start_distance(track, target)
			assert_true(start <= Race.GRID_FIRST - GridCutscene.START_GAP)
			assert_true(start >= target + GridCutscene.MIN_TRAVEL, "%d/%d" % [region, i])
			if start == Race.GRID_FIRST - GridCutscene.START_GAP:
				near_pole += 1
	assert_true(near_pole >= 10, "pistas planas começam no pole (%d)" % near_pole)
