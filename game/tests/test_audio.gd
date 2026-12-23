extends TestCase

const AudioScript := preload("res://scripts/audio/audio.gd")


func test_musicas_do_titulo_e_das_corridas_repetem_sem_cansar() -> void:
	var audio: Node = AudioScript.new()
	for song: String in ["title"] + AudioScript.RACE_SONGS:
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


func test_corridas_seguidas_nao_repetem_a_musica() -> void:
	var audio: Node = AudioScript.new()
	var c := Championship.load_file()
	var previous := ""
	for region in c.region_count():
		for race in c.races_per_region():
			var song: String = audio.race_song(region, race)
			assert_true(song != previous, "região %d, corrida %d" % [region, race])
			previous = song
	audio.free()
