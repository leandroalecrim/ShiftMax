extends TestCase
## Chuva que varia de intensidade, raios e trovões.

const DT := 1.0 / 60.0


func _storm(id: String, seed_value := 1) -> RainStorm:
	return RainStorm.for_weather(Weather.get_weather(id), seed_value)


func test_so_chove_nos_climas_de_chuva() -> void:
	for id in Weather.ids():
		assert_eq(_storm(id) != null, Weather.parts(id)[0] in ["rain", "storm"], id)


func test_intensidade_varia_aos_poucos_dentro_da_faixa() -> void:
	for id in ["rain", "storm"]:
		var limits: Array = Weather.get_weather(id).storm.intensity
		var span: float = limits[1] - limits[0]
		for seed_value in 10:
			var storm := _storm(id, seed_value)
			var lowest := storm.intensity
			var highest := storm.intensity
			for i in 90 * 60:
				var before := storm.intensity
				storm.step(DT)
				assert_true(absf(storm.intensity - before) < 0.01, "sem saltos")
				lowest = minf(lowest, storm.intensity)
				highest = maxf(highest, storm.intensity)
			assert_true(lowest >= limits[0] and highest <= limits[1], "%s na faixa" % id)
			assert_true(highest - lowest > span * 0.35, "%s varia (%d)" % [id, seed_value])


func test_tempestade_sempre_tem_raios_e_a_chuva_so_as_vezes() -> void:
	var with_lightning := 0
	for seed_value in 200:
		assert_true(_storm("storm", seed_value).has_lightning)
		if _storm("rain", seed_value).has_lightning:
			with_lightning += 1
	assert_true(with_lightning > 60 and with_lightning < 140, "%d de 200" % with_lightning)


func test_raios_nunca_viram_pisca_pisca_e_cada_um_tem_um_trovao() -> void:
	var storm := _storm("storm", 3)
	var strikes: Array[float] = []
	var thunders: Array[float] = []
	var clock := [0.0]
	storm.struck.connect(func(_d: float) -> void: strikes.append(clock[0]))
	storm.thundered.connect(func(_d: float) -> void: thunders.append(clock[0]))
	for i in 120 * 60:
		clock[0] += DT
		storm.step(DT)
	assert_true(strikes.size() >= 10, "%d raios em 2 min" % strikes.size())
	assert_true(strikes[0] >= RainStorm.FIRST_STRIKE - DT * 2.0)
	for i in range(1, strikes.size()):
		assert_true(strikes[i] - strikes[i - 1] >= RainStorm.MIN_GAP - DT * 2.0)
	assert_true(strikes.size() - thunders.size() <= 1)
	for i in thunders.size():
		assert_true(thunders[i] > strikes[i], "o trovão vem depois do clarão")


func test_raio_longe_clareia_menos_demora_mais_e_nao_aparece() -> void:
	var delays := []
	var flashes := []
	for distance: float in [0.0, 1.0]:
		var storm := _storm("rain")
		storm.has_lightning = false
		var heard := []
		storm.thundered.connect(func(d: float) -> void: heard.append(d))
		storm.strike(distance)
		flashes.append(storm.flash())
		assert_eq(storm.bolt().is_empty(), distance == 1.0)
		var frames := 0
		while heard.is_empty() and frames < 600:
			storm.step(DT)
			frames += 1
		assert_eq(heard, [distance])
		delays.append(frames)
	assert_true(flashes[0] > flashes[1])
	assert_true(delays[1] > delays[0] + 60)


func test_chuva_forte_tem_mais_pingos_som_e_neblina() -> void:
	var fx := WeatherOverlay.new()
	var road := RoadRenderer.new()
	fx.setup("rain")
	fx.storm = _storm("rain")
	road.storm = fx.storm
	road.fog_density = 6.0
	var size := Vector2(320, 224)
	fx.storm.intensity = 0.1
	var drops := fx.drop_count(size)
	var fog := road.fog_amount(60)
	fx.storm.intensity = 1.0
	assert_true(fx.drop_count(size) > drops * 3)
	assert_true(road.fog_amount(60) > fog)
	assert_true(RainSound.light_volume(1.0) > RainSound.light_volume(0.1))
	assert_true(RainSound.heavy_volume(1.0) > RainSound.heavy_volume(0.1))
	fx.free()
	road.free()


func test_sons_existem() -> void:
	for sfx: String in [
		"rain", "rain_heavy", RainSound.thunder_for(0.0)[0], RainSound.thunder_for(1.0)[0]
	]:
		assert_true(ResourceLoader.exists("res://assets/audio/sfx/%s.wav" % sfx), sfx)
