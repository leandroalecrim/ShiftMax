extends TestCase
## Vácuo atrás dos rivais: enche, solta o embalo e se perde na batida.

const DT := 1.0 / 60.0
const TOP := CarPhysics.MAX_SPEED


## Jogador e rival numa reta, o rival [param gap] segmentos à frente.
func _race(gap: float, rival_x := 0.0) -> Race:
	var track := Track.new()
	track.add_section(0, 900, 0, 0.0, 0.0)
	var race := Race.new(track, 3)
	race.add_player("P", Color.BLUE, 840.0)
	race.add_rival("R", Color.RED, 1.0, 0.9, 0.0)
	race.setup_grid()
	race.state = Race.State.RUNNING
	var length := track.length()
	race.racers[0].place(0.0, 0.0, length)
	race.racers[1].place(gap * Track.SEGMENT_LENGTH, rival_x, length)
	for r in race.racers:
		r.car.speed = TOP * 0.9
		r.car.gearbox.gear = r.car.gearbox.gear_count()
	return race


## Atualiza só o vácuo, com os carros parados um em relação ao outro.
func _follow(race: Race, seconds: float) -> void:
	for i in roundi(seconds / DT):
		race.racers[0].slipstream.update(race.racers[0], race.racers, race.track.length(), DT)


func test_enche_atras_e_solta_o_embalo_ao_sair() -> void:
	var race := _race(10)
	var me := race.racers[0]
	_follow(race, Slipstream.FILL_TIME * 0.5)
	assert_true(not me.slipstream.is_ready())
	assert_eq(me.slipstream.leader, race.racers[1])
	_follow(race, Slipstream.FILL_TIME * 0.6)
	assert_true(me.slipstream.is_ready())
	assert_eq(me.slipstream.ready_count, 1)
	assert_eq(me.car.draft_time, 0.0, "espera sair de trás")
	me.car.x = 0.5
	_follow(race, DT)
	assert_eq(me.car.draft_count, 1)
	assert_near(me.car.draft, 1.0 + Slipstream.BOOST)
	_follow(race, Slipstream.BOOST_TIME + 0.1)
	assert_eq(me.car.draft, 1.0)
	assert_eq(me.car.draft_count, 1)


func test_longe_de_lado_ou_devagar_nao_enche() -> void:
	for case: Array in [[40.0, 0.0, 0.9], [10.0, 0.5, 0.9], [10.0, 0.0, 0.3], [-10.0, 0.0, 0.9]]:
		var race := _race(case[0] if case[0] > 0.0 else 890.0, case[1])
		race.racers[0].car.speed = TOP * case[2]
		_follow(race, 1.0)
		assert_eq(race.racers[0].slipstream.charge, 0.0, str(case))


func test_sair_antes_da_hora_esvazia_sem_embalo() -> void:
	var race := _race(10)
	var me := race.racers[0]
	_follow(race, 1.0)
	me.car.x = 0.6
	_follow(race, 1.0)
	assert_eq(me.slipstream.charge, 0.0)
	assert_eq(me.car.draft_count, 0)


func test_batida_perde_o_vacuo() -> void:
	var race := _race(10)
	var me := race.racers[0]
	_follow(race, 2.1)
	me.car.crashed = true
	_follow(race, DT)
	assert_true(me.slipstream.charge < 0.1)


func test_embalo_passa_da_maxima_e_depois_volta() -> void:
	var car := CarPhysics.new()
	var track := _race(10).track
	var input := CarInput.new()
	input.accelerate = 1.0
	car.gearbox.gear = car.gearbox.gear_count()
	car.speed = TOP
	car.draft = 1.0 + Slipstream.BOOST
	car.draft_time = Slipstream.BOOST_TIME
	for i in 90:
		car.update(DT, input, track, 0.0)
	assert_near(car.speed, TOP * (1.0 + Slipstream.BOOST), 1.0)
	car.draft = 1.0
	car.draft_time = 0.0
	for i in 240:
		car.update(DT, input, track, 0.0)
	assert_true(car.speed < TOP * 1.01)


func test_rival_nao_usa_o_vacuo() -> void:
	var race := _race(890)  # O jogador vai à frente do rival.
	for i in 180:
		race.update(DT, {})
	assert_eq(race.racers[1].car.draft, 1.0)
	assert_eq(race.racers[1].slipstream.charge, 0.0)


func test_vento_aparece_atras_do_rival_e_some() -> void:
	var race := _race(10)
	var fx := SlipstreamFx.new()
	_follow(race, 1.0)
	for i in 60:
		fx.update_from(race.racers[0].slipstream, DT)
	assert_true(fx.level > 0.4)
	race.racers[0].car.x = 0.8
	_follow(race, DT)
	for i in 60:
		fx.update_from(race.racers[0].slipstream, DT)
	assert_eq(fx.level, 0.0)
	fx.node.free()


func test_ventania_nao_deixa_o_vacuo_encher() -> void:
	var race := _race(10)
	var me := race.racers[0]
	me.car.windswept = true
	_follow(race, Slipstream.FILL_TIME * 2.0)
	assert_eq(me.slipstream.charge, 0.0)
	assert_eq(me.slipstream.leader, null)
	assert_eq(me.car.draft, 1.0)
	assert_eq(me.slipstream.lost_count, 1, "avisa uma vez só")


func test_ventania_leva_o_vacuo_cheio_sem_embalo() -> void:
	var race := _race(10)
	var me := race.racers[0]
	_follow(race, Slipstream.FILL_TIME + 0.1)
	assert_true(me.slipstream.is_ready())
	me.car.windswept = true
	_follow(race, Slipstream.DRAIN_TIME + 0.1)
	assert_eq(me.slipstream.charge, 0.0)
	assert_eq(me.car.draft_count, 0)
	me.car.windswept = false
	_follow(race, Slipstream.FILL_TIME + 0.1)
	assert_true(me.slipstream.is_ready(), "sem vento, volta a encher")


func test_vento_fraco_nao_desfaz_o_vacuo() -> void:
	var track := _race(10).track
	var car := CarPhysics.new()
	for case: Array in [[0.0, false], [0.3, false], [1.0, true]]:
		car.wind_level = case[0]
		car.update(DT, CarInput.new(), track, 0.0)
		assert_eq(car.windswept, case[1], str(case))
