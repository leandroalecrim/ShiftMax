class_name Racer
extends RefCounted
## Um competidor: física do carro, voltas e resultado.
##
## Para o jogador, [member CarPhysics.position] é a posição da câmera e o carro
## fica [member offset] à frente; para a IA, [member offset] é 0.

var name := ""
var color := Color.WHITE
var is_player := false
var car := CarPhysics.new()
var ai: RivalAI  ## null para jogadores.
var offset := 0.0
var lap := 0  ## 0 = ainda atrás da linha de largada; 1 = primeira volta.
var finished := false
var finish_time := 0.0
var braking := false  ## Último comando de freio (luz de freio).
var _last_z := 0.0


## Posição do carro na pista (0 a comprimento).
func z(track_length: float) -> float:
	return fposmod(car.position + offset, track_length)


## Distância total percorrida desde a linha de largada (negativa no grid).
func distance(track_length: float) -> float:
	return (lap - 1) * track_length + z(track_length)


## Coloca o carro numa distância do grid (negativa = atrás da linha).
func place(dist: float, x: float, track_length: float) -> void:
	lap = 0 if dist < 0.0 else 1
	car.position = fposmod(dist - offset, track_length)
	car.x = x
	car.speed = 0.0
	_last_z = z(track_length)


## Atualiza a contagem de voltas depois que o carro se moveu.
## Retorna verdadeiro se cruzou a linha de chegada para a frente.
func track_laps(track_length: float) -> bool:
	var now := z(track_length)
	var crossed := false
	if _last_z - now > track_length / 2.0:
		lap += 1
		crossed = true
	elif now - _last_z > track_length / 2.0:
		lap -= 1  # Recuou sobre a linha (ex.: batida logo depois dela).
	_last_z = now
	return crossed
