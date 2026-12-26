class_name CityCurb
extends RefCounted
## Meio-fio e calçada das ruas de cidade ([CityStreets]): um degrau de verdade,
## desenhado com altura, que segura e pune quem encosta nele.
##
## [method install] guarda em cada segmento da rua `curb` (altura na borda de
## perto e na de longe), `drains` (bueiros da calçada, [lado, tipo]) e `water`
## (lados em que corre água na sarjeta).

enum { NONE, SCRAPE, SIDEWALK }  ## Contato do carro (veja [member CarPhysics.curb]).

const COLORS := {
	"sidewalk_light": Color("b9b4aa"),
	"sidewalk_dark": Color("aca79d"),
	"curb": Color("f4f1e8"),
	"curb_bare": Color("d9b23a"),
	"curb_face": Color("716c66"),
	"gutter": Color("7f7c7b"),
	"lot": Color("8b877e"),
	"drain_hole": Color("16151a"),
	"drain_lid": Color("cfcabd"),
	"drain_iron": Color("5c6068"),
	"gutter_water": Color("7f9db0"),
}
const HEIGHT := 130.0  ## Do degrau, em unidades de mundo (o carro tem 500 de largura).
const RAMP := 3  ## Segmentos em que ele nasce e some, nas pontas da rua.
const AT := 1.09  ## Onde fica, em meias larguras; antes dele, a sarjeta.
const TOP := 0.05  ## Largura do topo pintado.
const DRAIN_GAP := [16, 34]  ## Segmentos entre um bueiro de calçada e o seguinte.
const WATER_RUN := 9  ## Segmentos de água correndo até o bueiro.
const SLABS := 3  ## Placas de concreto na largura da calçada.
const NEAR_BAND := 3.0  ## Altura do segmento, em pixels, a partir da qual há detalhe.

## Física. Os pneus encostam em TOUCH e sobem o degrau quando o carro passa de
## CLIMB (o mesmo limite do "fora da pista").
const TOUCH := 0.965
const CLIMB := 1.0
const RESIST := 0.35  ## Fração do movimento para fora que o degrau deixa passar.
const HIT_RATE := 0.25  ## Meias larguras por segundo: acima disso, encostar é batida.
const HIT_KEEP := 0.94
const HIT_DAMAGE := 0.01
const SCRAPE_DRAG := 0.22  ## Fração da máxima perdida por segundo raspando...
const SCRAPE_LIMIT := 0.6  ## ...até esta velocidade.
const CLIMB_KEEP := 0.8
const CLIMB_DAMAGE := 0.03
const WALK_DRAG := 0.3
const WALK_LIMIT := 0.42


static func install(
	track: Track, rng: RandomNumberGenerator, from: int, to: int, front: float
) -> void:
	for k in range(from, to):
		var near := clampf(minf(k - from, to - k) / float(RAMP), 0.0, 1.0)
		var far := clampf(minf(k + 1 - from, to - k - 1) / float(RAMP), 0.0, 1.0)
		var seg := track.segments[k]
		seg["curb"] = Vector2(near, far) * HEIGHT
		seg["walk_end"] = front
	for side: float in [-1.0, 1.0]:
		var at := from + RAMP + rng.randi_range(2, DRAIN_GAP[1])
		while at < to - RAMP - 2:
			var kind := rng.randi_range(0, 2)
			_add_drain(track, at, side, "grate" if kind == 0 else "inlet")
			if kind == 2:  # Boca dupla.
				_add_drain(track, at + 1, side, "inlet")
			for k in range(maxi(at - WATER_RUN, from), at):
				var seg := track.segments[k]
				seg["water"] = seg.get("water", []) + [side]
			at += rng.randi_range(DRAIN_GAP[0], DRAIN_GAP[1])


static func _add_drain(track: Track, at: int, side: float, kind: String) -> void:
	var seg := track.segments[at]
	seg["drains"] = seg.get("drains", []) + [[side, kind]]


## Quanto o chão da calçada sobe na tela em [param x] (0 na pista).
static func lift(seg: Dictionary, x: float, px_per_unit: float) -> float:
	if absf(x) < CLIMB or not seg.has("curb"):
		return 0.0
	return seg.curb.x * px_per_unit


## Contato de um carro que estava em [param from_x] no começo do tique e a
## [param start_speed].
static func touch(
	car: CarPhysics, seg: Dictionary, from_x: float, start_speed: float, dt: float
) -> void:
	var was := car.curb
	car.curb = NONE
	if not seg.has("curb") or car.tumble == CarPhysics.Tumble.FLIP or absf(car.x) < TOUCH:
		return
	var before := from_x * signf(car.x)
	if absf(car.x) <= CLIMB:
		if was == SIDEWALK:
			_jolt(car, "curb_drop", 1.0, 0.0, 0.7)
		car.curb = SCRAPE
		var outward := absf(car.x) - before
		if outward > 0.0:
			car.x = signf(car.x) * (before + outward * RESIST)
			if was == NONE and outward > HIT_RATE * dt:
				_jolt(car, "curb_touch", HIT_KEEP, HIT_DAMAGE, 0.6)
		_drag(car, SCRAPE_LIMIT, SCRAPE_DRAG, start_speed, dt)
		return
	if was != SIDEWALK and before <= CLIMB:
		_jolt(car, "curb", CLIMB_KEEP, CLIMB_DAMAGE, 1.8)
	car.curb = SIDEWALK
	_drag(car, WALK_LIMIT, WALK_DRAG, start_speed, dt)


## O acelerador não vence: a velocidade cai até [param limit].
static func _drag(
	car: CarPhysics, limit: float, rate: float, start_speed: float, dt: float
) -> void:
	var most := limit * CarPhysics.MAX_SPEED
	if car.speed > most:
		car.speed = maxf(most, minf(car.speed, start_speed - rate * CarPhysics.MAX_SPEED * dt))


static func _jolt(car: CarPhysics, kind: String, keep: float, damage: float, power: float) -> void:
	if car.speed_percent() < 0.05:
		return
	car.jolted = true
	car.jolt_kind = kind
	car.jolt_power = power
	car.speed *= keep
	car.add_damage(damage)


## Sarjeta e o chão plano que fica por baixo da calçada.
static func draw_ground(road: RoadRenderer, item: Dictionary, fog: float, light: float) -> void:
	var gutter := road.lit("gutter", fog, light)
	var lot := road.lit("lot", fog, light)
	for side: float in [-1.0, 1.0]:
		_flat(road, item, side, AT, CityStreets.LOT, lot)
		_flat(road, item, side, 1.0, AT, gutter)
	for side: float in item.seg.get("water", []):
		var water := road.lit("gutter_water", fog, light)
		_flat(road, item, side, AT - 0.045, AT, water)
		_flat(road, item, side, AT - 0.03, AT - 0.018, water.lightened(0.25))


static func _flat(
	road: RoadRenderer, item: Dictionary, side: float, from: float, to: float, color: Color
) -> void:
	var a := minf(side * from, side * to)
	var b := maxf(side * from, side * to)
	road.strip(item, a, b, a, b, color)


## O degrau e a calçada de um segmento. Chamado de longe para perto, depois do
## chão todo, porque o que está em pé tapa o que vem atrás.
static func draw(road: RoadRenderer, item: Dictionary, fog: float, light: float) -> void:
	var seg: Dictionary = item.seg
	var walk := road.lit("sidewalk_dark" if seg.dark else "sidewalk_light", fog, light)
	var lot := road.lit("lot", fog, light)
	var face := road.lit("curb_face", fog, light)
	# Pintado de branco e de amarelo, um trecho de cada.
	var top := road.lit("curb_bare" if seg.dark else "curb", fog, light)
	var near: bool = item.p1.y - item.p2.y >= NEAR_BAND * PixelDetail.factor
	var p1: Dictionary = item.p1
	var camera: float = (road.get_viewport_rect().size.x / 2.0 - p1.x) / maxf(p1.w, 1.0)
	for side: float in [-1.0, 1.0]:
		var slab := Slab.new(road, item, side)
		slab.top(seg.walk_end, CityStreets.LOT, 0.0, 1.0, lot)
		slab.top(AT + TOP, seg.walk_end, 0.0, 1.0, walk)
		if near:
			_draw_slabs(slab, seg, walk)
		slab.top(AT, AT + TOP, 0.0, 1.0, top)
		# Do outro lado do degrau a frente dele não se vê.
		if side * camera < AT:
			slab.face(0.0, 1.0, 0.0, 1.0, face)
			slab.face(0.0, 1.0, 0.8, 1.0, top.darkened(0.12))
		if near:
			for drain: Array in seg.get("drains", []):
				if drain[0] == side:
					_draw_drain(slab, drain[1], road, fog, light)


## Placas de concreto de tons pouco diferentes, com as juntas.
static func _draw_slabs(slab: Slab, seg: Dictionary, walk: Color) -> void:
	var joint := walk.darkened(0.22)
	var from := AT + TOP
	var width: float = (seg.walk_end - from) / SLABS
	for i in SLABS:
		var h := absi(hash(seg.index * 13 + i * 5 + int(slab.side) * 3)) % 5
		if h < 2:
			var tone := walk.darkened(0.06) if h == 0 else walk.lightened(0.09)
			slab.top(from + i * width, from + (i + 1) * width, 0.0, 1.0, tone)
		if i > 0:
			slab.top(from + i * width, from + i * width + 0.008, 0.0, 1.0, joint)
	slab.top(from, seg.walk_end, 0.0, 0.05, joint)


## Bueiro da calçada. "inlet" é a boca de lobo: o vão na frente do meio-fio e,
## em cima, o tampão retangular de concreto. "grate" é a grelha de ferro na
## sarjeta, com o tampão de ferro na calçada.
static func _draw_drain(
	slab: Slab, kind: String, road: RoadRenderer, fog: float, light: float
) -> void:
	var hole := road.lit("drain_hole", fog, light)
	var iron := road.lit("drain_iron", fog, light)
	var inlet := kind == "inlet"
	var lid := road.lit("drain_lid", fog, light) if inlet else iron
	if inlet:
		slab.face(0.1, 0.9, 0.0, 0.78, hole)
		slab.flat(AT - 0.05, AT, 0.06, 0.94, hole.lerp(road.lit("gutter", fog, light), 0.45))
	else:
		slab.flat(1.0, AT - 0.005, 0.06, 0.94, iron)
		for i in 6:
			var t := 0.12 + i * 0.135
			slab.flat(1.008, AT - 0.013, t, t + 0.085, hole)
	var from := AT + TOP + 0.015
	var to := from + 0.21
	slab.top(from, to, 0.08, 0.92, hole)  # A fresta em volta do tampão.
	slab.top(from + 0.008, to - 0.008, 0.12, 0.88, lid)
	slab.top(from + 0.008, to - 0.008, 0.12, 0.2, lid.darkened(0.25))
	slab.top(from + 0.008, to - 0.008, 0.82, 0.88, lid.lightened(0.2))
	if inlet:  # Dois furos de içar.
		for x: float in [0.05, 0.14]:
			slab.top(from + x, from + x + 0.022, 0.46, 0.6, hole)
		return
	for i in 4:  # Chapa xadrez.
		var x := from + 0.022 + i * 0.044
		var t := 0.3 if i % 2 == 0 else 0.55
		slab.top(x, x + 0.03, t, t + 0.12, lid.lightened(0.28))


## Desenha partes de um segmento da calçada, no lado [member side]: medidas de
## través em meias larguras, `t` ao longo (0 = perto, 1 = longe) e a altura em
## fração do degrau.
class Slab:
	var side: float
	var _road: RoadRenderer
	var _item: Dictionary

	func _init(road: RoadRenderer, item: Dictionary, which: float) -> void:
		_road = road
		_item = item
		side = which

	## Em cima da calçada, de [param from] a [param to].
	func top(from: float, to: float, t1: float, t2: float, color: Color) -> void:
		_area(from, to, t1, t2, 1.0, color)

	## No chão, ao pé do degrau.
	func flat(from: float, to: float, t1: float, t2: float, color: Color) -> void:
		_area(from, to, t1, t2, 0.0, color)

	## Na frente do degrau, da altura [param low] à [param high].
	func face(t1: float, t2: float, low: float, high: float, color: Color) -> void:
		var near := _edge(t1)
		var far := _edge(t2)
		_road.quad_points(
			_at(near, AT, low), _at(near, AT, high), _at(far, AT, high), _at(far, AT, low), color
		)

	func _area(from: float, to: float, t1: float, t2: float, up: float, color: Color) -> void:
		var near := _edge(t1)
		var far := _edge(t2)
		_road.quad_points(
			_at(near, from, up), _at(near, to, up), _at(far, to, up), _at(far, from, up), color
		)

	func _at(edge: Vector4, x: float, up: float) -> Vector2:
		return Vector2(edge.x + edge.z * x * side, edge.y - roundf(edge.w * up))

	## x, y, meia largura da pista e altura do degrau, em pixels, em [param t].
	func _edge(t: float) -> Vector4:
		var p1: Dictionary = _item.p1
		var p2: Dictionary = _item.p2
		var k := RoadPatches.screen_share(_item, t)
		var w := lerpf(p1.w, p2.w, k)
		var rise: float = lerpf(_item.seg.curb.x, _item.seg.curb.y, t) * w / Track.ROAD_WIDTH
		return Vector4(lerpf(p1.x, p2.x, k), lerpf(p1.y, p2.y, k), w, rise)
