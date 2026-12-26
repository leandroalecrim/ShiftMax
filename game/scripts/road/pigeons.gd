class_name Pigeons
extends RefCounted
## Bandos de pombas nas ruas de cidade ([CityStreets]): ciscam na calçada e no
## asfalto e levantam voo quando um carro se aproxima. Não atrapalham ninguém.
##
## Cada bando fica em `track.flocks` com `index`, `birds` e `fly` (segundos desde
## o susto; -1 = no chão); os segmentos dele ganham `pigeons`, com
## [bando, pomba].

const TYPE := "pigeon"
const SPACING := 70  ## Segmentos de rua para cada bando.
const SIZE := 4  ## Segmentos por onde ele se espalha.
const COUNT := [5, 10]
## Meio do bando: nas calçadas e nas beiras da pista.
const SPOTS := [-1.22, 1.22, -0.8, 0.8, 0.25, -0.25]
const SPREAD := 0.24
const ALARM := 0.5  ## Levantam voo com o primeiro carro a tantos segundos...
const STAGGER := 0.18  ## ...as últimas um pouco depois.
const RISE := 1500.0  ## Unidades de mundo por segundo.
const DRIFT := 0.7  ## Meias larguras por segundo para o lado.
const AWAY := 1.6  ## Segundos até sumirem no céu.
const BACK := 7.0  ## Segundos até o bando voltar...
const CALM := 3.0  ## ...se nenhum carro chegar antes disso.
const FLAPS := 7.0  ## Batidas de asa por segundo.
const FRAMES := 4
const HEARD := 60.0 * Track.SEGMENT_LENGTH  ## Distância de onde se ouve a revoada.


static func install(track: Track, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d pombas" % seed_value)
	var next := rng.randi_range(10, SPACING)
	for seg in track.segments:
		if not seg.has("street"):
			continue
		next -= 1
		if next > 0 or not _fits(track, seg.index):
			continue
		_add(track, rng, seg.index)
		next = rng.randi_range(SPACING / 2, SPACING * 3 / 2)


static func _fits(track: Track, at: int) -> bool:
	if at < 20 or at + SIZE >= track.segments.size():
		return false
	if RoadWorks.touches(track, at, at + SIZE):
		return false
	for k in range(at, at + SIZE):
		var seg := track.segments[k]
		if not seg.has("street") or seg.has("hazards") or seg.has("crossing"):
			return false
	return true


static func _add(track: Track, rng: RandomNumberGenerator, at: int) -> void:
	var flock := {"index": at, "fly": -1.0, "birds": []}
	var middle: float = SPOTS[rng.randi_range(0, SPOTS.size() - 1)]
	for i in rng.randi_range(COUNT[0], COUNT[1]):
		var bird := {
			"x": middle + rng.randf_range(-SPREAD, SPREAD),
			"wait": rng.randf_range(0.0, STAGGER),
			"beat": rng.randf(),
			"left": rng.randf() < 0.5,
			"side": rng.randf_range(0.4, 1.0) * (1.0 if middle > 0.0 else -1.0),
		}
		flock.birds.append(bird)
		var seg := track.segments[at + rng.randi_range(0, SIZE - 1)]
		if not seg.has("pigeons"):
			seg["pigeons"] = []
		seg.pigeons.append([flock, bird])
	track.flocks.append(flock)


static func reset(track: Track) -> void:
	for flock in track.flocks:
		flock.fly = -1.0
		flock.erase("alarm")


static func step(track: Track, racers: Array[Racer], dt: float) -> void:
	for flock in track.flocks:
		if flock.fly >= 0.0:
			flock.fly += dt
			if flock.fly < BACK or _arrival(track, flock.index, racers) < CALM:
				continue
			flock.fly = -1.0
		if _arrival(track, flock.index, racers) < ALARM:
			flock.fly = 0.0
			flock["alarm"] = true


## Segundos até o primeiro carro chegar ao bando.
static func _arrival(track: Track, index: int, racers: Array[Racer]) -> float:
	var length := track.length()
	var best := INF
	for racer in racers:
		if racer.car.speed > CarPhysics.MAX_SPEED * 0.05:
			var gap := fposmod(index * Track.SEGMENT_LENGTH - racer.z(length), length)
			best = minf(best, gap / racer.car.speed)
	return best


## Um bando perto da posição [param z] acabou de levantar voo (avisa uma vez só).
static func startled_near(track: Track, z: float) -> bool:
	var heard := false
	for flock in track.flocks:
		if flock.has("alarm"):
			var gap := fposmod(flock.index * Track.SEGMENT_LENGTH - z, track.length())
			if gap < HEARD:
				flock.erase("alarm")
				heard = true
			elif flock.fly > 0.5:
				flock.erase("alarm")
	return heard


static func draw(road: RoadRenderer, item: Dictionary, px_per_unit: float) -> void:
	for pair: Array in item.seg.pigeons:
		var bird: Dictionary = pair[1]
		var time: float = pair[0].fly - bird.wait
		var x: float = bird.x
		var ground: float = item.p1.y - CityCurb.lift(item.seg, x, px_per_unit)
		var pose := ""
		if time > 0.0:
			if pair[0].fly > AWAY:
				continue
			x += bird.side * DRIFT * time
			ground -= (RISE * time * (0.35 + 0.65 * minf(time * 2.0, 1.0))) * px_per_unit
			pose = "pigeon_fly%d" % (int((time * FLAPS + bird.beat) * FRAMES) % FRAMES)
		elif ground > item.clip + 1.0:
			continue
		elif fposmod(road.anim_time * 0.9 + bird.beat, 1.0) < 0.4:
			pose = "pigeon_peck"
		var left: bool = bird.side < 0.0 if time > 0.0 else bird.left
		SceneryCatalog.draw(road, TYPE, item.p1.x + item.p1.w * x, ground, px_per_unit, left, pose)
