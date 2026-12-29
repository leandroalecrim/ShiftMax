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


func test_folha_tem_todas_as_poses() -> void:
	var img := (load(Umbrella.PATH) as Texture2D).get_image()
	img.decompress()
	for row in RoadCrossing.PEOPLE.size() * 2:
		var person := row < RoadCrossing.PEOPLE.size()
		for column in RoadHazard.GAIT_FRAMES + 1 if person else Umbrella.STAGES:
			var cell := img.get_region(Rect2i(Umbrella._cell(row, column)))
			assert_true(cell.get_used_rect().size.y > 50, "%d, %d" % [row, column])
