extends TestCase
## Tela responsiva: resolução interna por janela e controles de toque.

const DisplayScript := preload("res://scripts/ui/display.gd")
const TouchScript := preload("res://scripts/ui/touch_controls.gd")
const RaceScene := preload("res://scripts/race/race_scene.gd")


func test_resolucao_acompanha_a_proporcao_com_escala_inteira() -> void:
	var cases := {
		Vector2i(1280, 896): Vector2i(320, 224),  # janela padrão, 4:3
		Vector2i(1920, 1080): Vector2i(480, 270),  # 16:9, Full HD
		Vector2i(1280, 720): Vector2i(426, 240),  # 16:9, HD
		Vector2i(2560, 1080): Vector2i(640, 270),  # ultrawide 21:9
		Vector2i(3840, 2160): Vector2i(426, 240),  # 4K
		Vector2i(2400, 1080): Vector2i(600, 270),  # celular deitado
		Vector2i(1080, 2400): Vector2i(360, 792),  # celular em pé
		Vector2i(200, 100): Vector2i(320, 224),  # janela minúscula
	}
	for window in cases:
		var got := DisplayScript.size_for(window)
		assert_eq(got, cases[window], "janela %s" % window)
		# Escala inteira: a resolução cabe na janela pelo menos uma vez.
		if window.x >= 320 and window.y >= 224:
			var s := mini(window.x / got.x, window.y / got.y)
			assert_true(s >= 1, "escala %s" % window)


func test_modos_fixos() -> void:
	assert_eq(DisplayScript.size_for(Vector2i(1920, 1080), 1), Vector2i(320, 224))
	assert_eq(DisplayScript.size_for(Vector2i(1920, 1080), 2), Vector2i(400, 224))


func test_corrida_em_pe_deixa_espaco_para_os_controles() -> void:
	var land := RaceScene.race_area(Vector2i(600, 270))
	assert_eq(land, Rect2i(0, 0, 600, 270))
	var port := RaceScene.race_area(Vector2i(360, 792))
	assert_eq(port.size, Vector2i(360, 272))
	assert_true(port.end.y < 792 - 200, "sobra espaço embaixo")


func test_botoes_de_toque_cabem_na_tela_e_nao_se_sobrepoem() -> void:
	var touch: Node = TouchScript.new()
	for screen in [Vector2(320, 224), Vector2(600, 270), Vector2(360, 792), Vector2(640, 270)]:
		for racing in [false, true]:
			touch.race_rect = Rect2(0, 86, 360, 272) if screen.y > screen.x else Rect2()
			touch.layout(screen, racing)
			var ids: Array = touch.buttons.keys()
			for i in ids.size():
				var a: Dictionary = touch.buttons[ids[i]]
				var pos: Vector2 = a.pos
				assert_true(
					Rect2(Vector2.ZERO, screen).grow(-a.r * 0.5).has_point(pos),
					"%s fora da tela %s" % [ids[i], screen]
				)
				for j in range(i + 1, ids.size()):
					var b: Dictionary = touch.buttons[ids[j]]
					assert_true(
						pos.distance_to(b.pos) >= a.r + b.r - 1.0,
						"%s e %s se sobrepõem em %s" % [ids[i], ids[j], screen]
					)
			if screen.y > screen.x and racing:
				for id in ids:
					assert_true(touch.buttons[id].pos.y > 358, "%s em cima da estrada" % id)
	touch.free()


func test_botoes_da_corrida_sao_grandes_e_longe_das_bordas() -> void:
	var touch: Node = TouchScript.new()
	for insets in [Vector2.ZERO, Vector2(25, 0), Vector2(0, 25)]:
		touch.insets = insets
		for screen in [Vector2(480, 270), Vector2(600, 270), Vector2(640, 272)]:
			touch.layout(screen, true)
			# Maior que o primeiro (6,5% da altura), que era pequeno, e menor que
			# o segundo (10,5%), que era grande demais no celular.
			var ratio: float = touch.buttons.left.r / screen.y
			assert_true(ratio > 0.075 and ratio < 0.095, "direcional em %s" % screen)
			var free := Rect2(insets.x, 0, screen.x - insets.x - insets.y, screen.y - 28)
			for id in touch.buttons:
				var b: Dictionary = touch.buttons[id]
				assert_true(b.pos.x - b.r >= free.position.x + 13, "%s à esquerda" % id)
				assert_true(b.pos.x + b.r <= free.end.x - 13, "%s à direita" % id)
				assert_true(b.pos.y + b.r <= free.end.y, "%s embaixo" % id)
	touch.free()


func test_area_da_camera_vira_margem_do_jogo() -> void:
	# 2400x1080 mostra 600x270 ampliado 4 vezes; câmera de 100 px à esquerda.
	var safe := Rect2i(100, 0, 2300, 1080)
	assert_eq(DisplayScript.insets_for(2400, safe, 600, 4), Vector2(25, 0))
	# A faixa preta já cobre a câmera.
	assert_eq(DisplayScript.insets_for(2800, Rect2i(100, 0, 2700, 1080), 640, 4), Vector2.ZERO)
	assert_eq(DisplayScript.insets_for(2400, Rect2i(), 600, 4), Vector2.ZERO)


func test_android_fica_sempre_em_tela_cheia() -> void:
	# A opção salva começa desligada e não pode tirar a tela cheia do celular.
	var settings: GDScript = load("res://scripts/ui/settings.gd")
	assert_eq(settings.window_mode(false, true), DisplayServer.WINDOW_MODE_FULLSCREEN)
	assert_eq(settings.window_mode(false, false), DisplayServer.WINDOW_MODE_WINDOWED)
	assert_eq(settings.window_mode(true, false), DisplayServer.WINDOW_MODE_FULLSCREEN)


func test_celular_fica_sempre_deitado() -> void:
	var orientation: int = ProjectSettings.get_setting("display/window/handheld/orientation")
	assert_eq(orientation, DisplayServer.SCREEN_SENSOR_LANDSCAPE)
