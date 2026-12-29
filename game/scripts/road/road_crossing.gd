class_name RoadCrossing
extends RefCounted
## Faixas de pedestres nas ruas de cidade ([CityStreets]), com gente que
## atravessa correndo na frente dos carros.
##
## É difícil atropelar alguém: as pessoas só saem da calçada com tempo de chegar
## ao outro lado e, se um carro desvia para cima delas, aceleram ou voltam. Quem
## quase encosta numa delas freia no susto e perde velocidade. Só o jogador que
## acerta uma em cheio e em alta a atropela: leva multa e, na volta seguinte, a
## ambulância ([Ambulance]) está lá. Os rivais nunca atropelam.
##
## Cada faixa fica em `track.crossings` com `index` e `people`; os segmentos dela
## ganham `crossing` (a linha, ou [constant STOP_LINE]) e, onde alguém passa,
## `walkers`.

const PERSON := "person"  ## Em [member CarPhysics.jolt_kind]: freada de susto.
const HIT := "person_hit"  ## Idem: atropelou.
const PEOPLE := ["ped_fan", "ped_dress", "ped_student", "ped_office"]
const SIZE := 5  ## Segmentos de uma faixa.
const STOP_LINE := -2  ## A linha de retenção fica dois segmentos antes.
const BARS := 10
const BAR := 0.55  ## Fração de cada vão que a barra branca ocupa.
const EDGE := 0.96  ## Até onde vão as barras.
const SPACING := 95  ## Segmentos de rua para cada faixa.
const ROOM := 12  ## Segmentos livres de obstáculos em volta.
const TRIES := 30
const MAX_CURVE := 3.5
const SIGN_AHEAD := 40
const SIGN_OFFSET := 1.5
const HALF := 0.05  ## Meia largura de uma pessoa.
const KERB := 1.2  ## Onde esperam, em cima da calçada.
const RUN := 1.45  ## Meias larguras por segundo correndo.
const DASH := 3.4  ## No máximo, para escapar de um carro.
const START := [1.15, 1.8]  ## Saem quando o primeiro carro chega em tantos segundos.
const WINDOW := 0.3  ## Quanto dura a chance de sair.
const ESCAPE := 0.75  ## Com um carro a tantos segundos, tratam de sair da frente dele.
const MARGIN := 0.07  ## Folga entre a pessoa e o carro.
const BEHIND := 3.0 * Track.SEGMENT_LENGTH  ## O carro ainda conta logo depois de passar.
const SCARE_KEEP := 0.7  ## Velocidade que sobra da freada de susto.
const HIT_SPEED := 0.6  ## Fração da máxima a partir da qual atropela...
const HIT_CORE := 0.6  ## ...se pegar em cheio: fração do alcance do carro.
const DISTRACTED := 0.25  ## Chance de a pessoa decidir a fuga uma vez só.
const HIT_KEEP := 0.45  ## Velocidade que sobra.
const FINE := 2000  ## Multa por pessoa (só no campeonato).
const LEAP := 0.2  ## Quanto a pessoa salta para longe nessa hora.
const GAIT := 2.4  ## Passadas por segundo.
const NEAR_BAND := 3.0  ## Altura do segmento, em pixels, a partir da qual há desgaste.


static func install(track: Track, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d faixas de pedestres" % seed_value)
	var count := track.segments.size()
	var from := 0
	while from < count:
		if not track.segments[from].has("street"):
			from += 1
			continue
		var to := from
		while to < count and track.segments[to].has("street"):
			to += 1
		var spots := maxi(1, (to - from) / SPACING)
		for i in spots:
			var room := float(to - from) / spots
			_place(track, rng, int(from + room * i), int(from + room * (i + 1)))
		from = to


## Procura um lugar entre os segmentos [param from] e [param to].
static func _place(track: Track, rng: RandomNumberGenerator, from: int, to: int) -> void:
	for i in TRIES:
		var at := rng.randi_range(from + 4, maxi(from + 4, to - SIZE - 4))
		if _fits(track, at):
			_add(track, rng, at)
			return
	# Rua apertada: o sorteio não achou, então procura um por um.
	for at in range(from + 4, to - SIZE - 4):
		if _fits(track, at):
			_add(track, rng, at)
			return


static func _fits(track: Track, at: int) -> bool:
	if at < RoadHazard.FIRST or at + SIZE + ROOM >= track.segments.size():
		return false
	if absf(track.segments[at].curve) > MAX_CURVE:
		return false
	for k in range(at - ROOM, at + SIZE + ROOM):
		var seg := track.segments[k]
		if seg.has("hazards") or seg.has("surface") or not seg.has("street"):
			return false
		# Quem espera na calçada não pode ficar dentro da parede de uma passagem.
		if seg.scenery.any(func(obj): return SceneryCatalog.TYPES[obj.type].has("gap")):
			return false
	return RoadHazard.is_visible_from_afar(track, at)


static func _add(track: Track, rng: RandomNumberGenerator, at: int) -> void:
	var people: Array[Dictionary] = []
	var first := rng.randi_range(0, PEOPLE.size() - 1)
	for i in rng.randi_range(1, 3):
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var person := {
			"kind": PEOPLE[(first + i) % PEOPLE.size()],
			"index": at + 1 + i,
			"home": side * (KERB + 0.05 * i),
			"start": rng.randf_range(START[0], START[1]),
		}
		_send_home(person)
		people.append(person)
		track.segments[person.index]["walkers"] = [person]
	track.crossings.append({"index": at, "people": people})
	track.segments[at + STOP_LINE]["crossing"] = STOP_LINE
	for k in SIZE:
		track.segments[at + k]["crossing"] = k
	for side: float in [-1.0, 1.0]:
		track.add_scenery(at - SIGN_AHEAD, "sign_crossing", side * SIGN_OFFSET)


static func _send_home(person: Dictionary) -> void:
	person.merge(
		{"x": person.home, "dir": -signf(person.home), "running": false, "gait": 0.0}, true
	)
	person.erase("dash")
	person.erase("trips")


## Todos de volta ao lugar (corrida recomeçada).
static func reset(track: Track) -> void:
	Ambulance.reset(track)
	for crossing in track.crossings:
		for person: Dictionary in crossing.people:
			_send_home(person)


static func step(track: Track, racers: Array[Racer], dt: float) -> void:
	for crossing in track.crossings:
		var car: CarPhysics = null
		var eta := INF
		for racer in racers:
			if racer.car.speed < CarPhysics.MAX_SPEED * 0.05:
				continue
			var seconds := _arrival(track, crossing.index, racer)
			if seconds < eta:
				eta = seconds
				car = racer.car
		for person: Dictionary in crossing.people:
			if not person.running:
				if person.has("hurt"):
					continue  # Espera o socorro na calçada.
				# Só com a rua livre até o carro mais perto, que ainda está longe.
				if eta > person.start or eta < person.start - WINDOW:
					continue
				person.running = true
			_run(person, car, eta, dt)


## Segundos até [param racer] chegar na faixa (0 = em cima dela).
static func _arrival(track: Track, index: int, racer: Racer) -> float:
	var length := track.length()
	var gap := fposmod(index * Track.SEGMENT_LENGTH - racer.z(length), length)
	if gap > length - SIZE * Track.SEGMENT_LENGTH - BEHIND:
		return 0.0
	return gap / racer.car.speed


static func _run(person: Dictionary, car: CarPhysics, eta: float, dt: float) -> void:
	var pace := RUN
	if car and eta < ESCAPE and absf(person.x) < 1.0:
		# Distraída, não reage se o carro muda de direção depois; a quem vai reto
		# ela escapa do mesmo jeito.
		if not person.has("dash") or not _is_distracted(person):
			person["dash"] = _escape(person, car, eta)
		pace = person.dash
	person.x += person.dir * pace * dt
	person.gait = fposmod(person.gait + GAIT * pace / RUN * dt, 1.0)
	if person.x * person.dir >= absf(person.home):
		person.x = person.dir * absf(person.home)
		person.dir = -person.dir
		person.running = false
		person.erase("dash")
		person["trips"] = person.get("trips", 0) + 1


static func _is_distracted(person: Dictionary) -> bool:
	return RoadPaint.roll(person.index, person.get("trips", 0), 74) < DISTRACTED


## Velocidade para sair da frente do carro a tempo; volta se não der para passar.
static func _escape(person: Dictionary, car: CarPhysics, eta: float) -> float:
	var clear := HALF + CarPhysics.CAR_WIDTH / 2.0 + MARGIN
	var left := maxf(eta - 0.08, 0.02)
	var ahead: float = (car.x + person.dir * clear - person.x) * person.dir
	var back: float = (person.x - (car.x - person.dir * clear)) * person.dir
	if ahead > RUN * left and back < ahead:
		person.dir = -person.dir
		ahead = back
	return clampf(ahead / left, RUN, DASH)


## Freada de susto de quem passa raspando numa pessoa, que salta para longe.
static func touch(track: Track, racer: Racer) -> void:
	var car := racer.car
	if car.is_tumbling() or car.hazard_cooldown > 0.0 or car.speed_percent() < 0.05:
		return
	var length := track.length()
	var now := racer.z(length)
	var moved := fposmod(now - racer.render_z(0.0, length), length)
	if moved > length / 2.0:
		return
	var last := floori(now / Track.SEGMENT_LENGTH)
	for i in range(floori((now - moved) / Track.SEGMENT_LENGTH), last + 1):
		var seg := track.segments[posmod(i, track.segments.size())]
		for person: Dictionary in seg.get("walkers", []):
			var off := absf(person.x - car.x)
			if person.has("hurt") or off >= HALF + CarPhysics.CAR_WIDTH / 2.0:
				continue
			var crossing := _crossing_of(track, person)
			var hit := _is_hit(racer, off) and not crossing.has("rescue")
			person.dir = 1.0 if person.x >= car.x else -1.0
			person.x = car.x + person.dir * (HALF + CarPhysics.CAR_WIDTH / 2.0 + LEAP)
			person.running = absf(person.x) < absf(person.home)
			car.hazard_cooldown = RoadHazard.HIT_COOLDOWN
			car.speed *= HIT_KEEP if hit else SCARE_KEEP
			car.jolted = true
			car.jolt_power = 0.7 if hit else 0.4
			car.jolt_kind = HIT if hit else PERSON
			if hit:
				racer.people_hit += 1
				Ambulance.request(track, crossing, person, racer)
			return


static func _is_hit(racer: Racer, off: float) -> bool:
	if not racer.is_player or racer.finished or racer.car.speed_percent() < HIT_SPEED:
		return false
	return off < (HALF + CarPhysics.CAR_WIDTH / 2.0) * HIT_CORE


static func _crossing_of(track: Track, person: Dictionary) -> Dictionary:
	for crossing in track.crossings:
		if person.index >= crossing.index and person.index < crossing.index + SIZE:
			return crossing
	return {}


## Desenho da pessoa agora: "" = parada, esperando.
static func pose(person: Dictionary) -> String:
	if not person.running:
		return ""
	var frames := RoadHazard.GAIT_FRAMES
	return "%s_walk%d" % [person.kind, mini(int(person.gait * frames), frames - 1)]


## As barras brancas da faixa e, antes dela, a linha de retenção.
static func draw_ground(road: RoadRenderer, item: Dictionary, fog: float, light: float) -> void:
	var seg: Dictionary = item.seg
	var paint := road.lit("lane", fog, light)
	var ground := road.lit("road_light", fog, light)
	if seg.crossing == STOP_LINE:
		var line := {"p1": RoadPatches.point_at(item, 0.2), "p2": RoadPatches.point_at(item, 0.85)}
		var tone := paint.lerp(ground, 0.15)
		RoadPaint.stripe(road, line, seg, -EDGE, EDGE, -EDGE, EDGE, tone, 0.0)
		return
	var near: bool = item.p1.y - item.p2.y >= NEAR_BAND * PixelDetail.factor
	var gap := 2.0 * EDGE / BARS
	for i in BARS:
		var from := -EDGE + gap * (i + (1.0 - BAR) / 2.0)
		var to := from + gap * BAR
		# Os pneus gastam mais o meio de cada pista de rolamento.
		var worn := 0.08 + 0.22 * RoadPaint.roll(seg.index - seg.crossing, i, 50)
		var color := paint.lerp(ground, worn)
		RoadPaint.stripe(road, item, seg, from, to, from, to, color, 0.0)
		if not near:
			continue
		for chip in 2:
			if RoadPaint.roll(seg.index, i, 60 + chip) > 0.3:
				continue
			var t := 0.7 * RoadPaint.roll(seg.index, i, 62 + chip)
			var x := lerpf(from, to, 0.8 * RoadPaint.roll(seg.index, i, 64 + chip))
			var hole := {
				"p1": RoadPatches.point_at(item, t), "p2": RoadPatches.point_at(item, t + 0.3)
			}
			var end := minf(x + gap * 0.16, to)
			road.strip(hole, x, end, x + 0.004, end, paint.lerp(ground, 0.75))


static func draw_people(road: RoadRenderer, item: Dictionary, px_per_unit: float) -> void:
	for person: Dictionary in item.seg.walkers:
		if person.has("away"):
			continue
		var ground: float = item.p1.y - CityCurb.lift(item.seg, person.x, px_per_unit)
		if ground > item.clip + 1.0:
			continue
		var x: float = item.p1.x + item.p1.w * person.x
		if person.has("flight"):
			var from: float = item.p1.x + item.p1.w * person.flight.x
			Umbrella.draw_flight(road, person, from, ground, px_per_unit)
		if person.has("hurt"):
			Ambulance.draw_stars(road, x, ground, px_per_unit)
		if Umbrella.is_out(person):
			Umbrella.draw_person(road, person, x, ground, px_per_unit)
			continue
		SceneryCatalog.draw(
			road, person.kind, x, ground, px_per_unit, person.dir < 0.0, pose(person)
		)
