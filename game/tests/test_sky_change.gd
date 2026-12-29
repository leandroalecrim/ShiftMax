extends TestCase
## Mudança de clima e de período durante a corrida.

const PERIOD := {"from": "day", "to": "day", "darkness": 0.5}
const RAINY := {"weather": [["clear", 1], ["rain", 1]]}


func _change(kind: String, weather := "clear", from := "day", laps := 3) -> SkyChange:
	return SkyChange.roll({}, weather, {"from": from, "darkness": 0.5}, laps, 9, kind)


func test_muda_em_parte_das_corridas_e_nunca_e_certo() -> void:
	var changed := 0
	var seen := {}
	for seed_value in 400:
		var sky := SkyChange.roll(RAINY, "clear", PERIOD, 3, seed_value)
		if sky.changes():
			changed += 1
			seen[sky.kind] = true
		else:
			assert_eq([sky.to_weather, sky.to_period], ["clear", "day"])
	assert_true(changed > 200 and changed < 280, "cerca de 60%%: %d de 400" % changed)
	for kind in ["cloud", "rain", "wind", "dusk"]:
		assert_true(seen.has(kind), "aconteceu: " + kind)
	assert_true(not seen.has("nightfall"), "de dia não anoitece direto")


func test_cada_mudanca_leva_ao_ceu_pedido() -> void:
	assert_eq(_change("cloud").to_weather, "cloudy")
	assert_eq(_change("rain").to_weather, "rain")
	assert_eq(_change("wind").to_weather, "windy")
	assert_eq(_change("open", "cloudy").to_weather, "clear")
	assert_eq(_change("dusk").to_period, "afternoon")
	assert_eq(_change("nightfall", "clear", "afternoon").to_period, "night")
	assert_eq(_change("dawn", "night", "night").to_period, "morning")
	for kind: String in Weather.change_rules().kinds:
		var icons := _change(kind).icons()
		for icon in icons:
			assert_true(UiKit.has_icon(icon), "ícone %s de %s" % [icon, kind])


func test_todo_ceu_tem_icone_e_o_da_mudanca_e_outro() -> void:
	for period in DayTime.ids():
		for weather in Weather.ids():
			if weather != DayTime.NIGHT:
				var icon := SkyChange.icon_for(weather, period)
				assert_true(UiKit.has_icon(icon), "sem ícone: " + icon)
		for weather in [
			"clear", "cloudy", "rain", "storm", "fog", "windy", "rain_wind", "storm_wind"
		]:
			for kind: String in SkyChange.odds({}, weather, period):
				var pair := _change(kind, weather, period).icons()
				assert_true(pair[0] != pair[1], "%s com %s, %s" % [kind, weather, period])


func test_icone_se_transforma_pixel_a_pixel() -> void:
	var before := 0
	for step in 11:
		var changed := 0
		for y in IconMorph.SIZE:
			for x in IconMorph.SIZE:
				changed += 1 if IconMorph.is_new(x, y, step / 10.0) else 0
		assert_true(changed >= before, "nunca volta atrás")
		before = changed
		if step == 0:
			assert_eq(changed, 0)
	assert_eq(before, IconMorph.SIZE * IconMorph.SIZE)


func test_chances_respeitam_o_ceu_da_largada_e_o_lugar() -> void:
	var dry := SkyChange.odds({"weather": [["hot_sun", 3], ["clear", 1]]}, "hot_sun", "day")
	assert_true(not dry.has("rain"), "onde nunca chove, não começa a chover")
	var total := 0.0
	for id in dry:
		total += dry[id]
	assert_near(total, Weather.change_rules().chance)
	assert_true(SkyChange.odds({}, "night", "night").has("dawn"))
	assert_true(not SkyChange.odds({}, "rain", "day").has("cloud"))
	assert_true(SkyChange.odds({}, "storm", "day").has("ease"))


func test_mudanca_cabe_na_corrida_e_nao_volta_atras() -> void:
	for laps in range(1, 8):
		for seed_value in 40:
			var sky := SkyChange.roll({}, "clear", PERIOD, laps, seed_value, "cloud")
			assert_true(sky.start >= SkyChange.FIRST and sky.span > 0.0)
			assert_true(sky.start + sky.span <= laps, "termina antes da chegada (%d)" % laps)
	var one := _change("cloud")
	one.advance(one.start + one.span * 0.5)
	var half := one.progress
	one.advance(0.0)
	assert_eq(one.progress, half)
	one.advance(3.0)
	assert_eq(one.blend(), 1.0)


func test_a_chuva_chega_depois_das_nuvens_e_molha_aos_poucos() -> void:
	var sky := _change("rain")
	assert_eq(sky.rain(), 0.0)
	sky.progress = 0.3
	assert_true(sky.blend() > 0.1 and sky.rain() == 0.0 and not sky.is_wet())
	var dry_grip: float = sky.weather_now().grip.dry
	assert_near(dry_grip, 1.0)
	sky.progress = 1.0
	assert_true(sky.rain() == 1.0 and sky.is_wet() and sky.soaks())
	var grip: Dictionary = sky.weather_now().grip
	assert_true(grip.dry < 0.8 and grip.dry > Weather.get_weather("rain").grip.dry)
	assert_true(grip.rain > grip.dry, "o pneu de chuva passa a ser o melhor")


func test_quando_abre_a_chuva_para_antes_de_o_chao_secar() -> void:
	var sky := _change("open", "rain")
	assert_true(sky.rain() == 1.0 and sky.is_wet() and not sky.soaks())
	assert_near(sky.weather_now().grip.dry, Weather.get_weather("rain").grip.dry)
	sky.progress = 0.6
	assert_true(sky.rain() == 0.0 and sky.is_wet(), "parou, mas o chão segue molhado")
	sky.progress = 1.0
	assert_true(not sky.is_wet())
	assert_near(sky.weather_now().grip.dry, 1.0)


func test_chuva_que_nao_comecou_nao_aparece() -> void:
	var storm := RainStorm.for_weather(Weather.get_weather("rain"), 3)
	storm.amount = 0.0
	storm.step(0.1)
	var fx := WeatherOverlay.new()
	fx.setup("rain")
	fx.storm = storm
	assert_eq(fx.drop_count(Vector2(320, 224)), 0)
	storm.amount = 1.0
	storm.step(0.1)
	assert_true(fx.drop_count(Vector2(320, 224)) > 10)
	fx.free()


func test_visual_vai_de_um_clima_ao_outro() -> void:
	var road := RoadRenderer.new()
	var hot := Weather.get_weather("hot_sun")
	var rain := Weather.get_weather("rain")
	road.set_look({}, rain, PERIOD)
	var sky: Color = road.palette.sky_top
	road.set_look({}, hot, PERIOD, rain)
	assert_true(road.heat_level() == 1.0)
	road.set_time_blend(1.0)
	assert_eq(road.heat_level(), 0.0, "o sol forte some")
	assert_true(road.palette.sky_top.is_equal_approx(sky))
	road.free()


func test_lama_so_aparece_fora_da_vista_e_seca_ao_recomecar() -> void:
	var track := Track.new()
	track.add_section(0, 900, 0, 0.0, 0.0)
	RoadSurface.install(track, [["dirt"]])
	RoadSurface.soak(track, 5, func(index: int) -> bool: return index >= 400)
	assert_eq(track.segments[399].surface, "dirt")
	assert_eq(track.segments[400].surface, "wet_dirt")
	assert_true(not track.hazards.is_empty(), "tem atoleiros")
	RoadSurface.dry(track)
	assert_eq(track.segments[400].surface, "dirt")
	assert_true(track.hazards.is_empty())
	for seg in track.segments:
		assert_true(not seg.has("hazards"))


func test_ventania_vem_em_rajadas_e_empurra_de_leve() -> void:
	var gusts := WindGusts.new(4)
	gusts.step(1.0)
	assert_eq(gusts.gust(), 0.0, "sem vento no clima, nada")
	gusts.level = 1.0
	var calm := 0
	var strong := 0
	for i in 60 * 60:
		gusts.step(1.0 / 60.0)
		calm += 1 if gusts.gust() < 0.05 else 0
		strong += 1 if gusts.gust() > 0.6 else 0
	assert_true(calm > 600 and strong > 600, "calmo %d, forte %d" % [calm, strong])
	var track := Track.new()
	track.add_section(0, 300, 0, 0.0, 0.0)
	var car := CarPhysics.new()
	car.speed = CarPhysics.MAX_SPEED
	car.wind = 1.0
	for i in 60:
		car.update(1.0 / 60.0, CarInput.new(), track, 0.0)
	assert_true(car.x > 0.15 and car.x < 0.35, "um segundo de rajada: %.2f" % car.x)


func test_climas_se_combinam_no_meio_da_corrida() -> void:
	assert_eq(_change("rain", "windy").to_weather, "rain_wind", "a chuva não leva o vento")
	assert_eq(_change("wind", "rain").to_weather, "rain_wind")
	assert_eq(_change("wind", "storm").to_weather, "storm_wind")
	assert_eq(_change("squall").to_weather, "rain_wind")
	var calm := _change("calm", "rain_wind")
	assert_eq(calm.to_weather, "rain")
	assert_eq([calm.wind(), calm.rain()], [1.0, 1.0])
	calm.progress = 1.0
	assert_eq([calm.wind(), calm.rain()], [0.0, 1.0])
	assert_true(not calm.soaks(), "já estava molhado")
	var dry := SkyChange.odds({"weather": [["clear", 1]]}, "clear", "day")
	assert_true(not dry.has("squall"), "onde nunca chove, nem com vento")
	assert_eq(SkyChange.icon_for("hot_sun_wind", "night"), "w_windy+night")


func test_vento_pega_o_carro_de_varias_direcoes_na_volta() -> void:
	var track := Championship.load_file().build_track(4, 3)
	var gusts := WindGusts.new(1)
	gusts.set_track(track)
	var low := Vector2.ONE
	var high := -Vector2.ONE
	for i in track.segments.size():
		var from := gusts.local(i)
		assert_near(from.length(), 1.0, 0.001)
		low = low.min(from)
		high = high.max(from)
	assert_true(low.x < -0.9 and high.x > 0.9, "dos dois lados: %s a %s" % [low, high])
	assert_true(low.y < -0.9 and high.y > 0.9, "de frente e pelas costas")


func test_cada_corrida_sorteia_a_direcao_do_vento() -> void:
	var quarters := {}
	for i in 40:
		quarters[posmod(roundi(WindGusts.new(i).toward.angle() / (PI / 2.0)), 4)] = true
	assert_true(quarters.size() == 4, "só %d direções" % quarters.size())


func test_vento_de_frente_segura_e_pelas_costas_ajuda() -> void:
	var track := Track.new()
	track.add_section(0, 900, 0, 0.0, 0.0)
	var top := {}
	for along: float in [-1.0, 0.0, 1.0]:
		var car := CarPhysics.new()
		var input := CarInput.new()
		input.accelerate = 1.0
		car.gearbox.gear = car.gearbox.gear_count()
		car.speed = CarPhysics.MAX_SPEED
		car.wind_along = along
		for i in 60 * 6:
			car.update(1.0 / 60.0, input, track, 0.0)
		top[along] = car.speed / CarPhysics.MAX_SPEED
	assert_near(top[-1.0], 1.0 - CarPhysics.HEADWIND, 0.01)
	assert_near(top[0.0], 1.0, 0.01)
	assert_near(top[1.0], 1.0 + CarPhysics.TAILWIND, 0.01)


func test_rivais_seguem_na_pista_com_chuva_e_pneu_de_seco() -> void:
	var champ := Championship.load_file()
	var track := champ.build_track(4, 3)
	var race := Race.new(track, 2)
	var rival := race.add_rival("IA", Color.RED, 1.0, 0.9, 0.5, 7)
	var sky := SkyChange.roll({}, "clear", PERIOD, 2, 3, "rain")
	var gusts := WindGusts.new(1)
	gusts.level = 1.0
	gusts.set_track(track)
	race.setup_grid()
	race.state = Race.State.RUNNING
	var offroad := 0
	for i in int(200.0 * 60.0):
		sky.advance(rival.distance(track.length()) / track.length())
		gusts.step(1.0 / 60.0)
		rival.car.set_weather(sky.weather_now())
		var from := gusts.local(track.find_segment(rival.z(track.length())).index)
		rival.car.wind = from.x * gusts.gust()
		rival.car.wind_along = from.y * gusts.strength()
		race.update(1.0 / 60.0, {})
		offroad += 1 if rival.car.offroad else 0
		if rival.finished:
			break
	assert_true(rival.finished and sky.progress == 1.0)
	assert_true(offroad < 60, "quadros fora da pista: %d" % offroad)


func test_aviso_do_tempo_mostra_os_dois_icones_e_some() -> void:
	var notice := SkyNotice.new()
	assert_eq(notice.opacity(), 0.0)
	notice.announce(["w_clear", "w_windy"] as Array[String])
	notice.hold = true
	notice.step(1.0)
	assert_true(notice.is_active() and notice.opacity() == 0.0, "espera a vez")
	notice.hold = false
	notice.step(SkyNotice.HOLD * 0.5)
	assert_true(notice.opacity() == 1.0 and notice.progress() == 0.0, "o de antes, parado")
	notice.step(SkyNotice.HOLD * 0.5 + SkyNotice.MORPH + 0.01)
	assert_true(notice.opacity() == 1.0 and notice.progress() == 1.0, "o novo")
	notice.step(SkyNotice.TIME)
	assert_eq(notice.opacity(), 0.0)
	notice.free()
