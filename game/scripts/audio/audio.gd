extends Node
## Autoload `Audio`: música e efeitos (arquivos em `assets/audio`, gerados por
## `tools/audio/make_audio.py` e `tools/audio/make_music.py`).
##
## A música toca no barramento "Music" e os efeitos em "SFX" (volumes nas
## opções). Sons contínuos, como o motor, ficam em [EngineSound].

const MUSIC_DIR := "res://assets/audio/music/"
const SFX_DIR := "res://assets/audio/sfx/"
const RACE_SONGS: Array[String] = ["race1", "race2", "race3"]
const SFX_VOICES := 8

var current_song := ""
var _music: AudioStreamPlayer
var _voices: Array[AudioStreamPlayer] = []
var _next_voice := 0
var _cache := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	add_child(_music)
	for i in SFX_VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_voices.append(p)


## Carrega um som (WAV ou OGG); com [param loop], repete do começo ao fim.
func load_stream(path: String, loop := false) -> AudioStream:
	var key := "%s|%s" % [path, loop]
	if _cache.has(key):
		return _cache[key]
	var stream: AudioStream = load(path)
	# Sempre uma cópia: se o jogo fecha com um som tocando, o servidor de áudio
	# ainda segura o stream, e o Godot acusaria o arquivo como recurso preso.
	# Cópia profunda: no OGG, os dados ficam num recurso à parte.
	stream = stream.duplicate(true)
	if stream is AudioStreamWAV and loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	elif stream is AudioStreamOggVorbis:
		stream.loop = loop
	_cache[key] = stream
	return stream


## Toca a música [param song] (sem reiniciar se já estiver tocando).
func play_music(song: String, loop := true) -> void:
	if song == current_song and _music.playing:
		return
	current_song = song
	_music.stream = load_stream(music_path(song), loop)
	_music.play()


func stop_music() -> void:
	current_song = ""
	_music.stop()


## Arquivo da música: as de menu e corrida são OGG; as das cenas, WAV.
func music_path(song: String) -> String:
	var ogg := MUSIC_DIR + song + ".ogg"
	return ogg if ResourceLoader.exists(ogg) else MUSIC_DIR + song + ".wav"


## Música da corrida. Muda a cada corrida, e a primeira de cada região também
## varia, para a mesma faixa não tocar duas vezes seguidas.
func race_song(region_index: int, race_index: int) -> String:
	return RACE_SONGS[posmod(region_index + race_index, RACE_SONGS.size())]


func play(sfx: String, pitch := 1.0, volume_db := 0.0) -> void:
	var p := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % _voices.size()
	p.stream = load_stream(SFX_DIR + sfx + ".wav")
	p.pitch_scale = pitch
	p.volume_db = volume_db
	p.play()


## Corta os efeitos em andamento (ex.: ao pular uma cena).
func stop_sfx() -> void:
	for p in _voices:
		p.stop()


## Som de navegação para o evento (mover, confirmar ou voltar).
func menu_sound(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_start"):
		Audio.play("menu_ok")
	elif event.is_action_pressed("ui_cancel"):
		Audio.play("menu_back")
	elif (
		event.is_action_pressed("ui_up")
		or event.is_action_pressed("ui_down")
		or event.is_action_pressed("ui_left")
		or event.is_action_pressed("ui_right")
	):
		Audio.play("menu_move")


func _exit_tree() -> void:
	_music.stop()
	_music.stream = null
	for p in _voices:
		p.stop()
		p.stream = null
	_cache.clear()
