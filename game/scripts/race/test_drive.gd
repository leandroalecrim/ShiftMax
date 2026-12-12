extends Node2D
## Cena de teste da estrada (M1): câmera livre percorrendo a pista.
##
## Setas: cima acelera, baixo freia, esquerda/direita movem a câmera.
## Será substituída pelo carro controlável (E3-01).

const TRACK_PATH := "res://data/tracks/teste.json"
const MAX_SPEED := Track.SEGMENT_LENGTH * 60.0  ## Um segmento por quadro.
const SKY_SPEED := 0.001

var track: Track
var position_z := 0.0
var speed := 0.0
var player_x := 0.0
var sky_offset := 0.0

@onready var road: RoadRenderer = $Road
@onready var hud: Label = $Hud/Info


func _ready() -> void:
	track = Track.load_json(TRACK_PATH)
	print("Pista carregada: %s (%d segmentos)" % [track.track_name, track.segments.size()])


func _process(delta: float) -> void:
	var accel := Input.get_axis("ui_down", "ui_up")
	speed = clampf(speed + accel * MAX_SPEED * 0.4 * delta - speed * 0.1 * delta, 0.0, MAX_SPEED)
	player_x = clampf(player_x + Input.get_axis("ui_left", "ui_right") * 2.0 * delta, -2.0, 2.0)
	position_z = fposmod(position_z + speed * delta, track.length())

	var seg := track.find_segment(position_z + road.player_distance())
	sky_offset += seg.curve * (speed / MAX_SPEED) * SKY_SPEED
	road.update_view(track, position_z, player_x, sky_offset)
	hud.text = "%d km/h  seg %d" % [int(speed / MAX_SPEED * 300.0), seg.index]
