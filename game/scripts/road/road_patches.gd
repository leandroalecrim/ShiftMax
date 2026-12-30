class_name RoadPatches
extends RefCounted
## Remendos do asfalto: retângulos de tom diferente do original, como nas ruas e
## estradas brasileiras (faixa refeita, tapa-buraco, vala de água ou luz). São só
## visuais.
##
## Ficam em `patches` de cada segmento em que aparecem. Cada um é um Dictionary
## com `index` e `size` (segmentos), `from` e `to` (±1 = bordas da pista) e
## `tone` (posição em [constant TONES]).

## Multiplicam a cor do asfalto: novo e preto, meio gasto, velho e desbotado.
const TONES: Array[Color] = [
	Color(0.62, 0.62, 0.65),
	Color(0.74, 0.74, 0.77),
	Color(0.85, 0.84, 0.84),
	Color(1.13, 1.11, 1.06),
	Color(1.24, 1.21, 1.14),
]
const SEAM := Color(0.42, 0.42, 0.45)  ## Emenda de piche em volta.
const SEAM_WIDTH := 0.01
const SEAM_LENGTH := 0.16  ## Emendas da frente e de trás, em segmentos.
const NEAR_BAND := 1.5  ## Altura do segmento, em pixels, a partir da qual há emenda.
const SPILL := 0.4  ## Chance de a faixa refeita passar por cima da linha ao lado.
const LANE := 0.5  ## Largura de uma faixa.
const FIRST := 6
const GAP_MIN := 26.0  ## Segmentos entre um remendo e o seguinte.
const GAP_MAX := 80.0
const LONG := 10
const ROOM := 8  ## Segmentos livres em volta dos obstáculos.
const CLUSTER := 0.12  ## Chance de o seguinte vir colado, formando a colcha.
const RURAL_CLUSTER := 0.04  ## A mesma chance fora das ruas de cidade.
const STREET_DENSITY := 1.35  ## Nas ruas de cidade há mais.
const RURAL_DENSITY := 0.35  ## Fora delas, na estrada, são poucos.
const HOLE_DENSITY := 0.04  ## Cada buraco da corrida indica asfalto pior.


## Espalha os remendos nos trechos de asfalto. [param hazards] é a lista de
## obstáculos da corrida: quanto mais buracos, mais remendos. A mesma semente dá
## sempre os mesmos lugares.
static func install(track: Track, hazards: Array, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d remendos" % seed_value)
	var density := 1.1
	for entry: Array in hazards:
		if entry[0] == RoadHazard.POTHOLE:
			density += HOLE_DENSITY * int(entry[1])
	var count := track.segments.size()
	var at := FIRST
	while at < count:
		if is_crowded(track, at, ROOM):
			at += 1
			continue
		var size := _add(track, rng, at)
		var urban: bool = track.segments[at].has("street")
		if rng.randf() < (CLUSTER if urban else RURAL_CLUSTER):
			at += rng.randi_range(1, mini(size, LONG) + 1)
			continue
		var here := density * (STREET_DENSITY if urban else RURAL_DENSITY)
		# Uma vala comprida divide o trecho com outros remendos.
		var next := at + mini(size, LONG) + int(rng.randf_range(GAP_MIN, GAP_MAX) / here)
		if not urban:
			# O intervalo longo da estrada não invade a rua seguinte.
			for k in range(at, mini(next, count)):
				if track.segments[k].has("street"):
					next = mini(next, k + rng.randi_range(0, int(GAP_MIN)))
					break
		at = next


## Há algum obstáculo ou emenda de piso a menos de [param room] segmentos de [param at].
static func is_crowded(track: Track, at: int, room: int) -> bool:
	for k in range(maxi(at - room, 0), mini(at + room, track.segments.size())):
		if track.segments[k].has("hazards") or track.segments[k].has("edge"):
			return true
	return false


## Põe um remendo sorteado em [param at] e devolve o comprimento dele.
static func _add(track: Track, rng: RandomNumberGenerator, at: int) -> int:
	var kind := rng.randf()
	var lane := -1.0 + LANE * rng.randi_range(0, 3)
	var from := lane + rng.randf_range(0.02, 0.08)
	var to := lane + LANE - rng.randf_range(0.02, 0.08)
	var size := rng.randi_range(3, 12)
	if kind < 0.35:  # Tapa-buraco: um retângulo pequeno.
		from = lane + rng.randf_range(0.03, 0.2)
		to = from + rng.randf_range(0.14, 0.26)
		size = rng.randi_range(1, 3)
	elif kind < 0.43:  # Vala comprida de água, esgoto ou luz.
		from = lane + rng.randf_range(0.08, 0.34)
		to = from + rng.randf_range(0.07, 0.11)
		size = rng.randi_range(14, 40)
	elif kind < 0.49:  # Vala que atravessa a pista.
		from = -1.0
		to = 1.0
		size = 1
	elif kind < 0.55:  # Recapeamento de duas faixas.
		lane = -1.0 + LANE * rng.randi_range(0, 2)
		from = lane
		to = lane + LANE * 2.0
		size = rng.randi_range(10, 30)
	elif rng.randf() < SPILL:
		if rng.randf() < 0.5:
			from = lane - rng.randf_range(0.03, 0.07)
		else:
			to = lane + LANE + rng.randf_range(0.03, 0.07)
	size = mini(size, track.segments.size() - at)
	for k in size:  # Acaba antes do próximo obstáculo ou da emenda com outro piso.
		if track.segments[at + k].has("edge"):
			size = maxi(1, k)
			break
		if track.segments[at + k].has("hazards"):
			size = maxi(1, k - ROOM)
			break
	var item := {
		"index": at,
		"size": size,
		"from": maxf(from, -1.0),
		"to": minf(to, 1.0),
		"tone": rng.randi_range(0, TONES.size() - 1),
	}
	for k in range(at, at + size):
		var seg := track.segments[k]
		if seg.has("surface"):
			continue
		if not seg.has("patches"):
			seg["patches"] = []
		seg.patches.append(item)
	return size


## Desenha os remendos do segmento, por cima do asfalto. A pintura não passa
## por eles: veja [method uncovered].
static func draw(road: RoadRenderer, item: Dictionary, fog: float, light: float) -> void:
	var base := road.lit("road_light", fog, light)
	var near: bool = item.p1.y - item.p2.y >= NEAR_BAND * PixelDetail.factor
	for patch: Dictionary in item.seg.patches:
		var color := _toned(base, TONES[patch.tone], fog)
		if PixelDetail.is_high():
			road.ground_texture.add(
				"patch", item, road.camera_depth, color, 0.0, patch.from, patch.to
			)
		else:
			road.strip(item, patch.from, patch.to, patch.from, patch.to, color)
	if not near:
		return
	for patch: Dictionary in item.seg.patches:
		var seam := _toned(base, SEAM, fog)
		for x: float in [patch.from, patch.to]:
			if _is_hidden(item.seg, patch, x):
				continue
			var left := x - SEAM_WIDTH / 2.0
			road.strip(item, left, left + SEAM_WIDTH, left, left + SEAM_WIDTH, seam)
		var row: int = item.seg.index - patch.index
		if row == 0:
			_draw_end(road, item, patch, 0.0, SEAM_LENGTH, seam)
		if row == patch.size - 1:
			_draw_end(road, item, patch, 1.0 - SEAM_LENGTH, 1.0, seam)


## A cor continua sumindo na neblina junto com a pista.
static func _toned(base: Color, tone: Color, fog: float) -> Color:
	var k := tone.lerp(Color.WHITE, clampf(fog, 0.0, 1.0))
	return Color(minf(base.r * k.r, 1.0), minf(base.g * k.g, 1.0), minf(base.b * k.b, 1.0))


## Um remendo mais novo cobre a emenda em [param x] do mais velho.
static func _is_hidden(seg: Dictionary, patch: Dictionary, x: float) -> bool:
	var newer: bool = false
	for other: Dictionary in seg.patches:
		if newer and x > other.from and x < other.to:
			return true
		newer = newer or other == patch
	return false


## Emenda atravessada, de [param t1] a [param t2] do comprimento do segmento.
static func _draw_end(
	road: RoadRenderer, item: Dictionary, patch: Dictionary, t1: float, t2: float, color: Color
) -> void:
	var slice := {"p1": point_at(item, t1), "p2": point_at(item, t2)}
	# De longe ela ainda ocupa uma linha inteira.
	if slice.p1.y - slice.p2.y >= 1.0:
		road.strip(slice, patch.from, patch.to, patch.from, patch.to, color)


## Algum remendo do segmento, ou a terra de uma emenda, encosta entre [param from]
## e [param to]?
static func covers(seg: Dictionary, from: float, to: float) -> bool:
	if seg.has("edge"):
		return true
	for patch: Dictionary in seg.get("patches", []):
		if patch.from - SEAM_WIDTH / 2.0 < to and patch.to + SEAM_WIDTH / 2.0 > from:
			return true
	return false


## Pedaços de [param from] a [param to] (±1 = bordas da pista) que nenhum remendo
## do segmento, nem a terra de uma emenda ([SurfaceEdge]), cobre, da esquerda para a
## direita.
static func uncovered(seg: Dictionary, from: float, to: float) -> Array[Vector2]:
	var free: Array[Vector2] = [Vector2(from, to)]
	var covers: Array = seg.edge.cover.duplicate() if seg.has("edge") else []
	for patch: Dictionary in seg.get("patches", []):
		covers.append(Vector2(patch.from - SEAM_WIDTH / 2.0, patch.to + SEAM_WIDTH / 2.0))
	for cover: Vector2 in covers:
		var left := cover.x
		var right := cover.y
		var rest: Array[Vector2] = []
		for part in free:
			if left > part.x:
				rest.append(Vector2(part.x, minf(part.y, left)))
			if right < part.y:
				rest.append(Vector2(maxf(part.x, right), part.y))
		free = rest
	return free


## Fração da altura na tela que fica a [param t] (0 a 1) do comprimento do
## segmento: por causa da perspectiva, o meio dele não é o meio do desenho.
static func screen_share(item: Dictionary, t: float) -> float:
	var near: float = item.p1.depth
	var far: float = item.p2.depth
	return t * far / maxf(lerpf(near, far, t), 0.001)


## Ponto do chão a [param t] (0 a 1) do comprimento do segmento, com perspectiva.
static func point_at(item: Dictionary, t: float) -> Dictionary:
	var p1: Dictionary = item.p1
	var p2: Dictionary = item.p2
	# O mesmo que [method screen_share]: aqui são centenas de chamadas por quadro.
	var far: float = p2.depth
	var k := t * far / maxf(lerpf(p1.depth, far, t), 0.001)
	return {"x": lerpf(p1.x, p2.x, k), "y": lerpf(p1.y, p2.y, k), "w": lerpf(p1.w, p2.w, k)}
