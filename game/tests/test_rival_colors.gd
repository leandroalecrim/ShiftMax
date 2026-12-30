extends TestCase

const FIELD_SIZE := 20


func _track() -> Track:
	var track := Track.new()
	track.add_section(0, 300, 0, 0.0, 0.0)
	return track


## Monta uma corrida como a cena: jogadores primeiro, rivais do arquivo depois.
func _race(colors: Array, state := "") -> Race:
	var race := Race.new(_track())
	for c in colors:
		race.add_player("J", c, 0.0)
	race.add_rivals(Rivals.grid(state), FIELD_SIZE - colors.size(), 1)
	return race


func _check(race: Race, players: Array, label: String) -> void:
	for r in race.racers:
		if r.is_player:
			continue
		for p in players:
			assert_true(
				RivalColors.distance(r.color, p) >= RivalColors.MIN_DISTANCE,
				(
					"%s: rival %s (%s) parecido com jogador (%s)"
					% [label, r.name, r.color.to_html(false), p.to_html(false)]
				)
			)


func test_same_color_is_too_close() -> void:
	assert_true(RivalColors.is_too_close(Color("f1c40f"), [Color("f4c430")]))
	assert_true(not RivalColors.is_too_close(Color("1f3fbf"), [Color("f4c430")]))


func test_one_player_never_shares_color_with_rivals() -> void:
	for id in Cars.ids():
		for alt in [false, true]:
			var colors := [Cars.color_of(id, alt)]
			_check(_race(colors), colors, "%s alt=%s" % [id, alt])


func test_no_paint_shares_color_with_rivals() -> void:
	for id in Paints.ids():
		var colors := [Paints.color_of(id, Cars.DEFAULT_ID)]
		_check(_race(colors), colors, "pintura %s" % id)


func test_state_rivals_never_share_color_with_player() -> void:
	for state: String in Rivals.states().states:
		for id in Paints.ids():
			var colors := [Paints.color_of(id, Cars.DEFAULT_ID)]
			_check(_race(colors, state), colors, "%s, pintura %s" % [state, id])
		for id in Cars.ids():
			var colors := [Cars.color_of(id)]
			_check(_race(colors, state), colors, "%s, %s" % [state, id])


func test_two_players_never_share_color_with_rivals() -> void:
	for a in Cars.ids():
		for b in Cars.ids():
			var colors := [Cars.color_of(a), Cars.color_of(b, a == b)]
			_check(_race(colors), colors, "%s + %s" % [a, b])


func test_rivals_far_from_players_keep_their_color() -> void:
	var data := Rivals.national()
	var colors := [Cars.color_of(Cars.DEFAULT_ID)]
	var race := _race(colors)
	var rivals: Array = data.rivals
	var i := 0
	for r in race.racers:
		if r.is_player:
			continue
		var own := Color(str(rivals[i].color))
		if not RivalColors.is_too_close(own, colors):
			assert_eq(r.color, own, "rival %s não devia trocar de cor" % r.name)
		i += 1


## Todos os carros da corrida, jogadores incluídos, têm cores que não se confundem.
func _check_unique(race: Race, label: String) -> void:
	var seen: Array[Color] = []
	for r in race.racers:
		assert_true(
			not RivalColors.is_too_close(r.color, seen),
			"%s: a cor de %s (%s) se repete" % [label, r.name, r.color.to_html(false)]
		)
		seen.append(r.color)


func test_every_car_in_a_race_has_its_own_color() -> void:
	for state: String in [""] + Rivals.states().states.keys():
		for id in Paints.ids():
			_check_unique(_race([Paints.color_of(id, Cars.DEFAULT_ID)], state), state + " " + id)
		for id in Cars.ids():
			_check_unique(_race([Cars.color_of(id)], state), state + " " + id)
	_check_unique(_race([Cars.color_of("brasa"), Cars.color_of("faisca")]), "dois jogadores")


func test_no_color_is_used_by_two_pilots_in_the_whole_game() -> void:
	var owner := {}
	var pilots: Array = Rivals.national().rivals.duplicate()
	for state: String in Rivals.states().states:
		pilots.append_array(Rivals.locals(state))
	for p: Dictionary in pilots:
		assert_true(not owner.has(p.color), "%s e %s" % [p.name, owner.get(p.color, "")])
		owner[p.color] = p.name
