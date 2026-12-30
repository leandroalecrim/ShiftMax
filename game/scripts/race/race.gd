class_name Race
extends RefCounted
## Regras de uma corrida: grid, contagem regressiva, voltas, colisões entre
## carros e classificação. Lógica pura (sem desenho), testável.

enum State { COUNTDOWN, RUNNING, FINISHED }

const COUNTDOWN_TIME := 3.0
const GRID_FIRST := -2.0 * Track.SEGMENT_LENGTH  ## Pole position, atrás da linha.
const GRID_ROW_GAP := 12.0 * Track.SEGMENT_LENGTH
const GRID_COLUMNS: Array[float] = [-0.5, 0.5]  ## Entre as faixas do meio, longe das bordas.
const CAR_LENGTH := 3.0 * Track.SEGMENT_LENGTH
## Quem bate por trás perde 3/8 da própria velocidade (como na referência).
const BUMP_SPEED_KEEP := 0.625
const BUMP_PUSH := 0.06
const BUMP_DAMAGE := 0.06  ## Referência: ~16 de 255 por encostada.
const BUMP_COOLDOWN := 0.6  ## Segundos: encostar de novo logo em seguida não dá mais dano.
const RUBBER_BAND := 0.03  ## Ajuste máximo de potência da IA pela distância ao jogador.
const RUBBER_BAND_RANGE := 40.0 * Track.SEGMENT_LENGTH

var track: Track
var laps := 3
var racers: Array[Racer] = []
var state := State.COUNTDOWN
var countdown := COUNTDOWN_TIME
var clock := 0.0  ## Tempo de prova desde a largada.
var finish_order: Array[Racer] = []
var _base_power := {}
var _bump_timer := {}  ## Racer -> segundos até poder levar dano de batida de novo.


func _init(race_track: Track, race_laps := -1) -> void:
	track = race_track
	laps = race_laps if race_laps > 0 else track.laps


## Adiciona o jogador. Deve ser chamado antes de [method add_rivals].
func add_player(name: String, color: Color, offset: float) -> Racer:
	var r := Racer.new()
	r.name = name
	r.color = color
	r.is_player = true
	r.offset = offset
	racers.append(r)
	return r


## Adiciona os primeiros [param count] rivais de [param grid] (veja
## [method Rivals.grid]). [param power_scale] deixa todos mais fortes
## (dificuldade da região). Rival com cor parecida com a de um jogador troca
## para uma cor reserva, para nunca se confundir com ele na pista.
func add_rivals(grid: Array, count: int, seed_value := 0, power_scale := 1.0) -> void:
	var player_colors: Array = []
	for r in racers:
		if r.is_player:
			player_colors.append(r.color)
	var entries := grid.slice(0, count)
	var colors := Rivals.colors(entries, player_colors)
	var i := 0
	for entry in entries:
		var rival := add_rival(
			str(entry.name),
			colors[i],
			float(entry.power) * power_scale,
			float(entry.skill),
			float(entry.aggression),
			seed_value + i
		)
		if entry.has("upgrades"):
			RivalGarage.catalog().apply_to_car(rival.car, entry.upgrades)
			_base_power[rival] *= rival.car.power  # Motor sobre a potência do piloto.
			rival.car.power = _base_power[rival]
		rival.model = CarSprite.model_index(str(entry.model))
		rival.ai.block = float(entry.get("block", entry.aggression))
		if entry.has("weave"):
			rival.ai.weave_speed = float(entry.weave)
		i += 1


func add_rival(
	name: String, color: Color, power: float, skill: float, aggression: float, seed_value := 0
) -> Racer:
	var r := Racer.new()
	r.name = name
	r.color = color
	r.car.power = power
	r.ai = RivalAI.new(skill, aggression, seed_value)
	_base_power[r] = power
	racers.append(r)
	return r


## Monta o grid: rivais na ordem em que foram adicionados, jogadores no fim. Com
## [param names] (veja [method StartGrid.order_for]), cada um larga no lugar do
## seu nome na lista, e quem não está nela, atrás.
func setup_grid(names: Array = []) -> void:
	var order: Array[Racer] = []
	for r in racers:
		if not r.is_player:
			order.append(r)
	for r in racers:
		if r.is_player:
			order.append(r)
	if not names.is_empty():
		var sorted: Array[Racer] = []
		for name: String in names:
			sorted.append_array(order.filter(func(r: Racer) -> bool: return r.name == name))
		sorted.append_array(order.filter(func(r: Racer) -> bool: return not r.name in names))
		order = sorted
	RoadHazard.reset(track)
	ShyAnimals.reset(track)
	RoadCrossing.reset(track)
	Pigeons.reset(track)
	SandDune.reset(track)
	var length := track.length()
	for i in order.size():
		var row := i / GRID_COLUMNS.size()
		var col := i % GRID_COLUMNS.size()
		var dist := GRID_FIRST - row * GRID_ROW_GAP - col * GRID_ROW_GAP / 2.0  # Grid escalonado.
		order[i].place(dist, GRID_COLUMNS[col], length)
		if order[i].ai:
			order[i].ai.target_x = GRID_COLUMNS[col]


## Avança a corrida. [param player_inputs] mapeia cada jogador ao seu [CarInput].
func update(dt: float, player_inputs: Dictionary) -> void:
	for r in racers:
		r.save_previous()
	if state == State.COUNTDOWN:
		countdown -= dt
		if countdown <= 0.0:
			state = State.RUNNING
		for r in racers:
			# Parado no grid, o acelerador só faz o motor roncar.
			r.throttle = (player_inputs.get(r, CarInput.new()) as CarInput).accelerate
			r.car.update(dt, CarInput.new(), track, r.offset)
		return

	clock += dt
	for r in _bump_timer:
		_bump_timer[r] = maxf(0.0, _bump_timer[r] - dt)
	var length := track.length()
	_apply_rubber_band()
	RoadHazard.step(track, racers, dt)
	ShyAnimals.step(track, racers, dt)
	RoadCrossing.step(track, racers, dt)
	Ambulance.step(track, racers, dt)
	Pigeons.step(track, racers, dt)
	SandDune.step(track, dt)
	for r in racers:
		var input: CarInput
		if r.ai:
			input = r.ai.think(r, racers, track, dt)
		else:
			input = player_inputs.get(r, CarInput.new())
		r.braking = input.brake > 0.0
		r.throttle = 0.0 if r.braking else input.accelerate
		r.car.update(dt, input, track, r.offset)
		RoadHazard.touch(track, r)
		RoadCrossing.touch(track, r)
		if r.is_player and not r.finished:
			RoadBonus.collect(track, r)
		if r.ai and not r.is_player:
			var target := CarSprite.rival_lean(r.car.steer)
			r.lean = lerpf(r.lean, target, minf(dt * CarSprite.RIVAL_LEAN_SMOOTH, 1.0))
		else:
			r.lean = lerpf(r.lean, r.car.steer, minf(dt * CarSprite.LEAN_SMOOTH, 1.0))
	_resolve_car_collisions(length)
	for r in racers:
		if r.is_player:
			r.slipstream.update(r, racers, length, dt)
		if r.track_laps(length):
			r.record_lap(clock)
		if r.lap > laps and not r.finished:
			r.finished = true
			r.finish_time = clock
			finish_order.append(r)
			if r.is_player:
				r.ai = RivalAI.new(0.9, 0.0)  # Piloto automático na volta de desaceleração.
				r.ai.weave = false
				r.ai.target_x = r.car.x
	if _all_players_finished():
		state = State.FINISHED


## Classificação atual: quem terminou (pela ordem de chegada) e depois os
## demais pela distância percorrida.
func standings() -> Array[Racer]:
	var length := track.length()
	var running: Array[Racer] = []
	for r in racers:
		if not r.finished:
			running.append(r)
	running.sort_custom(func(a, b): return a.distance(length) > b.distance(length))
	var result: Array[Racer] = finish_order.duplicate()
	result.append_array(running)
	return result


## Posição (1 = líder) de um competidor.
func position_of(racer: Racer) -> int:
	if racer.finished:
		return finish_order.find(racer) + 1
	var length := track.length()
	var mine := racer.distance(length)
	var place := finish_order.size() + 1
	for r in racers:
		if not r.finished and r.distance(length) > mine:
			place += 1
	return place


## O primeiro da classificação, sem ordenar os outros.
func leader() -> Racer:
	if not finish_order.is_empty():
		return finish_order[0]
	var length := track.length()
	var best: Racer = null
	var most := -INF
	for r in racers:
		var distance := r.distance(length)
		if distance > most:
			most = distance
			best = r
	return best


func _all_players_finished() -> bool:
	for r in racers:
		if r.is_player and not r.finished:
			return false
	return true


## Ajusta a potência da IA conforme a distância ao jogador mais avançado.
func _apply_rubber_band() -> void:
	var length := track.length()
	var leader_player := -INF
	for r in racers:
		if r.is_player:
			leader_player = maxf(leader_player, r.distance(length))
	if leader_player == -INF:
		return
	for r in racers:
		if r.ai == null or r.is_player:
			continue
		var gap: float = (leader_player - r.distance(length)) / RUBBER_BAND_RANGE
		r.car.power = _base_power[r] * (1.0 + RUBBER_BAND * clampf(gap, -1.0, 1.0))


## Carro que encosta na traseira de outro perde velocidade e é empurrado
## para o lado.
func _resolve_car_collisions(length: float) -> void:
	var places := PackedFloat64Array()
	for r in racers:
		places.append(r.z(length))
	for i in racers.size():
		var a := racers[i]
		for j in racers.size():
			# O mesmo de Racer.gap_to, só para quem está logo à frente.
			var gap := places[j] - places[i]
			if gap < 0.0:
				gap += length
			if gap <= 0.0 or gap > CAR_LENGTH:
				continue
			var b := racers[j]
			var dx := a.car.x - b.car.x
			if absf(dx) >= CarPhysics.CAR_WIDTH:
				continue
			if a.car.speed > b.car.speed:
				a.car.speed *= BUMP_SPEED_KEEP
				a.car.push_sideways(BUMP_PUSH * (1.0 if dx >= 0.0 else -1.0))
				if _bump_timer.get(a, 0.0) <= 0.0:
					a.car.crashed = true
					a.car.add_damage(BUMP_DAMAGE)
					_bump_timer[a] = BUMP_COOLDOWN
