class_name DrainSpill
extends RefCounted
## Bueiros e bocas de lobo que transbordam durante o alagamento ([RoadFlood]).
##
## Os destampados jorram assim que a água sobe; nos outros ela só escapa pelas
## frestas, com a rua já bem alagada. Quanto mais alta a água, mais forte.
##
## [method install] guarda em cada segmento tocado `spills`: `index` (onde está),
## `x`, `kind` ("street" = no meio da rua; "inlet" e "grate" = na sarjeta) e
## `open` (sem tampa).

const STREET := "street"
const BEFORE := 3  ## Segmentos molhados antes...
const AFTER := 8  ## ...e depois do bueiro.
## Nível da água em que começam e em que chegam ao máximo.
const OPEN_AT := Vector2(0.02, 0.7)
const CLOSED_AT := Vector2(0.4, 1.0)
const OPEN_BASE := 0.35  ## Força com que o destampado já começa.
const CLOSED_MOST := 0.4  ## Força máxima de um tampado.
const STREET_HALF := 0.5  ## Meia largura da água em volta, na força máxima...
const SHORE_HALF := 0.6  ## ...e quanto ela avança da sarjeta.
const DEPTH := 0.5  ## Fundura junto de um bueiro na força máxima.
const RATTLE := 26.0  ## Quanto a tampa pula, em unidades de mundo.
## Largura e altura do jorro na força máxima, em unidades de mundo.
const STREET_JET := Vector2(520.0, 620.0)
const SHORE_JET := Vector2(380.0, 480.0)
const LEAK_JET := Vector2(480.0, 150.0)
const DROPS := 7
const MIN_WIDTH := 3.0  ## Em pixels: menor que isso, o jorro não aparece.


static func install(track: Track) -> void:
	for seg in track.segments:
		seg.erase("spills")
	for hazard in track.hazards:
		if hazard.kind in [RoadHazard.MANHOLE, RoadHazard.LID]:
			if track.segments[hazard.index % track.segments.size()].has("street"):
				_add(track, hazard.index, hazard.x, STREET, hazard.kind == RoadHazard.MANHOLE)
	for seg in track.segments:
		for drain: Array in seg.get("drains", []):
			_add(track, seg.index, drain[0] * CityCurb.AT, drain[1], CityCurb.is_open(seg, drain))


static func _add(track: Track, index: int, x: float, kind: String, open: bool) -> void:
	var spill := {"index": index, "x": x, "kind": kind, "open": open}
	for k in range(index - BEFORE, index + AFTER):
		var seg := track.segments[posmod(k, track.segments.size())]
		if not seg.has("spills"):
			seg["spills"] = []
		seg.spills.append(spill)


## Força do transbordamento (0 a 1) com a água no nível [param flood].
static func power(flood: float, open: bool) -> float:
	if open:
		if flood <= OPEN_AT.x:
			return 0.0
		return lerpf(OPEN_BASE, 1.0, smoothstep(OPEN_AT.x, OPEN_AT.y, flood))
	return CLOSED_MOST * smoothstep(CLOSED_AT.x, CLOSED_AT.y, flood)


## Fundura da água que transbordou (0 a 1) na posição lateral [param x].
static func depth_at(track: Track, seg: Dictionary, x: float) -> float:
	var most := 0.0
	if track.flood <= 0.0 or absf(x) > CityCurb.AT:
		return most
	for spill: Dictionary in seg.get("spills", []):
		var force := power(track.flood, spill.open)
		var half := _half(spill, _row(track, seg, spill) + 0.5) * force
		if half > 0.0:
			most = maxf(most, DEPTH * force * clampf(1.0 - absf(x - spill.x) / half, 0.0, 1.0))
	return most


static func _row(track: Track, seg: Dictionary, spill: Dictionary) -> int:
	return posmod(seg.index - spill.index + BEFORE, track.segments.size())


## Meia largura da água na borda [param row], na força máxima: some nas pontas.
static func _half(spill: Dictionary, row: float) -> float:
	var t := 2.0 * row / (BEFORE + AFTER) - 1.0
	var most := STREET_HALF if spill.kind == STREET else SHORE_HALF
	return most * sqrt(maxf(0.0, 1.0 - t * t))


## Quanto a tampa de um bueiro da rua pula agora, em unidades de mundo.
static func rattle(road: RoadRenderer, flood: float, index: int) -> float:
	var beat := absf(sin(road.anim_time * 23.0 + index)) * absf(sin(road.anim_time * 7.0 + index))
	return RATTLE * power(flood, false) / CLOSED_MOST * beat


## A água espalhada no chão.
static func draw_ground(
	road: RoadRenderer, item: Dictionary, track: Track, fog: float, light: float
) -> void:
	var water := road.lit("flood_water", fog, light)
	var shine := road.lit("flood_shine", fog, light)
	for spill: Dictionary in item.seg.spills:
		var force := power(track.flood, spill.open)
		if force <= 0.0:
			continue
		var row := _row(track, item.seg, spill)
		var near := _edge(road, spill, row) * force
		var far := _edge(road, spill, row + 1) * force
		_sheet(road, item, spill.x, near, far, Color(shine, 0.6))
		_sheet(road, item, spill.x, near * 0.94, far * 0.94, Color(water, 0.85))
		# Ondas que se afastam do bueiro.
		var ring := fposmod(road.anim_time * 1.3 + spill.index * 0.3, 1.0)
		_sheet(road, item, spill.x, near * ring, far * ring, Color(shine, 0.3 * (1.0 - ring)))


## A beira balança um pouco, diferente em cada borda de segmento.
static func _edge(road: RoadRenderer, spill: Dictionary, row: int) -> float:
	return _half(spill, row) * (1.0 + 0.07 * sin(row * 2.1 + spill.index + road.anim_time * 3.0))


static func _sheet(
	road: RoadRenderer, item: Dictionary, x: float, near: float, far: float, color: Color
) -> void:
	var end := CityCurb.AT
	road.strip(
		item,
		clampf(x - near, -end, end),
		clampf(x + near, -end, end),
		clampf(x - far, -end, end),
		clampf(x + far, -end, end),
		color
	)


## O jorro em pé, no segmento do bueiro.
static func draw(road: RoadRenderer, item: Dictionary, flood: float, px_per_unit: float) -> void:
	if item.p1.y > item.clip + 1.0:
		return
	for spill: Dictionary in item.seg.spills:
		var force := power(flood, spill.open)
		if spill.index != item.seg.index or force <= 0.0:
			continue
		var x: float = spill.x
		var size := LEAK_JET
		if spill.open:
			size = STREET_JET if spill.kind == STREET else SHORE_JET
		var strong: float = force if spill.open else force / CLOSED_MOST
		if spill.kind != STREET:
			# Sem tampa, sobe pela calçada; com ela, sai pela boca na sarjeta.
			x += signf(x) * (CityCurb.LID_AT if spill.open else -0.05)
		size *= px_per_unit * Vector2(lerpf(0.75, 1.0, strong), strong)
		var ground: float = item.p1.y - CityCurb.lift(item.seg, x, px_per_unit)
		if spill.open and spill.kind == STREET:
			ground -= 90.0 * px_per_unit  # O meio do buraco.
		if size.x >= MIN_WIDTH * PixelDetail.factor:
			_jet(road, Vector2(item.p1.x + item.p1.w * x, ground), size, spill.index)


## Água borbulhando: colunas que sobem e descem, com espuma em cima e gotas.
static func _jet(road: RoadRenderer, at: Vector2, size: Vector2, index: int) -> void:
	var px := float(PixelDetail.factor)
	var foam_color: Color = RoadFlood.COLORS.flood_shine
	var foam := Tint.of(foam_color)
	var water := Tint.of(RoadFlood.COLORS.flood_water.lerp(foam_color, 0.22))
	var deep := Tint.of(RoadFlood.COLORS.flood_water.lerp(foam_color, 0.05))
	var time := road.anim_time
	var columns := clampi(int(size.x / (2.0 * px)), 3, 25)
	var wide := size.x / columns
	for i in columns:
		var u := (i + 0.5) / columns * 2.0 - 1.0
		var dome := 1.0 - u * u
		var tall := size.y * dome * _gush(time, i, index)
		var foot := at.y + size.x * 0.08 * dome
		var left := roundf(at.x - size.x / 2.0 + i * wide)
		var right := roundf(at.x - size.x / 2.0 + (i + 1) * wide)
		var top := roundf(foot - maxf(tall, px))
		road.draw_rect(Rect2(left, top, right - left, foot - top), deep if u > 0.3 else water)
		# Fios de espuma que sobem com a água.
		var climb := fposmod(time * 2.6 + i * 0.618, 1.0)
		var fleck := roundf(foot - tall * climb)
		road.draw_rect(Rect2(left, fleck, right - left, maxf(px, tall * 0.1)), foam)
		road.draw_rect(Rect2(left, top, right - left, maxf(px, tall * 0.12)), foam)
	for i in DROPS:
		var t := fposmod(time * 1.6 + i * 0.377 + index * 0.13, 1.0)
		var way := (i + 0.5) / DROPS * 2.0 - 1.0
		var drop := (
			at + Vector2(way * size.x * (0.2 + 0.7 * t), -size.y * (0.4 + 3.6 * t * (1.0 - t)))
		)
		var side := maxf(px, size.x * 0.035)
		road.draw_rect(Rect2(drop.round(), Vector2(side, side)), foam)


## Altura da coluna [param i] (0,6 a 1): ondas de tamanhos diferentes somadas.
static func _gush(time: float, i: int, index: int) -> float:
	return 0.8 + 0.12 * sin(time * 9.0 + i * 0.8 + index) + 0.08 * sin(time * 17.0 - i * 1.9)
