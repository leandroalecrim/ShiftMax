extends TestCase

const FPS := 60.0


## Carreira no fim da região [param region], com o jogador em [param place].
func _career(c: Championship, region: int, place: int) -> CareerState:
	var s := CareerState.new_career(c, 0, "faisca")
	s.region_index = region
	s.start_region()
	var order := []
	for r: Dictionary in Rivals.grid(String(c.region(region).id)):
		order.append(r.name)
	order.insert(place - 1, s.player_name)
	for i in c.races_per_region():
		s.apply_race_result(c, order)
	return s


func test_podio_mostra_os_tres_primeiros() -> void:
	var c := Championship.load_file()
	var s := _career(c, 0, 2)
	var scene := PodiumCutscene.new(s, c, false)
	var rows := s.region_standings()
	assert_eq(scene.steps.size(), 3)
	for i in 3:
		assert_eq(scene.steps[i].name, rows[i][0])
		assert_eq(scene.steps[i].points, rows[i][1])
	assert_true(scene.steps[1].player, "o jogador está no 2º degrau")
	assert_eq(scene.steps[1].color, Cars.color_of("faisca"))
	assert_eq(scene.steps[1].model, Cars.model_of("faisca"))
	var star: Dictionary = Rivals.locals("ba")[0]
	assert_eq(scene.steps[0].name, String(star.name), "o mais forte da casa venceu")
	assert_eq(scene.steps[0].model, CarSprite.model_index(star.model))


func test_podio_continua_igual_depois_de_fechar_a_regiao() -> void:
	var c := Championship.load_file()
	var s := _career(c, 3, 6)
	var scene := PodiumCutscene.new(s, c, false)
	assert_true(s.finish_region(c), "6º se classifica")
	assert_eq(scene.region_name, String(c.region(3).name))
	assert_eq(scene.player_place, 6)
	assert_eq(scene.steps.size(), 3)
	for step in scene.steps:
		assert_true(not step.player, "só os três primeiros sobem")


func test_podio_termina_e_pode_ser_pulado() -> void:
	var c := Championship.load_file()
	var s := _career(c, 15, 1)
	var scene := PodiumCutscene.new(s, c, false)
	assert_true(not scene.on_podium(), "a festa típica vem antes")
	for i in int((1.0 - scene.time) * FPS):
		scene.tick(1.0 / FPS)
	assert_true(scene.on_podium(), "depois da festa vem o pódio")
	assert_true(not scene.finished(), "1 s ainda não é o fim")
	assert_true(scene.rise(2) > 0.0 and is_zero_approx(scene.rise(0)), "o 3º sobe primeiro")
	scene.skip()
	assert_true(scene.finished(), "START pula para o fim")
	for i in 3:
		assert_near(scene.rise(i), 1.0)


func test_toda_regiao_tem_marcos_e_bandeira() -> void:
	var c := Championship.load_file()
	var meta := PodiumCutscene.landmarks()
	assert_eq(meta.order.size(), c.region_count())
	var tex := load(PodiumCutscene.LANDMARKS_PATH) as Texture2D
	var sheet := Rect2(Vector2.ZERO, tex.get_size())
	for id: String in meta.order:
		var p: Array = meta.panels[id]
		assert_true(sheet.encloses(Rect2(p[0], p[1], p[2], p[3])), id)
		assert_eq(meta.flags[id].size(), 3)


func test_folhas_do_podio_batem_com_as_medidas() -> void:
	var meta := PodiumCutscene.podium_meta()
	var cars := (load(PodiumCutscene.CARS_PATH) as Texture2D).get_size()
	assert_eq(int(cars.x), int(meta.car.frame[0] * meta.car.frames))
	assert_eq(int(cars.y), int(meta.car.frame[1]) * CarSprite.model_count())
	for i in 3:
		for model: String in CarSprite.meta().models:
			var lamps: Array = meta.lamps[model][PodiumCutscene.CAR_YAW[i]]
			assert_eq(lamps.size(), 2, "faróis à vista no quadro final")
	for sfx: String in ["podium_step", "cork", "cheer", "whoosh"]:
		assert_true(ResourceLoader.exists("res://assets/audio/sfx/%s.wav" % sfx), sfx)


func test_visual_de_cada_estado_usa_figuras_que_existem() -> void:
	var meta := PodiumLook.party_meta()
	for sheet: String in [PodiumLook.LARGE, PodiumLook.SMALL]:
		var size := (load(PodiumLook.SPRITES % sheet) as Texture2D).get_size()
		var frame: Array = meta.sheets[sheet].frame
		assert_eq(int(size.x), int(frame[0] * meta.frames * meta.columns))
		assert_eq(int(size.y), int(frame[1] * ceili(meta.figures.size() / float(meta.columns))))
	for id: String in PodiumCutscene.landmarks().order:
		assert_true(PodiumLook.looks().has(id), id)
		var look := PodiumLook.for_state(id)
		assert_eq(look.party.size(), 3)
		assert_eq(look.steps.size(), 3)
		for figure: String in look.party + look.sides:
			assert_true(meta.figures.has(figure), figure)
