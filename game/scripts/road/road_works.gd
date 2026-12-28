class_name RoadWorks
extends RefCounted
## Túneis, pontes e ladeiras das corridas com traçado desenhado: escolhe onde
## ficam, adapta o relevo e cuida do que muda para quem passa por eles (paredes,
## luz e chuva). O desenho fica em [TunnelArt] e [BridgeArt].
##
## Cada segmento de um túnel ou de uma ponte ganha `works`, o mesmo Dictionary
## para a obra toda: `kind`, `style`, `water` (cor da água), `from` e `to`
## (segmentos, sem incluir `to`).

const TUNNEL := "tunnel"
const BRIDGE := "bridge"
const FIRST := 90  ## Segmentos livres depois da largada.
const LAST := 150  ## Segmentos livres no fim da volta, onde fica o grid.
const APPROACH := 40  ## Segmentos antes da entrada que também devem ser retos.
const ROOM := 16  ## Segmentos entre uma obra e o que não pode encostar nela.
const LANDMARK_ROOM := 24
const MIN_SIZE := 0.6  ## Quanto a obra pode encolher para caber, em fração do pedido.
const OPEN_CURVE := 3.0  ## Curva que ainda fica bem dentro de uma obra.
const LEVEL_RAMP := 16  ## Segmentos em que o relevo se aplaina antes e depois.
const STEEP_LENGTH := [84, 120]  ## Segmentos de uma ladeira, subida e descida.
const STEEP_PEAK := [0.42, 0.58]  ## Onde fica o topo, em fração dela.
const STEEP_TRIES := 40

const DAYLIGHT := 7.0  ## Segmentos em que a luz de fora entra no túnel.
const LAMP_EVERY := 6
const LAMP_AT := 2  ## Segmento com lâmpada em cada grupo.
const WARM := Color(1.0, 0.86, 0.64)
const GLOOM := 0.5  ## Luz entre duas lâmpadas...
const GLOW := 0.88  ## ...e embaixo de uma.
const FOG_LEFT := 0.25  ## Quanto da neblina e da noite entra no túnel.
const BRIDGE_LAMPS := 18  ## Segmentos entre os postes da ponte.
const LAMP_REACH := 8.0

const LIMIT := 0.95  ## Até onde o meio do carro chega antes de a lateral encostar.
const MOUTH := 0.12  ## Quem entra mais fora do que isto bate de frente na boca.
const SCRAPE_DRAG := 0.25  ## Fração da máxima perdida por segundo raspando...
const SCRAPE_LIMIT := 0.6  ## ...até esta velocidade.

## Cores das obras, que entram na paleta como as dos pisos.
const COLORS := {
	"tunnel_tile": Color("d8d2bd"),
	"tunnel_wall": Color("a39d8f"),
	"tunnel_roof": Color("6b675f"),
	"tunnel_rock": Color("7d6d5e"),
	"portal": Color("b9b4a6"),
	"portal_dark": Color("7c786e"),
	"forest": Color("5b8a48"),
	"cliff": Color("8a7662"),
	"warning": Color("f0b820"),
	"warning_dark": Color("26262b"),
	"deck": Color("a9a69c"),
	"rail": Color("d4d1c6"),
	"rail_side": Color("aaa69b"),
	"steel": Color("8e9aa3"),
	"steel_dark": Color("5b666f"),
	"cable": Color("f1efe6"),
	"river": Color("4b8c9e"),
	"river_muddy": Color("8f7b4f"),
	"river_dark": Color("37454c"),
	"sea": Color("2f86a8"),
	"bank": Color("8d7a55"),
}


## Escolhe os lugares das obras de [param race] (campo `works`, uma lista de
## [tipo, estilo, segmentos] e, nas pontes, a cor da água), nos trechos mais
## retos e fora das ruas e dos pisos especiais. [param curves] é a curva de cada
## segmento.
static func plan(race: Dictionary, curves: PackedFloat32Array) -> Array[Dictionary]:
	var count := curves.size()
	var taken := PackedByteArray()
	taken.resize(count)
	_block(taken, 0, FIRST, 1)
	_block(taken, count - LAST, count, 1)
	for r in CityStreets.stretches(race.get("streets", []), count):
		_block(taken, r.x - ROOM, r.y + ROOM, 1)
	for entry: Array in race.get("surfaces", []):
		for r in RoadSurface.stretches(entry, count):
			_block(taken, r.x - ROOM, r.y + ROOM, 1)
	for entry: Array in race.get("landmarks", []):
		var at := int(count * float(entry[1]))
		_block(taken, at - LANDMARK_ROOM, at + LANDMARK_ROOM, 1)
	var zones: Array[Dictionary] = []
	for entry: Array in race.get("works", []):
		# Encolhe a obra até caber num trecho sem curva fechada; se nenhum serve, fica
		# com o de curva mais aberta.
		var from := -1
		var size := 0
		var sharpest := INF
		for tried in range(int(entry[2]), int(int(entry[2]) * MIN_SIZE) - 1, -10):
			var at := _straightest(taken, curves, tried)
			if at < 0:
				continue
			var peak := _sharpest(curves, at, at + tried)
			if peak < sharpest - 0.2:
				sharpest = peak
				from = at
				size = tried
			if peak <= OPEN_CURVE:
				break
		if from < 0:
			push_error("%s: sem lugar para %s" % [race.get("name", ""), entry])
			continue
		_block(taken, from - APPROACH, from + size + APPROACH, 1)
		var water := String(entry[3]) if entry.size() > 3 else ""
		zones.append(
			{"kind": entry[0], "style": entry[1], "water": water, "from": from, "to": from + size}
		)
	return zones


static func _block(taken: PackedByteArray, from: int, to: int, value: int) -> void:
	for k in range(maxi(from, 0), mini(to, taken.size())):
		taken[k] = value


## Começo da janela livre de [param size] segmentos com menos curva, contando a
## chegada; -1 se não cabe.
static func _straightest(taken: PackedByteArray, curves: PackedFloat32Array, size: int) -> int:
	var best := -1
	var least := INF
	var free := 0
	var bend := 0.0
	for i in taken.size():
		bend += curves[i] * curves[i]
		if i >= size + APPROACH:
			bend -= pow(curves[i - size - APPROACH], 2.0)
		free = 0 if taken[i] else free + 1
		if free >= size and bend < least - 0.001:
			least = bend
			best = i - size + 1
	return best


static func _sharpest(curves: PackedFloat32Array, from: int, to: int) -> float:
	var peak := 0.0
	for k in range(from, to):
		peak = maxf(peak, absf(curves[k]))
	return peak


## Adapta as alturas de fim de segmento ao que foi planejado: plano nas obras e,
## com o campo `steep` = [quantas, inclinação] da corrida, ladeiras íngremes nos
## trechos com menos curva. A volta continua fechando na mesma altura.
static func shape_hills(
	heights: PackedFloat32Array,
	race: Dictionary,
	zones: Array[Dictionary],
	curves: PackedFloat32Array
) -> PackedFloat32Array:
	var climbs := _plan_climbs(race, zones, curves)
	if zones.is_empty() and climbs.is_empty():
		return heights
	var count := heights.size()
	var keep := PackedFloat32Array()
	keep.resize(count)
	keep.fill(1.0)
	for zone: Dictionary in zones + climbs:
		for k in range(zone.from - LEVEL_RAMP, zone.to + LEVEL_RAMP):
			var away := maxi(maxi(zone.from - k, k - zone.to + 1), 0)
			keep[k] = minf(keep[k], smoothstep(0.0, 1.0, float(away) / LEVEL_RAMP))
	# O que se aplainou é devolvido aos poucos nos outros trechos, fora do grid.
	var slopes := PackedFloat32Array()
	slopes.resize(count)
	var lost := 0.0
	var room := 0.0
	for k in count:
		var slope := heights[k] - (heights[k - 1] if k > 0 else 0.0)
		slopes[k] = slope * keep[k]
		lost += slope - slopes[k]
		if k < TrackGenerator.START_STRAIGHT or k >= count - TrackGenerator.GRID_FLAT:
			keep[k] = 0.0
		room += keep[k]
	var shaped := PackedFloat32Array()
	shaped.resize(count)
	var height := 0.0
	for k in count:
		height += slopes[k] + lost * keep[k] / maxf(room, 1.0)
		shaped[k] = height
	for climb in climbs:
		for k in range(climb.from, climb.to):
			var t: float = float(k + 1 - climb.from) / (climb.to - climb.from)
			var u: float = t / climb.peak if t < climb.peak else (1.0 - t) / (1.0 - climb.peak)
			shaped[k] += climb.rise * (0.5 - 0.5 * cos(PI * u))
	return shaped


## Ladeiras de uma corrida: a maioria sobe e desce; uma em cada três é um vale.
static func _plan_climbs(
	race: Dictionary, zones: Array[Dictionary], curves: PackedFloat32Array
) -> Array[Dictionary]:
	var climbs: Array[Dictionary] = []
	var steep: Array = race.get("steep", [])
	if steep.is_empty():
		return climbs
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d ladeiras" % int(race.get("seed", 1)))
	var count := curves.size()
	var taken := PackedByteArray()
	taken.resize(count)
	_block(taken, 0, TrackGenerator.START_STRAIGHT + LEVEL_RAMP, 1)
	_block(taken, count - TrackGenerator.GRID_FLAT - LEVEL_RAMP, count, 1)
	for zone in zones:
		_block(taken, zone.from - LEVEL_RAMP * 2, zone.to + LEVEL_RAMP * 2, 1)
	for n in int(steep[0]):
		var size := rng.randi_range(STEEP_LENGTH[0], STEEP_LENGTH[1])
		var best := -1
		var least := INF
		for i in STEEP_TRIES:
			var at := rng.randi_range(0, count - size - 1)
			if taken.slice(at, at + size).count(1) > 0:
				continue
			var bend := 0.0
			for k in range(at, at + size):
				bend += absf(curves[k])
			if bend < least:
				least = bend
				best = at
		if best < 0:
			break
		_block(taken, best - LEVEL_RAMP, best + size + LEVEL_RAMP, 1)
		var peak := rng.randf_range(STEEP_PEAK[0], STEEP_PEAK[1])
		var grade := float(steep[1]) * rng.randf_range(0.9, 1.0)
		# A maior inclinação de uma rampa suavizada é PI / 2 vezes a média.
		var rise := grade * size * minf(peak, 1.0 - peak) * 2.0 / PI
		if n % 3 == 2:
			rise = -rise
		climbs.append({"from": best, "to": best + size, "peak": peak, "rise": rise})
	return climbs


## Marca os segmentos das obras, que têm asfalto e nada na beira. Chame antes de
## espalhar obstáculos e, com [method tidy], de novo no fim.
static func install(track: Track, zones: Array[Dictionary]) -> void:
	for zone in zones:
		for k in range(zone.from, zone.to):
			track.segments[k]["works"] = zone
			track.segments[k].erase("surface")
	tidy(track)


## Tira o cenário que caiu dentro das obras ou logo na frente de uma boca de túnel.
static func tidy(track: Track) -> void:
	for seg in track.segments:
		if not seg.has("works"):
			continue
		seg.scenery = []
		if seg.works.kind == TUNNEL and seg.index == seg.works.from:
			for k in range(1, 4):
				track.segments[seg.index - k].scenery = []


## Alguma obra entre os segmentos [param from] e [param to]?
static func touches(track: Track, from: int, to: int) -> bool:
	for k in range(from, to):
		if track.segments[posmod(k, track.segments.size())].has("works"):
			return true
	return false


static func is_tunnel(seg: Dictionary) -> bool:
	return seg.has("works") and seg.works.kind == TUNNEL


## Quanto o segmento está dentro de um túnel (0 = fora, 1 = sem luz de fora).
static func indoor(seg: Dictionary) -> float:
	if not is_tunnel(seg):
		return 0.0
	var deep := mini(seg.index - seg.works.from + 1, seg.works.to - seg.index)
	return smoothstep(0.0, 1.0, deep / DAYLIGHT)


## Cor da luz no segmento: clara fora e, no túnel, amarelada e em ondas.
static func shade(seg: Dictionary) -> Color:
	var inside := indoor(seg)
	if inside <= 0.0:
		return Color.WHITE
	var step := posmod(seg.index - seg.works.from - LAMP_AT + LAMP_EVERY / 2, LAMP_EVERY)
	var away := absf(step - LAMP_EVERY / 2) / (LAMP_EVERY / 2.0)
	var light := lerpf(GLOW, GLOOM, away)
	var color := WARM * light
	color.a = 1.0
	return Color.WHITE.lerp(color, inside)


## Passa a desenhar com a luz do segmento [param seg] (vazio = fora do túnel).
static func set_light(road: RoadRenderer, seg: Dictionary) -> void:
	road.indoor = indoor(seg)
	road.shade = shade(seg)


## Segmento projetado [param more] à frente do de número [param n] (vazio se não há).
static func ahead(road: RoadRenderer, n: int, more: int) -> Dictionary:
	var i := n + more
	return road.projected[i] if i > 0 and i < road.projected.size() else {}


## Luz de poste sobre o segmento à noite (0 a 1); a ponte tem os seus.
static func lamp_light(seg: Dictionary) -> float:
	if not seg.has("works") or seg.works.kind == TUNNEL:
		return float(seg.get("lamp_light", 0.0))
	var step := posmod(seg.index - seg.works.from, BRIDGE_LAMPS)
	return smoothstep(1.0, 0.0, minf(step, BRIDGE_LAMPS - step) / LAMP_REACH)


## O carro raspa na parede ou na mureta em vez de sair da pista.
static func touch(
	car: CarPhysics, seg: Dictionary, from_x: float, start_speed: float, dt: float
) -> void:
	if not seg.has("works") or absf(car.x) <= LIMIT or hits_mouth(seg, from_x):
		return
	var side := signf(car.x)
	if (car.x - from_x) * side > CityCurb.HIT_RATE * dt and car.curb == CityCurb.NONE:
		if car.speed_percent() > 0.05 and from_x * side < LIMIT:
			car.jolted = true
			car.jolt_kind = "curb_touch"
			car.jolt_power = 0.6
			car.speed *= CityCurb.HIT_KEEP
			car.add_damage(CityCurb.HIT_DAMAGE)
	car.x = side * LIMIT
	car.curb = CityCurb.SCRAPE
	var most := SCRAPE_LIMIT * CarPhysics.MAX_SPEED
	if car.speed > most:
		var slower := start_speed - SCRAPE_DRAG * CarPhysics.MAX_SPEED * dt
		car.speed = maxf(most, minf(car.speed, slower))


## Em [param x] o carro está fora do vão: bate na boca do túnel ou na cabeceira.
static func hits_mouth(seg: Dictionary, x: float) -> bool:
	return seg.has("works") and absf(x) > LIMIT + MOUTH


## Desenha o que está em pé no segmento, de longe para perto.
static func draw(road: RoadRenderer, n: int, item: Dictionary, fog: float) -> void:
	if item.p1.depth <= road.camera_depth:
		return
	if item.seg.works.kind == TUNNEL:
		TunnelArt.draw(road, n, item, fog)
	else:
		BridgeArt.draw(road, n, item, fog)


## Os lados deste segmento mostram o chão do tema? Na ponte, não. No túnel, só para
## quem o vê de fora: a sombra atrás das paredes apareceria como uma faixa marrom
## dos lados do morro.
static func is_outside(road: RoadRenderer, seg: Dictionary) -> bool:
	if not seg.has("works"):
		return true
	return seg.works.kind == TUNNEL and not is_tunnel(road.projected[0].seg)


## O chão ao lado da pista: água embaixo da ponte e, para quem está no túnel, a
## sombra atrás das paredes.
static func draw_ground(
	road: RoadRenderer, item: Dictionary, width: float, fog: float, light: float
) -> void:
	if item.seg.works.kind == TUNNEL:
		if not is_outside(road, item.seg):
			fill(road, item, width, road.lit("tunnel_roof", fog, light).darkened(0.4))
		for side: float in [-1.0, 1.0]:
			var a := minf(side, side * TunnelArt.HALF)
			var b := maxf(side, side * TunnelArt.HALF)
			road.strip(item, a, b, a, b, road.lit("deck", fog, light).darkened(0.12))
		return
	BridgeArt.draw_ground(road, item, width, fog, light)


## Ponto na tela da seção do segmento: [param x] em meias larguras, [param y] em
## unidades acima da pista. Não passa do morro da frente (`clip`).
static func at(road: RoadRenderer, item: Dictionary, end: String, x: float, y: float) -> Vector2:
	var p: Dictionary = item[end]
	var k: float = road.frame_scale_x * p.scale
	return Vector2(p.x + k * x * Track.ROAD_WIDTH, minf(p.y - k * y, item.clip))


## Cobre o segmento dos lados da tela até a borda da pista.
static func fill(road: RoadRenderer, item: Dictionary, width: float, color: Color) -> void:
	var p1: Dictionary = item.p1
	var p2: Dictionary = item.p2
	for side: float in [-1.0, 1.0]:
		var edge := 0.0 if side < 0.0 else width
		var near: float = p1.x + side * p1.w
		var far: float = p2.x + side * p2.w
		if (edge - near) * side <= 0.0 and (edge - far) * side <= 0.0:
			continue
		road.quad_points(
			Vector2(edge, p1.y), Vector2(near, p1.y), Vector2(far, p2.y), Vector2(edge, p2.y), color
		)
