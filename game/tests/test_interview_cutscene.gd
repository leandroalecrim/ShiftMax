extends TestCase
## Entrevistas dos rivais no fim de um estado.


func after_each() -> void:
	Lang.code = Lang.DEFAULT


## Carreira no fim do estado [param region], com o jogador em [param place].
func _career(c: Championship, region: int, place: int) -> CareerState:
	var s := CareerState.new_career(c, 0, "faisca")
	s.region_index = region
	s.start_region()
	var order := []
	for r: Dictionary in Rivals.grid(String(c.region(region).id)):
		order.append(r.name)
	order.insert(place - 1, s.player_name)
	for i in c.races_per_region():
		s.apply_race_result(c, order)
	return s


func test_situations_follow_the_result() -> void:
	var c := Championship.load_file()
	var seen := {}
	for region in c.region_count():
		for place in range(1, 21):
			var s := _career(c, region, place)
			var picked := InterviewCutscene.pick(s, c)
			var tag := "%s %d" % [c.region(region).id, place]
			assert_eq(picked.size(), 2, tag)
			assert_true(picked[0].name != picked[1].name, tag)
			assert_eq(picked[0].place, 2 if place == 1 else 1, tag)
			for p: Dictionary in picked:
				seen[p.situation] = true
				assert_true(p.name != s.player_name, tag)
				match p.situation:
					"champion":
						assert_eq(place, 1, tag)
					"behind":
						assert_true(p.place > place and place > 1, tag)
					"title":
						assert_eq(p.place, 1, tag)
					"ahead":
						assert_true(p.place < place and s.is_qualified(c), tag)
					"out":
						assert_true(p.place < place and not s.is_qualified(c), tag)
						assert_true(p.place <= c.qualify_position(), tag)
	assert_eq(seen.size(), InterviewCutscene.data().questions.size(), "todas acontecem")


func test_every_pilot_has_a_temper_and_both_exist() -> void:
	var count := {InterviewCutscene.FRIENDLY: 0, InterviewCutscene.HOSTILE: 0}
	var names: Array = Rivals.national().rivals.map(func(e: Dictionary) -> String: return e.name)
	for state: String in Rivals.states().states:
		for e: Dictionary in Rivals.locals(state):
			names.append(e.name)
	for name: String in names:
		count[InterviewCutscene.temper_of(name)] += 1
	assert_eq(count.friendly + count.hostile, names.size())
	assert_true(mini(count.friendly, count.hostile) > names.size() / 3, str(count))


func test_scene_plays_and_can_be_skipped() -> void:
	var c := Championship.load_file()
	var s := _career(c, 0, 3)
	var scene := InterviewCutscene.new(s, c, false)
	s.finish_region(c)
	assert_eq(scene.interviews.size(), 2, "vale depois de fechar o estado")
	for i in 60 * 30:
		scene.tick(1.0 / 60.0)
	assert_true(scene.finished(), "termina sozinha")
	scene = InterviewCutscene.new(_career(c, 0, 15), c, false)
	scene.skip()
	assert_eq(scene.index, 1)
	assert_true(not scene.finished())
	scene.skip()
	assert_true(scene.finished())


func test_lines_are_translated_and_fit() -> void:
	var data := InterviewCutscene.data()
	var room := InterviewCutscene.text_room()
	for situation: String in data.questions:
		for temper: String in [InterviewCutscene.FRIENDLY, InterviewCutscene.HOSTILE]:
			assert_eq(data[temper][situation].size(), 4)
			_check(data[temper][situation], room, 3)
		_check(data.questions[situation], room, 2)


func _check(texts: Array, room: float, most: int) -> void:
	for text: String in texts:
		assert_true(Lang.table().has(text), "sem tradução: " + text)
		for code: String in Lang.NAMES:
			Lang.code = code
			var lines := PixelFont.wrap(Lang.t(text), room)
			assert_true(lines.size() <= most, "%s: %s" % [code, text])
			for line in lines:
				assert_true(UiKit.text_width(line, 8) <= room, line)
	after_each()


func test_art_matches_the_sizes() -> void:
	var heads := (load(InterviewCutscene.HEADS_PATH) as Texture2D).get_size()
	var grid := Vector2(InterviewCutscene.MOODS.size() * 4, InterviewCutscene.SKINS)
	assert_eq(heads, grid * InterviewCutscene.HEAD)
	var bodies := (load(InterviewCutscene.BODIES_PATH) as Texture2D).get_size()
	assert_eq(bodies, Vector2(InterviewCutscene.BODY.x * 4, InterviewCutscene.BODY.y))
