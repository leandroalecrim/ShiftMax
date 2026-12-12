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


func test_carro_troca_cores_marcador() -> void:
	var tex := CarSprite.texture_for(Color("1e9bd7"), true)
	var img := tex.get_image()
	var markers := 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var c := img.get_pixel(x, y)
			if c.a > 0.0 and (Color8(c.r8, c.g8, c.b8) in CarSprite.BODY_MARKS):
				markers += 1
	assert_eq(markers, 0, "cor-marcador sobrou no carro")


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
	assert_eq(Settings.screen_fx, 2, "valor inválido é limitado")
	Settings.screen_fx = 0
