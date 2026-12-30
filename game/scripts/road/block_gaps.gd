class_name BlockGaps
extends RefCounted
## Peças que faltam no calçamento: falhas de um a nove blocos vizinhos, com a
## cama de areia e terra à mostra. Só muda o visual.
##
## [method install] sorteia as falhas e guarda em `gaps` do segmento as colunas
## sem bloco e em `gap_spots` o que desenhar nele, com as pontas dos vizinhos. Há
## uma fileira de blocos por segmento, alinhada com as texturas `cobble` e
## `octagon` (tools/art/make_ground.py).

const COLORS := {
	"gap_joint": Color("2b2624"),
	"gap_wall": Color("5e554c"),
	"gap_floor": Color("7f6646"),
	"gap_grain": Color("a88a62"),
}
const COLUMNS := 16
const SURFACE := "cobble"
const EVERY := [3, 10]  ## Segmentos entre uma falha e a seguinte.
const MAX_BLOCKS := 9
const NEAR_BAND := 2.0  ## Altura do segmento, em pixels, a partir da qual há forma.
## Contorno do bloco: [altura na fileira (0 = perto, 1 = longe), meia largura].
## O de seis lados entra um pouco nas fileiras vizinhas.
const HEXAGON := [[-0.167, 0.0], [0.167, 1.0], [0.833, 1.0], [1.167, 0.0]]
const OCTAGON := [[0.0, 0.375], [0.3125, 1.0], [0.6875, 1.0], [1.0, 0.375]]
const SQUARE := [[0.12, 1.0], [1.0, 1.0]]  ## Definição clássica.
## Tamanho, e quanto cada camada recua da borda de perto e da de longe: a junta,
## a parede do bloco de trás e o fundo.
const LAYERS := [[1.0, 0.0, 0.0], [0.97, 0.06, 0.05], [0.97, 0.06, 0.3]]


static func install(track: Track) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s peças faltando" % track.track_name)
	var next := rng.randi_range(EVERY[0], EVERY[1])
	for seg in track.segments:
		if seg.get("surface", "") != SURFACE or seg.has("edge"):
			continue
		next -= 1
		if next <= 0:
			_open(track, seg.index, rng)
			next = rng.randi_range(EVERY[0], EVERY[1])
	for seg in track.segments:
		for column: int in seg.get("gaps", []):
			_mark(track, seg, column)


## Tira um bloco e, um a um, vizinhos dos que já saíram.
static func _open(track: Track, at: int, rng: RandomNumberGenerator) -> void:
	var out := [Vector2i(rng.randi_range(1, COLUMNS - 2), at)]
	# Falhas pequenas são mais comuns que as grandes.
	var blocks := 1 + int(MAX_BLOCKS * pow(rng.randf(), 1.6))
	for i in blocks:
		var spot: Vector2i = out[rng.randi_range(0, out.size() - 1)]
		if i > 0:
			spot = _neighbor(track, spot, rng)
		if spot.x < 1 or spot.x > COLUMNS - 2 or spot.y >= track.segments.size():
			continue
		var seg: Dictionary = track.segments[spot.y]
		if seg.get("surface", "") != SURFACE or seg.has("edge"):
			continue
		if not seg.has("gaps"):
			seg["gaps"] = []
		if not spot.x in seg.gaps:
			seg.gaps.append(spot.x)
			out.append(spot)


## Guarda o bloco que falta no segmento dele e, se tem seis lados, nos vizinhos,
## onde entram as pontas: [centro, centro na clássica, fileira a partir de lá,
## se falta também o bloco de trás].
static func _mark(track: Track, seg: Dictionary, column: int) -> void:
	var octagon: bool = seg.get("octagon", false)
	var count := track.segments.size()
	var behind: Array = track.segments[(seg.index + 1) % count].get("gaps", [])
	var side: int = column - (0 if octagon else seg.index % 2)
	var open := side in behind or (not octagon and side + 1 in behind)
	for row: int in [0] if octagon else [-1, 0, 1]:
		var other: Dictionary = track.segments[posmod(seg.index - row, count)]
		if other.get("surface", "") == SURFACE:
			if not other.has("gap_spots"):
				other["gap_spots"] = []
			var spot := [center(seg, column, false), center(seg, column, true), row, open]
			other.gap_spots.append(spot)


static func _neighbor(track: Track, spot: Vector2i, rng: RandomNumberGenerator) -> Vector2i:
	if rng.randf() < 0.4:
		return spot + Vector2i(1 if rng.randf() < 0.5 else -1, 0)
	var side := 0
	if not track.segments[spot.y].get("octagon", false):
		# As fileiras são desencontradas: o vizinho é a coluna de um lado ou do outro.
		side = rng.randi_range(0, 1) - spot.y % 2
	return spot + Vector2i(side, 1)


## Centro do bloco da coluna [param column], em meias larguras da pista.
static func center(seg: Dictionary, column: int, square: bool) -> float:
	var staggered: bool = square or not seg.get("octagon", false)
	var shift := 0.0 if staggered and seg.index % 2 == 1 else 0.5
	return -1.0 + 2.0 / COLUMNS * (column + shift)


## Desenha as falhas em [param item], com as pontas das fileiras vizinhas.
static func draw(road: RoadRenderer, item: Dictionary, fog: float, light: float) -> void:
	if not item.seg.has("gap_spots"):
		return
	if item.p1.y - item.p2.y < NEAR_BAND * PixelDetail.factor:
		for column: int in item.seg.get("gaps", []):
			var x := center(item.seg, column, not PixelDetail.is_high())
			var half := 0.8 / COLUMNS
			road.strip(
				item, x - half, x + half, x - half, x + half, road.lit("gap_floor", fog, light)
			)
		return
	var square := not PixelDetail.is_high()
	var shape: Array = SQUARE if square else HEXAGON
	if not square and item.seg.get("octagon", false):
		shape = OCTAGON
	var colors := [
		road.lit("gap_joint", fog, light),
		road.lit("gap_wall", fog, light),
		road.lit("gap_floor", fog, light)
	]
	for k in LAYERS.size():
		for spot: Array in item.seg.gap_spots:
			if spot[2] == 0 or not square:
				_draw_layer(road, item, spot, shape, k, colors[k])
	_draw_grains(road, item, square, road.lit("gap_grain", fog, light))


## Uma camada do bloco que falta em [param spot] (veja [method _mark]).
static func _draw_layer(
	road: RoadRenderer, item: Dictionary, spot: Array, shape: Array, k: int, color: Color
) -> void:
	var layer: Array = LAYERS[k]
	var first: float = shape[0][0]
	var last: float = shape[-1][0]
	# Sem bloco atrás não há parede: o fundo emenda com o do vizinho.
	var back: float = 0.0 if spot[3] else layer[2]
	var points := []
	for knot: Array in shape:
		var t := inverse_lerp(first, last, knot[0])
		var y: float = lerpf(first + layer[1], last - back, t) + spot[2]
		points.append(Vector2(y, knot[1] * layer[0] / COLUMNS))
	for i in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var from := clampf(a.x, 0.0, 1.0)
		var to := clampf(b.x, 0.0, 1.0)
		if to <= from:
			continue
		var near := remap(from, a.x, b.x, a.y, b.y)
		var far := remap(to, a.x, b.x, a.y, b.y)
		var piece := {"p1": RoadPatches.point_at(item, from), "p2": RoadPatches.point_at(item, to)}
		var x: float = spot[1 if shape == SQUARE else 0]
		road.strip(piece, x - near, x + near, x - far, x + far, color)


## Pedrinhas e areia clara no fundo.
static func _draw_grains(road: RoadRenderer, item: Dictionary, square: bool, color: Color) -> void:
	for column: int in item.seg.get("gaps", []):
		var h := absi(hash(Vector2i(item.seg.index, column)))
		for i in 4:
			var x := center(item.seg, column, square) + (h % 100 - 50) / 100.0 / COLUMNS
			var t := 0.25 + h / 100 % 40 / 100.0
			h /= 4000
			var piece := {
				"p1": RoadPatches.point_at(item, t), "p2": RoadPatches.point_at(item, t + 0.1)
			}
			road.strip(piece, x - 0.004, x + 0.005, x - 0.004, x + 0.005, color)
