extends TestCase
## Pórtico e faixa de chegada de cada estado.


func _states() -> Array[String]:
	var out: Array[String] = []
	for book: Championship in [Championship.load_file(), Challenge.book()]:
		for i in book.region_count():
			out.append(String(book.region(i).id))
	return out


func test_cada_estado_tem_o_seu_portico() -> void:
	var seen := {}
	for id in _states():
		var path := FinishGate.PATH % id
		assert_true(ResourceLoader.exists(path), "pórtico de %s" % id)
		var img := (load(path) as Texture2D).get_image()
		seen[hash(img.get_data())] = true
		assert_near(
			float(img.get_width()) / img.get_height(), FinishGate.SIZE.x / FinishGate.SIZE.y, 0.001
		)
	assert_eq(seen.size(), 27, "26 estados e o DF, todos diferentes")


func test_vao_do_portico_fica_livre() -> void:
	for id in _states():
		var img := (load(FinishGate.PATH % id) as Texture2D).get_image()
		var unit := FinishGate.SIZE.x / img.get_width()
		var half := int(1.1 * Track.ROAD_WIDTH / unit)
		var low := img.get_height() - int(1400.0 / unit)
		var gap := Rect2i(img.get_width() / 2 - half, low, half * 2, img.get_height() - low)
		assert_true(img.get_region(gap).is_invisible(), "nada sobre a pista em %s" % id)


func test_cada_estado_tem_a_sua_faixa() -> void:
	var seen := {}
	for id in _states():
		assert_true(FinishLine.STATES.has(id), "faixa de %s" % id)
		var look: Array = FinishLine.STATES[id]
		seen[str(look)] = true
		var contrast := Color(look[1]).get_luminance() - Color(look[2]).get_luminance()
		assert_true(contrast > 0.3, "faixa de %s se lê de longe (%.2f)" % [id, contrast])
		var pale := 0
		for row in FinishLine.ROWS * FinishLine.LENGTH:
			for column in FinishLine.COLUMNS:
				pale += 1 if FinishLine.is_pale(look[0], row, column) else 0
		var share := float(pale) / (FinishLine.ROWS * FinishLine.LENGTH * FinishLine.COLUMNS)
		assert_true(share > 0.35 and share < 0.75, "duas cores em %s (%.2f)" % [id, share])
	assert_eq(seen.size(), 27, "nenhuma repetida")


func test_pista_sabe_de_que_estado_e() -> void:
	assert_eq(Championship.load_file().build_track(0, 1).state, "ba")
	assert_eq(Challenge.book().build_track(0, 0).state, "rn")
	assert_eq(Track.load_json("res://data/tracks/teste.json").state, "", "circuito de teste")
