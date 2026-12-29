class_name ShyAnimals
extends RefCounted
## Nenhum bicho é atropelado. Aqui ficam a conta da fuga, usada também pelos que
## atravessam a pista ([RoadHazard]), e os que vivem na beira, no cenário: eles
## correm para longe de um carro que sai da pista na direção deles.
##
## O estado dos da beira fica no próprio objeto: `fled` (onde estava antes de
## fugir) e `gait`.

const KINDS := ["caiman", "capybara", "coati", "hereford", "jabiru", "jaguar", "maned_wolf", "zebu"]
const MARGIN := 0.06  ## Folga entre o carro e o bicho que escapou.
const DASH := 6.0  ## Fuga mais rápida, em meias larguras por segundo.
const FAR := 2.4  ## Até onde um carro empurra a fuga de quem estava na pista.
const RUN := 2.2
const REACTION := 0.6
const AHEAD_MIN := 8  ## Segmentos.


## Distância do meio do carro ao meio do bicho sem encostar.
static func clearance(half: float) -> float:
	return half + CarPhysics.CAR_WIDTH / 2.0 + MARGIN


## Velocidade para o bicho em [param x] sair da frente do carro em [param eta]
## segundos, sem ir mais devagar que [param run]. Muda `dir` de [param animal]
## se só der tempo para o outro lado.
static func escape(
	animal: Dictionary, x: float, half: float, car: CarPhysics, eta: float, run: float
) -> float:
	var left := maxf(eta - 0.05, 0.02)
	var clear := clearance(half)
	var ahead: float = clear - (x - car.x) * animal.dir
	var back: float = clear + (x - car.x) * animal.dir
	if ahead > DASH * left and back < ahead:
		animal.dir = -animal.dir
		ahead = back
	return clampf(ahead / left, run, maxf(run, DASH))


## Afasta os bichos da beira que estão na frente de quem saiu da pista.
static func step(track: Track, racers: Array[Racer], dt: float) -> void:
	var count := track.segments.size()
	for racer in racers:
		var car := racer.car
		if absf(car.x) < 0.9 or car.speed_percent() < 0.02:
			continue
		var at := int(racer.z(track.length()) / Track.SEGMENT_LENGTH)
		var ahead := maxi(AHEAD_MIN, int(car.speed * REACTION / Track.SEGMENT_LENGTH))
		for k in ahead + 1:
			for obj: Dictionary in track.segments[(at + k) % count].scenery:
				if obj.type in KINDS:
					_flee(obj, car, k * Track.SEGMENT_LENGTH / car.speed, dt)


## Corre para fora, sempre para longe da pista.
static func _flee(obj: Dictionary, car: CarPhysics, eta: float, dt: float) -> void:
	var out := 1.0 if obj.offset >= 0.0 else -1.0
	var missing: float = (
		clearance(SceneryCatalog.width_in_road_units(obj.type) / 2.0) - (obj.offset - car.x) * out
	)
	if signf(car.x) != out or missing <= 0.0:
		return
	if not obj.has("fled"):
		obj["fled"] = obj.offset
		obj["gait"] = 0.0
	obj.offset += out * minf(missing, clampf(missing / maxf(eta - 0.05, 0.02), RUN, DASH) * dt)
	obj.gait = fposmod(obj.gait + RoadHazard.GAIT_RUN * dt, 1.0)


## Todos de volta ao lugar (corrida recomeçada).
static func reset(track: Track) -> void:
	for seg in track.segments:
		for obj: Dictionary in seg.scenery:
			if obj.has("fled"):
				obj.offset = obj.fled
				obj.erase("fled")
				obj.erase("gait")


## Bicho que fugiu, virado para fora da pista. Tuiuiú e onça não têm passo desenhado.
static func draw(ci: CanvasItem, obj: Dictionary, x: float, bottom: float, k: float) -> void:
	var pose := ""
	if RoadHazard.ANIMALS.has(obj.type):
		pose = "%s_walk%d" % [obj.type, int(obj.gait * RoadHazard.GAIT_FRAMES)]
	SceneryCatalog.draw(ci, obj.type, x, bottom, k, obj.offset < 0.0, pose)
