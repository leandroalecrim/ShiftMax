class_name SurfaceEdge
extends RefCounted
## Emenda irregular entre dois pisos da pista: a terra e a areia avançam em
## línguas e manchas sobre o asfalto, e o calçamento acaba bloco a bloco, com
## alguns soltos. Só muda o visual; a aderência troca no mesmo lugar de antes.
##
## [method install] guarda em `edge` de cada segmento perto da emenda um
## Dictionary com `base` e `over` (índices de segmentos com o piso de baixo e o de
## cima, que pode virar lama no meio da corrida), `shapes` (o piso de cima, em
## quadriláteros de x em meias larguras e y em segmentos, os de um bloco com a
## coluna e a fileira dele no fim) e `cover` (o que ele
## cobre no meio do segmento). Pontes, de madeira ou não, e túneis têm emenda reta.

const REACH := 13  ## Segmentos de cada lado da emenda até onde o outro piso chega.
const COLUMNS := 24  ## Divisões da largura e de cada segmento nas manchas.
const ROWS := 2
const NEAR_BAND := 1.5  ## Altura do segmento, em pixels, a partir da qual há forma.
## Do piso de baixo para o de cima.
const LAYERS: Array[String] = ["", "red_dirt", "dirt", "sand", "cobble"]
## Manchas maiores e recortes menores: tamanho em meias larguras e peso.
const BLOBS := [[0.55, 0.62], [0.13, 0.38]]
const STRETCH := 1.8  ## As manchas são compridas no sentido da pista.
const SEGMENT := 0.1  ## Comprimento de um segmento em meias larguras.
const SPREAD := 1.7  ## O ruído quase nunca chega a ±1: isto usa a faixa toda.


static func install(track: Track) -> void:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	noise.frequency = 1.0
	noise.seed = hash(track.track_name) & 0xffff
	for at in range(1, track.segments.size()):
		if _meets(track, at):
			_mix(track, at, noise)


## Há uma emenda irregular entre o segmento [param at] e o anterior.
static func _meets(track: Track, at: int) -> bool:
	var a := track.segments[at - 1]
	var b := track.segments[at]
	var from: String = a.get("surface", "")
	var to: String = b.get("surface", "")
	return (
		from != to and from in LAYERS and to in LAYERS and not a.has("works") and not b.has("works")
	)


static func _mix(track: Track, at: int, noise: FastNoiseLite) -> void:
	var before: String = track.segments[at - 1].get("surface", "")
	var after: String = track.segments[at].get("surface", "")
	var rises := LAYERS.find(after) > LAYERS.find(before)
	var over := after if rises else before
	for dir: int in [-1, 1]:
		for k in REACH:
			var index := at + k if dir > 0 else at - 1 - k
			if index < 0 or index >= track.segments.size():
				break
			var seg := track.segments[index]
			if seg.get("surface", "") != (after if dir > 0 else before):
				break
			if seg.has("works") or seg.has("edge"):
				break
			var side := 1.0 if rises else -1.0
			# Positivo onde aparece o piso de cima.
			var field := func(x: float, z: float) -> float:
				return side * ((z - at) / REACH + _noise(noise, x, z))
			seg["edge"] = {
				"base": at - 1 if rises else at,
				"over": at if rises else at - 1,
				"shapes": _blocks(seg, field) if over == "cobble" else _patches(index, field),
				"cover": _cover(index, field),
			}


static func _noise(noise: FastNoiseLite, x: float, z: float) -> float:
	var sum := 0.0
	for blob: Array in BLOBS:
		var y: float = z * SEGMENT / STRETCH
		sum += noise.get_noise_2d(x / blob[0], y / blob[0] + blob[1] * 97.0) * float(blob[1])
	return clampf(sum * SPREAD, -0.95, 0.95)


## Manchas do piso de cima no segmento: o contorno em que o campo troca de sinal.
static func _patches(index: int, field: Callable) -> Array:
	var out := []
	var width := 2.0 / COLUMNS
	var below := _line(index, field)
	for row in ROWS:
		var t1 := float(row) / ROWS
		var t2 := float(row + 1) / ROWS
		var above := _line(index + t2, field)
		var run := NAN  # Onde começou a sequência de quadrados cheios.
		for i in COLUMNS + 1:
			var x := -1.0 + width * i
			var values: Array[float] = []
			if i < COLUMNS:
				values = [below[i], below[i + 1], above[i + 1], above[i]]
			if i < COLUMNS and values.min() > 0.0:
				run = x if is_nan(run) else run
				continue
			if not is_nan(run):
				out.append([Vector2(run, t1), Vector2(x, t1), Vector2(x, t2), Vector2(run, t2)])
				run = NAN
			if i < COLUMNS and values.max() > 0.0:
				var corners: Array[Vector2] = [
					Vector2(x, t1), Vector2(x + width, t1), Vector2(x + width, t2), Vector2(x, t2)
				]
				out.append_array(_clip(corners, values))
		below = above
	return out


static func _line(z: float, field: Callable) -> Array[float]:
	var out: Array[float] = []
	for i in COLUMNS + 1:
		out.append(field.call(-1.0 + 2.0 / COLUMNS * i, z))
	return out


## A parte de um quadrado em que o valor é positivo, em quadriláteros.
static func _clip(corners: Array[Vector2], values: Array[float]) -> Array:
	var points: Array[Vector2] = []
	for i in 4:
		var next := (i + 1) % 4
		if values[i] > 0.0:
			points.append(corners[i])
		if (values[i] > 0.0) != (values[next] > 0.0):
			points.append(corners[i].lerp(corners[next], values[i] / (values[i] - values[next])))
	var out := []
	for i in range(1, points.size() - 1, 2):
		out.append([points[0], points[i], points[i + 1], points[mini(i + 2, points.size() - 1)]])
	return out


## Blocos inteiros do calçamento no segmento: os da fileira dele e, se têm seis
## lados, as pontas dos vizinhos. Na definição clássica são retângulos.
static func _blocks(seg: Dictionary, field: Callable) -> Array:
	var octagon: bool = seg.get("octagon", false)
	var shape: Array = BlockGaps.OCTAGON if octagon else BlockGaps.HEXAGON
	var out := []
	for row: int in [0] if octagon else [-1, 0, 1]:
		var line := {"index": seg.index + row, "octagon": octagon}
		for column in BlockGaps.COLUMNS + 1:
			var x := BlockGaps.center(line, column, false)
			if x > 1.0 or field.call(x, line.index + 0.5) <= 0.0:
				continue
			for i in shape.size() - 1:
				var a := Vector2(shape[i][0] + row, shape[i][1] / BlockGaps.COLUMNS)
				var b := Vector2(shape[i + 1][0] + row, shape[i + 1][1] / BlockGaps.COLUMNS)
				var from := clampf(a.x, 0.0, 1.0)
				var to := clampf(b.x, 0.0, 1.0)
				if to <= from:
					continue
				var near := remap(from, a.x, b.x, a.y, b.y)
				var far := remap(to, a.x, b.x, a.y, b.y)
				(
					out
					. append(
						[
							Vector2(maxf(x - near, -1.0), from),
							Vector2(minf(x + near, 1.0), from),
							Vector2(minf(x + far, 1.0), to),
							Vector2(maxf(x - far, -1.0), to),
							Vector2(column, line.index),
						]
					)
				)
	return out


## Trechos da largura cobertos pelo piso de cima no meio do segmento.
static func _cover(index: int, field: Callable) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var width := 2.0 / COLUMNS
	for i in COLUMNS:
		var x := -1.0 + width * i
		if field.call(x + width / 2.0, index + 0.5) <= 0.0:
			continue
		if not out.is_empty() and is_equal_approx(out[-1].y, x):
			out[-1].y = x + width
		else:
			out.append(Vector2(x, x + width))
	return out


## Desenha os dois pisos do segmento, no lugar de [method RoadSurface.draw].
static func draw(road: RoadRenderer, item: Dictionary, segments: Array, light: Vector2) -> void:
	var edge: Dictionary = item.seg.edge
	var base: Dictionary = segments[edge.base]
	var over: Dictionary = segments[edge.over]
	RoadSurface.pave(road, item, _color(road, item.seg, base, light), base)
	var color := _color(road, item.seg, over, light)
	if item.p1.y - item.p2.y < NEAR_BAND * PixelDetail.factor:
		for part: Vector2 in edge.cover:
			if PixelDetail.is_high():
				var kind := GroundTexture.OVER + RoadSurface.texture_of(over)
				road.ground_texture.add(kind, item, road.camera_depth, color, 0.0, part.x, part.y)
			else:
				road.strip(item, part.x, part.y, part.x, part.y, color)
		return
	if PixelDetail.is_high():
		road.ground_texture.add_shapes(RoadSurface.texture_of(over), item, color, edge.shapes)
		return
	var mark := road.lit("cobble_mark", light.x, light.y)
	# Quase todos os pontos ficam em poucas linhas: guarda o chão da última.
	var row := NAN
	var ground := {}
	var corners := PackedVector2Array()
	corners.resize(4)
	for points: Array in edge.shapes:
		var tone := color
		if points.size() > 4:  # Um tom por bloco.
			tone = color.lerp(mark, 0.12 + 0.17 * (absi(hash(Vector2i(points[4]))) % 4))
		for i in 4:
			var point: Vector2 = points[i]
			if point.y != row:
				row = point.y
				ground = RoadPatches.point_at(item, row)
			corners[i] = Vector2(ground.x + ground.w * point.x, ground.y)
		road.quad_points(corners[0], corners[1], corners[2], corners[3], tone)


static func _color(road: RoadRenderer, seg: Dictionary, piece: Dictionary, light: Vector2) -> Color:
	var id: String = piece.get("surface", "")
	var tone := "_dark" if seg.dark else "_light"
	return road.lit(("road" if id == "" else id) + tone, light.x, light.y)
