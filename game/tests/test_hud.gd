extends TestCase
## Desenhos e letras do HUD da corrida.


func test_dano_no_hud_piora_por_partes() -> void:
	for part in RaceHud.BODY_PARTS:
		assert_eq(RaceHud.part_state(0.0, part), 0, "sem dano, tudo inteiro")
		assert_eq(RaceHud.part_state(1.0, part), 3, "dano total, tudo destruído")
		var last := 0
		for i in 101:
			var state := RaceHud.part_state(i / 100.0, part)
			assert_true(state >= last, "o estado nunca melhora com mais dano")
			last = state
	assert_true(RaceHud.part_state(CarPhysics.DAMAGE_PER_CRASH, 0) > 0, "um tranco já aparece")


func test_folha_do_carro_do_hud_tem_todos_os_estados() -> void:
	var size := RaceHud.BODY_SHEET.get_size()
	assert_eq(size, RaceHud.BODY_SIZE * Vector2(4, RaceHud.BODY_PARTS + 1))


func test_folhas_do_velocimetro_tem_todos_os_quadros() -> void:
	assert_eq(RaceHud.BAR_SHEET.get_size(), RaceHud.BAR_SIZE * Vector2(1, RaceHud.SEGMENTS + 1))
	assert_eq(RaceHud.DIGITS_SHEET.get_size(), RaceHud.DIGIT_SIZE * Vector2(10, 1))


func test_fonte_miuda_tem_tudo_que_o_hud_escreve() -> void:
	var font := PixelFont.get_small_font()
	for c in "AUTO MAN MELHOR 0123456789" + RaceOverlay.format_time(83.45):
		assert_true(font.has_char(c.unicode_at(0)), "falta '%s' na fonte miúda" % c)
