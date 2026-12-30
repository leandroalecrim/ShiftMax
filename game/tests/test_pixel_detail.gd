extends TestCase
## Definição alta da corrida: fator por ampliação, ampliação dos fundos, textura
## do chão e arte em dobro dos carros.

const DisplayScript := preload("res://scripts/ui/display.gd")


func test_fator_divide_a_ampliacao_da_tela() -> void:
	var cases := {
		Vector2i(320, 224): 1,  # sem ampliação não há pixel a mais para usar
		Vector2i(1280, 720): 3,  # 720p
		Vector2i(1920, 1080): 2,
		Vector2i(2400, 1080): 2,  # celular deitado
		Vector2i(3840, 2160): 2,
	}
	for window: Vector2i in cases:
		var zoom := DisplayScript.zoom_for(window, DisplayScript.size_for(window))
		var factor := PixelDetail.for_zoom(zoom)
		assert_eq(factor, cases[window], "janela %s" % window)
		if zoom < 5:
			assert_eq(zoom % factor, 0, "pixels iguais em %s" % window)


func test_ampliar_mantem_tamanho_e_cores() -> void:
	var img := Image.create(8, 6, false, Image.FORMAT_RGBA8)
	img.fill(Color.BLUE)
	for i in 6:
		for x in i + 1:
			img.set_pixel(x, i, Color.RED)
	for times in [1, 2, 3]:
		var big := PixelDetail.enlarge(img, times)
		assert_eq(big.get_size(), Vector2i(8, 6) * times)
		for y in big.get_height():
			for x in big.get_width():
				var c := big.get_pixel(x, y)
				assert_true(c == Color.RED or c == Color.BLUE, "cor nova em %d,%d" % [x, y])


func test_ampliar_divide_o_degrau_da_diagonal() -> void:
	var img := Image.create(8, 6, false, Image.FORMAT_RGBA8)
	img.fill(Color.BLUE)
	for i in 6:
		for x in i + 1:
			img.set_pixel(x, i, Color.RED)
	var big := PixelDetail.enlarge(img, 2)
	# Ponta de fora do degrau cortada: só ampliar deixaria o pixel vermelho.
	assert_eq(big.get_pixel(5, 4), Color.BLUE)


func test_todo_piso_tem_textura_com_o_mesmo_tom_medio() -> void:
	var kinds := GroundTexture.SURFACES.values() + GroundTexture.BLOCKS + ["grass", "soft"]
	for id: String in RoadSurface.KINDS:
		assert_true(GroundTexture.SURFACES.has(id), "piso %s" % id)
	for kind: String in kinds:
		var img := GroundTexture.texture(kind).get_image()
		var sum := 0.0
		for y in range(0, img.get_height(), 7):
			for x in range(0, img.get_width(), 7):
				sum += img.get_pixel(x, y).r
		var count := ceili(img.get_height() / 7.0) * ceili(img.get_width() / 7.0)
		var mean := GroundTexture.MEAN
		if kind in GroundTexture.BLOCKS:
			mean = GroundTexture.BLOCK_MEAN
		assert_true(absf(sum / count - mean) < 0.012, "tom de %s" % kind)


func test_arte_em_dobro_acompanha_a_folha_normal() -> void:
	for m in CarSprite.model_count():
		var normal := CarSheet.of(m).get_size()
		PixelDetail.factor = 2
		var high := CarSheet.of(m).get_size()
		PixelDetail.factor = 1
		assert_eq(high, normal * CarSprite.HD_SCALE)
		assert_true(high.x <= 4096 and high.y <= 4096, "folha grande demais: %s" % high)
	for kind: String in ["spin", "flip"]:
		var m := CarTumble.spin_meta() if kind == "spin" else CarTumble.flip_meta()
		var frame := Vector2(m.frame[0], m.frame[1]) * CarSprite.HD_SCALE
		var columns := int(m.hd_columns)
		var rows := ceili(float(m.frames) / columns)
		for model: String in m.models:
			var size := CarTumble.hd_sheet(kind, model).get_size()
			assert_eq(size, frame * Vector2(columns, rows), "%s %s" % [kind, model])


func test_folhas_de_batida_cabem_em_celulares() -> void:
	for kind: String in ["spin", "flip"]:
		var m := CarTumble.spin_meta() if kind == "spin" else CarTumble.flip_meta()
		var sheet := CarTumble.spin_sheet() if kind == "spin" else CarTumble.flip_sheet()
		var rows := ceili(float(m.frames) / int(m.columns)) * (m.models as Array).size()
		assert_eq(sheet.get_size(), Vector2(m.frame[0] * m.columns, m.frame[1] * rows), kind)
		for size in [sheet.get_size(), CarTumble.hd_sheet(kind, m.models[0]).get_size()]:
			assert_true(size.x <= 4096 and size.y <= 4096, "%s: %s" % [kind, size])
