extends TestCase

const AudioScript := preload("res://scripts/audio/audio.gd")


func test_todo_carro_tem_motor_proprio_em_laco() -> void:
	var audio: Node = AudioScript.new()
	for model in CarSprite.model_count():
		var id := EngineSound.model_id(model)
		var names := []
		for i in EngineSound.LOAD_RPM.size():
			names.append("engine_%s_load%d" % [id, i])
		for i in EngineSound.COAST_RPM.size():
			names.append("engine_%s_coast%d" % [id, i])
		for sfx: String in names:
			var stream: AudioStreamWAV = audio.load_stream(audio.SFX_DIR + sfx + ".wav", true)
			assert_true(stream != null and stream.get_length() > 1.0, sfx)
			assert_eq(stream.loop_mode, AudioStreamWAV.LOOP_FORWARD)
	audio.free()


func test_sons_de_derrapada_e_capotagem_existem() -> void:
	var names := ["skid_road", "skid_wet", "skid_dirt", "flip_hit", "flip_air", "flip_scrape"]
	for i in CarTumble.FLIP_HOPS:
		names.append("flip_land%d" % i)
	for sfx: String in names:
		assert_true(ResourceLoader.exists(AudioScript.SFX_DIR + sfx + ".wav"), sfx)


func test_mistura_dos_lacos_mantem_o_volume() -> void:
	for i in 101:
		var power := 0.0
		for gain in EngineSound.blend(i / 100.0, EngineSound.LOAD_RPM):
			power += gain * gain
		assert_near(power, 1.0)


func test_motor_ronca_na_contagem_e_dispara_na_capotagem() -> void:
	var car := CarPhysics.new()
	assert_near(EngineSound.target_revs(car, false, 0.0), EngineSound.IDLE)
	assert_near(EngineSound.target_revs(car, false, 1.0), EngineSound.FREE_REVS)
	car.speed = CarPhysics.MAX_SPEED
	car.start_tumble(1.0, 1.0)
	assert_eq(car.tumble, CarPhysics.Tumble.FLIP)
	assert_near(EngineSound.target_revs(car, true, 0.0), 1.0)
	car.tumble_time = CarPhysics.FLIP_TIME
	assert_near(EngineSound.target_revs(car, true, 0.0), EngineSound.IDLE)


func test_pneu_so_derrapa_quando_forcado() -> void:
	var car := CarPhysics.new()
	assert_near(car.skid_level(false, false), 0.0)
	car.speed = CarPhysics.MAX_SPEED * 0.9
	assert_near(car.skid_level(false, true), 0.0)
	assert_near(car.skid_level(true, false), 1.0)
	car.steer = 1.0
	assert_true(car.skid_level(false, false) > 0.0, "volante no fim em alta")
	car.speed = CarPhysics.MAX_SPEED * 0.1
	car.steer = 0.0
	assert_true(car.skid_level(false, true) > 0.3, "arrancada")


func test_derrapada_muda_com_o_piso() -> void:
	assert_near(EngineSound.skid_gains(false, false, false, false).road, 1.0)
	assert_near(EngineSound.skid_gains(false, true, false, false).wet, 1.0)
	assert_near(EngineSound.skid_gains(true, false, false, false).dirt, 1.0)
	assert_near(EngineSound.skid_gains(true, false, false, false).road, 0.0)
	assert_near(EngineSound.skid_gains(false, false, true, false).dirt, 1.0)
	assert_true(EngineSound.skid_gains(true, false, false, true).road > 0.0, "rodopio na grama")


func test_pneu_canta_na_curva_fechada_mesmo_com_pouco_volante() -> void:
	var track := Track.load_json("res://data/tracks/teste.json")
	var car := CarPhysics.new()
	for seg in track.segments:
		seg.curve = 6.0
	# Na curva mais fechada o carro anda a 75% da máxima, com o volante no meio.
	car.speed = CarPhysics.MAX_SPEED * 0.74
	car.steer = 0.6
	car.update(1.0 / 60.0, CarInput.new(), track, 0.0)
	assert_true(car.skid_level(false, false) > 0.5, "curva fechada")
	for seg in track.segments:
		seg.curve = 2.0
	car.update(1.0 / 60.0, CarInput.new(), track, 0.0)
	assert_near(car.skid_level(false, false), 0.0)
