class_name PowerLine
extends RefCounted
## Postes de energia com luz nas corridas que passam pela noite.
##
## Quanto mais escura a noite, mais perto um do outro ficam os postes; nas
## noites escuras eles vêm dos dois lados da pista. [method install] põe os
## postes no cenário e deixa pronto em cada segmento o que o [RoadRenderer]
## usa: `lamp_light` (luz sobre a pista, 0 a 1), `lamp_pools` (poças de luz no
## chão) e `wire` (altura dos fios).

const TYPE := "power_pole"
const POLE_OFFSET := 1.5  ## Distância do meio da pista, em meias larguras.
const GAP := [80.0, 30.0]  ## Segmentos entre postes: noite mais clara e mais escura.
const POOL_AT := 1.1  ## Centro da poça de luz (embaixo da luminária).
const POOL_WIDTH := 1.25  ## Raio lateral da poça, em meias larguras.
const POOL_LENGTH := 11.0  ## Raio da poça ao longo da pista, em segmentos.
const WIRE_HEIGHT := 2480.0
const WIRE_SAG := 260.0  ## Quanto o fio desce no meio do vão.
const LAMP_GLOW := Color(1.0, 0.8, 0.45, 0.09)
const WIRE_SPREAD := [-0.15, 0.15]  ## Fios na cruzeta, a partir do poste.


## Lados com postes numa noite de escuridão [param darkness] (0 a 1).
static func sides_for(darkness: float) -> Array[float]:
	var sides: Array[float] = [1.0]
	if darkness >= DayTime.DARKNESS_STEPS[1]:
		sides.append(-1.0)
	return sides


## Troca os postes de [param track] pelos da corrida [param period] (veja
## [DayTime]). Sem noite na corrida, só tira os que houver.
static func install(track: Track, period: Dictionary) -> void:
	_clear(track)
	if not DayTime.has_night(period):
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


static func _clear(track: Track) -> void:
	track.pole_sides = []
	for seg in track.segments:
		seg.scenery = seg.scenery.filter(func(obj): return obj.type != TYPE)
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
