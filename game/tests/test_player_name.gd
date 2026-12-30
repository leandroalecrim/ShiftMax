extends TestCase
## Nome informado pelo jogador: digitação, grade, save e telas.


func after_each() -> void:
	Lang.code = Lang.DEFAULT


func _write(text: String) -> String:
	var out := ""
	for c in text:
		out = PlayerName.append(out, c)
	return out


func test_name_gets_capitals_like_the_rivals() -> void:
	assert_eq(_write("LEANDRO"), "Leandro")
	assert_eq(_write("ana júlia"), "Ana Júlia")
	assert_eq(_write("d'ávila"), "D'Ávila")
	assert_eq(_write("  -zé  2"), "Zé 2", "não começa com espaço nem repete")
	assert_eq(_write("a@b/c%d"), "Abcd", "só as letras da grade")


func test_name_fits_the_signs() -> void:
	for text: String in ["MMMMMMMMMMMMMMMM", "iiiiiiiiiiiiiiiiiiii", "WÕWÕWÕWÕWÕWÕWÕ"]:
		var name := _write(text)
		assert_true(name.length() <= PlayerName.MAX_LENGTH and name.length() >= 8, name)
		assert_true(UiKit.text_width(name, 8) <= PlayerName.MAX_WIDTH, name)
		assert_true(UiKit.text_width(name, 16) <= NameView.FIELD.size.x - 16, name)


func test_grid_keys() -> void:
	assert_eq(PlayerName.LETTERS.length(), NameView.BACK)
	assert_eq(NameView.BACK + NameView.ACTIONS.size() - 1, NameView.OK)
	assert_eq(PlayerName.LETTERS.length() % NameView.COLUMNS, 0)
	assert_eq(NameView.press("Le", NameView.ERASE), "L")
	assert_eq(NameView.press("", NameView.ERASE), "")
	assert_eq(NameView.press("Le", 0), "Lea")
	assert_eq(NameView.press("Le", NameView.SPACE), "Le ")
	# De qualquer tecla se chega a todas as outras.
	var seen := {NameView.OK: true}
	var open := [NameView.OK]
	while not open.is_empty():
		var at: int = open.pop_back()
		for dir: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := NameView.step(at, dir)
			assert_true(next >= 0 and next <= NameView.OK, str(next))
			if not seen.has(next):
				seen[next] = true
				open.append(next)
	assert_eq(seen.size(), NameView.OK + 1)


func test_keyboard_types_and_erases() -> void:
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_W
	key.unicode = "w".unicode_at(0)
	assert_true(NameView.is_typing(key), "W escreve, não anda na grade")
	assert_eq(NameView.typed("", key), "W")
	key.keycode = KEY_BACKSPACE
	key.unicode = 0
	assert_true(NameView.is_typing(key))
	assert_eq(NameView.typed("Wa", key), "W")
	key.keycode = KEY_ENTER
	assert_true(not NameView.is_typing(key), "ENTER confirma")
	key.keycode = KEY_LEFT
	assert_true(not NameView.is_typing(key))


func test_career_keeps_the_name() -> void:
	var c := Championship.load_file()
	var s := CareerState.new_career(c, 0, "faisca", "", "Leandro")
	assert_eq(PlayerName.of(s, s.player_name), "Leandro")
	assert_eq(PlayerName.of(s, "Outro"), "Outro")
	s.apply_race_result(c, ["X", s.player_name])
	PlayerName.rename(s, "Ana")
	assert_eq(s.player_region_place(), 2, "trocar o nome não mexe nos pontos")
	var copy := CareerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_eq(copy.nickname, "Ana")
	copy.restore_checkpoint()
	assert_eq(copy.nickname, "Ana", "voltar ao checkpoint não desfaz")


func test_old_save_and_empty_name_stay_as_you() -> void:
	var c := Championship.load_file()
	var d := CareerState.new_career(c).to_dict()
	d.erase("nickname")
	var s := CareerState.from_dict(d)
	assert_eq(PlayerName.of(s, s.player_name), "VOCÊ")


func test_name_is_never_translated() -> void:
	var c := Championship.load_file()
	var s := CareerState.new_career(c, 0, "faisca", "", "Sol")
	assert_true(Lang.table().has("Sol"))
	Lang.code = "en"
	assert_eq(Lang.t(PlayerName.of(s, s.player_name)).strip_edges(), "Sol")
	after_each()


func test_name_shows_on_the_podium() -> void:
	var c := Championship.load_file()
	var s := CareerState.new_career(c, 0, "faisca", "", "Leandro")
	for i in c.races_per_region():
		s.apply_race_result(c, [s.player_name, "Lindalva Lima", "Adão Sousa"])
	var podium := PodiumCutscene.new(s, c, false)
	assert_eq(podium.steps[0].name, "Leandro")
	assert_true(podium.steps[0].player)
