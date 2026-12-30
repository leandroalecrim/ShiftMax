extends Node
## Autoload `Audio`: música (OGG, `tools/audio/make_music.py`) e efeitos (WAV,
## `tools/audio/make_audio.py` e `make_car_audio.py`), em `assets/audio`.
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
## Músicas dos menus: título e menu principal, menus do campeonato (boxes,
## oficina, concessionária e resultado) e fim de região com a viagem.
const MENU_SONGS: Array[String] = ["title", "garage", "travel"]
## Climas com versão própria de cada tema de corrida (veja [method mood_for]).
const WEATHER_MOODS: Array[String] = ["rain", "storm", "snow", "fog"]
## Efeitos que podem tocar a qualquer momento da corrida (veja [method prepare_race]).
const RACE_SFX: Array[String] = [
	"beep",
	"go",
	"shift",
	"nitro",
	"draft_boost",
	"pickup_nitro",
	"coin",
	"crash",
	"flip_hit",
	"flip_air",
	"flip_land0",
	"flip_land1",
	"flip_land2",
	"flip_scrape",
	"puddle",
	"thunder_near",
	"thunder_far",
	"manhole_open",
	"manhole_lid",
	"tire_yelp",
	"sand_hit",
	"rubber_hit",
	"branch_snap",
	"cone_hit",
	"crate_break",
	"curb_hit",
	"curb_drop",
	"pigeons",
	"siren",
]
const SFX_VOICES := 8
const ECHO_WET := 0.32  ## Quanto de eco os efeitos ganham dentro de um túnel.

var current_song := ""
var shelter := 0.0  ## Quanto se está dentro de um túnel (veja [method set_shelter]).
var _echo: AudioEffectReverb
var _music: AudioStreamPlayer
var _leaving: AudioStreamPlayer  ## Música que some numa troca suave.
var _fade: Tween
var _voices: Array[AudioStreamPlayer] = []
var _next_voice := 0
var _cache := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	add_child(_music)
	_leaving = AudioStreamPlayer.new()
	_leaving.bus = "Music"
	add_child(_leaving)
	for i in SFX_VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_voices.append(p)
	_echo = AudioEffectReverb.new()
	_echo.room_size = 0.62
	_echo.damping = 0.35
	_echo.hipass = 0.2
	_echo.wet = ECHO_WET
	var bus := AudioServer.get_bus_index("SFX")
	if bus >= 0:
		AudioServer.add_bus_effect(bus, _echo)
		AudioServer.set_bus_effect_enabled(bus, AudioServer.get_bus_effect_count(bus) - 1, false)


## Eco nos efeitos e chuva abafada, de 0 (ao ar livre) a 1 (dentro do túnel).
func set_shelter(level: float) -> void:
	if level == shelter:
		return
	shelter = level
	_echo.wet = ECHO_WET * level
	var bus := AudioServer.get_bus_index("SFX")
	for i in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, i) == _echo:
			AudioServer.set_bus_effect_enabled(bus, i, level > 0.0)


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


## Deixa carregados os efeitos e a música que tocam no meio da corrida: ler cada
## um na hora trava o jogo por um instante, mais ainda no navegador.
func prepare_race() -> void:
	for sfx in RACE_SFX:
		load_stream(SFX_DIR + sfx + ".wav")
	load_stream(music_path("finish"), false)


## Toca a música [param song] (sem reiniciar se já estiver tocando).
func play_music(song: String, loop := true) -> void:
	if song == current_song and _music.playing:
		return
	_end_fade()
	current_song = song
	_music.stream = load_stream(music_path(song), loop)
	_music.play()


## Troca para [param song] aos poucos: a atual some enquanto a nova aparece.
func fade_to_music(song: String, seconds: float) -> void:
	if song == current_song or not _music.playing:
		play_music(song)
		return
	_end_fade()
	var old := _music
	_music = _leaving
	_leaving = old
	current_song = song
	_music.stream = load_stream(music_path(song), true)
	_music.volume_linear = 0.0
	_music.play()
	_fade = create_tween().set_parallel()
	_fade.tween_property(_music, "volume_linear", 1.0, seconds)
	_fade.tween_property(_leaving, "volume_linear", 0.0, seconds)
	_fade.chain().tween_callback(_end_fade)


func _end_fade() -> void:
	if _fade:
		_fade.kill()
		_fade = null
	_leaving.stop()
	_music.volume_linear = 1.0


func stop_music() -> void:
	_end_fade()
	current_song = ""
	_music.stop()


func music_path(song: String) -> String:
	return MUSIC_DIR + song + ".ogg"


## Momento da corrida para a música: pesado na chuva, na tempestade e na noite
## muito escura, alegre com o céu aberto. Vazio é o tempo nublado ou de ventania, de
## dia, que usa [constant RACE_SONGS]. Num clima combinado vale o principal.
static func mood_for(weather_id: String, period_id: String, darkness := 0.5) -> String:
	weather_id = Weather.parts(weather_id)[0]
	if weather_id in WEATHER_MOODS:
		return weather_id
	if period_id == DayTime.NIGHT:
		return "deep_night" if darkness >= DayTime.DARKNESS_STEPS[1] else "night"
	if weather_id in [Weather.CLOUDY, Weather.WINDY]:
		return ""
	if weather_id == Weather.HOT_SUN:
		return "sunny"
	return "sunny" if period_id == DayTime.DAY else period_id


## Música da corrida número [param race_number] (a primeira do campeonato é 0)
## no momento [param mood] (veja [method mood_for]).
func race_song(race_number: int, mood := "") -> String:
	var song := RACE_SONGS[posmod(race_number, RACE_SONGS.size())]
	var theme := song.get_slice("_", 0)
	return song if mood.is_empty() else "%s_%s" % [theme, mood]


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
	_end_fade()
	for p: AudioStreamPlayer in [_music, _leaving]:
		p.stop()
		p.stream = null
	for p in _voices:
		p.stop()
		p.stream = null
	_cache.clear()
