class_name CityStreets
extends RefCounted
## Trechos de rua nas cidades grandes: calçada e prédios colados dos dois lados,
## com o que se vê nelas (ponto de ônibus, orelhão, banca, caçamba...).
##
## [method install] marca `street` nos segmentos do trecho, com a calçada e o
## meio-fio de [CityCurb], e troca o cenário solto do tema pelo da rua. As placas
## continuam; os balizadores saem, porque o meio-fio já marca a beira.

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
const FRONT := 1.85  ## Alinhamento das fachadas (fim da calçada), em meias larguras.
const PROP_AT := 1.36  ## Beira de dentro do que fica na calçada.
const LOT := 4.5  ## Até onde vai o chão cimentado atrás das fachadas.
const BUILDING_GAP := [9, 11]  ## Segmentos entre um prédio e o seguinte.
const PROP_GAP := [14, 30]
const CORNER := 0.12  ## Chance de faltar um prédio (esquina ou terreno).
const INSIDE_CURVE := 2.5  ## Curva a partir da qual o lado de dentro recua...
const INSIDE_SETBACK := 1.1  ## ...isto, para não tapar a pista.


## [param plan] = [trechos, segmentos de cada um] ([] = sem ruas).
static func install(track: Track, plan: Array, theme: Dictionary, seed_value: int) -> void:
	if plan.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d ruas" % seed_value)
	var curb_rng := RandomNumberGenerator.new()
	curb_rng.seed = hash("%d meio-fio" % seed_value)
	for r in stretches(plan, track.segments.size()):
		var from := r.x
		var to := r.y
		for k in range(from, to):
			var seg := track.segments[k]
			seg["street"] = true
			seg.scenery = seg.scenery.filter(func(obj): return _stays(obj.type))
		CityCurb.install(track, curb_rng, from, to, FRONT)
		for side: float in [-1.0, 1.0]:
			_add_buildings(track, rng, theme.get("street_buildings", BUILDINGS), side, from, to)
			_add_props(track, rng, theme.get("street_props", PROPS), side, from, to)


## Começo e fim (sem incluir) de cada trecho de rua do plano.
static func stretches(plan: Array, count: int) -> Array[Vector2i]:
	var list: Array[Vector2i] = []
	if plan.is_empty():
		return list
	var size := int(plan[1])
	var room := count - FIRST - LAST
	for i in int(plan[0]):
		var middle := FIRST + room * (i + 0.5) / int(plan[0])
		var from := maxi(FIRST, int(middle - size / 2.0))
		list.append(Vector2i(from, mini(from + size, count - LAST)))
	return list


static func _stays(type: String) -> bool:
	return type.begins_with("sign_")


static func _add_buildings(
	track: Track, rng: RandomNumberGenerator, pool: Array, side: float, from: int, to: int
) -> void:
	var at := from + rng.randi_range(0, 4)
	var last := ""
	while at < to:
		var type := pick(rng, pool)
		if type == last:
			type = pick(rng, pool)  # Menos repetição lado a lado.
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
		var type := pick(rng, pool)
		# O poste do semáforo fica no meio-fio, com o braço sobre a pista.
		var x := CityCurb.AT + 0.03 if type == "traffic_light" else PROP_AT + _half(type)
		track.add_scenery(at, type, side * x)
		at += rng.randi_range(PROP_GAP[0], PROP_GAP[1])


static func _half(type: String) -> float:
	return SceneryCatalog.TYPES[type].w / Track.ROAD_WIDTH / 2.0


static func pick(rng: RandomNumberGenerator, pool: Array) -> String:
	var total := 0.0
	for entry: Array in pool:
		total += float(entry[1])
	var pick := rng.randf() * total
	for entry: Array in pool:
		pick -= float(entry[1])
		if pick <= 0.0:
			return String(entry[0])
	return String(pool[0][0])
