class_name CityStreets
extends RefCounted
## Trechos de rua nas cidades grandes: calçada e prédios colados dos dois lados,
## com o que se vê nelas (ponto de ônibus, orelhão, banca, caçamba...).
##
## [method install] marca `street` nos segmentos do trecho (o [RoadRenderer]
## desenha a calçada) e troca o cenário solto do tema pelo da rua. Balizadores
## e placas continuam.

const COLORS := {
	"sidewalk_light": Color("b9b4aa"),
	"sidewalk_dark": Color("aca79d"),
	"curb": Color("e6e2d8"),
	"lot": Color("8b877e"),
}
## [[tipo, peso], ...] quando o tema não traz `street_buildings`/`street_props`.
const BUILDINGS := [["apartment", 4], ["shop_house", 4], ["office_tower", 2], ["mural_building", 1]]
const PROPS := [
	["bus_stop", 3],
	["phone_booth", 2],
	["newsstand", 2],
	["dumpster", 2],
	["food_cart", 2],
	["graffiti_wall", 1],
	["traffic_light", 2],
	["tree", 2],
]
const FIRST := 60  ## Segmentos livres depois da largada.
const LAST := 60  ## Segmentos livres antes da chegada.
const CURB := 1.14  ## Começo da calçada, em meias larguras.
const FRONT := 1.85  ## Alinhamento das fachadas (fim da calçada).
const PROP_AT := 1.36  ## Beira de dentro do que fica na calçada.
const LOT := 4.5  ## Até onde vai o chão cimentado atrás das fachadas.
const BUILDING_GAP := [9, 11]  ## Segmentos entre um prédio e o seguinte.
const PROP_GAP := [14, 30]
const CORNER := 0.12  ## Chance de faltar um prédio (esquina ou terreno).
const INSIDE_CURVE := 2.5  ## Curva a partir da qual o lado de dentro recua...
const INSIDE_SETBACK := 1.1  ## ...isto, para não tapar a pista.
const JOINT := 3  ## Segmentos entre as juntas da calçada.
const NEAR_BAND := 1.5  ## Altura em pixels a partir da qual há detalhe.


## [param plan] = [trechos, segmentos de cada um] ([] = sem ruas).
static func install(track: Track, plan: Array, theme: Dictionary, seed_value: int) -> void:
	if plan.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d ruas" % seed_value)
	var stretches := int(plan[0])
	var size := int(plan[1])
	var count := track.segments.size()
	var room := count - FIRST - LAST
	for i in stretches:
		var middle := FIRST + room * (i + 0.5) / stretches
		var from := maxi(FIRST, int(middle - size / 2.0))
		var to := mini(from + size, count - LAST)
		for k in range(from, to):
			var seg := track.segments[k]
			seg["street"] = true
			seg.scenery = seg.scenery.filter(func(obj): return _stays(obj.type))
		for side: float in [-1.0, 1.0]:
			_add_buildings(track, rng, theme.get("street_buildings", BUILDINGS), side, from, to)
			_add_props(track, rng, theme.get("street_props", PROPS), side, from, to)


static func _stays(type: String) -> bool:
	return type.begins_with("post") or type.begins_with("sign_") or type == "cone_marker"


static func _add_buildings(
	track: Track, rng: RandomNumberGenerator, pool: Array, side: float, from: int, to: int
) -> void:
	var at := from + rng.randi_range(0, 4)
	var last := ""
	while at < to:
		var type := _pick(rng, pool)
		if type == last:
			type = _pick(rng, pool)  # Menos repetição lado a lado.
		last = type
		if rng.randf() >= CORNER:
			var front := FRONT
			if track.segments[at].curve * side > INSIDE_CURVE:
				front += INSIDE_SETBACK
			track.add_scenery(at, type, side * (front + _half(type)))
		at += rng.randi_range(BUILDING_GAP[0], BUILDING_GAP[1])


static func _add_props(
	track: Track, rng: RandomNumberGenerator, pool: Array, side: float, from: int, to: int
) -> void:
	var at := from + rng.randi_range(4, PROP_GAP[1])
	while at < to:
		var type := _pick(rng, pool)
		# O poste do semáforo fica no meio-fio, com o braço sobre a pista.
		var x := 1.02 if type == "traffic_light" else PROP_AT + _half(type)
		track.add_scenery(at, type, side * x)
		at += rng.randi_range(PROP_GAP[0], PROP_GAP[1])


static func _half(type: String) -> float:
	return SceneryCatalog.TYPES[type].w / Track.ROAD_WIDTH / 2.0


static func _pick(rng: RandomNumberGenerator, pool: Array) -> String:
	var total := 0.0
	for entry: Array in pool:
		total += float(entry[1])
	var pick := rng.randf() * total
	for entry: Array in pool:
		pick -= float(entry[1])
		if pick <= 0.0:
			return String(entry[0])
	return String(pool[0][0])


## Desenha o chão dos dois lados: meio-fio, calçada e o cimentado dos prédios.
static func draw_ground(road: RoadRenderer, item: Dictionary, fog: float, light: float) -> void:
	var seg: Dictionary = item.seg
	var walk := road.lit("sidewalk_dark" if seg.dark else "sidewalk_light", fog, light)
	var lot := road.lit("lot", fog, light)
	var curb := road.lit("curb", fog, light)
	var near: bool = item.p1.y - item.p2.y >= NEAR_BAND * PixelDetail.factor
	for side: float in [-1.0, 1.0]:
		_band(road, item, side, FRONT, LOT, lot)
		_band(road, item, side, CURB, FRONT, walk)
		_band(road, item, side, CURB, CURB + 0.05, curb)
		if near and seg.index % JOINT == 0:
			_band(road, item, side, CURB + 0.05, FRONT, walk.darkened(0.12))


static func _band(
	road: RoadRenderer, item: Dictionary, side: float, from: float, to: float, color: Color
) -> void:
	var a := minf(side * from, side * to)
	var b := maxf(side * from, side * to)
	road.strip(item, a, b, a, b, color)
