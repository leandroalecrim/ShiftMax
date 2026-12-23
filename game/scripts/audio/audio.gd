extends Node
## Autoload `Audio`: música (OGG, `tools/audio/make_music.py`) e efeitos (WAV,
## `tools/audio/make_audio.py`), em `assets/audio`.
##
## A música toca no barramento "Music" e os efeitos em "SFX" (volumes nas
## opções). Sons contínuos, como o motor, ficam em [EngineSound].

const MUSIC_DIR := "res://assets/audio/music/"
const SFX_DIR := "res://assets/audio/sfx/"
## Ordem das músicas nas corridas: três temas, cada um também numa versão com
## mais graves e noutra com mais sintetizadores. O mesmo tema nunca vem em seguida.
const RACE_SONGS: Array[String] = [
	"race1",
	"race2_bass",
	"race3_synth",
	"race2",
	"race3_bass",
	"race1_synth",
	"race3",
	"race1_bass",
	"race2_synth",
]
## Versões do tema dos menus, que se revezam cada vez que ele volta a tocar.
const TITLE_SONGS: Array[String] = ["title", "title_synth", "title_bass"]
const SFX_VOICES := 8

var current_song := ""
var _title_version := 0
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
	if song == "title":
		song = TITLE_SONGS[_title_version % TITLE_SONGS.size()]
		_title_version += 1
	_music.stream = load_stream(music_path(song), loop)
	_music.play()


func stop_music() -> void:
	current_song = ""
	_music.stop()


func music_path(song: String) -> String:
	return MUSIC_DIR + song + ".ogg"


## Música da corrida número [param race_number] (a primeira do campeonato é 0).
func race_song(race_number: int) -> String:
	return RACE_SONGS[posmod(race_number, RACE_SONGS.size())]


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
