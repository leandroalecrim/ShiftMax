class_name CityCurb
extends RefCounted
## Meio-fio e calçada das ruas de cidade ([CityStreets]): um degrau de verdade,
## desenhado com altura, que segura e pune quem encosta nele.
##
## [method install] guarda em cada segmento da rua `curb` (altura na borda de
## perto e na de longe), `drains` (bueiros da calçada, [lado, tipo]) e `water`
## (lados em que corre água na sarjeta) e `paving` (piso de cada lado).

enum { NONE, SCRAPE, SIDEWALK }  ## Contato do carro (veja [member CarPhysics.curb]).

const COLORS := {
	"walk_slabs": Color("aca79c"),
	"walk_cement": Color("9b9891"),
	"walk_tiles": Color("a07f70"),
	"walk_stones": Color("bdb8ab"),
	"walk_dirt": Color("8a745a"),
	"walk_weed": Color("5f7d3c"),
	"curb": Color("b4afa4"),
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
const TOP := 0.05  ## Largura do topo das pedras do meio-fio.
const DRAIN_GAP := [16, 34]  ## Segmentos entre um bueiro de calçada e o seguinte.
const WATER_RUN := 9  ## Segmentos de água correndo até o bueiro.
const OPEN_SHARE := 0.25  ## Bocas de lobo sem o tampão da calçada.
const LID_AT := 0.15  ## Meio do tampão, a partir do meio-fio.
const SLABS := 3  ## Placas de concreto na largura da calçada.
## Cada dono faz a sua calçada: o piso muda de um lote para o outro. O peso é
## a chance de cada um.
const PAVINGS := [["slabs", 5], ["cement", 4], ["stones", 2], ["tiles", 2], ["dirt", 1]]
const LOT_SIZE := [7, 18]  ## Segmentos de cada lote.
const UNEVEN := [0.78, 1.12]  ## Variação da altura, em fração de HEIGHT.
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
	var rise := 1.0
	for k in range(from, to):
		var near := clampf(minf(k - from, to - k) / float(RAMP), 0.0, 1.0)
		var far := clampf(minf(k + 1 - from, to - k - 1) / float(RAMP), 0.0, 1.0)
		var seg := track.segments[k]
		# Terreno desnivelado: cada emenda numa altura, igual para os vizinhos.
		var next := rng.randf_range(UNEVEN[0], UNEVEN[1])
		seg["curb"] = Vector2(near * rise, far * next) * HEIGHT
		rise = next
		seg["walk_end"] = front
	for side: float in [-1.0, 1.0]:
		var lot := from
		while lot < to:
			var paving := CityStreets.pick(rng, PAVINGS)
			var end := mini(lot + rng.randi_range(LOT_SIZE[0], LOT_SIZE[1]), to)
			for k in range(lot, end):
				var seg := track.segments[k]
				if not seg.has("paving"):
					seg["paving"] = {}
				seg.paving[side] = paving
			lot = end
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


## A boca de lobo [param drain] ([lado, tipo]) está sem o tampão?
static func is_open(seg: Dictionary, drain: Array) -> bool:
	return drain[1] == "inlet" and _roll(seg, drain[0], 70) < OPEN_SHARE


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
	var lot := road.lit("lot", fog, light)
	var near: bool = item.p1.y - item.p2.y >= NEAR_BAND * PixelDetail.factor
	var p1: Dictionary = item.p1
	var camera: float = (road.vanishing_point().x - p1.x) / maxf(p1.w, 1.0)
	if not near:
		_draw_far(road, item, fog, light, camera, lot)
		return
	for side: float in [-1.0, 1.0]:
		var slab := Slab.new(road, item, side)
		var paving: String = seg.paving[side]
		var walk := road.lit("walk_" + paving, fog, light)
		slab.top(seg.walk_end, CityStreets.LOT, 0.0, 1.0, lot)
		slab.top(AT + TOP, seg.walk_end, 0.0, 1.0, walk)
		_draw_paving(slab, seg, paving, walk)
		_draw_wear(slab, seg, road, fog, light)
		_draw_stone(slab, seg, road, fog, light, side * camera < AT)
		for drain: Array in seg.get("drains", []):
			if drain[0] == side:
				_draw_drain(slab, drain[1], is_open(seg, drain), road, fog, light)


## De longe só aparecem o lote, a calçada e a pedra, sem detalhe. É a maioria dos
## segmentos, então as contas do [Slab] vêm direto aqui.
static func _draw_far(
	road: RoadRenderer, item: Dictionary, fog: float, light: float, camera: float, lot: Color
) -> void:
	var seg: Dictionary = item.seg
	var p1: Dictionary = item.p1
	var p2: Dictionary = item.p2
	var x1: float = p1.x
	var x2: float = p2.x
	var low1: float = p1.y
	var low2: float = p2.y
	var w1: float = p1.w
	var w2: float = p2.w
	var y1 := low1 - roundf(seg.curb.x * w1 / Track.ROAD_WIDTH)
	var y2 := low2 - roundf(seg.curb.y * w2 / Track.ROAD_WIDTH)
	var stone := road.lit("curb", fog, light)
	var front := road.lit("curb_face", fog, light)
	for side: float in [-1.0, 1.0]:
		var near := w1 * side
		var far := w2 * side
		var end: float = seg.walk_end
		var a1 := Vector2(x1 + near * AT, y1)
		var a2 := Vector2(x2 + far * AT, y2)
		var b1 := Vector2(x1 + near * (AT + TOP), y1)
		var b2 := Vector2(x2 + far * (AT + TOP), y2)
		var c1 := Vector2(x1 + near * end, y1)
		var c2 := Vector2(x2 + far * end, y2)
		var d1 := Vector2(x1 + near * CityStreets.LOT, y1)
		var d2 := Vector2(x2 + far * CityStreets.LOT, y2)
		road.quad_points(c1, d1, d2, c2, lot)
		road.quad_points(b1, c1, c2, b2, road.lit("walk_" + seg.paving[side], fog, light))
		var tone := 0.84 + 0.22 * _roll(seg, side, 1)
		var tint := Color(tone, tone, tone)
		road.quad_points(a1, b1, b2, a2, stone * tint)
		if side * camera < AT:
			road.quad_points(Vector2(a1.x, low1), a1, a2, Vector2(a2.x, low2), front * tint)


## Sorteio fixo de um detalhe do segmento, de 0 a 1.
static func _roll(seg: Dictionary, side: float, what: int) -> float:
	return absi(hash(Vector3i(seg.index, int(side), what))) % 1000 / 1000.0


## Pedra do meio-fio: concreto cru, cada uma num tom, com a emenda, cantos
## lascados e, de vez em quando, uma faltando. [param seen]: a frente aparece.
static func _draw_stone(
	slab: Slab, seg: Dictionary, road: RoadRenderer, fog: float, light: float, seen: bool
) -> void:
	var tone := 0.84 + 0.22 * _roll(seg, slab.side, 1)
	var top := road.lit("curb", fog, light) * Color(tone, tone, tone)
	var face := road.lit("curb_face", fog, light) * Color(tone, tone, tone)
	var dirt := road.lit("walk_dirt", fog, light)
	if not seg.has("drains") and _roll(seg, slab.side, 2) < 0.07:
		top = dirt.darkened(0.1)  # Pedra arrancada: só a terra.
		face = dirt.darkened(0.35)
	slab.top(AT, AT + TOP, 0.0, 1.0, top)
	if seen:
		slab.face(0.0, 1.0, 0.0, 1.0, face)
	slab.top(AT, AT + TOP, 0.0, 0.05, face.darkened(0.3))
	if not seen:
		return
	slab.face(0.0, 0.05, 0.0, 1.0, face.darkened(0.35))
	slab.face(0.0, 1.0, 0.0, 0.22, face.darkened(0.2))  # Sujeira da enxurrada.
	if _roll(seg, slab.side, 3) < 0.4:  # Canto lascado.
		var t := 0.1 + 0.6 * _roll(seg, slab.side, 4)
		var size := 0.1 + 0.14 * _roll(seg, slab.side, 5)
		slab.face(t, t + size, 0.62, 1.0, face.darkened(0.12))
		slab.shape([AT, t, AT + TOP * 0.7, t + size * 0.4, AT, t + size], face.lightened(0.12))


## Desenho próprio de cada piso.
static func _draw_paving(slab: Slab, seg: Dictionary, paving: String, walk: Color) -> void:
	var from := AT + TOP
	var width: float = seg.walk_end - from
	var joint := walk.darkened(0.25)
	match paving:
		"slabs":  # Placas de concreto, desencontradas e em tons diferentes.
			for i in SLABS:
				var x := from + width * i / SLABS
				var tone := 0.86 + 0.24 * _roll(seg, slab.side, 10 + i)
				var color := walk * Color(tone, tone, tone)
				var t := 0.35 * _roll(seg, slab.side, 20 + i)
				slab.top(x, x + width / SLABS, t, 1.0, color)
				slab.top(x, x + width / SLABS, t, t + 0.06, joint)
				slab.top(x, x + 0.009, 0.0, 1.0, joint)
		"cement":  # Cimentado com manchas de reparo.
			if _roll(seg, slab.side, 10) < 0.4:
				var x := from + width * 0.6 * _roll(seg, slab.side, 11)
				var tone := walk.lightened(0.1) if seg.index % 2 == 0 else walk.darkened(0.12)
				slab.shape([x, 0.1, x + 0.3, 0.0, x + 0.26, 0.8, x + 0.05, 0.95], tone)
			if seg.index % 4 == 0:
				slab.top(from, seg.walk_end, 0.0, 0.05, joint)
		"tiles":  # Ladrilho de cerâmica, com peças trocadas.
			for i in 7:
				var x := from + width * i / 7.0
				var tone := 0.8 + 0.32 * _roll(seg, slab.side, 10 + i)
				var color := walk * Color(tone, tone, tone)
				slab.top(x, x + width / 7.0, 0.0, 0.5, color)
				slab.top(x, x + 0.007, 0.0, 1.0, joint)
			slab.top(from, seg.walk_end, 0.47, 0.52, joint)
			slab.top(from, seg.walk_end, 0.0, 0.05, joint)
		"stones":  # Mosaico de pedrinhas, gasto e com falhas.
			for i in 16:
				var x := from + (width - 0.05) * _roll(seg, slab.side, 60 + i)
				var t := 0.82 * _roll(seg, slab.side, 80 + i)
				var color := walk.lightened(0.16) if i % 3 == 0 else walk.darkened(0.1 + 0.02 * i)
				slab.top(x, x + 0.026, t, t + 0.15, color)
		"dirt":  # Sem calçamento: terra batida com restos de cimento.
			for i in 3:
				var x := from + (width - 0.15) * _roll(seg, slab.side, 10 + i)
				var t := 0.6 * _roll(seg, slab.side, 20 + i)
				var color := walk.darkened(0.15) if i % 2 == 0 else walk.lightened(0.12)
				slab.shape([x, t + 0.1, x + 0.1, t, x + 0.15, t + 0.25, x + 0.03, t + 0.35], color)


## O desgaste, em qualquer piso: rachaduras, buracos na calçada e mato.
static func _draw_wear(
	slab: Slab, seg: Dictionary, road: RoadRenderer, fog: float, light: float
) -> void:
	if seg.has("drains"):
		return
	var from := AT + TOP
	var width: float = seg.walk_end - from
	var dirt := road.lit("walk_dirt", fog, light)
	var kind := _roll(seg, slab.side, 40)
	var x := from + 0.04 + (width - 0.35) * _roll(seg, slab.side, 41)
	if kind < 0.16:  # Falta um pedaço: a borda quebrada na sombra e a terra.
		slab.shape(
			[x, 0.2, x + 0.16, 0.02, x + 0.29, 0.3, x + 0.25, 0.85, x + 0.08, 0.95, x - 0.02, 0.6],
			dirt.darkened(0.5)
		)
		slab.shape(
			[
				x + 0.02,
				0.24,
				x + 0.16,
				0.08,
				x + 0.27,
				0.32,
				x + 0.23,
				0.7,
				x + 0.08,
				0.78,
				x,
				0.55
			],
			dirt
		)
	elif kind < 0.45:  # Rachadura em zigue-zague.
		var crack := road.lit("curb_face", fog, light).darkened(0.35)
		var at := x
		for i in 4:
			var next := at + 0.13 * (_roll(seg, slab.side, 42 + i) - 0.35)
			var t := i * 0.25
			slab.shape([at, t, at + 0.01, t, next + 0.01, t + 0.25, next, t + 0.25], crack)
			at = next
	if _roll(seg, slab.side, 50) < 0.22:  # Mato na emenda do meio-fio ou no muro.
		var weed := road.lit("walk_weed", fog, light)
		var foot := from if _roll(seg, slab.side, 51) < 0.6 else float(seg.walk_end) - 0.05
		var t := 0.7 * _roll(seg, slab.side, 52)
		slab.tuft(foot, t, weed)


## Bueiro da calçada. "inlet" é a boca de lobo: o vão na frente do meio-fio e,
## em cima, o tampão retangular de concreto. "grate" é a grelha de ferro na
## sarjeta, com o tampão de ferro na calçada. [param open]: o tampão está largado
## ao lado do buraco.
static func _draw_drain(
	slab: Slab, kind: String, open: bool, road: RoadRenderer, fog: float, light: float
) -> void:
	var hole := road.lit("drain_hole", fog, light)
	var iron := road.lit("drain_iron", fog, light)
	var inlet := kind == "inlet"
	var lid := road.lit("drain_lid", fog, light) if inlet else iron
	if inlet:
		slab.face(0.18, 0.82, 0.0, 0.78, hole)
		slab.flat(AT - 0.05, AT, 0.15, 0.85, hole.lerp(road.lit("gutter", fog, light), 0.45))
	else:
		slab.flat(1.0, AT - 0.005, 0.15, 0.85, iron)
		for i in 6:
			var t := 0.196 + i * 0.108
			slab.flat(1.008, AT - 0.013, t, t + 0.068, hole)
	var from := AT + TOP + 0.015
	var to := from + 0.168
	slab.top(from, to, 0.164, 0.836, hole)  # A fresta em volta do tampão.
	if open:
		slab.top(from, to, 0.692, 0.836, hole.lerp(lid, 0.35))  # A parede do fundo.
		from += 0.128
		to += 0.128
		slab.shape([from, 0.1, to, 0.21, to - 0.024, 0.79, from - 0.024, 0.68], lid.darkened(0.3))
		slab.shape([from, 0.16, to, 0.27, to - 0.024, 0.82, from - 0.024, 0.71], lid)
		return
	slab.top(from + 0.008, to - 0.008, 0.196, 0.804, lid)
	slab.top(from + 0.008, to - 0.008, 0.196, 0.26, lid.darkened(0.25))
	slab.top(from + 0.008, to - 0.008, 0.756, 0.804, lid.lightened(0.2))
	if inlet:  # Dois furos de içar.
		for x: float in [0.04, 0.112]:
			slab.top(from + x, from + x + 0.018, 0.47, 0.58, hole)
		return
	for i in 4:  # Chapa xadrez.
		var x := from + 0.018 + i * 0.035
		var t := 0.34 if i % 2 == 0 else 0.54
		slab.top(x, x + 0.024, t, t + 0.096, lid.lightened(0.28))


## Desenha partes de um segmento da calçada, no lado [member side]: medidas de
## través em meias larguras, `t` ao longo (0 = perto, 1 = longe) e a altura em
## fração do degrau.
class Slab:
	var side: float
	var _road: RoadRenderer
	## As duas bordas do segmento (perto e longe), já em números.
	var _near: Vector4
	var _far: Vector4
	var _depths: Vector2
	var _rise: Vector2
	var _p1: Vector3
	var _p2: Vector3

	func _init(road: RoadRenderer, item: Dictionary, which: float) -> void:
		_road = road
		side = which
		var p1: Dictionary = item.p1
		var p2: Dictionary = item.p2
		_p1 = Vector3(p1.x, p1.y, p1.w)
		_p2 = Vector3(p2.x, p2.y, p2.w)
		_depths = Vector2(p1.depth, p2.depth)
		_rise = item.seg.curb
		_near = _edge_at(0.0)
		_far = _edge_at(1.0)

	## Em cima da calçada, de [param from] a [param to].
	func top(from: float, to: float, t1: float, t2: float, color: Color) -> void:
		_area(from, to, t1, t2, 1.0, color)

	## Polígono convexo em cima da calçada; [param at] = [x, t, x, t, ...].
	func shape(at: Array, color: Color) -> void:
		var points := PackedVector2Array()
		for i in range(0, at.size(), 2):
			points.append(_at(_edge(at[i + 1]), at[i], 1.0))
		for i in range(1, points.size() - 1, 2):
			var last := mini(i + 2, points.size() - 1)
			_road.quad_points(points[0], points[i], points[i + 1], points[last], color)

	## Moita de mato em pé, em [param x] e [param t].
	func tuft(x: float, t: float, color: Color) -> void:
		var edge := _edge(t)
		var foot := _at(edge, x, 1.0)
		var size := edge.z * 0.02
		for i in 5:
			var base := foot + Vector2((i - 2) * size * 0.8, 0.0)
			var tip := base + Vector2((i - 2) * size * 0.7, -size * (2.6 if i % 2 == 0 else 1.7))
			var blade := color.lightened(0.18) if i % 2 == 0 else color.darkened(0.15)
			var half := Vector2(size * 0.5, 0.0)
			_road.quad_points(base - half, base + half, tip, tip, blade)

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
		# Quase sempre vai de uma borda à outra: sem [method _edge], que é uma chamada a mais.
		var near := _near if t1 == 0.0 else _edge(t1)
		var far := _far if t2 == 1.0 else _edge(t2)
		var y1 := near.y - roundf(near.w * up)
		var y2 := far.y - roundf(far.w * up)
		var w1 := near.z * side
		var w2 := far.z * side
		_road.quad_points(
			Vector2(near.x + w1 * from, y1),
			Vector2(near.x + w1 * to, y1),
			Vector2(far.x + w2 * to, y2),
			Vector2(far.x + w2 * from, y2),
			color
		)

	func _at(edge: Vector4, x: float, up: float) -> Vector2:
		return Vector2(edge.x + edge.z * x * side, edge.y - roundf(edge.w * up))

	## x, y, meia largura da pista e altura do degrau, em pixels, em [param t].
	func _edge(t: float) -> Vector4:
		if t == 0.0:
			return _near
		return _far if t == 1.0 else _edge_at(t)

	func _edge_at(t: float) -> Vector4:
		# A conta de RoadPatches.screen_share.
		var k := t * _depths.y / maxf(lerpf(_depths.x, _depths.y, t), 0.001)
		var at := _p1.lerp(_p2, k)
		return Vector4(at.x, at.y, at.z, lerpf(_rise.x, _rise.y, t) * at.z / Track.ROAD_WIDTH)
