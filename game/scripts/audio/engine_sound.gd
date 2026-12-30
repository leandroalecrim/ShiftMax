class_name EngineSound
extends Node
## Sons de um carro de jogador: motor, derrapadas, fora da pista e efeitos de
## eventos (marcha, nitro, batida e capotagem).
##
## Cada modelo de carro tem o próprio motor, em laços gravados em várias
## rotações (`tools/audio/make_car_audio.py`): os vizinhos da rotação atual se
## misturam, com um conjunto para o acelerador apertado e outro para solto.

## Rotação de cada laço, em fração da máxima (as mesmas de make_car_audio.py).
const LOAD_RPM: Array[float] = [0.2, 0.48, 0.95]
const COAST_RPM: Array[float] = [0.25, 0.75]
const DEFAULT_MODEL := "sport"
const IDLE := 0.15  ## Marcha lenta, em fração da rotação máxima.
const REV_UP := 3.0  ## Quanto a rotação sobe por segundo, no máximo.
const REV_DOWN := 2.2
const LAUNCH_REVS := 0.4  ## O motor não fica abaixo disso na arrancada.
const FREE_REVS := 0.8  ## Acelerando parado, na contagem regressiva.
const LOAD_RESPONSE := 9.0  ## Por segundo: troca entre acelerando e solto.
const COAST_DB := -5.0
const NITRO_DB := 2.0
const EVENT_DB := 6.0  ## Efeitos de evento, sobre os sons contínuos.
const SKID_DB := 6.5
const SURFACE_DB := -8.0  ## Terra, pedra e manchas da pista, em relação à grama.
const CRASH_DB := -3.0  ## Batidas: folga para não estourar junto com a música.
const SKID_ATTACK := 12.0  ## Por segundo: quão rápido o pneu começa a cantar.
const SKID_RELEASE := 6.0
## Derrapada comprida (curva longa) vai baixando, para não cansar.
const SKID_TIRES_AFTER := 0.7
const SKID_TIRES_TIME := 1.5
const SKID_TIRED := 0.45
const SKID_TIRED_CORNER := 0.75  ## Na curva fechada baixa menos.
const SCRAPE_DB := 3.0  ## Pneu raspando no meio-fio.
const WALK_DB := -2.0  ## Rodando na calçada.
const WIND_DB := -4.0  ## Vento do vácuo, no máximo.
const WIND_RESPONSE := 4.0  ## Por segundo: entrada e saída do vento.
const SILENT_DB := -80.0
## Diferenças menores que estas não se ouvem.
const DB_STEP := 0.05
const PITCH_STEP := 0.002
## Som próprio de cada solavanco e o volume dele: [arquivo, dB]. Os outros
## (buraco e lombada) usam a queda da capotagem.
const COBBLE_GAIN := 0.45  ## O "tum-tum" dos blocos, comparado ao da calçada.
const JOLTS := {
	RoadHazard.MANHOLE: ["manhole_open", -2.0],
	RoadHazard.LID: ["manhole_lid", -1.0],
	RoadHazard.ANIMAL: ["tire_yelp", -3.0],
	SandDune.TYPE: ["sand_hit", 0.0],
	"tire_scrap": ["rubber_hit", -1.0],
	"fallen_branch": ["branch_snap", 0.0],
	"traffic_cone": ["cone_hit", -1.0],
	"market_crate": ["crate_break", 0.0],
	RoadCrossing.PERSON: ["tire_yelp", -3.0],
	RoadCrossing.HIT: ["rubber_hit", 1.0],
	"curb": ["curb_hit", 0.0],
	"curb_touch": ["curb_hit", -5.0],
	"curb_drop": ["curb_drop", -4.0],
}

var volume_db := -12.0  ## Abaixo da música. Em 2 jogadores, cada carro toca mais baixo.
var wet := false  ## Chão molhado: o pneu chia em vez de cantar.
var snow := false
var revs := IDLE  ## Rotação que se ouve (segue a do carro com inércia).
var skid := 0.0  ## Força da derrapada que se ouve (0 a 1).
var _model := ""
var _load := 0.0
var _load_loops: Array[AudioStreamPlayer] = []
var _coast_loops: Array[AudioStreamPlayer] = []
var _skid_loops := {}
var _offroad: AudioStreamPlayer
var _scrape: AudioStreamPlayer
var _sidewalk: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _wind_level := 0.0
var _drafts := 0  ## Embalos já ouvidos ([member CarPhysics.draft_count]).
var _last_gear := 1
var _last_speed := 0.0
var _skid_time := 0.0
var _was_cornering := false  ## Curva fechada no quadro anterior.
var _boosts := 0  ## Impulsos já ouvidos ([member CarPhysics.boost_count]).
var _was_crashed := false
var _was_floating := false  ## Aquaplanando no quadro anterior.
var _was_flipping := false
var _landings := 0


## [param model] é a linha do carro na folha de sprites, como em [member Racer.model].
func _init(model := 0) -> void:
	_model = model_id(model)


## Nome do modelo, usado nos arquivos de som do motor.
static func model_id(model: int) -> String:
	var models: Array = CarSprite.meta().get("models", [])
	return String(models[model]) if model < models.size() else DEFAULT_MODEL


func _ready() -> void:
	for i in LOAD_RPM.size():
		_load_loops.append(_loop("engine_%s_load%d" % [_model, i]))
	for i in COAST_RPM.size():
		_coast_loops.append(_loop("engine_%s_coast%d" % [_model, i]))
	for surface: String in ["road", "wet", "dirt"]:
		_skid_loops[surface] = _loop("skid_" + surface)
	_offroad = _loop("offroad")
	_scrape = _loop("curb_scrape")
	_sidewalk = _loop("sidewalk")
	_wind = _loop("draft_wind")


func _loop(sfx: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "SFX"
	p.stream = Audio.load_stream(Audio.SFX_DIR + sfx + ".wav", true)
	p.volume_db = SILENT_DB
	add_child(p)
	p.play()
	return p


## Atualiza os sons depois de um tique de física. [param running] é falso na
## contagem regressiva; [param throttle] (0 a 1) e [param braking] são os
## comandos do piloto.
func update_from(
	car: CarPhysics, running: bool, throttle: float, braking: bool, delta: float
) -> void:
	_update_engine(car, running, throttle, delta)
	_update_skid(car, braking, delta)
	var rough := car.offroad or car.surface != "" or car.patch != ""
	var walking := car.curb == CityCurb.SIDEWALK
	var off := rough and not walking and car.speed > 100.0 and car.tumble != CarPhysics.Tumble.FLIP
	# No piso solto da pista o ronco é mais baixo que na grama.
	var ground_db := volume_db if car.offroad else volume_db + SURFACE_DB
	_set_db(_offroad, ground_db if off else SILENT_DB)
	var moving := clampf(car.speed_percent() * 2.5, 0.0, 1.0)
	_set_gain(_scrape, volume_db + SCRAPE_DB, moving if car.curb == CityCurb.SCRAPE else 0.0)
	_set_gain(
		_sidewalk,
		volume_db + WALK_DB,
		moving if walking else moving * COBBLE_GAIN if car.surface == "cobble" else 0.0
	)
	# As juntas das placas batem mais rápido conforme a velocidade.
	_set_pitch(_sidewalk, lerpf(0.6, 1.4, clampf(car.speed_percent(), 0.0, 1.0)))
	_play_events(car, running)
	_last_speed = car.speed


## Vento do vácuo: sobe de volume e de tom conforme enche, e um sopro quando
## o embalo começa.
func update_wind(car: CarPhysics, slipstream: Slipstream, delta: float) -> void:
	var target := lerpf(0.2, 1.0, slipstream.charge) if slipstream.leader else 0.0
	_wind_level = move_toward(_wind_level, target, WIND_RESPONSE * delta)
	_set_pitch(_wind, lerpf(0.8, 1.25, slipstream.charge))
	_set_gain(_wind, volume_db + WIND_DB, _wind_level)
	if car.draft_count != _drafts:
		Audio.play("draft_boost", 1.0, volume_db + EVENT_DB)
	_drafts = car.draft_count


func _update_engine(car: CarPhysics, running: bool, throttle: float, delta: float) -> void:
	var pressed := throttle
	if car.is_tumbling() or car.gearbox.is_shifting():
		pressed = 0.0
	var target := target_revs(car, running, throttle)
	revs = move_toward(revs, target, (REV_UP if target > revs else REV_DOWN) * delta)
	_load = move_toward(_load, pressed, LOAD_RESPONSE * delta)
	var level := volume_db + lerpf(-3.0, 2.0, revs)
	if car.is_nitro_active():
		level += NITRO_DB
	# Soma de potências: o volume total não afunda no meio da troca.
	_mix(_load_loops, LOAD_RPM, level, sqrt(_load))
	_mix(_coast_loops, COAST_RPM, level + COAST_DB, sqrt(1.0 - _load))


## Rotação (fração da máxima) que o motor busca.
static func target_revs(car: CarPhysics, running: bool, throttle: float) -> float:
	if not running:
		return lerpf(IDLE, FREE_REVS, throttle)
	if car.tumble == CarPhysics.Tumble.FLIP:
		# Rodas no ar: o motor dispara e depois morre até a marcha lenta.
		return lerpf(1.0, IDLE, clampf(car.tumble_progress() * 2.0, 0.0, 1.0))
	var target := maxf(car.rpm(), IDLE)
	if car.is_tumbling():
		return target
	return maxf(target, LAUNCH_REVS * throttle)


func _mix(
	loops: Array[AudioStreamPlayer], speeds: Array[float], level: float, share: float
) -> void:
	var gains := blend(revs, speeds)
	for i in loops.size():
		if gains[i] * share > 0.0001:
			_set_pitch(loops[i], revs / speeds[i])
		_set_gain(loops[i], level, gains[i] * share)


## Ganho de cada laço gravado nas rotações [param speeds] para se ouvir a
## rotação [param at]: só os dois vizinhos tocam, com potência total 1.
static func blend(at: float, speeds: Array[float]) -> Array[float]:
	var gains: Array[float] = []
	gains.resize(speeds.size())
	gains.fill(0.0)
	var last := speeds.size() - 1
	if at <= speeds[0]:
		gains[0] = 1.0
	elif at >= speeds[last]:
		gains[last] = 1.0
	else:
		var i := 0
		while at > speeds[i + 1]:
			i += 1
		var t := log(at / speeds[i]) / log(speeds[i + 1] / speeds[i])
		gains[i] = cos(t * PI / 2.0)
		gains[i + 1] = sin(t * PI / 2.0)
	return gains


## Só mexe no som que mudou: na versão web cada ajuste é uma chamada ao navegador.
static func _set_gain(p: AudioStreamPlayer, level: float, gain: float) -> void:
	_set_db(p, maxf(level + linear_to_db(gain), SILENT_DB) if gain > 0.0001 else SILENT_DB)


static func _set_db(p: AudioStreamPlayer, db: float) -> void:
	if absf(p.volume_db - db) > DB_STEP or (db == SILENT_DB and p.volume_db != db):
		p.volume_db = db


static func _set_pitch(p: AudioStreamPlayer, pitch: float) -> void:
	if absf(p.pitch_scale - pitch) > PITCH_STEP:
		p.pitch_scale = pitch


func _update_skid(car: CarPhysics, braking: bool, delta: float) -> void:
	var target := car.skid_level(braking, car.speed > _last_speed + 0.5)
	var spinning := car.is_tumbling()
	if car.tumble == CarPhysics.Tumble.FLIP:
		target = 0.0
	elif spinning:
		target = lerpf(1.0, 0.6, car.tumble_progress())
	var cornering := car.is_cornering_hard()
	if cornering and not _was_cornering:
		_skid_time = 0.0  # A curva fechada sempre começa com o som cheio.
	_was_cornering = cornering
	_skid_time = _skid_time + delta if target > 0.0 and not spinning else 0.0
	var tired := clampf((_skid_time - SKID_TIRES_AFTER) / SKID_TIRES_TIME, 0.0, 1.0)
	target *= lerpf(1.0, SKID_TIRED_CORNER if cornering else SKID_TIRED, tired)
	skid = move_toward(skid, target, (SKID_ATTACK if target > skid else SKID_RELEASE) * delta)
	var gains := skid_gains(
		(car.offroad and car.curb != CityCurb.SIDEWALK) or RoadSurface.is_loose(car),
		wet,
		snow,
		spinning
	)
	for surface: String in _skid_loops:
		var p: AudioStreamPlayer = _skid_loops[surface]
		# O pneu canta mais grave conforme o carro perde velocidade.
		_set_pitch(p, lerpf(0.8, 1.05, clampf(car.speed_percent(), 0.0, 1.0)))
		_set_gain(p, volume_db + SKID_DB, skid * float(gains[surface]))


## Quanto toca de cada som de derrapada no piso atual. No rodopio o pneu canta
## um pouco também na grama, porque o carro quase sempre começa a rodar nela.
static func skid_gains(offroad: bool, on_wet: bool, on_snow: bool, spinning: bool) -> Dictionary:
	var gains := {"road": 0.0, "wet": 0.0, "dirt": 0.0}
	if offroad or on_snow:
		gains.dirt = 1.0
		gains.road = 0.6 if spinning and not on_wet and not on_snow else 0.0
	elif on_wet:
		gains.wet = 1.0
	else:
		gains.road = 1.0
	return gains


func _play_events(car: CarPhysics, running: bool) -> void:
	# Em 2 jogadores os efeitos também tocam mais baixo.
	var level := volume_db + EVENT_DB
	var gear := car.gearbox.gear
	if running and gear != _last_gear:
		Audio.play("shift", 1.0, level - 6.0)
	_last_gear = gear
	if car.boost_count != _boosts:
		Audio.play("nitro", 1.0, level)
	_boosts = car.boost_count
	var flipping := car.tumble == CarPhysics.Tumble.FLIP
	if flipping and not _was_flipping:
		_landings = 0
		Audio.play("flip_hit", randf_range(0.95, 1.05), level + CRASH_DB)
		Audio.play("flip_air", 1.0, level)
	elif car.crashed and not _was_crashed:
		Audio.play("crash", randf_range(0.9, 1.1), level + CRASH_DB)
	if car.jolted:
		var usual := ["flip_land2", -4.0 if car.jolt_power >= 1.0 else -12.0]
		var jolt: Array = JOLTS.get(car.jolt_kind, usual)
		Audio.play(jolt[0], randf_range(1.0, 1.15), level + CRASH_DB + jolt[1])
	if car.aqua > 0.0 and not _was_floating:
		Audio.play("puddle", randf_range(0.95, 1.08), level + CRASH_DB - 3.0)
	_was_floating = car.aqua > 0.0
	if flipping:
		_play_landings(CarTumble.flip_landings(car.tumble_progress()), level)
	_was_flipping = flipping
	_was_crashed = car.crashed


## Capotagem: uma pancada a cada queda no chão, cada vez mais fraca, e a
## lataria arrastando depois da última.
func _play_landings(landings: int, level: float) -> void:
	if landings <= _landings:
		return
	_landings = landings
	var hit_level := level + CRASH_DB - 1.5 * (landings - 1)
	Audio.play("flip_land%d" % (landings - 1), randf_range(0.95, 1.05), hit_level)
	if landings < CarTumble.FLIP_HOPS:
		Audio.play("flip_air", randf_range(0.9, 1.1), level)
	else:
		Audio.play("flip_scrape", 1.0, level)


func stop() -> void:
	for p: AudioStreamPlayer in get_children():
		p.stop()
		p.stream = null


func _exit_tree() -> void:
	stop()
