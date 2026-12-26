class_name RoadFlood
extends RefCounted
## Princípio de alagamento nas ruas de cidade: com chuva muito forte, a água sobe
## das sarjetas para o meio da pista nos pontos mais baixos, e baixa devagar
## quando a chuva alivia. O meio, mais alto, é por onde dá para passar.
##
## `flood` nos segmentos (0 a 1) é o quanto o ponto alaga; o nível atual fica em
## [member Track.flood].

const COLORS := {
	"flood_water": Color("a3957a"),
	"flood_deep": Color("85785f"),
	"flood_shine": Color("eef2ee"),
}
const START := 0.62  ## Intensidade da chuva a partir da qual a água sobe...
const FULL := 0.95  ## ...e em que chega ao nível máximo.
const RISE := 0.07  ## Por segundo.
const DRAIN := 0.03
const SIZE := 110  ## Segmentos de cada ponto de alagamento.
const RAMP := 18  ## Segmentos em que ele começa e termina.
const COVER := 0.92  ## Quanto da meia pista a água cobre no nível máximo.
const SLOPE := 0.55  ## Meias larguras até a parte mais funda.
const GRIP := 0.65  ## Aderência que sobra na parte funda...
const LIMIT := 0.55  ## ...e fração da máxima até onde ela segura o carro.
const DRAG := 0.45  ## Fração da máxima perdida por segundo.
const FLOAT := 0.25  ## Fundura em que o carro aquaplana ao entrar.
const NEAR_BAND := 3.0


## Escolhe o ponto mais baixo de cada trecho de rua e põe a água no nível da
## chuva [param intensity] do começo da corrida.
static func install(track: Track, intensity: float) -> void:
	track.flood = 0.5 * _target(intensity)
	var count := track.segments.size()
	var from := 0
	while from < count:
		if not track.segments[from].has("street"):
			from += 1
			continue
		var to := from
		while to < count and track.segments[to].has("street"):
			to += 1
		_place(track, from, to)
		from = to


static func _place(track: Track, from: int, to: int) -> void:
	var size := mini(SIZE, to - from)
	var best := from
	var lowest := INF
	for at in range(from, to - size + 1, 5):
		var height: float = track.segments[at + size / 2].y1
		if height < lowest:
			lowest = height
			best = at
	for k in size:
		var ramp := minf(k, size - 1 - k) / RAMP
		track.segments[best + k]["flood"] = clampf(ramp, 0.0, 1.0)


static func _target(intensity: float) -> float:
	return clampf(inverse_lerp(START, FULL, intensity), 0.0, 1.0)


static func step(track: Track, intensity: float, dt: float) -> void:
	var goal := _target(intensity)
	track.flood = move_toward(track.flood, goal, (RISE if goal > track.flood else DRAIN) * dt)


## Quanto da meia pista a água cobre no segmento (0 a 1).
static func reach(track: Track, seg: Dictionary) -> float:
	return track.flood * float(seg.get("flood", 0.0))


## Fundura da água (0 a 1) na posição lateral [param x]; 0 fora da pista.
static func depth_at(track: Track, seg: Dictionary, x: float) -> float:
	var level := reach(track, seg)
	if level <= 0.0 or absf(x) > CityCurb.AT:
		return 0.0
	return level * clampf((absf(x) - (1.0 - COVER * level)) / SLOPE, 0.0, 1.0)


static func draw(
	road: RoadRenderer, item: Dictionary, track: Track, fog: float, light: float
) -> void:
	var seg: Dictionary = item.seg
	var next := track.segments[(seg.index + 1) % track.segments.size()]
	var here := reach(track, seg)
	var ahead := reach(track, next)
	if maxf(here, ahead) <= 0.01:
		return
	var water := road.lit("flood_water", fog, light)
	var deep := road.lit("flood_deep", fog, light)
	var shine := road.lit("flood_shine", fog, light)
	var near: bool = item.p1.y - item.p2.y >= NEAR_BAND * PixelDetail.factor
	for side: float in [-1.0, 1.0]:
		var a := 1.0 - COVER * here + _wave(road, seg.index, side)
		var b := 1.0 - COVER * ahead + _wave(road, seg.index + 1, side)
		_band(road, item, side, a, b, 0.0, Color(water, 0.86))
		_band(road, item, side, a + 0.16, b + 0.16, 0.0, Color(deep, 0.6))
		_band(road, item, side, a, b, 0.016, Color(shine, 0.85))  # Espuma da beira.
		if near:
			_draw_ripples(road, item, side, minf(a, b), shine)


## A beira da água vai e vem, diferente em cada segmento.
static func _wave(road: RoadRenderer, index: int, side: float) -> float:
	var phase := index * 0.7 + side * 2.0
	return 0.035 * sin(phase) + 0.015 * sin(phase * 2.3 + road.anim_time * 2.0)


## Faixa de água da beira ([param a] perto, [param b] longe) até a sarjeta, ou só
## [param width] de largura.
static func _band(
	road: RoadRenderer,
	item: Dictionary,
	side: float,
	a: float,
	b: float,
	width: float,
	color: Color
) -> void:
	var end := CityCurb.AT
	var from := clampf(a, 0.02, end)
	var far := clampf(b, 0.02, end)
	var to := minf(from + width, end) if width > 0.0 else end
	var far_to := minf(far + width, end) if width > 0.0 else end
	if side > 0.0:
		road.strip(item, from, to, far, far_to, color)
	else:
		road.strip(item, -to, -from, -far_to, -far, color)


## Reflexos do céu e pingos grossos, que piscam em lugares diferentes.
static func _draw_ripples(
	road: RoadRenderer, item: Dictionary, side: float, edge: float, shine: Color
) -> void:
	var beat := floori(road.anim_time * 7.0 + item.seg.index * 0.37)
	for i in 3:
		var h := absi(
			hash(Vector3i(item.seg.index, int(side) * 7 + i, beat if i > 0 else beat / 3))
		)
		var x := lerpf(edge + 0.04, CityCurb.AT - 0.06, h % 100 / 100.0)
		if x < edge:
			continue
		var size := 0.05 if i == 0 else 0.014
		var t := 0.8 * (h / 100 % 100) / 100.0
		var piece := {
			"p1": RoadPatches.point_at(item, t), "p2": RoadPatches.point_at(item, t + 0.14)
		}
		road.strip(piece, -size, size, -size, size, Color(shine, 0.55), side * x)
