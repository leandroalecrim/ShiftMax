extends TestCase

const AudioScript := preload("res://scripts/audio/audio.gd")


func test_musicas_dos_menus_e_das_corridas_repetem_sem_cansar() -> void:
	var audio: Node = AudioScript.new()
	for song: String in AudioScript.MENU_SONGS + AudioScript.RACE_SONGS:
		var stream: AudioStream = audio.load_stream(audio.music_path(song), true)
		assert_true(stream is AudioStreamOggVorbis, song)
		assert_true(stream.loop, "%s não repete" % song)
		assert_true(stream.get_length() > 60.0, "%s é curta demais" % song)
	var jingle: AudioStream = audio.load_stream(audio.music_path("finish"))
	assert_true(not jingle.loop, "a vinheta de chegada toca uma vez")
	audio.free()


func test_musicas_das_cenas_existem() -> void:
	var audio: Node = AudioScript.new()
	for song: String in ["intro", "champion", "podium", "new_car", "campaign_end"]:
		assert_true(ResourceLoader.exists(audio.music_path(song)), song)
	audio.free()


func test_cada_tela_do_campeonato_tem_musica() -> void:
	var audio: Node = AudioScript.new()
	var menu := preload("res://scripts/ui/championship_menu.gd")
	for song: String in menu.SCREEN_SONGS.values() + ["garage"]:
		if not song.is_empty():
			assert_true(ResourceLoader.exists(audio.music_path(song)), song)
	assert_eq(menu.SCREEN_SONGS[menu.Screen.REGION_END], menu.SCREEN_SONGS[menu.Screen.TRAVEL])
	audio.free()


func test_corridas_seguidas_nao_repetem_o_tema() -> void:
	var audio: Node = AudioScript.new()
	var c := Championship.load_file()
	var previous := ""
	var heard := {}
	for number in c.region_count() * c.races_per_region():
		var song: String = audio.race_song(number)
		var theme := song.get_slice("_", 0)
		assert_true(theme != previous, "corrida %d" % number)
		previous = theme
		heard[song] = true
	assert_eq(heard.size(), 9)
	audio.free()


func test_chuva_e_noite_escura_sao_pesadas_e_ceu_aberto_e_alegre() -> void:
	assert_eq(AudioScript.mood_for("rain", "night", 1.0), "rain")
	assert_eq(AudioScript.mood_for("clear", "night", 0.9), "deep_night")
	assert_eq(AudioScript.mood_for("night", "night", 0.9), "deep_night")
	assert_eq(AudioScript.mood_for("clear", "night", 0.4), "night")
	assert_eq(AudioScript.mood_for("night", "morning", 0.9), "morning")
	assert_eq(AudioScript.mood_for("clear", "day"), "sunny")
	assert_eq(AudioScript.mood_for("clear", "afternoon"), "afternoon")
	assert_eq(AudioScript.mood_for("hot_sun", "afternoon"), "sunny")
	assert_eq(AudioScript.mood_for("hot_sun", "night", 0.4), "night")
	assert_eq(AudioScript.mood_for("cloudy", "afternoon"), "")
	assert_eq(AudioScript.mood_for("cloudy", "day"), "")


func test_todo_clima_e_horario_tem_musica_para_os_tres_temas() -> void:
	var audio: Node = AudioScript.new()
	for weather_id in Weather.ids():
		for period_id in DayTime.ids():
			for darkness: float in [0.0, 0.5, 1.0]:
				var mood := AudioScript.mood_for(weather_id, period_id, darkness)
				for number in 3:
					var path: String = audio.music_path(audio.race_song(number, mood))
					assert_true(ResourceLoader.exists(path), path)
	audio.free()


func test_versoes_de_clima_repetem_sem_cansar() -> void:
	var audio: Node = AudioScript.new()
	var moods := (
		AudioScript.WEATHER_MOODS + ["sunny", "morning", "afternoon", "night", "deep_night"]
	)
	for mood: String in moods:
		var stream: AudioStream = audio.load_stream(audio.music_path("race1_" + mood), true)
		assert_true(stream.loop and stream.get_length() > 60.0, mood)
	audio.free()


## Tudo o que o motor e as batidas tocam já está carregado antes da largada.
func test_race_sounds_are_loaded_before_the_start() -> void:
	for sfx: String in Audio.RACE_SFX:
		assert_true(ResourceLoader.exists(Audio.SFX_DIR + sfx + ".wav"), sfx)
	for jolt: Array in EngineSound.JOLTS.values():
		assert_true(jolt[0] in Audio.RACE_SFX, jolt[0])
