extends TestCase
## Aviso da mudança do tempo: ícones e seta do vento.


func test_aviso_do_tempo_mostra_os_dois_icones_e_some() -> void:
	var notice := SkyNotice.new()
	assert_eq(notice.opacity(), 0.0)
	notice.announce(["w_clear", "w_windy"] as Array[String])
	notice.hold = true
	notice.step(1.0)
	assert_true(notice.is_active() and notice.opacity() == 0.0, "espera a vez")
	notice.hold = false
	notice.step(SkyNotice.HOLD * 0.5)
	assert_true(notice.opacity() == 1.0 and notice.progress() == 0.0, "o de antes, parado")
	notice.step(SkyNotice.HOLD * 0.5 + SkyNotice.MORPH + 0.01)
	assert_true(notice.opacity() == 1.0 and notice.progress() == 1.0, "o novo")
	notice.step(SkyNotice.TIME)
	assert_eq(notice.opacity(), 0.0)
	notice.free()


func test_icone_novo_fica_alguns_segundos_na_tela() -> void:
	var parado := SkyNotice.TIME - SkyNotice.HOLD - SkyNotice.MORPH - SkyNotice.FADE_OUT
	assert_true(parado >= 3.0, "o ícone novo fica só %.1f s" % parado)


func test_seta_do_vento_so_aparece_na_mudanca_para_ventania() -> void:
	var notice := SkyNotice.new()
	for windy: bool in [true, false]:
		notice.announce(["w_clear", "w_windy"] as Array[String], windy)
		notice.step(SkyNotice.HOLD)
		assert_true(not notice.shows_arrow(), "ainda é o ícone de antes")
		notice.step(SkyNotice.MORPH + 0.01)
		assert_eq(notice.shows_arrow(), windy)
		notice.step(SkyNotice.TIME)
		assert_true(not notice.shows_arrow())
	notice.free()
	for case: Array in [["clear", "wind", true], ["wind", "", false], ["clear", "rain", false]]:
		var from := "windy" if case[0] == "wind" else String(case[0])
		var sky := SkyChange.new()
		sky.from_weather = from
		sky.to_weather = {"wind": "windy", "rain": "rain", "": "clear"}[case[1]]
		assert_eq(sky.ends_windy(), case[2], str(case))


func test_seta_aponta_para_onde_o_vento_sopra() -> void:
	# De lado, pelas costas (para cima), de frente (para baixo) e na diagonal.
	for way: Vector2 in [
		Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1), Vector2(-1, -1)
	]:
		var sum := Vector2.ZERO
		for pixel in SkyNotice.arrow_pixels(way):
			sum += pixel
		var tip := Vector2(way.x, -way.y).normalized()
		assert_true(sum.normalized().dot(tip) > 0.99, "%s: %s" % [way, sum])
