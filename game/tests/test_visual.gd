extends TestCase
## Sprites e fonte gerados por tools/art/.


func test_todo_tipo_de_cenario_tem_sprite() -> void:
	var regions: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(SceneryCatalog.REGIONS_PATH)
	)
	for type: String in SceneryCatalog.TYPES:
		assert_true(regions.has(type), "sem sprite: " + type)


func test_fonte_tem_acentos_e_simbolos() -> void:
	var font := PixelFont.get_font()
	for ch in "AÁÃÇÉÍÕÚaáãçéíõú0123456789←→↑↓✕○□△º©":
		assert_true(font.has_char(ch.unicode_at(0)), "sem glifo: " + ch)
	var w1 := font.get_string_size("MAX", HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var w2 := font.get_string_size("MAX", HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	assert_eq(w2, w1 * 2.0, "tamanho 20 deve dobrar os pixels")


func test_folha_de_carros_tem_todos_os_modelos_e_angulos() -> void:
	var img := CarSprite.sheet().get_image()
	img.clear_mipmaps()
	var size := CarSprite.frame_size()
	assert_eq(img.get_width(), int(size.x) * CarSprite.frame_count())
	assert_eq(img.get_height(), int(size.y) * CarSprite.model_count())
	assert_true(CarSprite.model_count() >= 3, "poucos modelos")
	for m in CarSprite.model_count():
		for f in CarSprite.frame_count():
			var used := img.get_region(Rect2i(Vector2i(f, m) * Vector2i(size), Vector2i(size)))
			assert_true(not used.is_invisible(), "quadro vazio: modelo %d, ângulo %d" % [m, f])
		# Lanternas e escapamentos para o brilho e a chama do nitro.
		assert_true(CarSprite.points("lights", m, 0.0).size() >= 2)
		assert_true(CarSprite.points("exhausts", m, 0.0).size() >= 2)


func test_carro_gira_para_o_lado_da_curva() -> void:
	var center := CarSprite.frame_for(0.0)
	assert_eq(center, (CarSprite.frame_count() - 1) / 2)
	assert_true(CarSprite.frame_for(1.0) > center)
	assert_true(CarSprite.frame_for(-1.0) < center)
	assert_eq(CarSprite.frame_for(5.0), CarSprite.frame_count() - 1)
	# Cada carro do jogador tem um modelo diferente.
	var models := {}
	for id in Cars.ids():
		models[Cars.model_of(id)] = true
	assert_eq(models.size(), Cars.ids().size())


func test_icones_de_pecas_e_climas() -> void:
	for entry: Dictionary in Upgrades.load_file().categories:
		assert_true(UiKit.has_icon(String(entry.id)), "sem ícone: " + String(entry.id))
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Weather.DEFAULT_PATH))
	for id: String in data.weathers:
		assert_true(UiKit.has_icon("w_" + id), "sem ícone de clima: " + id)


func test_fonte_de_destaque_tem_acentos_e_cabe_no_botao() -> void:
	var font := PixelFont.get_display_font()
	for ch in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789ÁÂÃÉÊÍÓÔÕÚÇáãçéõ:-./!?":
		assert_true(font.has_char(ch.unicode_at(0)), "sem glifo: " + ch)
	# Acento + folga + maiúscula + cedilha cabem num botão de 18 px.
	var height := font.get_height(PixelFont.DISPLAY_SIZE)
	assert_true(height <= 18.0, "fonte de destaque alta demais: %s" % height)
	# Letras separadas por 2 px: "II" mede duas hastes de 6 px mais o espaço.
	var w := font.get_string_size("II", HORIZONTAL_ALIGNMENT_LEFT, -1, PixelFont.DISPLAY_SIZE).x
	assert_eq(w, 16.0)


func test_efeitos_de_tela_sao_salvos() -> void:
	var data := Settings.to_dict()
	data["screen_fx"] = 2
	Settings.from_dict(data)
	assert_eq(Settings.screen_fx, 2)
	data["screen_fx"] = 9
	Settings.from_dict(data)
	assert_eq(Settings.screen_fx, 4, "valor inválido é limitado")
	Settings.screen_fx = 0


func test_cores_de_16_bits_caem_na_grade_de_9_bits() -> void:
	var c := ScreenFx.to_9bit(Color("47a854"))
	for v: float in [c.r, c.g, c.b]:
		var near := ScreenFx.LEVELS.any(func(l: float) -> bool: return absf(l - v) < 0.001)
		assert_true(near, "nível fora da grade: %s" % v)
	assert_eq(ScreenFx.to_9bit(Color.BLACK), Color.BLACK)
	assert_eq(ScreenFx.to_9bit(Color.WHITE), Color.WHITE)
