class_name Pothole
extends RefCounted
## Forma, tamanho e força dos buracos. Cada um é diferente: comprido ou largo,
## com a borda quebrada de um jeito e, às vezes, dois juntos. Os da terra são
## panelas de borda macia ou valetas que a enxurrada abriu, na cor do barro, e
## enchem de água quando chove.
##
## [method shape] completa o obstáculo criado por [RoadHazard] com `half`, `size`,
## `skew` (para onde ele entorta) e `twin` (o buraco menor ao lado).

const COLORS := {
	"pothole_floor": Color("26242a"),
	"pothole_wall": Color("6b5a4a"),
	"pothole_rim": Color("918c86"),
	"pothole_crumb": Color("4a474b"),
}
const MIN_HALF := 0.055
const MAX_HALF := 0.17
const MIN_SIZE := 1
const MAX_SIZE := 5
const TWIN := 0.35  ## Chance de ter um buraco menor encostado.
const EARTH_MIN_HALF := 0.09
const RUT := 0.4  ## Chance de o buraco da terra ser uma valeta comprida...
const RUT_HALF := [0.04, 0.065]  ## ...e estreita.
const KEEP := [0.92, 0.8]  ## Velocidade que sobra: do menor e do maior.
const DAMAGE := [0.01, 0.03]
const POWER := [0.7, 1.5]  ## Tamanho do pulo.
const KNOTS := 7  ## Pontos em que o contorno de cada lado muda.
const SLICES := 5  ## Fatias por segmento, de perto.
const NEAR_BAND := 3.0  ## Altura do segmento, em pixels, a partir da qual são usadas.
const EDGE := 0.99
## Largura e começo e fim (de perto para longe) da borda, da parede e do fundo.
const LAYERS := [[1.0, 0.0, 1.0], [0.84, 0.05, 0.95], [0.74, 0.06, 0.74]]


static func shape(item: Dictionary, earth := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d buraco" % item.index)
	item.half = rng.randf_range(MIN_HALF, MAX_HALF)
	item.size = rng.randi_range(MIN_SIZE, MAX_SIZE)
	item["earth"] = earth
	if earth:
		item.half = rng.randf_range(EARTH_MIN_HALF, MAX_HALF)
		item.size = rng.randi_range(2, 4)
		if rng.randf() < RUT:
			item.half = rng.randf_range(RUT_HALF[0], RUT_HALF[1])
			item.size = MAX_SIZE
	item["skew"] = rng.randf_range(-0.5, 0.5)
	if item.size >= 2 and rng.randf() < TWIN:
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var half: float = item.half * rng.randf_range(0.35, 0.55)
		item["twin"] = {
			"x": side * (item.half + half * 0.6),
			"half": half,
			"from": rng.randf_range(0.0, 0.4),
			"to": rng.randf_range(0.6, 1.0),
		}


## 0 = o menor buraco, 1 = o maior.
static func bulk(item: Dictionary) -> float:
	var wide := inverse_lerp(MIN_HALF, MAX_HALF, item.half)
	var long := inverse_lerp(MIN_SIZE, MAX_SIZE, item.size)
	return clampf(0.65 * wide + 0.35 * long, 0.0, 1.0)


static func keep(item: Dictionary) -> float:
	return lerpf(KEEP[0], KEEP[1], bulk(item))


static func damage(item: Dictionary) -> float:
	return lerpf(DAMAGE[0], DAMAGE[1], bulk(item))


static func power(item: Dictionary) -> float:
	return lerpf(POWER[0], POWER[1], bulk(item))


## Desenha a fileira [param row] do buraco [param hole].
static func draw(
	road: RoadRenderer, item: Dictionary, hole: Dictionary, row: int, fog: float, light: float
) -> void:
	var slices := 1
	if item.p1.y - item.p2.y >= NEAR_BAND * PixelDetail.factor:
		slices = SLICES
	var rim := road.lit("pothole_rim", fog, light)
	var wall := road.lit("pothole_wall", fog, light)
	var ground := road.lit("pothole_floor", fog, light)
	var crumb := road.lit("pothole_crumb", fog, light)
	if hole.earth:
		var id: String = item.seg.surface if RoadSurface.is_earth(item.seg) else "dirt"
		var earth := road.lit(id + "_mark", fog, light)
		rim = road.lit(id + "_light", fog, light).lightened(0.16)
		wall = earth.darkened(0.12)
		ground = earth.darkened(0.42)
		crumb = earth
		if id.begins_with("wet_"):  # Água barrenta.
			ground = earth.lerp(road.lit("puddle", fog, light), 0.55)
	for i in slices:
		var from := float(i) / slices
		var to := float(i + 1) / slices
		var piece := {"p1": RoadPatches.point_at(item, from), "p2": RoadPatches.point_at(item, to)}
		var a: float = (row + from) / hole.size
		var b: float = (row + to) / hole.size
		_layers(road, piece, hole, hole.x, hole.half, a, b, 0, [rim, wall, ground])
		if hole.has("twin"):
			var twin: Dictionary = hole.twin
			var x: float = hole.x + twin.x
			var c := inverse_lerp(twin.from, twin.to, a)
			var d := inverse_lerp(twin.from, twin.to, b)
			_layers(road, piece, hole, x, twin.half, c, d, 20, [rim, wall, ground])
	if slices > 1:
		_draw_crumbs(road, item, hole, row, crumb)


## Asfalto quebrado em volta, a parede de terra do fundo e o buraco escuro.
static func _layers(
	road: RoadRenderer,
	piece: Dictionary,
	hole: Dictionary,
	x: float,
	half: float,
	a: float,
	b: float,
	what: int,
	colors: Array
) -> void:
	if b <= 0.0 or a >= 1.0:
		return
	# De quem dirige se vê a parede de trás: o escuro fica mais perto.
	for k in LAYERS.size():
		var layer: Array = LAYERS[k]
		var grow: float = layer[0] * half
		var near := outline(hole, inverse_lerp(layer[1], layer[2], a), what) * grow
		var far := outline(hole, inverse_lerp(layer[1], layer[2], b), what) * grow
		if near != Vector2.ZERO or far != Vector2.ZERO:
			var lean1: float = x + hole.skew * half * (a - 0.5)
			var lean2: float = x + hole.skew * half * (b - 0.5)
			road.strip(
				piece,
				clampf(lean1 - near.x, -EDGE, EDGE),
				clampf(lean1 + near.y, -EDGE, EDGE),
				clampf(lean2 - far.x, -EDGE, EDGE),
				clampf(lean2 + far.y, -EDGE, EDGE),
				colors[k]
			)


## Largura do buraco para cada lado em [param t] (0 = perto, 1 = longe), em
## frações da meia largura: um oval com a borda comida em pontos sorteados.
static func outline(hole: Dictionary, t: float, what := 0) -> Vector2:
	if t <= 0.0 or t >= 1.0:
		return Vector2.ZERO
	var width := pow(1.0 - pow(absf(2.0 * t - 1.0), 2.6), 0.6)
	var at := t * (KNOTS - 1)
	var knot := int(at)
	var left := lerpf(_roll(hole, knot, what), _roll(hole, knot + 1, what), at - knot)
	var right := lerpf(_roll(hole, knot, what + 1), _roll(hole, knot + 1, what + 1), at - knot)
	var bite := 0.25 if hole.earth else 0.55  # A terra gasta não quebra em pontas.
	return Vector2(1.0 - bite + bite * left, 1.0 - bite + bite * right) * width


static func _roll(hole: Dictionary, knot: int, what: int) -> float:
	return absi(hash(Vector3i(hole.index, knot, what))) % 1000 / 1000.0


## Pedaços soltos de asfalto em volta.
static func _draw_crumbs(
	road: RoadRenderer, item: Dictionary, hole: Dictionary, row: int, color: Color
) -> void:
	for i in 3:
		var side := -1.0 if _roll(hole, row, 40 + i) < 0.5 else 1.0
		var x: float = hole.x + side * hole.half * (0.85 + 0.7 * _roll(hole, row, 50 + i))
		var size := 0.006 + 0.012 * _roll(hole, row, 60 + i)
		if absf(x) > EDGE - size:
			continue
		var t := 0.8 * _roll(hole, row, 70 + i)
		var piece := {
			"p1": RoadPatches.point_at(item, t), "p2": RoadPatches.point_at(item, t + 0.18)
		}
		road.strip(piece, -size, size, -size * 0.6, size * 0.7, color, x)
