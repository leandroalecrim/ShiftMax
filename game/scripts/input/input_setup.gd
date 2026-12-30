extends Node
## Registra as ações de controle de cada jogador (autoload `InputSetup`).
##
## Ações: `pN_accelerate`, `pN_brake`, `pN_left`, `pN_right`, `pN_nitro`,
## `pN_gear_up`, `pN_gear_down` (N = 1 ou 2), mais `ui_start` para menus.
##
## Controles de Xbox, PlayStation e outros usam o mapeamento padrão do Godot
## (SDL): o botão de baixo (A / ✕) acelera, o da esquerda (X / □) freia e o da
## direita (B / ○) usa nitro. Os controles são distribuídos pela ordem de
## conexão e redistribuídos quando um controle entra ou sai.

signal devices_changed

enum PadFamily { NONE, XBOX, PLAYSTATION, NINTENDO, GENERIC }

const DEADZONE := 0.2
const MAX_PLAYERS := 2

## Teclas por jogador: código físico ou [código, lado] para Shift/Ctrl.
const KEYS := {
	1:
	{
		"accelerate": [KEY_UP],
		"brake": [KEY_DOWN],
		"left": [KEY_LEFT],
		"right": [KEY_RIGHT],
		"nitro": [KEY_SPACE, [KEY_SHIFT, KEY_LOCATION_RIGHT]],
		"gear_up": [KEY_PERIOD],
		"gear_down": [KEY_COMMA],
	},
	2:
	{
		"accelerate": [KEY_W],
		"brake": [KEY_S],
		"left": [KEY_A],
		"right": [KEY_D],
		"nitro": [[KEY_SHIFT, KEY_LOCATION_LEFT]],
		"gear_up": [KEY_E],
		"gear_down": [KEY_Q],
	},
}

const PAD_BUTTONS := {
	"accelerate": [JOY_BUTTON_A],
	"brake": [JOY_BUTTON_X],
	"left": [JOY_BUTTON_DPAD_LEFT],
	"right": [JOY_BUTTON_DPAD_RIGHT],
	"nitro": [JOY_BUTTON_B],
	"gear_up": [JOY_BUTTON_RIGHT_SHOULDER],
	"gear_down": [JOY_BUTTON_LEFT_SHOULDER],
}

## Eixos analógicos: [eixo, direção].
const PAD_AXES := {
	"accelerate": [[JOY_AXIS_TRIGGER_RIGHT, 1.0]],
	"brake": [[JOY_AXIS_TRIGGER_LEFT, 1.0]],
	"left": [[JOY_AXIS_LEFT_X, -1.0]],
	"right": [[JOY_AXIS_LEFT_X, 1.0]],
}

## Nome de cada botão por família, para as telas de ajuda.
const BUTTON_NAMES := {
	PadFamily.XBOX:
	{
		"accelerate": "A / RT",
		"brake": "X / LT",
		"nitro": "B",
		"gear_up": "RB",
		"gear_down": "LB",
		"start": "Menu",
	},
	PadFamily.PLAYSTATION:
	{
		"accelerate": "✕ / R2",
		"brake": "□ / L2",
		"nitro": "○",
		"gear_up": "R1",
		"gear_down": "L1",
		"start": "Options",
	},
	PadFamily.NINTENDO:
	{
		"accelerate": "B / ZR",
		"brake": "Y / ZL",
		"nitro": "A",
		"gear_up": "R",
		"gear_down": "L",
		"start": "+",
	},
}

## Botões pelo índice do Godot (SDL), por família. Índices fora da lista
## aparecem como "Botão N".
const BUTTON_LABELS := {
	PadFamily.XBOX:
	["A", "B", "X", "Y", "View", "Xbox", "Menu", "LS", "RS", "LB", "RB", "↑", "↓", "←", "→"],
	PadFamily.PLAYSTATION:
	["✕", "○", "□", "△", "Share", "PS", "Options", "L3", "R3", "L1", "R1", "↑", "↓", "←", "→"],
	PadFamily.NINTENDO:
	["B", "A", "Y", "X", "-", "Home", "+", "LS", "RS", "L", "R", "↑", "↓", "←", "→"],
}
## Ações que o jogador pode reconfigurar, na ordem da tela de controles.
const ACTIONS: Array[String] = [
	"accelerate", "brake", "left", "right", "nitro", "gear_up", "gear_down"
]

## WASD também navega nos menus do campeonato (setas já vêm em ui_*).
const WASD := {
	KEY_W: Vector2i.UP, KEY_S: Vector2i.DOWN, KEY_A: Vector2i.LEFT, KEY_D: Vector2i.RIGHT
}

var rumble_enabled := true  ## Opção de vibração (autoload Settings).
## Teclas e botões trocados pelo jogador: {jogador: {ação: código}}.
## Tecla = physical_keycode; botão = índice do botão do controle.
var key_overrides := {1: {}, 2: {}}
var pad_overrides := {1: {}, 2: {}}
var player_count := 1
## Controle de cada jogador (-1 = só teclado).
var pads := {1: -1, 2: -1}


func _ready() -> void:
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	_register_ui_start()
	configure(player_count)


## Distribui os controles entre [param count] jogadores e recria as ações.
func configure(count: int) -> void:
	player_count = clampi(count, 1, MAX_PLAYERS)
	pads = assign_pads(Input.get_connected_joypads(), player_count)
	for player in KEYS:
		register_player(
			player,
			pads.get(player, -1),
			key_overrides.get(player, {}),
			pad_overrides.get(player, {})
		)
	devices_changed.emit()


## Regra de distribuição: um controle por jogador, na ordem de conexão.
## Com 2 jogadores e só 1 controle, ele fica com o jogador 2 (o jogador 1
## usa as setas, perto do teclado).
static func assign_pads(connected: Array, count: int) -> Dictionary:
	var result := {1: -1, 2: -1}
	var available := connected.duplicate()
	available.sort()
	if count >= 2 and available.size() == 1:
		result[2] = available[0]
		return result
	for player in range(1, count + 1):
		if available.is_empty():
			break
		result[player] = available.pop_front()
	return result


## Família do controle a partir do nome informado pelo sistema.
static func family_from_name(joy_name: String) -> PadFamily:
	var n := joy_name.to_lower()
	if n.is_empty():
		return PadFamily.NONE
	for word in ["playstation", "dualsense", "dualshock", "ps3", "ps4", "ps5", "sony"]:
		if word in n:
			return PadFamily.PLAYSTATION
	for word in ["xbox", "xinput", "x-box", "microsoft"]:
		if word in n:
			return PadFamily.XBOX
	for word in ["nintendo", "switch", "joy-con", "pro controller"]:
		if word in n:
			return PadFamily.NINTENDO
	return PadFamily.GENERIC


## Família do controle do jogador [param player].
func pad_family(player: int) -> PadFamily:
	var device: int = pads.get(player, -1)
	if device < 0:
		return PadFamily.NONE
	return family_from_name(Input.get_joy_name(device))


## Texto curto do dispositivo do jogador, ex.: "Controle PlayStation".
func device_label(player: int) -> String:
	match pad_family(player):
		PadFamily.XBOX:
			return Lang.t("Controle Xbox")
		PadFamily.PLAYSTATION:
			return Lang.t("Controle PlayStation")
		PadFamily.NINTENDO:
			return Lang.t("Controle Nintendo")
		PadFamily.GENERIC:
			return Lang.t("Controle")
	return Lang.t("Teclado")


## Nome do botão da ação para o jogador, conforme o controle dele.
func button_name(player: int, action: String) -> String:
	var family := pad_family(player)
	if family == PadFamily.NONE:
		return ""
	var custom: Dictionary = pad_overrides.get(player, {})
	if custom.has(action):
		return pad_button_label(family, int(custom[action]))
	var names: Dictionary = BUTTON_NAMES.get(family, BUTTON_NAMES[PadFamily.XBOX])
	return names.get(action, "")


## Nome de um botão do controle (índice do Godot) para a família.
static func pad_button_label(family: PadFamily, index: int) -> String:
	var labels: Array = BUTTON_LABELS.get(family, BUTTON_LABELS[PadFamily.XBOX])
	if index >= 0 and index < labels.size():
		return labels[index]
	return Lang.t("Botão %d") % index


## Texto da tecla da ação no teclado do jogador (a trocada ou a padrão).
func key_label(player: int, action: String) -> String:
	var custom: Dictionary = key_overrides.get(player, {})
	if custom.has(action):
		return keycode_label(int(custom[action]))
	var specs: Array = KEYS[player][action]
	var names := []
	for spec in specs:
		var code: int = spec[0] if spec is Array else spec
		var label := keycode_label(code)
		if spec is Array:
			label += Lang.t(" dir.") if spec[1] == KEY_LOCATION_RIGHT else Lang.t(" esq.")
		names.append(label)
	return " / ".join(names)


static func keycode_label(code: int) -> String:
	var names := {
		KEY_UP: "↑",
		KEY_DOWN: "↓",
		KEY_LEFT: "←",
		KEY_RIGHT: "→",
		KEY_SPACE: Lang.t("Espaço"),
		KEY_SHIFT: "Shift",
		KEY_CTRL: "Ctrl",
		KEY_ENTER: "Enter",
		KEY_PERIOD: ".",
		KEY_COMMA: ",",
	}
	if names.has(code):
		return names[code]
	return OS.get_keycode_string(code)


## Nome do botão da ação no controle do jogador, mesmo sem controle conectado.
func pad_label(player: int, action: String) -> String:
	var family := pad_family(player)
	if family == PadFamily.NONE:
		family = PadFamily.XBOX
	var custom: Dictionary = pad_overrides.get(player, {})
	if custom.has(action):
		return pad_button_label(family, int(custom[action]))
	var buttons: Array = PAD_BUTTONS.get(action, [])
	var label := pad_button_label(family, buttons[0]) if not buttons.is_empty() else ""
	if PAD_AXES.has(action):
		label += Lang.t(" / analógico") if action in ["left", "right"] else Lang.t(" / gatilho")
	return label


## Direção de W/A/S/D num aperto de tecla (ZERO para o resto).
func wasd(event: InputEvent) -> Vector2i:
	if event is InputEventKey and event.pressed and not event.echo:
		return WASD.get(event.physical_keycode, Vector2i.ZERO)
	return Vector2i.ZERO


## Vibra o controle do jogador, se houver.
func rumble(player: int, strength: float, duration: float) -> void:
	var device: int = pads.get(player, -1)
	if device >= 0 and rumble_enabled:
		Input.start_joy_vibration(device, strength * 0.6, strength, duration)


## Cria as ações do jogador [param player] com o teclado dele e o controle
## [param pad] (-1 = nenhum). [param keys_custom] e [param pad_custom] trocam a
## tecla e o botão padrão de cada ação (os analógicos continuam valendo).
static func register_player(player: int, pad: int, keys_custom := {}, pad_custom := {}) -> void:
	var keys: Dictionary = KEYS[player]
	for action in keys:
		var name := "p%d_%s" % [player, action]
		if InputMap.has_action(name):
			InputMap.erase_action(name)
		InputMap.add_action(name, DEADZONE)
		var key_specs: Array = (
			[int(keys_custom[action])] if keys_custom.has(action) else keys[action]
		)
		for key_spec in key_specs:
			InputMap.action_add_event(name, _key_event(key_spec))
		if pad < 0:
			continue
		var buttons: Array = (
			[int(pad_custom[action])] if pad_custom.has(action) else PAD_BUTTONS.get(action, [])
		)
		for button in buttons:
			var ev := InputEventJoypadButton.new()
			ev.device = pad
			ev.button_index = button
			InputMap.action_add_event(name, ev)
		for axis in PAD_AXES.get(action, []):
			var motion := InputEventJoypadMotion.new()
			motion.device = pad
			motion.axis = axis[0]
			motion.axis_value = axis[1]
			InputMap.action_add_event(name, motion)


static func _key_event(spec: Variant) -> InputEventKey:
	var key := InputEventKey.new()
	key.device = -1  # Qualquer teclado.
	if spec is Array:
		key.physical_keycode = spec[0]
		key.location = spec[1]
	else:
		key.physical_keycode = spec
	return key


## Enter, Espaço ou Start/Options de qualquer controle.
func _register_ui_start() -> void:
	if InputMap.has_action("ui_start"):
		InputMap.erase_action("ui_start")
	InputMap.add_action("ui_start")
	for code in [KEY_ENTER, KEY_KP_ENTER]:
		InputMap.action_add_event("ui_start", _key_event(code))
	var start := InputEventJoypadButton.new()
	start.device = -1
	start.button_index = JOY_BUTTON_START
	InputMap.action_add_event("ui_start", start)


func _on_joy_connection_changed(_device: int, _connected: bool) -> void:
	configure(player_count)
