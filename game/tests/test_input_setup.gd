extends TestCase

const InputSetupScript := preload("res://scripts/input/input_setup.gd")


func test_one_player_takes_first_pad() -> void:
	var pads := InputSetupScript.assign_pads([3, 1], 1)
	assert_eq(pads[1], 1, "menor id primeiro")
	assert_eq(pads[2], -1)


func test_two_players_two_pads() -> void:
	var pads := InputSetupScript.assign_pads([0, 1], 2)
	assert_eq(pads[1], 0)
	assert_eq(pads[2], 1)


func test_two_players_one_pad_goes_to_player_two() -> void:
	var pads := InputSetupScript.assign_pads([0], 2)
	assert_eq(pads[1], -1, "jogador 1 fica nas setas")
	assert_eq(pads[2], 0)


func test_no_pads() -> void:
	var pads := InputSetupScript.assign_pads([], 2)
	assert_eq(pads[1], -1)
	assert_eq(pads[2], -1)


func test_family_detection() -> void:
	var fam = InputSetupScript.PadFamily
	assert_eq(InputSetupScript.family_from_name("Xbox Series Controller"), fam.XBOX)
	assert_eq(InputSetupScript.family_from_name("XInput Gamepad (GLFW)"), fam.XBOX)
	assert_eq(InputSetupScript.family_from_name("PS5 Controller"), fam.PLAYSTATION)
	assert_eq(InputSetupScript.family_from_name("DualSense Wireless Controller"), fam.PLAYSTATION)
	assert_eq(InputSetupScript.family_from_name("Sony Interactive PS4"), fam.PLAYSTATION)
	assert_eq(InputSetupScript.family_from_name("Nintendo Switch Pro Controller"), fam.NINTENDO)
	assert_eq(InputSetupScript.family_from_name("8BitDo SN30"), fam.GENERIC)
	assert_eq(InputSetupScript.family_from_name(""), fam.NONE)


func test_player_actions_are_separate() -> void:
	InputSetupScript.register_player(1, -1)
	InputSetupScript.register_player(2, 0)
	assert_true(InputMap.has_action("p1_accelerate"))
	assert_true(InputMap.has_action("p2_nitro"))
	var p2_events := InputMap.action_get_events("p2_accelerate")
	var has_pad := p2_events.any(func(e): return e is InputEventJoypadButton and e.device == 0)
	assert_true(has_pad, "jogador 2 deve ter o controle 0")
	var p1_events := InputMap.action_get_events("p1_accelerate")
	assert_true(not p1_events.any(func(e): return e is InputEventJoypadButton), "p1 sem controle")


func test_custom_key_and_button_replace_defaults() -> void:
	InputSetupScript.register_player(1, 0, {"nitro": KEY_N}, {"nitro": JOY_BUTTON_Y})
	var events := InputMap.action_get_events("p1_nitro")
	var keys := events.filter(func(e): return e is InputEventKey)
	var buttons := events.filter(func(e): return e is InputEventJoypadButton)
	assert_eq(keys.size(), 1, "só a tecla nova")
	assert_eq(keys[0].physical_keycode, KEY_N)
	assert_eq(buttons.size(), 1, "só o botão novo")
	assert_eq(buttons[0].button_index, JOY_BUTTON_Y)
	# Ações sem troca continuam com o padrão, inclusive os analógicos.
	var accel := InputMap.action_get_events("p1_accelerate")
	assert_true(accel.any(func(e): return e is InputEventJoypadMotion), "gatilho continua")
	InputSetupScript.register_player(1, -1)


func test_button_labels_follow_family() -> void:
	var fam := InputSetupScript.PadFamily
	assert_eq(InputSetupScript.pad_button_label(fam.PLAYSTATION, JOY_BUTTON_A), "✕")
	assert_eq(InputSetupScript.pad_button_label(fam.XBOX, JOY_BUTTON_Y), "Y")
	assert_eq(InputSetupScript.pad_button_label(fam.XBOX, 40), "Botão 40")
	assert_eq(InputSetupScript.keycode_label(KEY_UP), "↑")
