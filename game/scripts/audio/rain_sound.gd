class_name RainSound
extends Node
## Som da chuva de uma corrida: o chiado acompanha a intensidade da
## [RainStorm], um aguaceiro mais cheio entra na chuva forte e cada raio traz o
## seu trovão (estalo de perto, ronco de longe).
##
## Tudo fica abaixo da música: no auge, a chuva soa uns 7 dB mais baixa que ela, e
## o trovão mais próximo não passa dos seus trechos fortes.

const SHELTERED := 0.2  ## Volume da chuva ouvida de dentro de um túnel.
const NEAR_DISTANCE := 0.4  ## Até aqui o trovão é um estalo.

var _storm: RainStorm
var _light: AudioStreamPlayer
var _heavy: AudioStreamPlayer


func _init(storm: RainStorm) -> void:
	_storm = storm
	_storm.thundered.connect(_on_thunder)


func _ready() -> void:
	_light = _loop("rain")
	_heavy = _loop("rain_heavy")
	_process(0.0)


func _loop(sfx: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "SFX"
	p.stream = Audio.load_stream(Audio.SFX_DIR + sfx + ".wav", true)
	p.volume_linear = 0.0
	add_child(p)
	p.play()
	return p


func _process(_delta: float) -> void:
	var open := lerpf(1.0, SHELTERED, Audio.shelter)
	_light.volume_linear = light_volume(_storm.intensity) * _storm.amount * open
	_heavy.volume_linear = heavy_volume(_storm.intensity) * open


static func light_volume(intensity: float) -> float:
	return lerpf(0.04, 0.13, intensity)


static func heavy_volume(intensity: float) -> float:
	return 0.24 * smoothstep(0.35, 1.0, intensity)


## Efeito e volume (dB) do trovão de um raio a [param distance] (0 a 1).
static func thunder_for(distance: float) -> Array:
	if distance < NEAR_DISTANCE:
		return ["thunder_near", lerpf(-9.0, -12.0, distance / NEAR_DISTANCE)]
	var t := (distance - NEAR_DISTANCE) / (1.0 - NEAR_DISTANCE)
	return ["thunder_far", lerpf(-9.0, -15.0, t)]


func _on_thunder(distance: float) -> void:
	var sound := thunder_for(distance)
	Audio.play(sound[0], randf_range(0.88, 1.1), sound[1])


func _exit_tree() -> void:
	for p in [_light, _heavy]:
		p.stop()
		p.stream = null
