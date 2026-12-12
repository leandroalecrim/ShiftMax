extends Node2D
## Cena de teste do M1: o jogador 1 dirige sozinho na pista de teste.
##
## Controles do jogador 1 em `scripts/input/input_setup.gd`.
## Tecla T alterna câmbio automático/manual (atalho de teste até a E8-02).

const TRACK_PATH := "res://data/tracks/teste.json"
const SKY_SPEED := 0.001

var track: Track
var car := CarPhysics.new()
var sky_offset := 0.0

@onready var road: RoadRenderer = $Road
@onready var car_view: CarView = $CarView
@onready var hud: RaceHud = $Hud/RaceHud


func _ready() -> void:
	track = Track.load_json(TRACK_PATH)
	print("Pista carregada: %s (%d segmentos)" % [track.track_name, track.segments.size()])


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_T:
		var manual := car.gearbox.mode == Gearbox.Mode.MANUAL
		car.gearbox.mode = Gearbox.Mode.AUTO if manual else Gearbox.Mode.MANUAL


func _physics_process(delta: float) -> void:
	var input := CarInput.from_actions("p1")
	car.update(delta, input, track, road.player_distance())
	var seg := track.find_segment(car.position + road.player_distance())
	sky_offset += SKY_SPEED * seg.curve * car.speed_percent()
	road.update_view(track, car.position, car.x, sky_offset)
	car_view.update_from(car, input.brake > 0.0, delta)
	hud.update_from(car, CarPhysics.DEFAULT_NITRO_CHARGES)
