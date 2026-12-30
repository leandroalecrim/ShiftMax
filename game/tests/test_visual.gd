extends TestCase
## Sprites e fonte gerados por tools/art/.


func test_todo_tipo_de_cenario_tem_sprite() -> void:
	var regions: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(SceneryCatalog.REGIONS_PATH)
	)
	regions.merge(
		JSON.parse_string(FileAccess.get_file_as_string(SceneryCatalog.ANIMALS_PATH)) as Dictionary
	)
	for type: String in SceneryCatalog.TYPES:
		assert_true(regions.has(type), "sem sprite: " + type)
	for kind: String in RoadHazard.ANIMALS.keys() + RoadCrossing.PEOPLE:
		for i in RoadHazard.GAIT_FRAMES:
			var region: Array = regions.get("%s_walk%d" % [kind, i], [])
			assert_true(region.size() >= 4, "sem passo %d: %s" % [i, kind])
			# O passo é desenhado no mesmo retângulo do bicho parado.
			assert_eq(region.slice(2), (regions[kind] as Array).slice(2), kind)


func test_fonte_tem_acentos_e_simbolos() -> void:
	var font := PixelFont.get_font()
	for ch in "AÁÃÇÉÍÕÚaáãçéíõú0123456789←→↑↓✕○□△º©":
		assert_true(font.has_char(ch.unicode_at(0)), "sem glifo: " + ch)
	var w1 := font.get_string_size("MAX", HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var w2 := font.get_string_size("MAX", HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	assert_eq(w2, w1 * 2.0, "tamanho 20 deve dobrar os pixels")


func test_folha_de_carros_tem_todos_os_modelos_e_angulos() -> void:
	var size := Vector2i(CarSprite.frame_size())
	var wheels := CarSprite.wheel_frames()
	assert_true(CarSprite.model_count() >= 4, "poucos modelos")
	assert_true(CarSprite.frame_count() >= 33, "poucos ângulos")
	assert_true(wheels >= 8, "poucas fases de roda")
	var columns := int(CarSprite.meta().columns)
	var rows := ceili(CarSprite.frame_count() * wheels / float(columns))
	for m in CarSprite.model_count():
		var img := CarSheet.index_image(m)
		img.clear_mipmaps()
		assert_eq(img.get_size(), size * Vector2i(columns, rows))
		for f in CarSprite.frame_count():
			for w in wheels:
				var used := img.get_region(Rect2i(CarSprite.cell(f, w) * size, size))
				var blank := used.get_data().count(0) == size.x * size.y
				assert_true(not blank, "quadro vazio: modelo %d, ângulo %d" % [m, f])
		# Lanternas e escapamentos para o brilho e a chama do nitro.
		assert_true(CarSprite.points("lights", m, 0.0).size() >= 2)
		assert_true(CarSprite.points("exhausts", m, 0.0).size() >= 2)


func test_rodas_giram_entre_as_fases() -> void:
	# Na arte em dobro: na normal, de frente, duas fases vizinhas podem coincidir.
	var size := Vector2i(CarSprite.frame_size() * CarSprite.HD_SCALE)
	var f := CarSprite.frame_for(0.0)
	for m in CarSprite.model_count():
		var path := CarSheet.HD_PATH % CarSprite.meta().models[m]
		var img := PixelDetail.load_as(path, Image.FORMAT_R8)
		var seen := {}
		for w in CarSprite.wheel_frames():
			seen[img.get_region(Rect2i(CarSprite.cell(f, w) * size, size)).get_data()] = true
		assert_eq(seen.size(), CarSprite.wheel_frames(), "fases repetidas no modelo %d" % m)
	# A fase avança com a distância percorrida e dá a volta.
	assert_eq(CarSprite.wheel_phase(0.0), 0)
	assert_eq(CarSprite.wheel_phase(CarSprite.WHEEL_STEP * 1.5), 1)
	var full := CarSprite.WHEEL_STEP * CarSprite.wheel_frames()
	assert_eq(CarSprite.wheel_phase(full), 0)


func test_mipmaps_prontos_mantem_cores_marcador() -> void:
	var palette: Array = CarSprite.meta().palette
	assert_true(palette.size() <= 64, "o shader só guarda 64 cores")
	var marker := (palette.find("fa00fa") + 1) * int(CarSprite.meta().index_step)
	for m in CarSprite.model_count():
		var img := CarSheet.index_image(m)
		assert_true(img.has_mipmaps(), "folha sem mipmaps")
		assert_eq(img.get_format(), Image.FORMAT_R8)
		var level := img.get_mipmap_count() / 2
		var data := img.get_data().slice(
			img.get_mipmap_offset(level), img.get_mipmap_offset(level + 1)
		)
		assert_true(data.count(marker) > 0, "cor-marcador sumiu nos mipmaps")


func test_rival_quase_nao_inclina_em_curva_leve() -> void:
	assert_eq(CarSprite.rival_lean(0.2), 0.0)
	assert_eq(CarSprite.rival_lean(-0.2), 0.0)
	assert_true(CarSprite.rival_lean(1.0) > 0.0)
	assert_true(CarSprite.rival_lean(1.0) < 1.0, "rival inclina menos que o jogador")
	assert_true(CarSprite.rival_lean(-1.0) < 0.0)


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


func test_posicao_no_hud_usa_ordinal() -> void:
	assert_eq(RaceOverlay.ordinal(1), "1º")
	assert_eq(RaceOverlay.ordinal(20), "20º")


func test_mapa_do_brasil_cobre_a_tela() -> void:
	var size := UiKit.texture(BrazilMap.MAP_PATH).get_size()
	var full := Vector2(Display.WIDE_SIZE)
	for id: String in BrazilMap.meta():
		var corner := BrazilMap.origin(full, BrazilMap.center(id))
		assert_true(corner.x <= 0.0 and corner.y <= 0.0, "borda do mapa à vista em %s" % id)
		assert_true(corner.x + size.x >= full.x and corner.y + size.y >= full.y, id)
		var at := corner + BrazilMap.center(id)
		assert_true(Rect2(Vector2.ZERO, full).grow(-12).has_point(at), "%s fora da tela" % id)


func test_contorno_das_regioes_casa_com_o_mapa() -> void:
	var regions := UiKit.texture(BrazilMap.REGIONS_PATH)
	assert_eq(regions.get_size(), UiKit.texture(BrazilMap.MAP_PATH).get_size())


func test_sigla_de_todos_os_estados_no_mapa() -> void:
	var labels := BrazilMap.labels()
	assert_eq(labels.size(), 27, "26 estados e o Distrito Federal")
	for id: String in BrazilMap.meta():
		assert_true(labels.has(id), "sem sigla: " + id)
	for a: String in labels:
		for b: String in labels:
			var gap := Vector2(labels[a].at[0], labels[a].at[1])
			gap = (gap - Vector2(labels[b].at[0], labels[b].at[1])).abs()
			assert_true(a == b or gap.x >= 15 or gap.y >= 11, "%s sobre %s" % [a, b])


func test_nome_do_estado_com_a_sigla() -> void:
	assert_eq(Championship.label_of({"id": "ba", "name": "Bahia"}), "Bahia (BA)")


func test_capotagem_tres_cambalhotas_alternando_inclinacao() -> void:
	var flip := CarPhysics.Tumble.FLIP
	var mirrors := []
	for hop in CarTumble.FLIP_HOPS:
		var t := (hop + 0.5) * CarTumble.FLIP_HOP / CarPhysics.FLIP_TIME
		var mid := CarTumble.pose(flip, t, 1.0)
		assert_true(mid.height > 0.0, "no ar no meio da cambalhota")
		assert_true(mid.frame > 0, "girando")
		mirrors.append(mid.mirror)
	assert_eq(mirrors, [false, true, false], "anti-horário, horário, anti-horário")
	assert_eq(CarTumble.flip_landings(0.0), 0)
	assert_eq(CarTumble.flip_landings(1.0), CarTumble.FLIP_HOPS)
	var end := CarTumble.pose(flip, 1.0, -1.0)
	assert_eq(end.frame, 0, "de costas para a câmera")
	assert_near(end.height, 0.0, 0.01)
	assert_near(end.scale, 1.0, 0.01)
	var m: Dictionary = CarTumble.flip_meta()
	assert_eq(m.models, CarSprite.meta().models, "mesmos modelos da folha normal")


func test_rodopios_de_uma_e_duas_voltas() -> void:
	var frames := int(CarTumble.spin_meta().frames)
	var spin := CarPhysics.Tumble.SPIN
	var spin2 := CarPhysics.Tumble.SPIN_LONG
	assert_eq(CarTumble.pose(spin, 0.25, 1.0).frame, frames / 4, "um quarto de volta")
	assert_eq(CarTumble.pose(spin, 0.25, -1.0).frame, frames * 3 / 4, "para o outro lado")
	assert_eq(CarTumble.pose(spin2, 0.25, 1.0).frame, frames / 2, "duas voltas: meia volta")
	var m: Dictionary = CarTumble.spin_meta()
	assert_true(int(m.frames) >= 48, "rodopio fluido: 7,5 graus por quadro")
	assert_true(int(CarTumble.flip_meta().frames) >= 32, "capotagem fluida")
	assert_eq(m.models, CarSprite.meta().models, "mesmos modelos da folha normal")


func test_portico_de_chegada_vermelho_sobre_pilares_cinza() -> void:
	assert_true(FinishGate.BAR.r > FinishGate.BAR.g * 3.0, "travessa vermelho-escura")
	assert_true(FinishGate.BAR_EDGE.get_luminance() < FinishGate.BAR.get_luminance())
	assert_near(FinishGate.PILLAR.r, FinishGate.PILLAR.b, 0.05)  # cinza
	assert_true(FinishGate.PILLAR_OFFSET > 1.0, "pilares fora do asfalto")
	assert_true(
		FinishGate.BAR_BOTTOM > RoadRenderer.CAMERA_HEIGHT, "travessa acima da altura do carro"
	)


func test_sombra_da_capotagem_tem_forma_por_quadro() -> void:
	var flip: Dictionary = CarTumble.flip_meta()
	var spin: Dictionary = CarTumble.spin_meta()
	for name in CarSprite.meta().models:
		var a: Array = flip.shadow[name]
		var b: Array = spin.shadow[name]
		assert_eq(a.size(), int(flip.frames), "uma sombra por quadro da capotagem")
		assert_eq(b.size(), int(spin.frames), "uma sombra por quadro do rodopio")
		assert_true((a[0] as Array).size() >= 6, "contorno com 3 pontos ou mais")
	# De lado (rodopio a 90 graus) a sombra é mais larga que de costas.
	var back: Array = spin.shadow["sport"][0]
	var side: Array = spin.shadow["sport"][int(spin.frames) / 4]
	assert_true(_width(side) > _width(back) * 1.5)


func _width(points: Array) -> float:
	var lo := INF
	var hi := -INF
	for i in range(0, points.size(), 2):
		lo = minf(lo, float(points[i]))
		hi = maxf(hi, float(points[i]))
	return hi - lo
