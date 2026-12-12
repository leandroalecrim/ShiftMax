class_name EngineSound
extends Node
## Sons contínuos de um carro: motor (altura pela rotação), fora da pista e
## efeitos de eventos (marcha, nitro, batida).

const MIN_PITCH := 0.6
const MAX_PITCH := 2.4

var volume_db := -6.0  ## Em 2 jogadores, cada motor toca mais baixo.
var _engine: AudioStreamPlayer
var _offroad: AudioStreamPlayer
var _last_gear := 1
var _nitro_was_active := false
var _was_crashed := false


func _ready() -> void:
	_engine = _loop("engine")
	_offroad = _loop("offroad")


func _loop(sfx: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "SFX"
	p.stream = Audio.load_stream(Audio.SFX_DIR + sfx + ".wav", true)
	p.volume_db = -80.0
	add_child(p)
	p.play()
	return p


func update_from(car: CarPhysics, running: bool) -> void:
	var rpm := car.rpm()
	_engine.pitch_scale = lerpf(MIN_PITCH, MAX_PITCH, clampf(rpm, 0.0, 1.0))
	_engine.volume_db = volume_db - 4.0 + 4.0 * car.speed_percent()
	var off := car.offroad and car.speed > 100.0
	_offroad.volume_db = volume_db if off else -80.0
	var gear := car.gearbox.gear
	if running and gear != _last_gear:
		Audio.play("shift", 1.0, -6.0)
	_last_gear = gear
	var nitro := car.is_nitro_active()
	if nitro and not _nitro_was_active:
		Audio.play("nitro")
	_nitro_was_active = nitro
	if car.crashed and not _was_crashed:
		Audio.play("crash", randf_range(0.9, 1.1))
	_was_crashed = car.crashed


func stop() -> void:
	for p in [_engine, _offroad]:
		p.stop()
		p.stream = null


func _exit_tree() -> void:
	stop()
