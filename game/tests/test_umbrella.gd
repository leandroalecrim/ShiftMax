extends TestCase
## Guarda-chuvas dos pedestres.

const DT := 1.0 / 60.0


func _street() -> Track:
	var race := {"seed": 3, "length": 1500, "hilliness": 0.0, "streets": [2, 400]}
	return TrackGenerator.generate(race, {})


func _people(track: Track) -> Array:
	var out := []
	for crossing in track.crossings:
		out.append_array(crossing.people)
	return out


func test_so_com_chuva() -> void:
	var track := _street()
	assert_true(not _people(track).is_empty())
	for id in Weather.ids():
		var weather := Weather.get_weather(id)
		Umbrella.install(track, SkyChange._rains(id))
		for person: Dictionary in _people(track):
			assert_eq(Umbrella.is_out(person), weather.has("storm"), id)


func test_abre_quando_comeca_a_chover_e_fecha_quando_para() -> void:
	var track := _street()
	Umbrella.install(track, 0.0)
	Umbrella.step(track, 1.0, DT)
	for person: Dictionary in _people(track):
		assert_true(person.umbrella > 0.0 and person.umbrella < 1.0, "abre aos poucos")
	for rain: float in [1.0, 0.0]:
		for i in 60:
			Umbrella.step(track, rain, DT)
		for person: Dictionary in _people(track):
			assert_eq(person.umbrella, rain)


## Venta por [param seconds]; conta quem virou do avesso e quem ficou sem.
func _gale(track: Track, level: float, cars: PackedFloat32Array, seconds: float) -> Dictionary:
	var wind := WindGusts.new(5)
	wind.set_track(track)
	wind.level = level
	var seen := {"flip": {}, "lost": {}}
	for i in int(seconds / DT):
		wind.step(DT)
		Umbrella.blow(track, wind, 1.0, cars, DT)
		for person: Dictionary in _people(track):
			if person.get("flip", 0.0) >= 1.0:
				seen.flip[person.index] = true
			if person.has("lost"):
				seen.lost[person.index] = true
	return seen


func test_vento_vira_e_leva() -> void:
	var track := _street()
	Umbrella.install(track, 1.0)
	var calm := _gale(track, 0.0, [0.0], 20.0)
	assert_true(calm.flip.is_empty() and calm.lost.is_empty(), "sem vento, nada acontece")
	var far := _gale(track, 1.0, [], 20.0)
	assert_true(far.lost.is_empty(), "longe dos jogadores nenhum voa")
	assert_eq(far.flip.size(), _people(track).size(), "todos viram do avesso")
	var cars := PackedFloat32Array()
	for crossing in track.crossings:
		cars.append((crossing.index - 20) * Track.SEGMENT_LENGTH)
	assert_true(not _gale(track, 1.0, cars, 20.0).lost.is_empty(), "perto, alguns voam")
	# Sem jogadores por perto, quem perdeu volta a ter um.
	_gale(track, 0.0, [], Umbrella.FLIGHT_TIME + 1.0)
	for person: Dictionary in _people(track):
		assert_eq(person.umbrella, 1.0)
		assert_true(not person.has("flight"))


func test_recomecar_devolve_o_guarda_chuva() -> void:
	var track := _street()
	Umbrella.install(track, 1.0)
	var person: Dictionary = _people(track)[0]
	Umbrella._let_go(person, -0.1)
	assert_true(Umbrella.flight_offset({"time": 1.0, "way": person.flight.way}).x < 0.0)
	Umbrella.step(track, 1.0, DT)
	assert_true(not Umbrella.is_out(person), "não abre outro na hora")
	Umbrella.install(track, 1.0)
	assert_true(Umbrella.is_out(person) and not person.has("flight"))


func test_folha_tem_todas_as_poses() -> void:
	var img := (load(Umbrella.PATH) as Texture2D).get_image()
	img.decompress()
	for row in RoadCrossing.PEOPLE.size() * 2:
		var person := row < RoadCrossing.PEOPLE.size()
		for column in RoadHazard.GAIT_FRAMES + 1 if person else Umbrella.INVERTED + 1:
			var cell := img.get_region(Rect2i(Umbrella._cell(row, column)))
			assert_true(cell.get_used_rect().size.y > 50, "%d, %d" % [row, column])
