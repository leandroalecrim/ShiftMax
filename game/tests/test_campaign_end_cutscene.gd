extends TestCase


func _scene(car := "brasa") -> CampaignEndCutscene:
	var c := Championship.load_file()
	var s := CareerState.new_career(c, 0, car)
	s.region_index = 1
	s.points = {"A": 40, "B": 30, s.player_name: 5}
	return CampaignEndCutscene.new(s, c, false)


func test_campaign_end_runs_and_can_be_skipped() -> void:
	var scene := _scene()
	for i in 60:
		scene.tick(1.0 / 60.0)
	assert_true(not scene.finished(), "1 s ainda não é o fim")
	scene.skip()
	assert_true(scene.finished(), "confirmar pula para o fim")
	assert_true(not scene.light_on(), "no fim a luz está apagada")
	assert_eq(scene.door(), 1.0)
	assert_eq(scene.car_x(), CampaignEndCutscene.CAR_TO)


func test_campaign_end_order_of_events() -> void:
	var scene := _scene()
	var last := scene.car_x()
	while scene.time < CampaignEndCutscene.DOOR_AT:
		assert_true(scene.light_on(), "a luz fica acesa enquanto o carro chega")
		scene.tick(1.0 / 60.0)
		assert_true(scene.car_x() <= last, "o carro só anda para a frente")
		last = scene.car_x()
	assert_eq(last, CampaignEndCutscene.CAR_TO)
	# A porta só desce depois que a traseira passou, em qualquer modelo.
	for tail in CampaignEndCutscene.TAILS:
		assert_true(last + tail.x < 0.0, "o carro cabe na garagem")
	for nose in CampaignEndCutscene.NOSES:
		assert_true(last + nose.x > CampaignEndCutscene.INNER_LEFT, "o bico não toca a parede")
	assert_eq(CampaignEndCutscene.NOSES.size(), CarSprite.model_count())


func test_campaign_end_shows_place_and_region() -> void:
	var scene := _scene()
	var region := Championship.label_of(Championship.load_file().region(1)).to_upper()
	assert_eq(scene.subtitle(), "%s: 3º LUGAR" % region)
