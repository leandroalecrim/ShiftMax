extends TestCase
## Bônus de pista (nitro e moedas) e o impulso do nitro.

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


func test_bonus_raros_iguais_na_mesma_pista_e_longe_da_largada() -> void:
	var champ := Championship.load_file()
	var races := 0
	var with_nitro := 0
	var with_money := 0
	for region in champ.region_count():
		for race in champ.races_per_region():
			var track := champ.build_track(region, race)
			RoadBonus.install(track, true)
			var first := RoadBonus.all(track)
			RoadBonus.install(track, true)
			assert_eq(RoadBonus.all(track), first, "mesma pista, mesmos bônus")
			var coins := _count(track, RoadBonus.Kind.MONEY)
			assert_true(_count(track, RoadBonus.Kind.NITRO) <= 1)
			assert_true(coins == 0 or coins in range(RoadBonus.COINS[0], RoadBonus.COINS[1] + 1))
			races += 1
			with_nitro += _count(track, RoadBonus.Kind.NITRO)
			with_money += 1 if coins else 0
			for b in first:
				assert_true(b.index >= RoadBonus.FIRST)
				assert_true(b.index < track.segments.size() - RoadBonus.LAST)
	for count: int in [with_nitro, with_money]:
		assert_true(count > races * 0.15 and count < races * 0.45, "%d de %d" % [count, races])


func test_corrida_rapida_nao_tem_moedas() -> void:
	var had_money := false
	for i in 20:
		var track := _track(600 + i)
		RoadBonus.install(track, true)
		had_money = had_money or _count(track, RoadBonus.Kind.MONEY) > 0
		RoadBonus.install(track, false)
		assert_eq(_count(track, RoadBonus.Kind.MONEY), 0)
	assert_true(had_money, "no campeonato alguma pista tem")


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
	race.racers[0].car.nitro_time = CarPhysics.NITRO_DURATION  # Mais de um segmento por tique.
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
	RoadBonus.add(track, RoadBonus.Kind.NITRO, 40, 0.0)
	var race := Race.new(track, 1)
	var rival := race.add_rival("R", Color.RED, 1.0, 0.9, 0.0)
	race.setup_grid()
	race.state = Race.State.RUNNING
	for i in 600:
		race.update(DT, {})
	assert_true(rival.z(track.length()) > 50.0 * Track.SEGMENT_LENGTH)
	assert_eq(rival.bonus_count, 0)
	assert_true(not RoadBonus.all(track)[0].taken)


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
	car.nitro_time = CarPhysics.NITRO_DURATION
	car.boost_count += 1
	assert_true(fx.update_from(car, DT), "ignição")
	for i in 30:
		assert_true(not fx.update_from(car, DT), "só uma ignição")
	assert_near(fx.lens(), 1.0 - BoostFx.LENS)
	car.nitro_time = 0.0
	for i in 60:
		fx.update_from(car, DT)
	assert_eq(fx.lens(), 1.0)
	assert_eq(fx.lunge(), 1.0)
	fx.back.free()
	fx.front.free()
	view.free()
