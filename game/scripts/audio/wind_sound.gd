class_name WindSound
extends Node
## Som da ventania de uma corrida: o assobio cresce e afina com as
## [WindGusts]. Fica abaixo da música, como a chuva ([RainSound]).

const LOUDEST := 0.3
const SHELTERED := 0.2  ## Quanto do vento se ouve dentro de um túnel.

var _gusts: WindGusts
var _loop: AudioStreamPlayer


func _init(gusts: WindGusts) -> void:
	_gusts = gusts


func _ready() -> void:
	_loop = AudioStreamPlayer.new()
	_loop.bus = "SFX"
	_loop.stream = Audio.load_stream(Audio.SFX_DIR + "wind.wav", true)
	add_child(_loop)
	_process(0.0)
	_loop.play()


func _process(_delta: float) -> void:
	var strength := _gusts.strength()
	_loop.volume_linear = LOUDEST * pow(strength, 1.5) * lerpf(1.0, SHELTERED, Audio.shelter)
	_loop.pitch_scale = lerpf(0.85, 1.12, strength)


func _exit_tree() -> void:
	_loop.stop()
	_loop.stream = null
