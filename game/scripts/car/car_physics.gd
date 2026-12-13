class_name CarPhysics
extends RefCounted
## Física arcade de um carro na pista pseudo-3D (lógica pura, testável).
##
## Unidades: [member position] em unidades de mundo ao longo da pista,
## [member x] em meias larguras (±1 = bordas), [member speed] em unidades/s.

const MAX_SPEED := Track.SEGMENT_LENGTH * 60.0  ## Um segmento por quadro a 60 FPS.
const ACCEL := MAX_SPEED / 5.0
const BRAKING := -MAX_SPEED
const DECEL := -MAX_SPEED / 5.0
## Fora da pista: na referência o carro cai devagar até ~56% da máxima
## (de 132 para ~75 mph em ~5 s) e não passa disso.
const OFFROAD_DECEL := -MAX_SPEED / 6.0
const OFFROAD_LIMIT := MAX_SPEED * 0.56
const CENTRIFUGAL := 0.3
const STEER_RATE := 2.0
## Por segundo: quão rápido o volante chega ao comando. Na referência o
## volante leva ~0,5 s para ir do centro ao fim (rampa linear nos dois
## sentidos); aqui ~0,33 s, para não perder a resposta no controle.
const STEER_RESPONSE := 3.0
const X_LIMIT := 3.0
const CAR_WIDTH := 0.25  ## Em meias larguras de pista (mesma largura do desenho).
const NUDGE_TIME := 0.25  ## Segundos que um empurrão lateral leva para assentar.
## Velocidade que sobra depois de bater num obstáculo. Na referência toda
## batida (cenário ou outro carro) multiplica a velocidade por 5/8.
const CRASH_SPEED_KEEP := 0.625
const CRASH_COOLDOWN := 0.4  ## Segundos em que o mesmo obstáculo não pune de novo.

const NITRO_DURATION := 3.0
const NITRO_SPEED := 1.24  ## Multiplicador da velocidade máxima (referência: 165/132 mph).
const NITRO_ACCEL := 1.6  ## Multiplicador da aceleração.
const DEFAULT_NITRO_CHARGES := 3
const KMH_AT_MAX_SPEED := 212.0  ## Referência: carro de fábrica a 132 mph.
## Perda de velocidade máxima com dano total. Na referência o dano quase não
## tira desempenho (é aviso); aqui tira um pouco para o conserto valer a pena.
const DAMAGE_SPEED_LOSS := 0.1
## Dano por batida em objeto sólido (referência: ~24 de 255 por batida, ou
## seja, ~11 batidas até o máximo).
const DAMAGE_PER_CRASH := 0.09

var position := 0.0
var x := 0.0
var speed := 0.0
var nitro_charges := DEFAULT_NITRO_CHARGES
var nitro_time := 0.0
var offroad := false
var crashed := false  ## Bateu em algo neste quadro.
var steer := 0.0  ## Direção suavizada (move o carro e anima o desenho).
var crash_cooldown := 0.0  ## Segundos até um obstáculo poder punir de novo.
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


## Aderência atual: pneu montado × piso do clima.
func current_grip() -> float:
	return wet_grip * surface_rain if rain_tires else grip * surface_dry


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


func speed_percent() -> float:
	return speed / MAX_SPEED


## Rotação do motor (0 a 1) para o conta-giros.
func rpm() -> float:
	return gearbox.rpm(speed, MAX_SPEED)


## Empurra o carro [param distance] meias larguras para o lado, ao longo de
## [constant NUDGE_TIME] segundos (em vez de teleportar).
func push_sideways(distance: float) -> void:
	nudge = 2.0 * distance / NUDGE_TIME


## Soma dano, reduzido pela blindagem, limitado a 1.
func add_damage(amount: float) -> void:
	damage = minf(damage + amount * (1.0 - armor), 1.0)


func speed_kmh() -> int:
	return int(round(speed_percent() * KMH_AT_MAX_SPEED))


## Avança a simulação em [param dt] segundos. [param player_z] é a distância
## entre a câmera ([member position]) e o carro.
func update(dt: float, input: CarInput, track: Track, player_z: float) -> void:
	var seg := track.find_segment(position + player_z)
	var percent := speed_percent()
	var dx := dt * STEER_RATE * percent
	# O volante gira até o comando em vez de saltar (curvas e trocas de faixa suaves).
	steer = move_toward(steer, clampf(input.steer, -1.0, 1.0), STEER_RESPONSE * dt)
	crashed = false
	crash_cooldown = maxf(crash_cooldown - dt, 0.0)

	position = fposmod(position + speed * dt, track.length())
	x += dx * steer
	x -= dx * percent * seg.curve * CENTRIFUGAL / current_grip()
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
	var top_speed := MAX_SPEED * power * (1.0 - DAMAGE_SPEED_LOSS * damage)
	var accel := ACCEL * power * accel_mult
	if is_nitro_active():
		nitro_time = maxf(nitro_time - dt, 0.0)
		top_speed *= NITRO_SPEED
		accel *= NITRO_ACCEL

	var start_speed := speed
	gearbox.update(dt, speed, top_speed, input.gear_up, input.gear_down)
	var gear_top := gearbox.gear_top_speed(top_speed)
	if input.brake > 0.0:
		# Pouca aderência também alonga a frenagem.
		speed += BRAKING * input.brake * clampf(current_grip(), 0.6, 1.0) * dt
	elif speed > gear_top:
		# Fim do nitro ou marcha reduzida: perde velocidade sem tranco.
		speed = maxf(gear_top, speed + DECEL * dt)
	elif input.accelerate > 0.0:
		var factor := gearbox.accel_factor(speed, top_speed)
		speed = minf(speed + accel * factor * input.accelerate * dt, gear_top)
	else:
		speed += DECEL * dt

	offroad = absf(x) > 1.0
	if offroad and speed > OFFROAD_LIMIT:
		# Na grama o acelerador não vence: perde velocidade até o limite.
		speed = maxf(OFFROAD_LIMIT, minf(speed, start_speed + OFFROAD_DECEL * dt))

	_check_collisions(seg, track, player_z)
	x = clampf(x, -X_LIMIT, X_LIMIT)
	speed = clampf(speed, 0.0, MAX_SPEED * NITRO_SPEED)


func _check_collisions(seg: Dictionary, track: Track, player_z: float) -> void:
	if not offroad:
		return
	for obj in seg.scenery:
		if not SceneryCatalog.is_solid(obj.type):
			continue
		var w := SceneryCatalog.width_in_road_units(obj.type)
		var reach := (CAR_WIDTH + w) / 2.0
		if absf(x - obj.offset) < reach:
			# Recua para o início do segmento, como se tivesse parado no obstáculo.
			position = fposmod(seg.index * Track.SEGMENT_LENGTH - player_z, track.length())
			if crash_cooldown > 0.0:
				return  # Ainda escorregando para fora do mesmo obstáculo.
			crashed = true
			crash_cooldown = CRASH_COOLDOWN
			add_damage(DAMAGE_PER_CRASH)
			speed *= CRASH_SPEED_KEEP
			# Escorrega para o lado da pista até sair da frente do obstáculo.
			var away: float = -signf(obj.offset) if obj.offset != 0.0 else 1.0
			var clear: float = reach - (x - obj.offset) * away + 0.03
			push_sideways(away * maxf(clear, 0.05))
			return
