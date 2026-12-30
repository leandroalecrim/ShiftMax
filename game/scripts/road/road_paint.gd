class_name RoadPaint
extends RefCounted
## Pintura das faixas no asfalto: as linhas de bordo e as tracejadas entre as
## faixas. Em alguns trechos ela está desbotada, falhada, torta ou repintada fora
## do lugar, como em muita rua e estrada brasileira. Onde o asfalto foi remendado não
## há pintura. É só visual.
##
## [method install] guarda em cada segmento `paint`: o estado de cada linha, da
## esquerda para a direita (bordo, tracejadas, bordo). Sem o campo, está tudo bem
## pintado.

enum { GOOD, FADED, CHIPPED, CROOKED, REPAINTED }

const STATES := [[GOOD, 9], [FADED, 3], [CHIPPED, 4], [CROOKED, 3], [REPAINTED, 2]]
const STRETCH := [18, 60]  ## Segmentos em que uma linha fica no mesmo estado.
const EDGE := 1.0 / 36.0  ## Distância do bordo e largura da linha dele.
const DASH := 1.0 / 32.0  ## Largura da tracejada.
const WANDER := 0.022  ## Quanto a linha torta sai do lugar.
const SLICES := 4  ## Pedaços por segmento em que a tinta falha.
const SLIVER := 0.3  ## Sobra mínima da linha, ao lado de um remendo, que ainda se vê.
const NEAR_BAND := 3.0  ## Altura do segmento, em pixels, a partir da qual há falhas.


static func install(track: Track, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d faixas" % seed_value)
	var count := track.segments.size()
	for line in track.lanes + 1:
		var at := 0
		while at < count:
			var state := _pick(rng)
			var end := mini(at + rng.randi_range(STRETCH[0], STRETCH[1]), count)
			for k in range(at, end):
				var seg := track.segments[k]
				if not seg.has("paint"):
					seg["paint"] = []
				seg.paint.append(state)
			at = end


static func _pick(rng: RandomNumberGenerator) -> int:
	var weights := PackedFloat32Array()
	for entry: Array in STATES:
		weights.append(entry[1])
	return STATES[rng.rand_weighted(weights)][0]


## Pinta as linhas de um segmento de asfalto com [param lanes] faixas.
static func draw(
	road: RoadRenderer, item: Dictionary, lanes: int, fog: float, light: float
) -> void:
	var seg: Dictionary = item.seg
	var paint := road.lit("lane", fog, light)
	var ground := road.lit("road_light", fog, light)
	var states: Array = seg.get("paint", [])
	for line in lanes + 1:
		var border := line == 0 or line == lanes
		if not border and seg.dark:
			continue  # A tracejada só aparece num trecho sim e outro não.
		var x := -1.0 + 2.0 * line / lanes
		if border:
			x -= signf(x) * EDGE * 1.5
		var state: int = states[line] if line < states.size() else GOOD
		_draw_line(road, item, line, x, EDGE if border else DASH, state, paint, ground)


static func _draw_line(
	road: RoadRenderer,
	item: Dictionary,
	line: int,
	x: float,
	width: float,
	state: int,
	paint: Color,
	ground: Color
) -> void:
	var index: int = item.seg.index
	var half := width / 2.0
	if state == GOOD:
		stripe(road, item, item.seg, -half, half, -half, half, paint, x)
		return
	# Tinta velha: mais apagada em alguns pedaços da linha que em outros.
	var worn := 0.2 + 0.3 * roll(index / 3, line, 1)
	if state == FADED:
		worn = 0.45 + 0.3 * roll(index / 3, line, 1)
	var color := paint.lerp(ground, worn)
	var near := 0.0
	var far := 0.0
	if state == CROOKED:
		near = WANDER * (2.0 * roll(index, line, 2) - 1.0)
		far = WANDER * (2.0 * roll(index + 1, line, 2) - 1.0)
		color = paint.lerp(ground, worn * 0.5)
	elif state == REPAINTED:
		# A linha antiga ainda aparece ao lado da nova.
		var off := half * (2.6 if roll(line, 0, 3) < 0.5 else -2.6)
		var old := paint.lerp(ground, 0.68)
		stripe(road, item, item.seg, off - half, off + half, off - half, off + half, old, x)
		color = paint.lerp(ground, 0.12)
	if item.p1.y - item.p2.y < NEAR_BAND * PixelDetail.factor:
		stripe(road, item, item.seg, near - half, near + half, far - half, far + half, color, x)
		return
	_draw_broken(road, item, line, x, Vector3(near, far, half), state, color)


## De perto a tinta aparece em pedaços de larguras diferentes, com falhas.
## [param shape] = desvio perto, desvio longe e meia largura.
static func _draw_broken(
	road: RoadRenderer,
	item: Dictionary,
	line: int,
	x: float,
	shape: Vector3,
	state: int,
	color: Color
) -> void:
	var gone := 0.3 if state == CHIPPED else 0.1  # Chance de faltar um pedaço.
	var bite := 0.75 if state == CHIPPED else 0.35  # O quanto a borda come a linha.
	var index: int = item.seg.index
	for i in SLICES:
		var what := 10 + i * 4
		if roll(index, line, what) < gone:
			continue
		var t1 := float(i) / SLICES
		var t2 := float(i + 1) / SLICES
		var piece := {"p1": RoadPatches.point_at(item, t1), "p2": RoadPatches.point_at(item, t2)}
		var mid1 := lerpf(shape.x, shape.y, t1)
		var mid2 := lerpf(shape.x, shape.y, t2)
		var left := shape.z * (1.0 - bite * roll(index, line, what + 1))
		var right := shape.z * (1.0 - bite * roll(index, line, what + 2))
		var slant := shape.z * bite * (roll(index, line, what + 3) - 0.5)
		stripe(
			road,
			piece,
			item.seg,
			mid1 - left,
			mid1 + right,
			mid2 - left + slant,
			mid2 + right + slant,
			color,
			x
		)


## Pinta uma faixa do chão, menos onde há remendo. Mesmas medidas de
## [method RoadRenderer.strip]; [param where] é o segmento ou um pedaço dele.
static func stripe(
	road: RoadRenderer,
	where: Dictionary,
	seg: Dictionary,
	from: float,
	to: float,
	far_from: float,
	far_to: float,
	color: Color,
	x: float
) -> void:
	if not seg.has("patches"):
		road.strip(where, from, to, far_from, far_to, color, x)
		return
	var left := x + minf(from, far_from)
	var right := x + maxf(to, far_to)
	if not RoadPatches.covers(seg, left, right):
		road.strip(where, from, to, far_from, far_to, color, x)
		return
	for part in RoadPatches.uncovered(seg, left, right):
		if part.y - part.x < (right - left) * SLIVER:
			continue  # Um fiapo de tinta ao lado do remendo só faria ruído.
		road.strip(
			where,
			clampf(x + from, part.x, part.y),
			clampf(x + to, part.x, part.y),
			clampf(x + far_from, part.x, part.y),
			clampf(x + far_to, part.x, part.y),
			color
		)


## Sorteio fixo de um detalhe da linha, de 0 a 1.
static func roll(index: int, line: int, what: int) -> float:
	return absi(hash(Vector3i(index, line, what))) % 1000 / 1000.0
