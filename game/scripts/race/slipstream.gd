class_name Slipstream
extends RefCounted
## Vácuo: quem segue colado na traseira de um rival ganha embalo para passar.
##
## Atrás do rival, [member charge] enche em [constant FILL_TIME] segundos e o
## carro já é puxado de leve. Com o vácuo cheio, sair de trás solta o embalo
## por [constant BOOST_TIME] segundos. Bater no rival perde tudo.
## Na ventania ([member CarPhysics.windswept]) o vento de lado espalha o ar: o
## vácuo não enche, e o que já estava cheio se perde sem embalo.
## Só os jogadores usam.

const RANGE := 24.0 * Track.SEGMENT_LENGTH  ## Distância máxima até o carro da frente.
const WIDTH := 0.3  ## Quanto o carro pode estar fora da linha do rival (meias larguras).
const MIN_SPEED := 0.55  ## Fração da máxima: devagar o ar não ajuda.
const FILL_TIME := 2.0
const DRAIN_TIME := 1.0
const PULL := 0.03  ## Velocidade máxima a mais atrás do rival, com o vácuo cheio.
const BOOST := 0.1  ## Velocidade máxima a mais no embalo.
const BOOST_TIME := 2.5
const LOST_AFTER := 0.7  ## Segundos atrás de um rival, na ventania, até o aviso.
const LOST_AGAIN := 20.0  ## Segundos até o aviso poder voltar.

var charge := 0.0  ## 0 (nada) a 1 (cheio).
var leader: Racer  ## Carro que abre o ar agora; null fora do vácuo.
var ready_count := 0  ## Vezes em que o vácuo encheu nesta corrida.
var lost_count := 0  ## Avisos de que o vento desfez o vácuo.
var _lost_time := 0.0
var _lost_wait := 0.0


## Avança um tique de física, depois de os carros se moverem.
func update(me: Racer, racers: Array[Racer], track_length: float, dt: float) -> void:
	var car := me.car
	car.draft_time = maxf(car.draft_time - dt, 0.0)
	if car.crashed or car.is_tumbling():
		charge = 0.0
		car.draft_time = 0.0
	leader = _find_leader(me, racers, track_length)
	_lost_wait = maxf(_lost_wait - dt, 0.0)
	if car.windswept:
		_blow_away(dt)
	if leader:
		if charge < 1.0:
			charge = minf(charge + dt / FILL_TIME, 1.0)
			ready_count += 1 if charge >= 1.0 else 0
	elif is_ready() and not car.windswept:
		charge = 0.0
		car.draft_time = BOOST_TIME
		car.draft_count += 1
	else:
		charge = maxf(charge - dt / DRAIN_TIME, 0.0)
	car.draft = 1.0 + (BOOST if car.draft_time > 0.0 else PULL * charge)


## O vento leva o vácuo. Conta um aviso se o jogador insiste atrás do rival.
func _blow_away(dt: float) -> void:
	_lost_time = _lost_time + dt if leader else 0.0
	leader = null
	if _lost_time >= LOST_AFTER and _lost_wait <= 0.0:
		lost_count += 1
		_lost_wait = LOST_AGAIN


## Cheio: falta só sair de trás do rival.
func is_ready() -> bool:
	return charge >= 1.0


func _find_leader(me: Racer, racers: Array[Racer], track_length: float) -> Racer:
	if me.car.offroad or me.car.is_tumbling() or me.car.speed_percent() < MIN_SPEED:
		return null
	var best: Racer = null
	var best_gap := RANGE
	for other in racers:
		if other == me or other.car.is_tumbling() or other.car.speed_percent() < MIN_SPEED:
			continue
		var gap := fposmod(other.z(track_length) - me.z(track_length), track_length)
		if gap < best_gap and absf(other.car.x - me.car.x) < WIDTH:
			best_gap = gap
			best = other
	return best
