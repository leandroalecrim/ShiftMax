extends Node
## Autoload `Settings`: opções do jogador, salvas em `user://settings.json`.

const PATH := "user://settings.json"
const BUSES: Array[String] = ["Music", "SFX"]

var language := "pt"  ## Idioma dos textos (veja [Lang]).
var player_name := ""  ## Último nome informado, sugerido na campanha seguinte.
var music_volume := 0.7  ## 0 a 1.
var sfx_volume := 0.8
var manual_gearbox: Array[bool] = [false, false]  ## Por jogador.
var rumble := true
var fullscreen := false
## Efeitos de tela: 0 desligado, 1 suave, 2 CRT, 3 16 bits, 4 16 bits + CRT
## (veja [code]ScreenFx[/code]).
var screen_fx := 0
## Formato da tela: 0 automático, 1 4:3 clássico, 2 16:9 (veja [code]Display[/code]).
var screen_format := 0
var high_detail := true  ## Corrida em definição alta (veja [code]Display[/code]).
## Teclas e botões trocados: {"1": {ação: código}, "2": {...}}.
var key_bindings := {"1": {}, "2": {}}
var pad_bindings := {"1": {}, "2": {}}


func _ready() -> void:
	PixelFont.install()
	_ensure_buses()
	language = Lang.system_code()
	load_settings()
	apply()


func load_settings() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if typeof(data) == TYPE_DICTIONARY:
		from_dict(data)


func from_dict(d: Dictionary) -> void:
	var code := String(d.get("language", language))
	language = code if Lang.NAMES.has(code) else language
	player_name = String(d.get("player_name", player_name))
	music_volume = clampf(float(d.get("music_volume", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(d.get("sfx_volume", sfx_volume)), 0.0, 1.0)
	var gears: Array = d.get("manual_gearbox", [])
	for i in mini(gears.size(), manual_gearbox.size()):
		manual_gearbox[i] = bool(gears[i])
	rumble = bool(d.get("rumble", rumble))
	fullscreen = bool(d.get("fullscreen", fullscreen))
	screen_fx = clampi(int(d.get("screen_fx", screen_fx)), 0, ScreenFx.NAMES.size() - 1)
	screen_format = clampi(int(d.get("screen_format", screen_format)), 0, 2)
	high_detail = bool(d.get("high_detail", high_detail))
	key_bindings = _bindings(d.get("key_bindings", {}))
	pad_bindings = _bindings(d.get("pad_bindings", {}))


static func _bindings(raw: Variant) -> Dictionary:
	var out := {"1": {}, "2": {}}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	for player in out:
		var actions: Variant = raw.get(player, {})
		if typeof(actions) != TYPE_DICTIONARY:
			continue
		for action in actions:
			out[player][action] = int(actions[action])
	return out


func to_dict() -> Dictionary:
	return {
		"language": language,
		"player_name": player_name,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"manual_gearbox": manual_gearbox.duplicate(),
		"rumble": rumble,
		"fullscreen": fullscreen,
		"screen_fx": screen_fx,
		"screen_format": screen_format,
		"high_detail": high_detail,
		"key_bindings": key_bindings.duplicate(true),
		"pad_bindings": pad_bindings.duplicate(true),
	}


## Troca a tecla ([param is_pad] falso) ou o botão de uma ação.
func bind(player: int, action: String, code: int, is_pad: bool) -> void:
	var table := pad_bindings if is_pad else key_bindings
	table[str(player)][action] = code
	apply()


func reset_bindings(player: int) -> void:
	key_bindings[str(player)] = {}
	pad_bindings[str(player)] = {}
	apply()


func save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(to_dict(), "\t"))


## Aplica idioma, volume, vibração e tela cheia.
func apply() -> void:
	Lang.code = language
	Display.set_page_language(language)
	_set_bus_volume("Music", music_volume)
	_set_bus_volume("SFX", sfx_volume)
	InputSetup.rumble_enabled = rumble
	for player in [1, 2]:
		InputSetup.key_overrides[player] = key_bindings[str(player)].duplicate()
		InputSetup.pad_overrides[player] = pad_bindings[str(player)].duplicate()
	InputSetup.configure(InputSetup.player_count)
	ScreenFx.set_mode(screen_fx)
	Display.high_detail = high_detail
	Display.set_mode(screen_format)
	if DisplayServer.get_name() == "headless" or Display.page_fullscreen():
		return
	var mode := window_mode(fullscreen, always_fullscreen())
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


## No app de Android a tela cheia não é opção: sem ela o sistema mostra os
## botões dele ao lado do jogo, e um toque fora do lugar sai da corrida. Na web
## do celular também não: sem ela o navegador não mantém a tela deitada.
static func always_fullscreen() -> bool:
	return OS.has_feature("android") or Display.page_fullscreen()


static func window_mode(wanted: bool, always: bool) -> DisplayServer.WindowMode:
	if wanted or always:
		return DisplayServer.WINDOW_MODE_FULLSCREEN
	return DisplayServer.WINDOW_MODE_WINDOWED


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
