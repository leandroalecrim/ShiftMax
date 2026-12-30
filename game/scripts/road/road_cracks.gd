class_name RoadCracks
extends RefCounted
## Rachaduras do asfalto: riscos ao longo da pista, trincas que a atravessam e o
## "couro de jacaré" (malha de pedaços soltos). Quanto mais seco o lugar, mais
## aparecem. São só visuais.
##
## Ficam em `cracks` de cada segmento, já cortadas nele: [t1, x1, t2, x2,
## largura], com t de 0 a 1 ao longo do segmento e x em meias larguras.

const USUAL := 0.25  ## Secura de uma corrida sem o campo `dryness` (0 a 1).
const FIRST := 8
const GAP := [45.0, 100.0]  ## Segmentos entre uma rachadura e a seguinte, com secura 0...
const DRY_GAP := 0.4  ## ...e a fração disso que sobra com secura 1.
const ROOM := 6  ## Segmentos livres antes de obstáculos e remendos.
const EDGE := 0.97
const WIDTH := [0.005, 0.01]
const FAR_BAND := 1.2  ## Altura do segmento, em pixels, a partir da qual aparecem.
const RIM_BAND := 5.0  ## E a partir da qual se vê a beirada clara.
const DARK := 0.62  ## Quanto o fundo é mais escuro que o asfalto.


static func install(track: Track, dryness: float, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d rachaduras" % seed_value)
	var dry := clampf(dryness, 0.0, 1.0)
	var at := float(FIRST)
	while at < track.segments.size() - 1:
		if _is_crowded(track, int(at)):
			at += 2.0
			continue
		var kind := rng.randf()
		if kind < 0.12 + 0.3 * dry:
			_add_web(track, rng, at, dry)
		elif kind < 0.6:
			_add_long(track, rng, at, dry)
		else:
			_add_across(track, rng, at)
		at += rng.randf_range(GAP[0], GAP[1]) * lerpf(1.0, DRY_GAP, dry)


## Já há um obstáculo ou um remendo por perto.
static func _is_crowded(track: Track, at: int) -> bool:
	for k in range(at, mini(at + ROOM, track.segments.size())):
		if track.segments[k].has("patches"):
			return true
	return RoadPatches.is_crowded(track, at, ROOM)


## Risco que serpenteia ao longo da pista, com ramos.
static func _add_long(track: Track, rng: RandomNumberGenerator, at: float, dry: float) -> void:
	var x := rng.randf_range(-0.9, 0.9)
	var z := at
	var width := rng.randf_range(WIDTH[0], WIDTH[1])
	for i in rng.randi_range(6, 12 + int(14 * dry)):
		var next := Vector2(x + rng.randf_range(-0.05, 0.05), z + rng.randf_range(0.5, 1.3))
		_line(track, Vector2(x, z), next, width * rng.randf_range(0.7, 1.2))
		if rng.randf() < 0.15 + 0.25 * dry:
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			_branch(track, rng, next, side, width * 0.7)
		x = next.x
		z = next.y


static func _branch(
	track: Track, rng: RandomNumberGenerator, from: Vector2, side: float, width: float
) -> void:
	for i in rng.randi_range(2, 4):
		var to := from + Vector2(side * rng.randf_range(0.03, 0.08), rng.randf_range(-0.2, 0.7))
		_line(track, from, to, width)
		from = to


## Trinca atravessada, de um lado ao outro ou só numa parte.
static func _add_across(track: Track, rng: RandomNumberGenerator, at: float) -> void:
	var from := rng.randf_range(-1.1, 0.5)
	var to := minf(from + rng.randf_range(0.4, 2.0), EDGE)
	var point := Vector2(maxf(from, -EDGE), at)
	var width := rng.randf_range(WIDTH[0], WIDTH[1])
	while point.x < to:
		var next := point + Vector2(rng.randf_range(0.05, 0.12), rng.randf_range(-0.5, 0.5))
		_line(track, point, next, width)
		point = next


## Couro de jacaré: uma malha torta de pedaços, com falhas nas beiras.
static func _add_web(track: Track, rng: RandomNumberGenerator, at: float, dry: float) -> void:
	var columns := rng.randi_range(3, 5)
	var rows := rng.randi_range(4, 7 + int(5 * dry))
	var cell := Vector2(rng.randf_range(0.055, 0.08), rng.randf_range(0.75, 1.1))
	var left := rng.randf_range(-0.92, 0.9 - columns * cell.x)
	var points: Array[PackedVector2Array] = []
	for row in rows + 1:
		var line := PackedVector2Array()
		for column in columns + 1:
			var bend := Vector2(rng.randf_range(-0.32, 0.32), rng.randf_range(-0.32, 0.32))
			# Fileiras alternadas, como tijolos: os pedaços ficam com seis lados.
			var shift := 0.5 if row % 2 == 1 else 0.0
			line.append(Vector2(left, at) + (Vector2(column + shift, row) + bend) * cell)
		points.append(line)
	for row in rows + 1:
		for column in columns + 1:
			var rim: bool = row in [0, rows] or column in [0, columns]
			var width := WIDTH[0] * rng.randf_range(0.8, 1.5)
			if column < columns and rng.randf() > (0.55 if rim else 0.12):
				_line(track, points[row][column], points[row][column + 1], width)
			if row < rows and rng.randf() > (0.45 if rim else 0.1):
				_line(track, points[row][column], points[row + 1][column], width)


## Guarda o risco de [param a] a [param b] (x em meias larguras, y em segmentos),
## cortado em cada segmento de asfalto que atravessa.
static func _line(track: Track, a: Vector2, b: Vector2, width: float) -> void:
	if a.y > b.y:
		var swap := a
		a = b
		b = swap
	for index in range(floori(a.y), floori(b.y) + 1):
		if index < 0 or index >= track.segments.size():
			continue
		var seg := track.segments[index]
		var from := clampf(inverse_lerp(a.y, b.y, index), 0.0, 1.0) if b.y > a.y else 0.0
		var to := clampf(inverse_lerp(a.y, b.y, index + 1), 0.0, 1.0) if b.y > a.y else 1.0
		var p := a.lerp(b, from)
		var q := a.lerp(b, to)
		var middle := (p.x + q.x) / 2.0
		if (
			seg.has("hazards")
			or seg.has("surface")
			or seg.has("edge")
			or maxf(absf(p.x), absf(q.x)) > EDGE
		):
			continue
		# O remendo é mais novo que a rachadura e a cobre.
		if RoadPatches.uncovered(seg, middle - 0.002, middle + 0.002).is_empty():
			continue
		if not seg.has("cracks"):
			seg["cracks"] = []
		seg.cracks.append([p.y - index, p.x, q.y - index, q.x, width])


static func draw(road: RoadRenderer, item: Dictionary, fog: float, light: float) -> void:
	var height: float = item.p1.y - item.p2.y
	var px := float(PixelDetail.factor)
	if height < FAR_BAND * px:
		return
	var ground := road.lit("road_light", fog, light)
	var dark := ground.darkened(DARK * (1.0 - clampf(fog, 0.0, 1.0)))
	var rim := ground.lightened(0.16)
	for crack: Array in item.seg.cracks:
		var a := _screen(item, crack[0], crack[1])
		var b := _screen(item, crack[2], crack[3])
		var along := b - a
		# Espessura na tela: larga de lado e achatada pela perspectiva em pé.
		var thick := maxf(item.p1.w * float(crack[4]), 1.0)
		var normal := along.orthogonal().normalized() * Vector2(1.0, 0.45)
		var half := normal * thick / 2.0
		if absf(along.x) > absf(along.y) and absf(half.y) < 0.5:
			half.y = 0.5 if half.y >= 0.0 else -0.5
		if height >= RIM_BAND * px:
			# Beirada iluminada do lado de baixo: dá fundo à rachadura.
			var drop := Vector2(thick * 0.45, maxf(thick * 0.3, 1.0))
			road.quad_points(
				a - half + drop, a + half + drop, b + half + drop, b - half + drop, rim
			)
		road.quad_points(a - half, a + half, b + half, b - half, dark)


static func _screen(item: Dictionary, t: float, x: float) -> Vector2:
	var p := RoadPatches.point_at(item, t)
	return Vector2(p.x + p.w * x, p.y)
