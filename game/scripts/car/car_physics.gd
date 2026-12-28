class_name CarPhysics
extends RefCounted
## Física arcade de um carro na pista pseudo-3D (lógica pura, testável).
##
## Unidades: [member position] em unidades de mundo ao longo da pista,
## [member x] em meias larguras (±1 = bordas), [member speed] em unidades/s.

## Animação depois de bater num obstáculo (veja [constant SPIN_SPEED]).
enum Tumble { NONE, SPIN, SPIN_LONG, FLIP }

const MAX_SPEED := Track.SEGMENT_LENGTH * 60.0  ## Um segmento por quadro a 60 FPS.
## Aceleração como na referência: forte no começo e cada vez menor perto da
## máxima (0 a 100 mph em ~3,5 s, máxima em ~11 s). Em fração da máxima
## por segundo: ACCEL × (1 − v/máx)^ACCEL_CURVE, mais fraca na arrancada.
const ACCEL := MAX_SPEED * 0.36
const ACCEL_CURVE := 0.8
const ACCEL_LAUNCH := 0.55  ## Fração da aceleração na arrancada (sobe até 1 em ~15% da máx).
const BRAKING := -MAX_SPEED * 0.62  ## Referência: de 132 mph a 0 em ~1,6 s.
const DECEL := -MAX_SPEED / 14.0  ## Sem acelerar: ~7% da máxima por segundo.
## Curvas seguram a velocidade (referência: 92%, 87% e 75% da máxima conforme
## a curva fecha). CORNER_LOSS é a perda na curva mais fechada.
const CORNER_LOSS := 0.25
const CORNER_MAX_CURVE := 6.0
## Os pneus cantam quando a curva pede esta parte do volante só para o carro
## não escapar (veja [member corner_load]), e cantam mais forte até o máximo.
const CORNER_SKID_LOAD := 0.54
const CORNER_SKID_FULL := 0.68
## Morros: a subida segura e a descida empurra um pouco (na referência, até 44%
## a menos subindo e 6% a mais descendo; aqui a subida pesa menos).
## A perda e o ganho chegam ao máximo na inclinação HILL_MAX_SLOPE.
const HILL_CLIMB_LOSS := 0.25
const HILL_DESCENT_GAIN := 0.06
const HILL_MAX_SLOPE := 0.6
const OVER_SPEED_RATE := 2.0  ## Por segundo: queda até o limite da curva.
const ENGINE_BRAKE_RATE := 1.0  ## Por segundo: acima da máxima da marcha.
## Fora da pista: na referência o carro cai devagar até ~56% da máxima
## (de 132 para ~75 mph em ~5 s) e não passa disso.
const OFFROAD_DECEL := -MAX_SPEED / 6.0
const OFFROAD_LIMIT := MAX_SPEED * 0.56
const CENTRIFUGAL := 0.3
const STEER_RATE := 2.0
## Por segundo: quão rápido o volante chega ao comando. Como na referência,
## o volante (e a inclinação do carro) leva ~0,53 s (32 quadros) do centro ao
## fim e o mesmo para voltar, em rampa linear.
const STEER_RESPONSE := 60.0 / 32.0
const X_LIMIT := 3.0
const CAR_WIDTH := 0.25  ## Em meias larguras de pista (mesma largura do desenho).
const NUDGE_TIME := 0.25  ## Segundos que um empurrão lateral leva para assentar.
## Velocidade que sobra depois de bater num obstáculo. Na referência toda
## batida (cenário ou outro carro) multiplica a velocidade por 5/8.
const CRASH_SPEED_KEEP := 0.625
const CRASH_COOLDOWN := 0.4  ## Segundos em que o mesmo obstáculo não pune de novo.

const NITRO_DURATION := 3.0
const NITRO_SPEED := 1.24  ## Multiplicador da velocidade máxima (referência: 165/132 mph).
## Com nitro a aceleração é constante (referência: de 132 a 165 mph em ~1,7 s).
const NITRO_ACCEL := MAX_SPEED * 0.15
const DRAFT_ACCEL := MAX_SPEED * 0.1  ## Aceleração mínima no embalo do vácuo.
const DEFAULT_NITRO_CHARGES := 3
const MAX_NITRO_CHARGES := 8  ## Limite com as cargas pegas na pista (referência).
const KMH_AT_MAX_SPEED := 212.0  ## Referência: carro de fábrica a 132 mph.
## Perda de velocidade máxima com dano total. Na referência o dano quase não
## tira desempenho (é aviso); aqui tira um pouco para o conserto valer a pena.
const DAMAGE_SPEED_LOSS := 0.1
## Dano por batida em objeto sólido (referência: ~24 de 255 por batida, ou
## seja, ~11 batidas até o máximo).
const DAMAGE_PER_CRASH := 0.09
## Desfecho da batida em obstáculo conforme a fração da velocidade máxima no
## impacto (medido na referência): abaixo de SPIN_SPEED só o tranco; depois
## rodopio de 1 volta, rodopio de 2 voltas e, de frente, capotagem. Sem
## controle (volante e acelerador) até a animação terminar.
const SPIN_SPEED := 0.59
const SPIN_LONG_SPEED := 0.79
const FLIP_SPEED := 0.87
## Batida de raspão (pegou menos que isto da largura do carro) nunca passa do
## rodopio curto.
const GRAZE := 0.4
const SPIN_TIME := 58.0 / 60.0  ## Uma volta no chão, em ritmo constante.
const SPIN_LONG_TIME := 118.0 / 60.0  ## Duas voltas.
const FLIP_TIME := 2.25  ## 3 cambalhotas de 0,55 s e os quiques até assentar.
## Fração da velocidade do impacto que sobra quando o controle volta (a
## velocidade cai em ritmo constante durante a animação).
const SPIN_KEEP := 0.3
const SPIN_LONG_KEEP := 0.1
const FLIP_KEEP := 0.37
## Dano total da batida conforme o desfecho (o tranco é DAMAGE_PER_CRASH).
const SPIN_DAMAGE := 0.12
const FLIP_DAMAGE := 0.27

## Aquaplanagem: passando rápido numa poça, os pneus flutuam um instante. O
## volante responde menos e o carro escorrega de leve para o lado.
const AQUA_SPEED := 0.6  ## Fração da máxima a partir da qual acontece.
const AQUA_TIME := 0.7  ## Segundos até os pneus voltarem a pegar.
const AQUA_STEER := 0.65  ## Quanto do volante se perde.
const AQUA_DRIFT := 0.3  ## Meias larguras por segundo.
const AQUA_RAIN_TIRES := 0.75  ## Os pneus de chuva cortam um quarto do efeito.

const WIND_DRIFT := 0.28  ## Meias larguras por segundo numa rajada forte, em alta.
const HEADWIND := 0.08  ## Velocidade máxima perdida com vento forte de frente...
const TAILWIND := 0.05  ## ...e ganha com ele pelas costas.
const GALE := 0.5  ## Vento do clima a partir do qual não se forma vácuo.

## Atoleiro (terra com chuva): às vezes as rodas afundam e patinam. Balançar o
## volante ajuda a sair mais depressa.
const STICK_CHANCE := 0.4
const STICK_TIME := 1.7
const STICK_SPEED := 0.05  ## Fração da máxima enquanto está preso.
const STICK_DECEL := 1.6  ## Frações da máxima perdidas por segundo ao afundar.
const STICK_WIGGLE := 0.3  ## Segundos ganhos a cada volante virado do meio ao fim.

var position := 0.0
var x := 0.0
var speed := 0.0
var nitro_charges := DEFAULT_NITRO_CHARGES
var nitro_time := 0.0
var boost_count := 0  ## Impulsos de nitro já começados nesta corrida.
var draft := 1.0  ## Multiplica a velocidade máxima no vácuo (veja [Slipstream]).
var draft_time := 0.0  ## Segundos que restam do embalo do vácuo.
var draft_count := 0  ## Embalos do vácuo já começados nesta corrida.
var offroad := false
var crashed := false  ## Bateu em algo neste quadro.
## Esforço lateral na curva: fração do volante que só segura o carro na pista.
## Cresce com a velocidade e com o aperto da curva e cai com a aderência.
var corner_load := 0.0
var steer := 0.0  ## Direção suavizada (move o carro e anima o desenho).
var crash_cooldown := 0.0  ## Segundos até um obstáculo poder punir de novo.
var tumble := Tumble.NONE  ## Animação de batida em andamento.
var tumble_time := 0.0  ## Segundos desde o início do rodopio ou da capotagem.
var tumble_dir := 1.0  ## Lado para onde o carro gira (+1 direita, -1 esquerda).
var tumble_decel := 0.0  ## Unidades/s² perdidas enquanto está sem controle.
var hazard_cooldown := 0.0  ## Segundos até outro obstáculo da pista poder pegar.
var jolted := false  ## Caiu num buraco ou passou numa lombada neste quadro.
var jolt_power := 1.0  ## Tamanho do pulo desse solavanco (1 = buraco).
var jolt_kind := ""  ## O que o carro pegou por último (veja [RoadHazard] e [CityCurb]).
var curb := CityCurb.NONE  ## Contato com o meio-fio: raspando ou em cima da calçada.
var surface := ""  ## Piso embaixo do carro (veja [RoadSurface]; "" = asfalto).
var patch := ""  ## Mancha embaixo do carro (veja [RoadHazard]; "" = nenhuma).
var aqua := 0.0  ## Aquaplanagem: 1 = acabou de flutuar, 0 = pneus no chão.
var aqua_dir := 1.0  ## Lado para onde o carro escorrega.
var stuck := 0.0  ## Segundos que faltam para sair do atoleiro (0 = livre).
var stick_chance := STICK_CHANCE
var wind := 0.0  ## Vento de lado (-1 a 1; veja [WindGusts]).
var wind_along := 0.0  ## Vento pelas costas (até 1) ou de frente (até -1).
var wind_level := 0.0  ## Quanto venta no clima (0 a 1), com ou sem rajada.
var windswept := false  ## Na ventania, fora de um túnel: o vácuo não se forma.
var flood := 0.0  ## Fundura da água da rua alagada embaixo do carro (0 a 1).
var ground_grip := 1.0  ## Aderência do piso e da mancha.
var nudge := 0.0  ## Velocidade lateral de um empurrão (batida), que se esvai.
var gearbox := Gearbox.new()
var power := 1.0  ## Multiplica velocidade máxima e aceleração (carro, IA, upgrades).
var damage := 0.0  ## 0 (inteiro) a 1 (destruído). Reparado entre corridas (M4).
var armor := 0.0  ## 0 a 1: reduz o dano recebido (upgrade de carroceria, M4).
var accel_mult := 1.0  ## Upgrade de câmbio.
var grip := 1.0  ## Aderência no seco (upgrade de pneus): divide a força centrífuga.
var wet_grip := 1.0  ## Aderência na chuva/neve (pneus de chuva).
var rain_tires := false  ## Pneus de chuva montados (escolha antes da corrida).
var surface_dry := 1.0  ## Aderência do piso com pneus de seco (depende do clima).
var surface_rain := 0.88  ## Aderência do piso com pneus de chuva.
var nitro_capacity := DEFAULT_NITRO_CHARGES  ## Cargas por corrida (upgrade de nitro).
var _entered_water := false  ## Acabou de entrar na parte funda de um alagamento.


## Aderência atual: pneu montado × piso do clima.
func current_grip() -> float:
	return ground_grip * (wet_grip * surface_rain if rain_tires else grip * surface_dry)


func _read_ground(seg: Dictionary, track: Track) -> void:
	var last_patch := patch
	var last_flood := flood
	surface = seg.get("surface", "")
	patch = RoadHazard.patch_at(seg, x)
	ground_grip = float(RoadSurface.info(seg).get("grip", 1.0))
	if patch != "":
		ground_grip *= RoadHazard.PATCHES[patch].grip
	if patch == RoadSurface.BOG and last_patch != patch and randf() < stick_chance:
		stuck = STICK_TIME
	flood = RoadFlood.depth_at(track, seg, x)
	ground_grip *= lerpf(1.0, RoadFlood.GRIP, flood)
	_entered_water = flood >= RoadFlood.FLOAT and last_flood < RoadFlood.FLOAT


## Ajusta o piso ao clima ([param weather] de `data/weather.json`).
func set_weather(weather: Dictionary) -> void:
	var g: Dictionary = weather.get("grip", {})
	surface_dry = float(g.get("dry", 1.0))
	surface_rain = float(g.get("rain", 0.88))


## Prepara o carro para uma nova corrida: reabastece o nitro.
func refill_nitro() -> void:
	nitro_charges = nitro_capacity
	nitro_time = 0.0


func is_nitro_active() -> bool:
	return nitro_time > 0.0


## Pegou uma carga de nitro. Falso se já tem o máximo.
func add_nitro_charge() -> bool:
	if nitro_charges >= MAX_NITRO_CHARGES:
		return false
	nitro_charges += 1
	return true


func speed_percent() -> float:
	return speed / MAX_SPEED


## Rotação do motor (0 a 1) para o conta-giros.
func rpm() -> float:
	return gearbox.rpm(speed, MAX_SPEED)


## Fração da velocidade máxima que a curva [param curve] deixa atingir.
static func corner_factor(curve: float) -> float:
	var k := clampf(absf(curve) / CORNER_MAX_CURVE, 0.0, 1.0)
	return 1.0 - CORNER_LOSS * pow(k, 1.5)


## Multiplicador da velocidade máxima na inclinação [param slope]
## (veja [method Track.slope_at]).
static func hill_factor(slope: float) -> float:
	var k := clampf(slope / HILL_MAX_SLOPE, -1.0, 1.0)
	return 1.0 - HILL_CLIMB_LOSS * pow(k, 1.35) if k > 0.0 else 1.0 - HILL_DESCENT_GAIN * k


## Aceleração (unidades/s²) na fração [param ratio] da velocidade máxima.
static func _accel(ratio: float) -> float:
	var r := clampf(ratio, 0.0, 1.0)
	var launch := minf(1.0, ACCEL_LAUNCH + r * 3.0)
	return ACCEL * pow(1.0 - r, ACCEL_CURVE) * launch


## Empurra o carro [param distance] meias larguras para o lado, ao longo de
## [constant NUDGE_TIME] segundos (em vez de teleportar).
func push_sideways(distance: float) -> void:
	nudge = 2.0 * distance / NUDGE_TIME


## Soma dano, reduzido pela blindagem, limitado a 1.
func add_damage(amount: float) -> void:
	damage = minf(damage + amount * (1.0 - armor), 1.0)


## Fração (0 a 1) já percorrida do rodopio ou da capotagem.
func tumble_progress() -> float:
	match tumble:
		Tumble.FLIP:
			return clampf(tumble_time / FLIP_TIME, 0.0, 1.0)
		Tumble.SPIN:
			return clampf(tumble_time / SPIN_TIME, 0.0, 1.0)
		Tumble.SPIN_LONG:
			return clampf(tumble_time / SPIN_LONG_TIME, 0.0, 1.0)
	return 0.0


## Desfecho de uma batida a [param impact] da velocidade máxima;
## [param head_on] é falso numa batida de raspão.
static func crash_outcome(impact: float, head_on: bool) -> Tumble:
	if impact < SPIN_SPEED:
		return Tumble.NONE
	if not head_on:
		return Tumble.SPIN
	if impact >= FLIP_SPEED:
		return Tumble.FLIP
	if impact >= SPIN_LONG_SPEED:
		return Tumble.SPIN_LONG
	return Tumble.SPIN


## Começa o desfecho da batida (veja [method crash_outcome]) para o lado
## [param dir]. [param impact] é a fração da velocidade máxima na batida, já
## com a velocidade atual reduzida pelo tranco. Soma o dano extra.
func start_tumble(impact: float, dir: float, head_on := true) -> void:
	if tumble != Tumble.NONE:
		return
	var kind := crash_outcome(impact, head_on)
	if kind == Tumble.NONE:
		return
	tumble = kind
	tumble_time = 0.0
	tumble_dir = 1.0 if dir >= 0.0 else -1.0
	var keep := SPIN_KEEP
	var time := SPIN_TIME
	var extra := SPIN_DAMAGE - DAMAGE_PER_CRASH
	match kind:
		Tumble.SPIN_LONG:
			keep = SPIN_LONG_KEEP
			time = SPIN_LONG_TIME
		Tumble.FLIP:
			keep = FLIP_KEEP
			time = FLIP_TIME
			extra = FLIP_DAMAGE - DAMAGE_PER_CRASH
	add_damage(extra)
	var target := impact * MAX_SPEED * keep
	tumble_decel = maxf(0.0, speed - target) / time


func is_tumbling() -> bool:
	return tumble != Tumble.NONE


## Quanto os pneus derrapam (0 = nada, 1 = tudo): arrancada, freada em alta
## volante no fim em alta ou curva fechada. [param accelerating] é se o carro ganha velocidade.
func skid_level(braking: bool, accelerating: bool) -> float:
	var pct := speed_percent()
	var level := 0.0
	if stuck > 0.0:
		return 0.8  # As rodas patinam na lama.
	if accelerating and pct < 0.25 and speed > 1.0:
		level = lerpf(0.8, 0.3, pct / 0.25)
	if braking and pct > 0.35:
		level = maxf(level, clampf(remap(pct, 0.35, 0.9, 0.5, 1.0), 0.5, 1.0))
	if absf(steer) > 0.8 and pct > 0.75:
		level = maxf(level, remap(absf(steer), 0.8, 1.0, 0.2, 0.4))
	if is_cornering_hard():
		var t := clampf(inverse_lerp(CORNER_SKID_LOAD, CORNER_SKID_FULL, corner_load), 0.0, 1.0)
		level = maxf(level, lerpf(0.55, 1.0, t))
	return level


## Verdadeiro numa curva tão fechada, para a velocidade, que os pneus cantam.
func is_cornering_hard() -> bool:
	return corner_load > CORNER_SKID_LOAD and speed_percent() > 0.4


func speed_kmh() -> int:
	return int(round(speed_percent() * KMH_AT_MAX_SPEED))


## Avança a simulação em [param dt] segundos. [param player_z] é a distância
## entre a câmera ([member position]) e o carro.
func update(dt: float, input: CarInput, track: Track, player_z: float) -> void:
	var seg := track.find_segment(position + player_z)
	_read_ground(seg, track)
	jolted = false
	hazard_cooldown = maxf(hazard_cooldown - dt, 0.0)
	var percent := speed_percent()
	var dx := dt * STEER_RATE * percent
	if tumble != Tumble.NONE:
		tumble_time += dt
		if tumble_progress() >= 1.0:
			tumble = Tumble.NONE
			tumble_time = 0.0
		else:
			# Rodando ou no ar: o piloto não controla o carro (só o câmbio).
			var held := CarInput.new()
			held.gear_up = input.gear_up
			held.gear_down = input.gear_down
			input = held
	# O volante gira até o comando em vez de saltar (curvas e trocas de faixa suaves).
	var from_steer := steer
	steer = move_toward(steer, clampf(input.steer, -1.0, 1.0), STEER_RESPONSE * dt)
	crashed = false
	crash_cooldown = maxf(crash_cooldown - dt, 0.0)

	position = fposmod(position + speed * dt, track.length())
	var from_x := x
	_aquaplane(dt, seg)
	x += dx * steer * (1.0 - AQUA_STEER * aqua) + aqua_dir * AQUA_DRIFT * aqua * percent * dt
	x -= dx * percent * seg.curve * CENTRIFUGAL / current_grip()
	var open_air := 1.0 - RoadWorks.indoor(seg)
	x += wind * WIND_DRIFT * open_air * percent * dt
	windswept = wind_level * open_air >= GALE
	corner_load = percent * absf(seg.curve) * CENTRIFUGAL / (STEER_RATE * current_grip())
	if nudge != 0.0:
		x += nudge * dt
		nudge = (
			move_toward(nudge, 0.0, absf(nudge) / NUDGE_TIME * dt * 2.0)
			if absf(nudge) > 0.01
			else 0.0
		)

	if input.nitro and nitro_charges > 0 and not is_nitro_active():
		nitro_charges -= 1
		nitro_time = NITRO_DURATION
		boost_count += 1
	var top_speed := MAX_SPEED * power * (1.0 - DAMAGE_SPEED_LOSS * damage)
	top_speed *= corner_factor(seg.curve)
	top_speed *= float(RoadSurface.info(seg).get("speed", 1.0))
	var boosting := is_nitro_active()
	if boosting:
		nitro_time = maxf(nitro_time - dt, 0.0)
		top_speed *= NITRO_SPEED
	else:
		top_speed *= draft

	# O carro perde o embalo aos poucos na subida e no vento; a queda rápida é só da curva.
	var corner_top := top_speed
	top_speed *= hill_factor(track.slope_at(position + player_z))
	top_speed *= 1.0 + wind_along * open_air * (TAILWIND if wind_along > 0.0 else HEADWIND)
	corner_top = maxf(corner_top, top_speed)

	var start_speed := speed
	var tumbling := tumble != Tumble.NONE
	gearbox.update(dt, speed, top_speed, input.gear_up, input.gear_down)
	var gear_top := gearbox.gear_top_speed(top_speed)
	if input.brake > 0.0:
		# Pouca aderência também alonga a frenagem.
		speed += BRAKING * input.brake * clampf(current_grip(), 0.6, 1.0) * dt
	elif speed > gear_top:
		# Fim do nitro, curva, subida ou marcha reduzida: perde velocidade sem tranco.
		# Marcha reduzida ou subida: freio-motor; curva ou fim do nitro: cai mais rápido.
		var drop := maxf(-DECEL, (speed - gear_top) * ENGINE_BRAKE_RATE)
		if speed > corner_top:
			drop = maxf(drop, (speed - corner_top) * OVER_SPEED_RATE)
		speed = maxf(gear_top, speed - drop * dt)
	elif input.accelerate > 0.0:
		var gain: float
		if boosting:
			gain = NITRO_ACCEL * power
		else:
			gain = _accel(speed / top_speed) * power * accel_mult
			if draft_time > 0.0:
				gain = maxf(gain, DRAFT_ACCEL * power)
		gain *= gearbox.accel_factor(speed, top_speed)
		speed = minf(speed + gain * input.accelerate * dt, gear_top)
	else:
		speed += DECEL * dt

	if tumbling:
		# Sem controle a velocidade cai em ritmo constante (não só o DECEL).
		speed = maxf(0.0, start_speed - tumble_decel * dt)

	CityCurb.touch(self, seg, from_x, start_speed, dt)
	RoadWorks.touch(self, seg, from_x, start_speed, dt)
	offroad = absf(x) > 1.0
	if offroad and speed > OFFROAD_LIMIT:
		# Na grama o acelerador não vence: perde velocidade até o limite.
		speed = maxf(OFFROAD_LIMIT, minf(speed, start_speed + OFFROAD_DECEL * dt))

	if patch != "":
		var limit: float = RoadHazard.PATCHES[patch].limit * MAX_SPEED
		if speed > limit:
			speed = maxf(limit, minf(speed, start_speed - RoadHazard.DRAG * MAX_SPEED * dt))

	if flood > 0.0:
		var most := lerpf(1.0, RoadFlood.LIMIT, flood) * MAX_SPEED
		if speed > most:
			speed = maxf(most, minf(speed, start_speed - RoadFlood.DRAG * MAX_SPEED * dt))
	_stick(start_speed, absf(steer - from_steer), dt)

	_check_collisions(seg, track, player_z)
	x = clampf(x, -X_LIMIT, X_LIMIT)
	speed = clampf(speed, 0.0, MAX_SPEED * NITRO_SPEED)


## Preso no atoleiro: quase não anda até o tempo acabar.
func _stick(start_speed: float, wiggle: float, dt: float) -> void:
	if stuck <= 0.0:
		return
	stuck = maxf(stuck - dt - wiggle * STICK_WIGGLE, 0.0)
	var crawl := STICK_SPEED * MAX_SPEED
	if speed > crawl:
		speed = maxf(crawl, minf(speed, start_speed - STICK_DECEL * MAX_SPEED * dt))


## Começa a aquaplanagem numa poça e a desfaz aos poucos fora dela.
func _aquaplane(dt: float, seg: Dictionary) -> void:
	aqua = maxf(aqua - dt / AQUA_TIME, 0.0)
	if not (patch == "puddle" or _entered_water) or speed_percent() < AQUA_SPEED or is_tumbling():
		return
	if aqua <= 0.0:
		# Segue para onde já ia: o lado do volante ou o de fora da curva.
		if absf(steer) > 0.1:
			aqua_dir = signf(steer)
		elif seg.curve != 0.0:
			aqua_dir = -signf(seg.curve)
		else:
			aqua_dir = 1.0 if x < 0.0 else -1.0
	aqua = AQUA_RAIN_TIRES if rain_tires else 1.0


func _check_collisions(seg: Dictionary, track: Track, player_z: float) -> void:
	if not offroad:
		return
	if RoadWorks.hits_mouth(seg, x):
		var inside := absf(x) - RoadWorks.LIMIT
		_hit_solid(seg, track, player_z, -signf(x), inside, inside + 0.03)
		return
	SandDune.check(self, seg.index, track)
	for obj in seg.scenery:
		var hit := SceneryCatalog.hit_span(obj, x)
		if hit.y <= 0.0:
			continue
		var reach := (CAR_WIDTH + hit.y) / 2.0
		if absf(x - hit.x) < reach:
			# Escorrega para o lado da pista até sair da frente do obstáculo.
			var away: float = -signf(hit.x) if hit.x != 0.0 else 1.0
			# Quanto da largura do carro pegou o obstáculo (raspão ou de frente).
			var overlap := (reach - absf(x - hit.x)) / CAR_WIDTH
			var clear: float = reach - (x - hit.x) * away + 0.03
			_hit_solid(seg, track, player_z, away, overlap, clear)
			return


## Batida em algo sólido no segmento [param seg]. O carro escorrega
## [param clear] meias larguras para o lado [param away].
func _hit_solid(
	seg: Dictionary, track: Track, player_z: float, away: float, overlap: float, clear: float
) -> void:
	# Recua para o início do segmento, como se tivesse parado no obstáculo.
	position = fposmod(seg.index * Track.SEGMENT_LENGTH - player_z, track.length())
	if crash_cooldown > 0.0:
		return  # Ainda escorregando para fora do mesmo obstáculo.
	crashed = true
	crash_cooldown = CRASH_COOLDOWN
	add_damage(DAMAGE_PER_CRASH)
	var impact := speed_percent()
	speed *= CRASH_SPEED_KEEP
	start_tumble(impact, away, overlap >= GRAZE)
	push_sideways(away * maxf(clear, 0.05))
