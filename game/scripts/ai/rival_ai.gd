class_name RivalAI
extends RefCounted
## Piloto controlado pelo computador. Gera um [CarInput] por quadro.
##
## Escolhe uma faixa, compensa a força centrífuga, reduz antes de curvas
## fechadas (conforme [member skill]), desvia de carros mais lentos e usa nitro
## em retas (conforme [member aggression]).

const LANES: Array[float] = [-0.75, -0.25, 0.25, 0.75]  ## Centros das quatro faixas.
const LOOK_AHEAD_SEGMENTS := 12
const BRAKE_LOOK_AHEAD := 25
const STEER_GAIN := 2.5
const CORNER_MARGIN := 1.15  ## Quanto a IA aceita de curva além do limite.

var skill := 0.9
var aggression := 0.5
var target_x := 0.0
var _rng := RandomNumberGenerator.new()
var _lane_timer := 0.0


func _init(skill_value := 0.9, aggression_value := 0.5, seed_value := 0) -> void:
	skill = skill_value
	aggression = aggression_value
	_rng.seed = seed_value
	target_x = LANES[_rng.randi_range(0, LANES.size() - 1)]


## Decide os comandos deste quadro.
func think(me: Racer, others: Array, track: Track, dt: float) -> CarInput:
	var input := CarInput.new()
	var car := me.car
	var length := track.length()
	var my_z := me.z(length)
	var seg := track.find_segment(my_z)
	var p := car.speed_percent()

	_lane_timer -= dt
	_avoid_traffic(me, others, length)

	# Compensa a centrífuga e segue a faixa alvo.
	var steer: float = (
		p * seg.curve * CarPhysics.CENTRIFUGAL / car.current_grip()
		+ (target_x - car.x) * STEER_GAIN
	)
	input.steer = clampf(steer, -1.0, 1.0)

	# Velocidade alvo pela curva mais fechada à frente.
	var max_curve := 0.0
	for i in range(0, BRAKE_LOOK_AHEAD, 3):
		var ahead := track.find_segment(my_z + i * Track.SEGMENT_LENGTH)
		max_curve = maxf(max_curve, absf(ahead.curve))
	var target_p := 1.0
	if max_curve > 0.01:
		target_p = minf(
			1.0,
			(
				CORNER_MARGIN
				* (0.75 + 0.25 * skill)
				/ (max_curve * CarPhysics.CENTRIFUGAL / car.current_grip())
			)
		)
	target_p *= car.power
	if p > target_p + 0.05:
		input.brake = clampf((p - target_p) * 4.0, 0.2, 1.0)
	elif p > target_p:
		input.accelerate = 0.0
	else:
		input.accelerate = 1.0

	# Nitro em reta, com chance pela agressividade.
	if max_curve < 0.5 and p > 0.6 and car.nitro_charges > 0 and not car.is_nitro_active():
		input.nitro = _rng.randf() < aggression * dt * 0.3
	return input


func _avoid_traffic(me: Racer, others: Array, length: float) -> void:
	var my_dist := me.distance(length)
	var blocked := false
	for other in others:
		if other == me:
			continue
		var gap: float = other.distance(length) - my_dist
		if gap <= 0.0 or gap > LOOK_AHEAD_SEGMENTS * Track.SEGMENT_LENGTH:
			continue
		if (
			absf(other.car.x - target_x) < CarPhysics.CAR_WIDTH * 1.4
			and other.car.speed < me.car.speed
		):
			blocked = true
			break
	if not blocked or _lane_timer > 0.0:
		return
	_lane_timer = 0.8
	var best := target_x
	var best_space := -1.0
	for lane in LANES:
		var space := _free_space(me, others, lane, length)
		if space > best_space:
			best_space = space
			best = lane
	target_x = best


## Distância até o próximo carro à frente na faixa [param lane].
func _free_space(me: Racer, others: Array, lane: float, length: float) -> float:
	var my_dist := me.distance(length)
	var space := LOOK_AHEAD_SEGMENTS * Track.SEGMENT_LENGTH * 2.0
	for other in others:
		if other == me:
			continue
		var gap: float = other.distance(length) - my_dist
		if (
			gap > -Track.SEGMENT_LENGTH * 2.0
			and absf(other.car.x - lane) < CarPhysics.CAR_WIDTH * 1.4
		):
			space = minf(space, maxf(gap, 0.0))
	return space
