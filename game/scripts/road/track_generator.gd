class_name TrackGenerator
extends RefCounted
## Gera pistas originais a partir de uma semente e de parâmetros simples.
##
## A mesma semente sempre gera a mesma pista, então o campeonato guarda só os
## parâmetros (`data/championship.json`). Uma pista desenhada à mão em JSON
## pode substituir a gerada usando o campo `file`.

const START_STRAIGHT := 40
const SIGN_MIN_CURVE := 3.5
const POST_EVERY := 10
const POST_OFFSET := 1.25
## Passadas de suavização do contorno e alcance (segmentos para cada lado) da
## média móvel da curvatura num traçado desenhado (`layout`).
const LAYOUT_SMOOTHING := 3
const LAYOUT_SPREAD := 22
## Curva máxima (teto suave) de um traçado desenhado.
const MAX_CURVE := 7.0
## Morros de um traçado desenhado (medidas em segmentos): comprimento de cada
## ladeira, plano entre duas ladeiras e altura máxima acumulada.
const HILL_LENGTH := [70, 140]
const HILL_GAP := [20, 70]
const HILL_MAX_HEIGHT := 40.0
## Plano no fim da volta, onde fica o grid (para ninguém largar numa ladeira).
const GRID_FLAT := 130


## [param race]: `seed`, `length` (segmentos), `curviness` e `hilliness`
## (0 a 1), `laps`, `name`. Com `layout` (pontos [x, y] do traçado visto de
## cima, em sentido horário, começando na largada), as curvas seguem esse
## desenho em vez do sorteio; opcionais `layout_spread` (suavização das
## curvas, em segmentos para cada lado) e `start_straight` (segmentos retos
## depois da largada). [param theme]: `scenery` = [[tipo, peso], ...];
## opcionais `scenery_gap` (segmentos entre objetos, [mín, máx]) e
## `scenery_offset` (distância da pista em meias larguras, [mín, máx]),
## `scenery_sides` (lados com decoração: -1 esquerda, 1 direita; uma entrada
## de `scenery` com terceiro valor só aparece naquele lado) e
## `post_type` (balizador da beira da pista; "none" = sem balizadores).
## Os campos `surfaces` e `hazards` de [param race] trazem o piso e os
## obstáculos do lugar (veja [RoadSurface] e [RoadHazard]) e `streets`, os
## trechos de rua entre prédios (veja [CityStreets]). O campo `passage` da
## corrida e `surface_scenery` do tema trazem o que é típico do lugar (veja
## [LocalScenery]) e `power_line`, a rede de energia (veja [PowerLine]).
## `works` pede túneis e pontes e `steep`, ladeiras (veja [RoadWorks]); os dois
## só valem com `layout`.
static func generate(race: Dictionary, theme: Dictionary) -> Track:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(race.get("seed", 1))
	var target := int(race.get("length", 1000))
	var curviness := float(race.get("curviness", 0.5))
	var hilliness := float(race.get("hilliness", 0.3))

	var sections := [{"enter": 0, "hold": START_STRAIGHT, "leave": 0, "curve": 0, "hill": 0}]
	var curve_starts := []  # [segmento, curva]
	var total := START_STRAIGHT
	var height := 0.0
	var heading := 0.0
	var turns := PackedFloat32Array()
	var works: Array[Dictionary] = []
	if race.has("layout"):
		var layout := _layout_sections(race, target, hilliness, rng)
		sections = layout.sections
		curve_starts = layout.curve_starts
		total = target
		heading = layout.heading
		turns = layout.turns
		works = layout.works
	while total < target - 60 and not race.has("layout"):
		var enter := rng.randi_range(10, 30)
		var hold := rng.randi_range(10, 50)
		var leave := rng.randi_range(10, 30)
		var curve := 0.0
		if rng.randf() < 0.35 + 0.55 * curviness:
			curve = (
				rng.randf_range(1.5, 2.0 + 4.5 * curviness) * (1.0 if rng.randf() < 0.5 else -1.0)
			)
			curve_starts.append([total, curve])
		var hill := 0.0
		if rng.randf() < hilliness:
			hill = (
				rng.randf_range(10.0, 15.0 + 30.0 * hilliness)
				* (1.0 if rng.randf() < 0.5 else -1.0)
			)
			# Evita acumular altura demais numa direção.
			if absf(height + hill) > 60.0:
				hill = -hill
		height += hill
		sections.append(
			{"enter": enter, "hold": hold, "leave": leave, "curve": curve, "hill": hill}
		)
		total += enter + hold + leave
	if not race.has("layout"):
		sections.append({"enter": 0, "hold": 30, "leave": 0, "curve": 0, "hill": 0})
		total += 30

	var post := str(theme.get("post_type", "post"))
	var scenery := []
	if post != "none":
		scenery = [
			{"from": 0, "to": total, "every": POST_EVERY, "type": post, "offset": -POST_OFFSET},
			{"from": 5, "to": total, "every": POST_EVERY, "type": post, "offset": POST_OFFSET},
		]
	_add_theme_scenery(scenery, theme, rng, total)
	for cs in curve_starts:
		if absf(cs[1]) >= SIGN_MIN_CURVE:
			# Placa do lado de fora da curva, apontando para dentro.
			var outside: float = -1.6 if cs[1] > 0 else 1.6
			var sign_type := "sign_right" if cs[1] > 0 else "sign_left"
			for back in [16, 8]:
				if cs[0] - back > START_STRAIGHT:
					scenery.append({"segment": cs[0] - back, "type": sign_type, "offset": outside})

	var data := {
		"name": str(race.get("name", "Pista")),
		"laps": int(race.get("laps", 3)),
		"lanes": Track.DEFAULT_LANES,
		"sections": sections,
		"scenery": scenery,
	}
	var track := Track.from_dict(data)
	track.map_heading = heading
	track.power_line = str(race.get("power_line", ""))
	for k in turns.size():
		track.segments[k]["turn"] = turns[k]
	RoadSurface.install(track, race.get("surfaces", []))
	CityStreets.install(track, race.get("streets", []), theme, int(race.get("seed", 1)))
	RoadWorks.install(track, works)
	SurfaceEdge.install(track)
	BlockGaps.install(track)
	LocalScenery.install(track, race, theme)
	RoadHazard.install(track, race.get("hazards", []), int(race.get("seed", 1)))
	RoadCrossing.install(track, int(race.get("seed", 1)))
	Pigeons.install(track, int(race.get("seed", 1)))
	# Os remendos e as rachaduras ficam longe dos obstáculos, e umas dos outros.
	RoadPatches.install(track, race.get("hazards", []), int(race.get("seed", 1)))
	RoadPaint.install(track, int(race.get("seed", 1)))
	RoadCracks.install(
		track, float(race.get("dryness", RoadCracks.USUAL)), int(race.get("seed", 1))
	)
	RoadWorks.tidy(track)
	return track


## Curvas de cada segmento a partir do traçado desenhado: suaviza o contorno,
## reamostra em [param count] pontos igualmente espaçados e converte a
## mudança de direção em curva (na mesma escala do minimapa). A curvatura é
## espalhada (média móvel) para as curvas fechadas do desenho virarem curvas
## jogáveis; a soma das voltas continua 360°. Os morros vêm de [method _layout_hills].
static func _layout_sections(
	race: Dictionary, count: int, hilliness: float, rng: RandomNumberGenerator
) -> Dictionary:
	var spread := int(race.get("layout_spread", LAYOUT_SPREAD))
	var straight := int(race.get("start_straight", START_STRAIGHT))
	var path: Array[Vector2] = []
	for p in race.layout:
		path.append(Vector2(float(p[0]), float(p[1])))
	for i in LAYOUT_SMOOTHING:
		var next: Array[Vector2] = []
		for k in path.size():
			var a := path[k]
			var b := path[(k + 1) % path.size()]
			next.append(a.lerp(b, 0.25))
			next.append(a.lerp(b, 0.75))
		path = next
	var lengths := PackedFloat32Array([0.0])
	for k in path.size():
		lengths.append(lengths[-1] + path[k].distance_to(path[(k + 1) % path.size()]))
	var perimeter: float = lengths[-1]
	# O primeiro ponto do desenho é a largada; o segmento 0 começa nele.
	var samples: Array[Vector2] = []
	var j := 0
	for k in count:
		var d := perimeter * k / count
		while lengths[j + 1] < d:
			j += 1
		var t := (d - lengths[j]) / maxf(lengths[j + 1] - lengths[j], 0.001)
		samples.append(path[j].lerp(path[(j + 1) % path.size()], t))
	var headings := PackedFloat32Array()
	for k in count:
		headings.append((samples[(k + 1) % count] - samples[k]).angle())
	var curves := PackedFloat32Array()
	curves.resize(count)
	for k in count:
		curves[k] = wrapf(headings[k] - headings[k - 1], -PI, PI) / MiniMap.TURN_PER_CURVE
	for pass_i in 2:
		var smooth := PackedFloat32Array()
		smooth.resize(count)
		for k in count:
			var sum := 0.0
			for o in range(-spread, spread + 1):
				sum += curves[posmod(k + o, count)]
			smooth[k] = sum / (2 * spread + 1)
		curves = smooth
	var works := RoadWorks.plan(race, curves)
	var heights := _layout_hills(count, hilliness, rng)
	heights = RoadWorks.shape_hills(heights, race, works, curves)
	var sections := []
	var curve_starts := []
	var prev_h := 0.0
	var was_sharp := false
	for k in count:
		# Curvas fechadas do desenho ficam jogáveis (teto suave); o minimapa
		# usa a volta verdadeira de cada segmento (`turn`).
		var curve := 0.0 if k < straight else MAX_CURVE * tanh(curves[k] / MAX_CURVE)
		sections.append(
			{"enter": 0, "hold": 1, "leave": 0, "curve": curve, "hill": heights[k] - prev_h}
		)
		prev_h = heights[k]
		var sharp := absf(curve) >= SIGN_MIN_CURVE
		if sharp and not was_sharp:
			curve_starts.append([k, curve])
		was_sharp = sharp
	var turns := PackedFloat32Array()
	for k in count:
		turns.append(curves[k] * MiniMap.TURN_PER_CURVE)
	return {
		"sections": sections,
		"curve_starts": curve_starts,
		"heading": headings[0],
		"turns": turns,
		"works": works,
	}


## Altura (em segmentos) no fim de cada segmento de um traçado desenhado:
## subidas e descidas sorteadas, com trechos planos no meio, que voltam à
## altura da largada. [param hilliness] define quantas são emendadas (crista ou
## vale sem plano no meio) e a inclinação delas: até ~20% em 0,2 e ~50% em 0,8.
static func _layout_hills(
	count: int, hilliness: float, rng: RandomNumberGenerator
) -> PackedFloat32Array:
	var heights := PackedFloat32Array()
	heights.resize(count)
	var last := count - GRID_FLAT
	var at := START_STRAIGHT
	var height := 0.0
	while hilliness > 0.0 and at < last:
		var steep := (0.1 + 0.5 * hilliness) * rng.randf_range(0.6, 1.0)
		var size := rng.randi_range(HILL_LENGTH[0], HILL_LENGTH[1])
		# A maior inclinação de uma ladeira suavizada é PI / 2 vezes a média.
		var rise := steep * size * 2.0 / PI * (1.0 if rng.randf() < 0.5 else -1.0)
		if absf(height + rise) > HILL_MAX_HEIGHT:
			rise = -rise
		var way_back := ceili(absf(height + rise) * PI / 2.0 / steep)
		if at + size + HILL_GAP[1] + way_back > last:
			# Última ladeira: volta à altura da largada.
			rise = -height
			size = mini(maxi(ceili(absf(rise) * PI / 2.0 / steep), HILL_LENGTH[0]), last - at)
		for k in size:
			heights[at + k] = height + rise * (0.5 - 0.5 * cos(PI * (k + 1.0) / size))
		at += size
		height += rise
		if is_zero_approx(height) and at + HILL_LENGTH[1] > last:
			break
		var gap := 0 if rng.randf() < hilliness else rng.randi_range(HILL_GAP[0], HILL_GAP[1])
		for k in mini(gap, last - at):
			heights[at + k] = height
		at += gap
	return heights


static func _add_theme_scenery(
	scenery: Array, theme: Dictionary, rng: RandomNumberGenerator, total: int
) -> void:
	var all: Array = theme.get("scenery", [["tree", 1]])
	var gap: Array = theme.get("scenery_gap", [4, 9])
	var spread: Array = theme.get("scenery_offset", [1.8, 3.2])
	for side in theme.get("scenery_sides", [-1.0, 1.0]):
		# Uma entrada [tipo, peso, lado] só aparece naquele lado (-1 ou 1).
		var pool := all.filter(func(e): return e.size() < 3 or float(e[2]) == float(side))
		if pool.is_empty():
			continue
		var weight_sum := 0.0
		for entry in pool:
			weight_sum += float(entry[1])
		var i := rng.randi_range(0, int(gap[0]))
		while i < total:
			var pick := rng.randf() * weight_sum
			var type := str(pool[0][0])
			for entry in pool:
				pick -= float(entry[1])
				if pick <= 0.0:
					type = str(entry[0])
					break
			var offset: float = float(side) * rng.randf_range(float(spread[0]), float(spread[1]))
			scenery.append({"segment": i, "type": type, "offset": offset})
			i += rng.randi_range(int(gap[0]), int(gap[1]))
