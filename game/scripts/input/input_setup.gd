extends Node
## Registra as ações de controle em código (autoload `InputSetup`).
##
## Ações por jogador: `p1_accelerate`, `p1_brake`, `p1_left`, `p1_right`,
## `p1_nitro`, `p1_gear_up`, `p1_gear_down`. O jogador 2 entra no M3 (E5-02).

const DEADZONE := 0.2

## Teclado do jogador 1.
const P1_KEYS := {
	"accelerate": [KEY_UP, KEY_X],
	"brake": [KEY_DOWN, KEY_Z],
	"left": [KEY_LEFT],
	"right": [KEY_RIGHT],
	"nitro": [KEY_SPACE, KEY_C],
	"gear_up": [KEY_S],
	"gear_down": [KEY_A],
}

## Botões de controle (layout Xbox; equivalentes nos outros).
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


func _ready() -> void:
	register_player("p1", P1_KEYS, 0)


## Cria as ações de um jogador com o teclado dado e o controle [param pad].
static func register_player(prefix: String, keys: Dictionary, pad: int) -> void:
	for action in keys:
		var name := "%s_%s" % [prefix, action]
		if InputMap.has_action(name):
			InputMap.erase_action(name)
		InputMap.add_action(name, DEADZONE)
		for keycode in keys[action]:
			var key := InputEventKey.new()
			key.device = -1  # Qualquer teclado.
			key.physical_keycode = keycode
			InputMap.action_add_event(name, key)
		for button in PAD_BUTTONS.get(action, []):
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
