class_name PowerLine
extends RefCounted
## Postes de energia: com luz nas corridas que passam pela noite e, de dia, nos
## lugares que têm rede aérea ([member Track.power_line]).
##
## De dia a rede fica de um lado só: "street" = poste de concreto na calçada dos
## trechos de rua; "road" = poste de madeira na beira da estrada. Ela para nas
## passagens, no calçamento de pedra (centro histórico) e na areia.
##
## Quanto mais escura a noite, mais perto um do outro ficam os postes; nas
## noites escuras eles vêm dos dois lados da pista. [method install] põe os
## postes no cenário e deixa pronto em cada segmento o que o [RoadRenderer]
## usa: `lamp_light` (luz sobre a pista, 0 a 1), `lamp_pools` (poças de luz no
## chão) e `wire` (altura dos fios).

const TYPE := "power_pole"
const ROAD_TYPE := "rural_pole"
const POLE_OFFSET := 1.5  ## Distância do meio da pista, em meias larguras.
const GAP := [80.0, 30.0]  ## Segmentos entre postes: noite mais clara e mais escura.
const POOL_AT := 1.1  ## Centro da poça de luz (embaixo da luminária).
const POOL_WIDTH := 1.25  ## Raio lateral da poça, em meias larguras.
const POOL_LENGTH := 11.0  ## Raio da poça ao longo da pista, em segmentos.
const WIRE_HEIGHT := 2480.0
const WIRE_SAG := 260.0  ## Quanto o fio desce no meio do vão.
const LAMP_GLOW := Color(1.0, 0.8, 0.45, 0.09)
const DAY_GAP := {"street": 38, "road": 55}  ## Segmentos entre postes de dia.
const DAY_SIDE := 1.0
const NO_LINE_ON := ["cobble", "sand", "wood"]  ## Pisos sem rede aérea.
const GATE_ROOM := 20  ## Segmentos sem fio antes e depois do pórtico de chegada.
const NUDGE := 6  ## Quanto um poste sai do lugar para não ficar dentro de algo.
const WIRE_SPREAD := [-0.15, 0.15]  ## Fios na cruzeta, a partir do poste.


## Lados com postes numa noite de escuridão [param darkness] (0 a 1).
static func sides_for(darkness: float) -> Array[float]:
	var sides: Array[float] = [1.0]
	if darkness >= DayTime.DARKNESS_STEPS[1]:
		sides.append(-1.0)
	return sides


## Troca os postes de [param track] pelos da corrida [param period] (veja
## [DayTime]). Sem noite na corrida, põe a rede do lugar, se houver.
static func install(track: Track, period: Dictionary) -> void:
	_clear(track)
	if not DayTime.has_night(period):
		if DAY_GAP.has(track.power_line):
			_install_day(track)
		return
	var darkness := DayTime.darkness_of(period)
	var count := track.segments.size()
	# O vão é ajustado para a volta fechar com todos os postes à mesma distância.
	var poles := maxi(1, roundi(count / lerpf(GAP[0], GAP[1], darkness)))
	var gap := float(count) / poles
	track.pole_sides = sides_for(darkness)
	for i in poles:
		# Começa no meio de um vão, longe do pórtico de chegada.
		var at := int((i + 0.5) * gap)
		for side in track.pole_sides:
			if track.segments[at].has("works"):
				continue  # Túnel e ponte têm a própria luz.
			track.add_scenery(at, TYPE, side * POLE_OFFSET)
	for i in count:
		var along := fposmod(i / gap - 0.5, 1.0)  # 0 num poste, 1 no seguinte.
		var seg := track.segments[i]
		seg["wire"] = WIRE_HEIGHT - WIRE_SAG * 4.0 * along * (1.0 - along)
		var reach := minf(along, 1.0 - along) * gap / POOL_LENGTH
		if reach >= 1.0:
			continue
		seg["lamp_light"] = smoothstep(1.0, 0.0, reach)
		var pools: Array[Vector2] = []
		for side in track.pole_sides:
			pools.append(Vector2(side * POOL_AT, reach))
		seg["lamp_pools"] = pools


static func _install_day(track: Track) -> void:
	var count := track.segments.size()
	var gap: int = DAY_GAP[track.power_line]
	track.pole_sides = [DAY_SIDE]
	var from := GATE_ROOM
	while from < count - GATE_ROOM:
		var to := from
		while to < count - GATE_ROOM and _takes_line(track, to):
			to += 1
		if to - from > gap:
			_add_line(track, from, to - 1, gap)
		from = to + 1


static func _takes_line(track: Track, index: int) -> bool:
	var seg := track.segments[index]
	if seg.has("works") or (track.power_line == "street" and not seg.has("street")):
		return false
	if seg.get("surface", "") in NO_LINE_ON and not seg.get("octagon", false):
		return false
	return not seg.scenery.any(func(obj): return obj.offset == 0.0)


## Rede de [param from] a [param to], com um poste em cada ponta.
static func _add_line(track: Track, from: int, to: int, gap: int) -> void:
	var type := TYPE if track.power_line == "street" else ROAD_TYPE
	var spans := maxi(1, roundi(float(to - from) / gap))
	var last := -1
	for i in spans + 1:
		var at := _free_spot(track, from + roundi(float(to - from) * i / spans), from, to)
		track.add_scenery(at, type, DAY_SIDE * POLE_OFFSET)
		for k in range(last, at + 1) if last >= 0 else [at]:
			var along := float(k - last) / maxi(1, at - last) if last >= 0 else 0.0
			track.segments[k]["wire"] = WIRE_HEIGHT - WIRE_SAG * 4.0 * along * (1.0 - along)
		last = at


## Segmento perto de [param at] onde o poste não fica dentro de outro objeto.
static func _free_spot(track: Track, at: int, from: int, to: int) -> int:
	for step in NUDGE + 1:
		for way: int in [1, -1]:
			var k := at + step * way
			if k >= from and k <= to and _is_free(track, k):
				return k
	return at


static func _is_free(track: Track, index: int) -> bool:
	for k in range(index - 1, index + 2):
		for obj in track.segments[k].scenery:
			var half := SceneryCatalog.width_in_road_units(obj.type) / 2.0
			if absf(obj.offset - DAY_SIDE * POLE_OFFSET) < half + 0.08:
				return false
	return true


static func _clear(track: Track) -> void:
	track.pole_sides = []
	for seg in track.segments:
		seg.scenery = seg.scenery.filter(func(obj): return obj.type not in [TYPE, ROAD_TYPE])
		for key: String in ["wire", "lamp_light", "lamp_pools"]:
			seg.erase(key)


## Poças de luz no chão embaixo dos postes, em camadas (mais claras no meio).
static func draw_pools(road: RoadRenderer, item: Dictionary, fog: float) -> void:
	var color := Color(LAMP_GLOW, LAMP_GLOW.a * road.night_level * (1.0 - fog * 0.6))
	for pool: Vector2 in item.seg.lamp_pools:
		for ring: float in [1.0, 0.72, 0.42]:
			# Raio lateral do anel neste segmento (elipse no chão).
			var inside := ring * ring - pool.y * pool.y
			if inside <= 0.0:
				continue
			var half := sqrt(inside) * POOL_WIDTH
			road.strip(item, -half, half, -half, half, color, pool.x)
