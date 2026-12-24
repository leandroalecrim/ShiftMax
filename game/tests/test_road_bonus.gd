extends TestCase
## Bônus de pista (nitro, moedas e turbo) e o impulso.

const DT := 1.0 / 60.0


func _track(segments := 600) -> Track:
	var track := Track.new()
	track.track_name = "Reta"
	track.add_section(0, segments, 0, 0.0, 0.0)
	return track


## Corrida com um jogador já a toda, na linha [param x], e um rival opcional.
func _race(track: Track, x := 0.25) -> Race:
	var race := Race.new(track, 3)
	var player := race.add_player("P", Color.BLUE, 840.0)
	race.setup_grid()
	race.state = Race.State.RUNNING
	player.place(0.0, x, track.length())
	player.car.speed = CarPhysics.MAX_SPEED
	player.car.gearbox.gear = player.car.gearbox.gear_count()
	return race


func _drive(race: Race, seconds: float) -> void:
	var input := CarInput.new()
	input.accelerate = 1.0
	for i in int(seconds / DT):
		race.update(DT, {race.racers[0]: input})


func _count(track: Track, kind: RoadBonus.Kind) -> int:
	return RoadBonus.all(track).filter(func(b): return b.kind == kind).size()


func test_bonus_iguais_para_a_mesma_pista_e_longe_da_largada() -> void:
	var champ := Championship.load_file()
	for region in champ.region_count():
		var track := champ.build_track(region, 0)
		RoadBonus.install(track, true)
		var first := RoadBonus.all(track)
		RoadBonus.install(track, true)
		assert_eq(RoadBonus.all(track), first, "mesma pista, mesmos bônus")
		assert_eq(_count(track, RoadBonus.Kind.TURBO), 1)
		assert_true(_count(track, RoadBonus.Kind.NITRO) in [1, 2])
		assert_true(_count(track, RoadBonus.Kind.MONEY) >= RoadBonus.COINS[0])
		for b in first:
			assert_true(b.index >= RoadBonus.FIRST)
			assert_true(b.index < track.segments.size() - RoadBonus.LAST)


func test_corrida_rapida_nao_tem_moedas() -> void:
	var track := _track()
	RoadBonus.install(track, true)
	RoadBonus.install(track, false)
	assert_eq(_count(track, RoadBonus.Kind.MONEY), 0)
	assert_eq(_count(track, RoadBonus.Kind.TURBO), 1)


func test_nitro_soma_uma_carga_uma_vez_so() -> void:
	var track := _track()
	RoadBonus.add(track, RoadBonus.Kind.NITRO, 40, 0.25)
	var race := _race(track)
	var player := race.racers[0]
	_drive(race, 25.0)  # Mais de duas voltas.
	assert_true(player.lap >= 2)
	assert_eq(player.car.nitro_charges, CarPhysics.DEFAULT_NITRO_CHARGES + 1)
	assert_eq(player.bonus_count, 1)


func test_nitro_cheio_deixa_a_carga_na_pista() -> void:
	var track := _track()
	RoadBonus.add(track, RoadBonus.Kind.NITRO, 40, 0.25)
	var race := _race(track)
	race.racers[0].car.nitro_charges = CarPhysics.MAX_NITRO_CHARGES
	_drive(race, 2.0)
	assert_eq(race.racers[0].car.nitro_charges, CarPhysics.MAX_NITRO_CHARGES)
	assert_true(not RoadBonus.all(track)[0].taken)


func test_moedas_em_fila_com_nitro_ligado_nao_escapam() -> void:
	var track := _track()
	for i in 5:
		RoadBonus.add(track, RoadBonus.Kind.MONEY, 100 + i * RoadBonus.COIN_GAP, 0.25)
	var race := _race(track)
	race.racers[0].car.start_turbo()  # Mais de um segmento por tique.
	_drive(race, 4.0)
	assert_eq(race.racers[0].money, 5 * RoadBonus.COIN_VALUE)


func test_outra_faixa_nao_pega() -> void:
	var track := _track()
	RoadBonus.add(track, RoadBonus.Kind.MONEY, 40, -0.25)
	var race := _race(track)
	_drive(race, 2.0)
	assert_eq(race.racers[0].money, 0)


func test_rival_nao_pega() -> void:
	var track := _track()
	RoadBonus.add(track, RoadBonus.Kind.TURBO, 40, 0.0)
	var race := Race.new(track, 1)
	var rival := race.add_rival("R", Color.RED, 1.0, 0.9, 0.0)
	race.setup_grid()
	race.state = Race.State.RUNNING
	for i in 600:
		race.update(DT, {})
	assert_true(rival.z(track.length()) > 50.0 * Track.SEGMENT_LENGTH)
	assert_eq(rival.car.boost_count, 0)


func test_turbo_vale_em_toda_volta_e_nao_gasta_nitro() -> void:
	var track := _track()
	RoadBonus.add(track, RoadBonus.Kind.TURBO, 60, 0.25)
	var race := _race(track)
	var car := race.racers[0].car
	_drive(race, 2.5)
	assert_true(car.is_boosting())
	assert_true(car.speed > CarPhysics.MAX_SPEED * 1.1)
	assert_eq(car.nitro_charges, CarPhysics.DEFAULT_NITRO_CHARGES)
	_drive(race, 12.0)
	assert_eq(car.boost_count, 2, "uma vez por volta")


func test_nitro_espera_o_turbo_acabar() -> void:
	var car := CarPhysics.new()
	var track := _track()
	var input := CarInput.new()
	input.nitro = true
	car.update(DT, input, track, 0.0)
	input.nitro = false
	var before := car.nitro_time
	assert_true(car.start_turbo())
	assert_true(not car.start_turbo(), "não acumula")
	for i in 60:
		car.update(DT, input, track, 0.0)
	assert_near(car.nitro_time, before)
	assert_true(car.turbo_time < CarPhysics.TURBO_DURATION - 0.9)


func test_moedas_entram_no_saldo_do_campeonato() -> void:
	var champ := Championship.load_file()
	var career := CareerState.new_career(champ, 0)
	var before := career.money
	var result := career.apply_race_result(champ, [career.player_name], 0.0, 1500)
	assert_eq(result.bonus, 1500)
	assert_eq(career.money, before + champ.prize_for(1) + 1500)


func test_impulso_abre_a_camera_e_volta_ao_normal() -> void:
	var view := CarView.new()
	var fx := BoostFx.new(view)
	var car := CarPhysics.new()
	assert_true(not fx.update_from(car, DT))
	assert_eq(fx.lens(), 1.0)
	car.start_turbo()
	assert_true(fx.update_from(car, DT), "ignição")
	assert_eq(fx.colors(), BoostFx.ORANGE)
	for i in 30:
		assert_true(not fx.update_from(car, DT), "só uma ignição")
	assert_near(fx.lens(), 1.0 - BoostFx.LENS)
	car.turbo_time = 0.0
	for i in 60:
		fx.update_from(car, DT)
	assert_eq(fx.lens(), 1.0)
	assert_eq(fx.lunge(), 1.0)
	fx.back.free()
	fx.front.free()
	view.free()
