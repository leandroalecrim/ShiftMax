class_name RivalAI
extends RefCounted
## Piloto controlado pelo computador. Gera um [CarInput] por quadro.
##
## Movimento lateral inspirado na referência (dump da RAM do jogo original):
## os rivais não "pulam" de faixa; eles deslizam devagar de um lado para o
## outro com velocidade lateral quase constante, viram ao chegar perto da
## borda e às vezes mudam de lado no meio da pista (de preferência na direção
## do jogador que vem logo atrás, conforme [member block]). Aqui a
## velocidade lateral ainda acelera e desacelera suavemente nas viradas.
##
## Quando um carro mais lento fecha o caminho, a IA escolhe a faixa mais livre
## ([member target_x]) e vai até ela; se não houver espaço, tira o pé.
## Também compensa a força centrífuga e reduz antes de curvas fechadas
## (conforme [member skill]) e usa nitro em retas.

const LANES: Array[float] = [-0.75, -0.25, 0.25, 0.75]  ## Centros das quatro faixas.
const LOOK_AHEAD_SEGMENTS := 12
const BRAKE_LOOK_AHEAD := 25
const CORNER_MARGIN := 1.0  ## Quanto a IA aceita de curva além do limite.

const EDGE := 0.68  ## Até onde o ziguezague vai antes de virar (meias larguras).
const WEAVE_SLOW := 0.15  ## Velocidade lateral do ziguezague (meias larguras/s).
const WEAVE_FAST := 0.30
const LATERAL_ACCEL := 0.9  ## Meias larguras/s²: viradas sem tranco.
const DODGE_SPEED := 0.75  ## Velocidade lateral máxima ao desviar de um carro.
const DODGE_GAIN := 2.0
const STEER_LEAD := 0.27  ## Segundos à frente para compensar a curva (atraso do volante).
const TRACK_GAIN := 2.5  ## Correção do volante para o carro seguir a trajetória planejada.
const HOLD_TIME := 1.2  ## Segundos na faixa escolhida antes de voltar ao ziguezague.
const START_HOLD := 2.5  ## Segundos na coluna do grid depois da largada.
const TURN_MIN := 2.5  ## Intervalo (s) entre chances de mudar de lado no meio da pista.
const TURN_MAX := 6.0
const PLAYER_RANGE := 30  ## Segmentos: jogador "logo atrás".
const HAZARD_LOOK_AHEAD := 50  ## Segmentos: vê o obstáculo da pista a tempo de desviar.
const HAZARD_HOLD := 0.2  ## Segundos na faixa livre depois de passar.
const FOLLOW_GAP := 4  ## Segmentos: tão perto que precisa tirar o pé se não puder desviar.

var skill := 0.9
var aggression := 0.5  ## Vontade de usar nitro.
var block := 0.5  ## Vontade de fechar a porta (o padrão é [member aggression]).
var target_x := 0.0  ## Faixa a seguir enquanto não está ziguezagueando.
var weave := true  ## Falso: só segue [member target_x] (piloto automático do jogador).
var weave_speed := WEAVE_SLOW
var _rng := RandomNumberGenerator.new()
var _lane_timer := 0.0
var _hold := START_HOLD
var _dir := 1.0
var _vx := 0.0  ## Velocidade lateral desejada, suavizada.
var _path_x := NAN  ## Posição lateral planejada (desliza com [member _vx]); o carro a segue.
var _turn_timer := 0.0
var _room := 0.8  ## Até onde vai para os lados.
var _lift := false
var _obstacle := {}  ## Obstáculo da pista de que está desviando (veja [RoadHazard]).


func _init(skill_value := 0.9, aggression_value := 0.5, seed_value := 0) -> void:
	skill = skill_value
	aggression = aggression_value
	block = aggression_value
	_rng.seed = seed_value
	target_x = LANES[_rng.randi_range(0, LANES.size() - 1)]
	_dir = -1.0 if _rng.randf() < 0.5 else 1.0
	weave_speed = lerpf(WEAVE_SLOW, WEAVE_FAST, _rng.randf())
	_turn_timer = _rng.randf_range(TURN_MIN, TURN_MAX)


## Decide os comandos deste quadro.
func think(me: Racer, others: Array, track: Track, dt: float) -> CarInput:
	var input := CarInput.new()
	var car := me.car
	var length := track.length()
	var my_z := me.z(length)
	var p := car.speed_percent()

	if is_nan(_path_x):
		_path_x = car.x
	_lane_timer -= dt
	_hold -= dt
	_lift = false
	_avoid_traffic(me, others, length)
	_avoid_hazards(track, my_z)
	if weave and _hold <= 0.0:
		_update_weave(me, others, length, dt)

	# Velocidade lateral desejada, alcançada aos poucos (sem trancos).
	var want: float
	if weave and _hold <= 0.0:
		want = _dir * weave_speed
	else:
		want = clampf((target_x - _path_x) * DODGE_GAIN, -DODGE_SPEED, DODGE_SPEED)
	_vx = move_toward(_vx, want, LATERAL_ACCEL * dt)
	# Rua alagada: procura o meio, que é mais alto.
	var wet := RoadFlood.reach(track, track.find_segment(my_z + car.speed))
	_room = move_toward(_room, lerpf(0.8, 0.3, wet), dt)
	_path_x = clampf(_path_x + _vx * dt, -_room, _room)

	# Converte em volante: compensa a centrífuga, pede a velocidade lateral e
	# corrige o desvio da trajetória planejada (batidas, curvas).
	var lateral_rate := CarPhysics.STEER_RATE * maxf(p, 0.15)
	# O volante leva um tempo para virar: olha a curva um pouco à frente.
	var lead := track.find_segment(my_z + car.speed * STEER_LEAD)
	var steer: float = (
		p * lead.curve * CarPhysics.CENTRIFUGAL / car.current_grip()
		+ _vx / lateral_rate
		+ (_path_x - car.x) * TRACK_GAIN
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
	if target_p >= 1.0:
		# Sem curva à frente, aproveita o embalo da descida.
		target_p = maxf(1.0, CarPhysics.hill_factor(track.slope_at(my_z)))
	target_p *= car.power
	if p > target_p + 0.05:
		input.brake = clampf((p - target_p) * 4.0, 0.2, 1.0)
	elif p > target_p or _lift:
		input.accelerate = 0.0
	else:
		input.accelerate = 1.0

	# Nitro em reta, com chance pela agressividade.
	if max_curve < 0.5 and p > 0.6 and car.nitro_charges > 0 and not car.is_nitro_active():
		input.nitro = _rng.randf() < aggression * dt * 0.3
	return input


## Ziguezague: vira perto da borda e, de vez em quando, no meio da pista.
func _update_weave(me: Racer, others: Array, length: float, dt: float) -> void:
	var x := _path_x
	if x > EDGE and _dir > 0.0:
		_dir = -1.0
	elif x < -EDGE and _dir < 0.0:
		_dir = 1.0
	_turn_timer -= dt
	if _turn_timer > 0.0:
		return
	_turn_timer = _rng.randf_range(TURN_MIN, TURN_MAX)
	var player := _player_behind(me, others, length)
	if player:
		# Na referência, ~70% das viradas no meio da pista são para o lado do
		# jogador que vem atrás: dificulta a ultrapassagem sem fechar de vez.
		if _rng.randf() < 0.1 + 0.3 * block:
			_dir = signf(player.car.x - x) if absf(player.car.x - x) > 0.05 else _dir
	elif _rng.randf() < 0.35:
		_dir = -_dir


## Jogador mais próximo até [constant PLAYER_RANGE] segmentos atrás.
func _player_behind(me: Racer, others: Array, length: float) -> Racer:
	var my_dist := me.distance(length)
	var best: Racer = null
	var best_gap := PLAYER_RANGE * Track.SEGMENT_LENGTH
	for other in others:
		if other == me or not other.is_player:
			continue
		var gap: float = my_dist - other.distance(length)
		if gap > 0.0 and gap < best_gap:
			best_gap = gap
			best = other
	return best


func _avoid_traffic(me: Racer, others: Array, length: float) -> void:
	var my_dist := me.distance(length)
	var blocker: Racer = null
	var blocker_gap := INF
	# Onde o carro vai estar daqui a pouco (no ziguezague, segue o movimento).
	var path_x := _path_x + _vx * 0.5
	for other in others:
		if other == me:
			continue
		var gap: float = other.distance(length) - my_dist
		if gap <= 0.0 or gap > LOOK_AHEAD_SEGMENTS * Track.SEGMENT_LENGTH:
			continue
		var in_path := (
			absf(other.car.x - path_x) < CarPhysics.CAR_WIDTH * 1.4
			or absf(other.car.x - me.car.x) < CarPhysics.CAR_WIDTH * 1.2
		)
		if in_path and other.car.speed < me.car.speed and gap < blocker_gap:
			blocker = other
			blocker_gap = gap
	if blocker == null:
		return
	if _lane_timer <= 0.0:
		_lane_timer = 0.8
		var best := target_x
		var best_space := -1.0
		for lane in LANES:
			# Prefere faixas perto (desvio curto) quando o espaço empata.
			var space := (
				_free_space(me, others, lane, length)
				- absf(lane - me.car.x) * Track.SEGMENT_LENGTH * 3.0
			)
			if space > best_space:
				best_space = space
				best = lane
		target_x = best
		_hold = HOLD_TIME
		_dir = signf(target_x - _path_x) if absf(target_x - _path_x) > 0.05 else _dir
	if blocker_gap < FOLLOW_GAP * Track.SEGMENT_LENGTH:
		_lift = absf(blocker.car.x - me.car.x) < CarPhysics.CAR_WIDTH * 1.1


## Desvia de buraco, mancha, pedra ou bicho para a faixa livre mais perto.
func _avoid_hazards(track: Track, my_z: float) -> void:
	if track.hazards.is_empty():
		return
	var from := int(my_z / Track.SEGMENT_LENGTH)
	if not _obstacle.is_empty():
		# Fica na faixa livre até passar pelo obstáculo.
		var left := posmod(_obstacle.index + _obstacle.size - from, track.segments.size())
		if left == 0 or left > HAZARD_LOOK_AHEAD + _obstacle.size:
			_obstacle = {}
	if _obstacle.is_empty():
		_obstacle = RoadHazard.ahead(track, from, HAZARD_LOOK_AHEAD, _path_x + _vx * 0.3)
		if _obstacle.is_empty():
			return
	elif not RoadHazard.blocks(_obstacle, target_x):
		_hold = maxf(_hold, HAZARD_HOLD)
		return
	var best := INF
	for lane in LANES:
		var cost := absf(lane - _path_x)
		if cost < best and not RoadHazard.blocks(_obstacle, lane):
			best = cost
			target_x = lane
	_hold = maxf(_hold, HAZARD_HOLD)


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
