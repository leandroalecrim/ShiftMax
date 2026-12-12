extends Node
## Autoload `Settings`: opções do jogador, salvas em `user://settings.json`.

const PATH := "user://settings.json"
const BUSES: Array[String] = ["Music", "SFX"]

var music_volume := 0.7  ## 0 a 1.
var sfx_volume := 0.8
var manual_gearbox: Array[bool] = [false, false]  ## Por jogador.
var rumble := true
var fullscreen := false


func _ready() -> void:
	_ensure_buses()
	load_settings()
	apply()


func load_settings() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if typeof(data) == TYPE_DICTIONARY:
		from_dict(data)


func from_dict(d: Dictionary) -> void:
	music_volume = clampf(float(d.get("music_volume", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(d.get("sfx_volume", sfx_volume)), 0.0, 1.0)
	var gears: Array = d.get("manual_gearbox", [])
	for i in mini(gears.size(), manual_gearbox.size()):
		manual_gearbox[i] = bool(gears[i])
	rumble = bool(d.get("rumble", rumble))
	fullscreen = bool(d.get("fullscreen", fullscreen))


func to_dict() -> Dictionary:
	return {
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"manual_gearbox": manual_gearbox.duplicate(),
		"rumble": rumble,
		"fullscreen": fullscreen,
	}


func save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(to_dict(), "\t"))


## Aplica volume, vibração e tela cheia.
func apply() -> void:
	_set_bus_volume("Music", music_volume)
	_set_bus_volume("SFX", sfx_volume)
	InputSetup.rumble_enabled = rumble
	if DisplayServer.get_name() == "headless":
		return
	var mode := (
		DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	)
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


func gearbox_mode(player: int) -> Gearbox.Mode:
	var manual: bool = manual_gearbox[clampi(player - 1, 0, manual_gearbox.size() - 1)]
	return Gearbox.Mode.MANUAL if manual else Gearbox.Mode.AUTO


func _ensure_buses() -> void:
	for bus_name in BUSES:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")


func _set_bus_volume(bus_name: String, value: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(value, 0.0001)))
		AudioServer.set_bus_mute(idx, value <= 0.0)
