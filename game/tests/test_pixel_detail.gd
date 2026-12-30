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


func test_tela_do_fundo_emenda_e_aceita_fracao() -> void:
	var canvas := BackdropCanvas.new(8, 6, 2)
	canvas.fill(7, 1, 2, 1, Color.RED)  # passa da borda e volta pelo outro lado
	canvas.fill(3.5, 4, 0.5, 9, Color.BLUE)
	assert_eq(canvas.image.get_size(), Vector2i(16, 12))
	assert_eq(canvas.image.get_pixel(15, 2), Color.RED)
	assert_eq(canvas.image.get_pixel(0, 3), Color.RED)
	assert_eq(canvas.image.get_pixel(2, 2).a, 0.0)
	assert_eq(canvas.image.get_pixel(7, 11), Color.BLUE)
	assert_eq(canvas.image.get_pixel(6, 11).a, 0.0)


func test_fundos_na_definicao_alta_tem_pontos_mais_finos() -> void:
	var renderer := RoadRenderer.new()
	var palette: Dictionary = renderer.palette
	renderer.free()
	for style: String in ["", "casario", "recife", "canions", "serra_gaucha", "veadeiros"]:
		for detail: int in [2, 3]:
			var b := Backdrop.new()
			b.build(Vector2i(64, 64), 32, palette, 0.0, Color.WHITE, 7, style, detail)
			for layer: ImageTexture in [b.far, b.near]:
				var img := layer.get_image()
				assert_eq(img.get_width(), Backdrop.TILE_W * detail, style)
				assert_true(_has_fine_dots(img, detail), "%s x%d só ampliado" % [style, detail])


## Algum bloco de [param detail] x [param detail] tem mais de uma cor?
func _has_fine_dots(img: Image, detail: int) -> bool:
	var mixed := 0
	for y in range(0, img.get_height(), detail):
		for x in range(0, img.get_width(), detail * 3):
			var first := img.get_pixel(x, y)
			if img.get_pixel(x + detail - 1, y + detail - 1) != first:
				mixed += 1
	return mixed > 40


func test_textura_do_chao_nao_se_apaga_na_distancia() -> void:
	for kind: String in ["road", "grass", "sand", "dirt"]:
		var img := GroundTexture.texture(kind).get_image().duplicate() as Image
		var size := img.get_size() / 4
		var from := img.get_mipmap_offset(2)
		var dots := img.get_data().slice(from, from + size.x * size.y)
		var far := Image.create_from_data(size.x, size.y, false, Image.FORMAT_L8, dots)
		img.clear_mipmaps()
		var near := _spread(img)
		img.shrink_x2()
		img.shrink_x2()
		var averaged := _spread(img)
		assert_true(_spread(far) > averaged * 1.3, "%s se apaga ao longe" % kind)
		assert_true(_spread(far) < near * 1.5, "%s contrastado demais ao longe" % kind)


## Quanto os tons se afastam da média.
func _spread(img: Image) -> float:
	var tones := PackedFloat32Array()
	var sum := 0.0
	for y in range(0, img.get_height(), 3):
		for x in range(0, img.get_width(), 3):
			tones.append(img.get_pixel(x, y).r)
			sum += tones[-1]
	var mean := sum / tones.size()
	var total := 0.0
	for tone in tones:
		total += absf(tone - mean)
	return total / tones.size()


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


func test_construcao_no_morro_se_apoia_no_ponto_mais_baixo() -> void:
	var edge := PackedFloat32Array([0.9, 0.7, 0.4, 0.8])
	var region := BackdropRegion.new()
	assert_eq(region._lowest(edge, 0, 2), edge[1])
	assert_eq(region._lowest(edge, 1, 3), edge[2])
	assert_eq(region._lowest(edge, 3, 2), edge[3], "dá a volta na borda")
