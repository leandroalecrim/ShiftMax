class_name CarInput
extends RefCounted
## Comandos de um carro em um quadro. Pode vir do jogador ou da IA.

var accelerate := 0.0  ## 0 a 1
var brake := 0.0  ## 0 a 1
var steer := 0.0  ## -1 (esquerda) a 1 (direita)
var nitro := false  ## Verdadeiro só no quadro em que o botão foi apertado.
var gear_up := false  ## Idem, para o câmbio manual.
var gear_down := false


## Lê as ações de um jogador (ex.: prefixo "p1").
static func from_actions(prefix: String) -> CarInput:
	var input := CarInput.new()
	input.accelerate = Input.get_action_strength(prefix + "_accelerate")
	input.brake = Input.get_action_strength(prefix + "_brake")
	input.steer = Input.get_axis(prefix + "_left", prefix + "_right")
	input.nitro = Input.is_action_just_pressed(prefix + "_nitro")
	input.gear_up = Input.is_action_just_pressed(prefix + "_gear_up")
	input.gear_down = Input.is_action_just_pressed(prefix + "_gear_down")
	return input
