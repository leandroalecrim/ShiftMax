class_name SandDune
extends RefCounted
## Montes de areia na beira da pista: o carro que bate neles não para, mas
## perde muita velocidade, e o monte se desfaz e fica baixo até o fim da corrida.
##
## O estado fica no próprio objeto do cenário, em `broken` (segundos desde a
## batida; sem o campo = inteiro).

const TYPE := "dune"
const SAND := [Color("f4e6c2"), Color("ecd8a8"), Color("c9b484"), Color("a8946a")]
const KEEP := 0.5  ## Velocidade que sobra de quem pega o meio do monte.
const GRAZE_KEEP := 0.85  ## E de quem só passa pela beira.
const POWER := 1.7  ## Tamanho do pulo.
## O monte tem fundura: o carro o toca este tanto de segmentos antes do meio, e
## ainda dá para ver a areia caindo à frente.
const DEPTH := 4
const STAGES := [0.07, 0.17]  ## Segundos em que o desenho muda (dune_break1 a 3).


## Bate nos montes que o carro, no segmento [param at], já está tocando.
static func check(car: CarPhysics, at: int, track: Track) -> void:
	for k in DEPTH + 1:
		for obj: Dictionary in track.segments[(at + k) % track.segments.size()].scenery:
			if obj.type == TYPE:
				touch(car, obj, track)


static func touch(car: CarPhysics, dune: Dictionary, track: Track) -> void:
	if dune.has("broken") or car.speed_percent() < 0.05:
		return
	var half := SceneryCatalog.width_in_road_units(TYPE) / 2.0
	var reach := half + CarPhysics.CAR_WIDTH / 2.0
	var off := absf(car.x - dune.offset)
	if off >= reach:
		return
	dune["broken"] = 0.0
	track.broken_dunes.append(dune)
	car.speed *= lerpf(KEEP, GRAZE_KEEP, clampf(off / reach, 0.0, 1.0))
	car.jolted = true
	car.jolt_kind = TYPE
	car.jolt_power = POWER


static func step(track: Track, dt: float) -> void:
	for dune in track.broken_dunes:
		dune.broken += dt


## Montes inteiros de novo (corrida recomeçada).
static func reset(track: Track) -> void:
	for dune in track.broken_dunes:
		dune.erase("broken")
	track.broken_dunes.clear()


## Desenho do objeto [param obj] agora ("" = o normal).
static func pose(obj: Dictionary) -> String:
	if not obj.has("broken"):
		return ""
	var stage := 1
	for time: float in STAGES:
		stage += 1 if obj.broken >= time else 0
	return "dune_break%d" % stage
