extends Node2D
## Corrida rápida (M2): o jogador contra 19 rivais na pista de teste.
##
## Ao terminar, Enter reinicia. T alterna o câmbio (atalho de teste).

const TRACK_PATH := "res://data/tracks/teste.json"
const RIVALS_PATH := "res://data/rivals.json"
const RIVAL_COUNT := 19
const SKY_SPEED := 0.001

var track: Track
var race: Race
var player: Racer
var sky_offset := 0.0

@onready var road: RoadRenderer = $Road
@onready var car_view: CarView = $CarView
@onready var hud: RaceHud = $Hud/RaceHud
@onready var overlay: RaceOverlay = $Hud/RaceOverlay
@onready var mini_map: MiniMap = $Hud/MiniMap


func _ready() -> void:
	track = Track.load_json(TRACK_PATH)
	mini_map.set_track(track)
	start_race()


func start_race() -> void:
	race = Race.new(track)
	player = race.add_player("Você", CarView.PLAYER_COLOR, road.player_distance())
	race.add_rivals_from_file(RIVALS_PATH, RIVAL_COUNT, randi())
	race.setup_grid()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_T:
		var manual := player.car.gearbox.mode == Gearbox.Mode.MANUAL
		player.car.gearbox.mode = Gearbox.Mode.AUTO if manual else Gearbox.Mode.MANUAL
	elif event.keycode == KEY_ENTER and race.state == Race.State.FINISHED:
		start_race()


func _physics_process(delta: float) -> void:
	var input := CarInput.from_actions("p1")
	race.update(delta, {player: input})
	var car := player.car
	var seg := track.find_segment(car.position + player.offset)
	sky_offset += SKY_SPEED * seg.curve * car.speed_percent()
	road.update_view(track, car.position, car.x, sky_offset, _visible_cars())
	car_view.update_from(car, player.braking, delta)
	hud.update_from(car, CarPhysics.DEFAULT_NITRO_CHARGES)
	overlay.update_from(race, player)
	var length := track.length()
	mini_map.update_cars(race.racers.map(func(r): return {"z": r.z(length), "player": r.is_player}))


func _visible_cars() -> Array:
	var cars := []
	var length := track.length()
	for r in race.racers:
		if r == player:
			continue
		(
			cars
			. append(
				{
					"z": r.z(length),
					"x": r.car.x,
					"color": r.color,
					"braking": r.braking,
					"lean": r.car.steer,
				}
			)
		)
	return cars
