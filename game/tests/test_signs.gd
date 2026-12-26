extends TestCase


func test_todo_estado_tem_rodovia() -> void:
	var champ := Championship.load_file()
	for i in champ.region_count():
		var id := String(champ.region(i).id)
		assert_true(HighwayShield.HIGHWAYS.has(id), "sem rodovia: " + id)


func test_atlas_tem_todas_as_placas() -> void:
	var size := UiKit.texture(UiKit.SIGNS_PATH).get_size()
	assert_eq(size, Vector2(UiKit.Sign.size() * UiKit.SIGN_TILE, UiKit.SIGN_TILE * 2))


func test_fonte_de_destaque_tem_cifrao() -> void:
	assert_true(PixelFont.get_display_font().has_char("$".unicode_at(0)))
