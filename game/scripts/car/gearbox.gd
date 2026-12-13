class_name Gearbox
extends RefCounted
## Câmbio de 5 marchas, automático ou manual.
##
## Cada marcha tem uma velocidade máxima (fração da velocidade máxima do carro)
## e um multiplicador de aceleração. Durante a troca o motor não acelera; o
## automático demora mais para trocar, por isso o manual bem usado é mais rápido.

enum Mode { AUTO, MANUAL }

const GEAR_TOP: Array[float] = [0.3, 0.5, 0.68, 0.85, 1.0]
## A curva de aceleração já vem do motor (CarPhysics._accel); marchas não mudam.
const GEAR_ACCEL: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.0]
const SHIFT_TIME_AUTO := 0.3
const SHIFT_TIME_MANUAL := 0.1
const AUTO_UP_AT := 0.97  ## Fração da máxima da marcha em que o automático sobe.
const AUTO_DOWN_AT := 0.85  ## Fração da máxima da marcha anterior em que desce.
const LUGGING_AT := 0.7  ## Abaixo disso (da marcha anterior) o motor "afoga".
const LUGGING_FACTOR := 0.5

var mode := Mode.AUTO
var gear := 1
var shift_timer := 0.0


func gear_count() -> int:
	return GEAR_TOP.size()


func is_shifting() -> bool:
	return shift_timer > 0.0


## Velocidade máxima na marcha atual, dado o [param top_speed] do carro.
func gear_top_speed(top_speed: float) -> float:
	return GEAR_TOP[gear - 1] * top_speed


## Multiplicador de aceleração para a marcha atual (0 durante a troca).
func accel_factor(speed: float, top_speed: float) -> float:
	if is_shifting():
		return 0.0
	var factor := GEAR_ACCEL[gear - 1]
	if gear > 1 and speed < GEAR_TOP[gear - 2] * top_speed * LUGGING_AT:
		factor *= LUGGING_FACTOR
	return factor


## Rotação normalizada (0 a 1) para o conta-giros.
func rpm(speed: float, top_speed: float) -> float:
	return clampf(speed / gear_top_speed(top_speed), 0.12, 1.0)


## Processa trocas. No manual usa [param up]/[param down] (apertados neste
## quadro); no automático decide pela velocidade.
func update(dt: float, speed: float, top_speed: float, up: bool, down: bool) -> void:
	shift_timer = maxf(shift_timer - dt, 0.0)
	if is_shifting():
		return
	if mode == Mode.MANUAL:
		if up:
			_shift(1, SHIFT_TIME_MANUAL)
		elif down:
			_shift(-1, SHIFT_TIME_MANUAL)
		return
	if gear < gear_count() and speed >= gear_top_speed(top_speed) * AUTO_UP_AT:
		_shift(1, SHIFT_TIME_AUTO)
	elif gear > 1 and speed < GEAR_TOP[gear - 2] * top_speed * AUTO_DOWN_AT:
		_shift(-1, SHIFT_TIME_AUTO)


func _shift(direction: int, time: float) -> void:
	var new_gear := clampi(gear + direction, 1, gear_count())
	if new_gear != gear:
		gear = new_gear
		shift_timer = time
