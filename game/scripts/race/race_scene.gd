extends Node2D
## Corrida rápida para 1 ou 2 jogadores (tela dividida) contra rivais de IA.
##
## O número de jogadores vem de `InputSetup.player_count` (definido na tela de
## seleção). Start/Enter recomeça ao fim; Esc volta à seleção; T alterna o
## câmbio do jogador 1 e F3 mostra FPS e custo por quadro (atalhos de teste).

const TRACK_PATH := "res://data/tracks/teste.json"
const RIVALS_PATH := "res://data/rivals.json"
const FIELD_SIZE := 20
const SCREEN := Vector2i(320, 224)
const DIVIDER := 2
const DIVIDER_COLOR := Color("101010")
const PLAYER_COLORS: Array[Color] = [Color("1e9bd7"), Color("9be22d")]
const PLAYER_NAMES: Array[String] = ["Jogador 1", "Jogador 2"]
const MODE_SELECT := "res://scenes/mode_select.tscn"

var track: Track
var race: Race
var players: Array[Racer] = []
var views: Array[PlayerView] = []

## Tempo gasto por quadro (ms) na simulação e no desenho, para a E5-03.
var last_update_ms := 0.0
var _perf_label: Label


func _ready() -> void:
	track = Track.load_json(TRACK_PATH)
	start_race()


func start_race() -> void:
	for view in views:
		view.queue_free()
	views.clear()
	players.clear()
	for child in get_children():
		child.queue_free()

	var count: int = InputSetup.player_count
	race = Race.new(track)
	for i in count:
		players.append(race.add_player(PLAYER_NAMES[i], PLAYER_COLORS[i], 0.0))
	race.add_rivals_from_file(RIVALS_PATH, FIELD_SIZE - count, randi())

	var view_h := SCREEN.y if count == 1 else (SCREEN.y - DIVIDER) / 2
	for i in count:
		var view := PlayerView.new()
		add_child(view)
		view.setup(race, players[i], i + 1, Vector2i(SCREEN.x, view_h))
		view.position = Vector2(0, i * (view_h + DIVIDER))
		views.append(view)
	if count > 1:
		var divider := ColorRect.new()
		divider.color = DIVIDER_COLOR
		divider.position = Vector2(0, view_h)
		divider.size = Vector2(SCREEN.x, DIVIDER)
		add_child(divider)
	race.setup_grid()
	_perf_label = Label.new()
	_perf_label.add_theme_font_size_override("font_size", 8)
	_perf_label.position = Vector2(SCREEN.x / 2.0 - 30, 2)
	_perf_label.visible = false
	add_child(_perf_label)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_start") and race.state == Race.State.FINISHED:
		start_race()
	elif event.is_action_pressed("ui_cancel"):
		get_tree().change_scene_to_file(MODE_SELECT)
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		_perf_label.visible = not _perf_label.visible
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_T:
		var gearbox := players[0].car.gearbox
		var manual := gearbox.mode == Gearbox.Mode.MANUAL
		gearbox.mode = Gearbox.Mode.AUTO if manual else Gearbox.Mode.MANUAL


func _physics_process(delta: float) -> void:
	var started := Time.get_ticks_usec()
	var inputs := {}
	for i in players.size():
		inputs[players[i]] = CarInput.from_actions("p%d" % (i + 1))
	race.update(delta, inputs)
	for view in views:
		view.refresh(delta)
	last_update_ms = (Time.get_ticks_usec() - started) / 1000.0
	if _perf_label.visible:
		_perf_label.text = "%d FPS  %.1f ms" % [Engine.get_frames_per_second(), last_update_ms]
