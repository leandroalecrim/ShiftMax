extends TestCase
## Rostos do jogador e dos rivais.


func _faces(s: CareerState, c: Championship) -> Dictionary:
	var out := {}
	for e: Dictionary in RivalGarage.grid(s, c):
		out[e.name] = Avatars.of(s, c, e.name)
	return out


func _assert_unique(s: CareerState, c: Championship, tag: String) -> void:
	var seen := {s.avatar: true}
	var faces := _faces(s, c)
	assert_eq(faces.size(), Rivals.FIELD, tag)
	for pilot: String in faces:
		assert_true(not seen.has(faces[pilot]), "%s: rosto repetido: %s" % [tag, pilot])
		seen[faces[pilot]] = true


func test_art_and_list_match() -> void:
	var ids := {}
	for a: Dictionary in Avatars.all():
		ids[a.id] = true
		assert_true(a.look in ["fem", "masc", "any"], a.id)
	var count := Avatars.all().size()
	assert_eq(ids.size(), count, "ids repetidos")
	assert_true(count > Rivals.FIELD, "rosto para todos os carros da corrida")
	assert_eq(count % AvatarView.COLUMNS, 0, "grade completa")
	var sheet := (load(AvatarView.SHEET_PATH) as Texture2D).get_size()
	var grid := Vector2(AvatarView.MOODS.size() * AvatarView.FRAMES, count)
	assert_eq(sheet, grid * AvatarView.HEAD)
	var small := (load(AvatarView.SMALL_PATH) as Texture2D).get_size()
	assert_eq(small, Vector2(AvatarView.SMALL.x * count, AvatarView.SMALL.y))
	var heads := (load(PilotSprite.HEADS_PATH) as Texture2D).get_size()
	assert_eq(heads, Vector2(PilotSprite.HEAD.x * count, PilotSprite.HEAD.y))
	var bodies := (load(PilotSprite.BODIES_PATH) as Texture2D).get_size()
	var poses := PilotSprite.Pose.size()
	assert_eq(bodies, Vector2(PilotSprite.BODY.x * poses, PilotSprite.BODY.y))


## Em qualquer escolha do jogador, ninguém repete rosto e todos combinam.
func test_rivals_get_the_other_faces() -> void:
	var c := Championship.load_file()
	var looks := {}
	for a: Dictionary in Avatars.all():
		looks[a.id] = a.look
	for a: Dictionary in Avatars.all():
		for region in c.region_count():
			var s := CareerState.new_career(c, 0, Cars.DEFAULT_ID, a.id)
			assert_eq(s.avatar, a.id)
			s.region_index = region
			_assert_unique(s, c, "%s %d" % [a.id, region])
			for pilot: String in s.rival_avatars:
				var look := String(Rivals.find(pilot).look)
				var face := String(looks[s.rival_avatars[pilot]])
				assert_true(look == face or "any" in [look, face], pilot)


func test_faces_follow_the_rivals_through_the_campaign() -> void:
	var c := Championship.load_file()
	var s := CareerState.new_career(c, 0)
	for stage in c.region_count() - 1:
		var before := _faces(s, c)
		_assert_unique(s, c, "etapa %d" % stage)
		var order: Array = before.keys()
		order.reverse()
		order.insert(0, s.player_name)
		for i in c.races_per_region():
			s.apply_race_result(c, order)
		assert_true(s.finish_region(c))
		var after := _faces(s, c)
		for pilot: String in after:
			if before.has(pilot):
				assert_eq(after[pilot], before[pilot], pilot)


func test_changing_swaps_with_the_rival_and_survives_the_checkpoint() -> void:
	var c := Championship.load_file()
	var s := CareerState.new_career(c, 0)
	var before := _faces(s, c)
	var pilot: String = before.keys()[3]
	var wanted: String = before[pilot]
	Avatars.choose(s, c, wanted)
	assert_eq(s.avatar, wanted)
	_assert_unique(s, c, "depois da troca")
	var after := _faces(s, c)
	for other: String in after:
		if other != pilot:
			assert_eq(after[other], before[other], other)
	var copy := CareerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_eq(copy.avatar, wanted)
	assert_eq(_faces(copy, c), after)
	copy.restore_checkpoint()
	assert_eq(copy.avatar, wanted)
	assert_eq(_faces(copy, c), after)


func test_old_save_gets_the_default_face() -> void:
	var c := Championship.load_file()
	var d := CareerState.new_career(c, 0).to_dict()
	d.erase("avatar")
	d.erase("rival_avatars")
	var s := CareerState.from_dict(d)
	assert_eq(s.avatar, Avatars.default_id())
	_assert_unique(s, c, "save antigo")


## O autor de um desafio pode já ter saído do grid.
func test_pilot_out_of_the_grid_has_a_face() -> void:
	var c := Championship.load_file()
	var s := CareerState.new_career(c, 0)
	var pilot := ""
	for state: String in Rivals.states().states:
		if state != String(c.region(s.region_index).id):
			pilot = Rivals.locals(state)[0].name
	assert_true(not Avatars.of(s, c, pilot) in ["", s.avatar])


func test_grid_navigation_wraps() -> void:
	var count := Avatars.all().size()
	assert_eq(AvatarView.step(0, Vector2i.LEFT), AvatarView.COLUMNS - 1)
	assert_eq(AvatarView.step(0, Vector2i.UP), count - AvatarView.COLUMNS)
	assert_eq(AvatarView.step(count - 1, Vector2i.DOWN), AvatarView.COLUMNS - 1)
	assert_eq(AvatarView.step(0, Vector2i.RIGHT), 1)
