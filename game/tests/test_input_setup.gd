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
