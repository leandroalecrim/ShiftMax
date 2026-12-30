class_name BridgeArt
extends RefCounted
## Desenho das pontes: a água dos lados, a mureta e a estrutura. Estilos: "beam"
## (concreto, com guarda-corpo e postes), "cable" (estaiada, com torres e cabos)
## e "steel" (treliça de ferro por cima da pista).

const EDGE := 1.1  ## Lado de dentro da mureta, em meias larguras.
const TOP := 1.17
const PARAPET := 270.0
const RAIL := 470.0
const BANK := 4  ## Segmentos de barranco em cada margem.
const POST_EVERY := 3
const LAMP_HEIGHT := 2500.0
const LAMP_LIGHT := Color("ffeec0")
const TOWER := 7600.0  ## Altura das torres da estaiada.
const TOWER_AT := 1.3
const CABLE_EVERY := 6
const CABLES := 9  ## Cabos de cada lado de uma torre.
const CABLE := 34.0  ## Grossura de um cabo...
const CABLE_MOST := 2.5  ## ...e o máximo dela, em pixels do jogo.
const TRUSS := 2500.0
const TRUSS_EVERY := 8
const NEAR := 120.0  ## Distância mínima da câmera para desenhar um cabo.


static func draw_ground(
	road: RoadRenderer, item: Dictionary, width: float, fog: float, light: float
) -> void:
	var seg: Dictionary = item.seg
	var zone: Dictionary = seg.works
	var bank := mini(seg.index - zone.from, zone.to - 1 - seg.index)
	if bank < BANK:
		var earth := road.lit("bank", fog, light)
		RoadWorks.fill(road, item, width, earth.darkened(0.1 * bank))
	else:
		_draw_water(road, item, width, fog)
	var deck := road.lit("deck", fog, light)
	for side: float in [-1.0, 1.0]:
		var a := minf(side, side * TOP)
		var b := maxf(side, side * TOP)
		road.strip(item, a, b, a, b, deck)


## Água com o céu refletido e riscos de brilho que passam com a ponte.
static func _draw_water(road: RoadRenderer, item: Dictionary, width: float, fog: float) -> void:
	var seg: Dictionary = item.seg
	var name: String = seg.works.water if seg.works.water != "" else "river"
	var sky := road.lit("sky_horizon", fog, 0.0)
	var water := road.lit(name, fog, 0.0).lerp(sky, 0.26)
	RoadWorks.fill(road, item, width, water)
	var high: float = item.p1.y - item.p2.y
	if high < 1.0:
		return
	for i in 10:
		var h := absi(hash(Vector2i(seg.index, i)))
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * (1.5 + (h % 1000) / 1000.0 * (3.0 + i))
		var w := 0.1 + (h / 1000 % 100) / 100.0 * 0.32
		var t := 0.8 * (h / 100000 % 100) / 100.0
		var from := RoadPatches.point_at(item, t)
		var line := {"p1": from, "p2": RoadPatches.point_at(item, minf(t + 0.14, 1.0))}
		var color := water.lerp(sky, 0.45) if i % 3 else water.darkened(0.14)
		road.strip(line, x, x + w, x, x + w, color)


static func draw(road: RoadRenderer, n: int, item: Dictionary, fog: float) -> void:
	var seg: Dictionary = item.seg
	var zone: Dictionary = seg.works
	var step: int = seg.index - zone.from
	var light := RoadWorks.lamp_light(seg) * road.night_level
	_draw_rails(road, item, step, fog, light)
	match zone.style:
		"cable":
			_draw_cables(road, n, item, zone, fog)
		"steel":
			_draw_truss(road, n, item, zone, step, fog)
	if zone.style != "steel" and step % RoadWorks.BRIDGE_LAMPS == 0 and step > 0:
		_draw_lamps(road, item, fog)


static func _draw_rails(
	road: RoadRenderer, item: Dictionary, step: int, fog: float, light: float
) -> void:
	var tone := 1.0 if step / 3 % 2 == 0 else 0.93
	var top := road.lit("rail", fog, light)
	var face := road.lit("rail_side", fog, light)
	face = Color(face.r * tone, face.g * tone, face.b * tone)
	var steel := road.lit("steel", fog, light)
	for side: float in [-1.0, 1.0]:
		_side(road, item, side * EDGE, 0.0, PARAPET, face)
		road.quad_points(
			RoadWorks.at(road, item, "p1", side * EDGE, PARAPET),
			RoadWorks.at(road, item, "p1", side * TOP, PARAPET),
			RoadWorks.at(road, item, "p2", side * TOP, PARAPET),
			RoadWorks.at(road, item, "p2", side * EDGE, PARAPET),
			top
		)
		_side(road, item, side * TOP, RAIL - 55.0, RAIL, steel)
		if step % POST_EVERY == 0:
			beam(road, item, Vector2(side * TOP, PARAPET), Vector2(side * TOP, RAIL), 45.0, steel)


## Faixa em pé ao longo do segmento, entre as alturas [param low] e [param high].
static func _side(
	road: RoadRenderer, item: Dictionary, x: float, low: float, high: float, color: Color
) -> void:
	# As contas de [method RoadWorks.at] direto aqui: são centenas de peças por quadro.
	var p1: Dictionary = item.p1
	var p2: Dictionary = item.p2
	var near: float = road.frame_scale_x * p1.scale
	var far: float = road.frame_scale_x * p2.scale
	var ax: float = p1.x + near * x * Track.ROAD_WIDTH
	var bx: float = p2.x + far * x * Track.ROAD_WIDTH
	var ay: float = p1.y
	var by: float = p2.y
	var clip: float = item.clip
	road.quad_points(
		Vector2(ax, minf(ay - near * low, clip)),
		Vector2(ax, minf(ay - near * high, clip)),
		Vector2(bx, minf(by - far * high, clip)),
		Vector2(bx, minf(by - far * low, clip)),
		color
	)


## Peça reta de [param a] a [param b] (x, altura) na borda de perto.
static func beam(
	road: RoadRenderer, item: Dictionary, a: Vector2, b: Vector2, thick: float, color: Color
) -> void:
	bar(
		road,
		RoadWorks.at(road, item, "p1", a.x, a.y),
		RoadWorks.at(road, item, "p1", b.x, b.y),
		thick * (road.frame_scale_x * item.p1.scale),
		color
	)


static func bar(road: RoadRenderer, a: Vector2, b: Vector2, thick: float, color: Color) -> void:
	var across := (b - a).orthogonal().normalized() * maxf(thick, 1.2) / 2.0
	road.quad_points(a - across, a + across, b + across, b - across, color)


static func _draw_lamps(road: RoadRenderer, item: Dictionary, fog: float) -> void:
	var steel := road.lit("steel_dark", fog, 0.0)
	var glow := road.night_level
	for side: float in [-1.0, 1.0]:
		var foot := Vector2(side * (TOP + 0.03), PARAPET)
		var head := Vector2(foot.x, LAMP_HEIGHT)
		var tip := Vector2(side * 0.86, LAMP_HEIGHT + 120.0)
		beam(road, item, foot, head, 60.0, steel)
		beam(road, item, head, tip, 45.0, steel)
		var lamp := steel.lightened(0.3).lerp(LAMP_LIGHT, glow)
		beam(road, item, tip - Vector2(side * 0.02, 40), tip + Vector2(side * 0.12, -40), 80, lamp)


## Segmentos das torres: uma no meio, ou duas nas pontes compridas.
static func towers(zone: Dictionary) -> Array[int]:
	var size: int = zone.to - zone.from
	if size < 200:
		return [zone.from + size / 2]
	return [zone.from + size * 3 / 10, zone.from + size * 7 / 10]


static func _draw_cables(
	road: RoadRenderer, n: int, item: Dictionary, zone: Dictionary, fog: float
) -> void:
	var index: int = item.seg.index
	var color := road.lit("cable", fog, 0.0)
	for tower in towers(zone):
		var away := absi(index - tower)
		if away == 0:
			_draw_tower(road, item, fog)
		elif away % CABLE_EVERY == 0 and away <= CABLES * CABLE_EVERY:
			var high := TOWER * (0.52 + 0.46 * away / (CABLES * CABLE_EVERY))
			for side: float in [-1.0, 1.0]:
				var ends := _cable(road, n, item, tower - index, side, high)
				if ends.size() == 2:
					_draw_cable(road, ends, color)


## Pontas (vistas da câmera) do cabo que vai da mureta até a torre, [param ahead] segmentos
## à frente (negativo = atrás). Corta o que passa por trás da câmera.
static func _cable(
	road: RoadRenderer, n: int, item: Dictionary, ahead: int, side: float, high: float
) -> PackedVector3Array:
	var foot := _from_screen(road, item.p1, side * TOP, PARAPET)
	var head: Vector3
	var there := RoadWorks.ahead(road, n, ahead)
	if there.is_empty():
		# Torre atrás da câmera ou longe demais: segue a direção da pista ali.
		if ahead > 0:
			return PackedVector3Array()
		head = foot + Vector3(0.0, high - PARAPET, ahead * Track.SEGMENT_LENGTH)
		head.x += side * (TOWER_AT - TOP) * Track.ROAD_WIDTH
	else:
		head = _from_screen(road, there.p1, side * TOWER_AT, high)
	if foot.z < NEAR:
		return PackedVector3Array()
	if head.z < NEAR:
		head = foot.lerp(head, (foot.z - NEAR) / (foot.z - head.z))
	return PackedVector3Array([foot, head])


## Cabo com a grossura de cada ponta, sem virar uma faixa perto da câmera.
static func _draw_cable(road: RoadRenderer, ends: PackedVector3Array, color: Color) -> void:
	var a := _to_screen(road, ends[0])
	var b := _to_screen(road, ends[1])
	var across := (b - a).orthogonal().normalized() / 2.0
	var unit := road.frame_scale_x * road.camera_depth * CABLE
	var most := CABLE_MOST * PixelDetail.factor
	var wide := across * clampf(unit / ends[0].z, 1.2, most)
	var thin := across * clampf(unit / ends[1].z, 1.2, most)
	road.quad_points(a - wide, a + wide, b + thin, b - thin, color)


## Ponto em unidades de mundo vistas da câmera (x, altura, distância), a partir
## da borda projetada [param p].
static func _from_screen(road: RoadRenderer, p: Dictionary, x: float, y: float) -> Vector3:
	var k: float = road.frame_scale_x * p.scale
	var center := road.vanishing_point()
	return Vector3((p.x - center.x) / k + x * Track.ROAD_WIDTH, (center.y - p.y) / k + y, p.depth)


static func _to_screen(road: RoadRenderer, at: Vector3) -> Vector2:
	var k: float = road.frame_scale_x * road.camera_depth / at.z
	return road.vanishing_point() + Vector2(at.x, -at.y) * k


static func _draw_tower(road: RoadRenderer, item: Dictionary, fog: float) -> void:
	var body := road.lit("portal", fog, 0.0).lightened(0.12)
	var dark := road.lit("portal_dark", fog, 0.0)
	for side: float in [-1.0, 1.0]:
		var foot := Vector2(side * TOWER_AT, 0.0)
		var head := Vector2(side * TOWER_AT * 0.86, TOWER)
		beam(road, item, foot, head, 300.0, body)
		var shift := Vector2(0.05, 0.0)
		beam(road, item, foot + shift, head + shift, 90.0, dark)
	for y: float in [2900.0, 6500.0]:
		var x := TOWER_AT * lerpf(1.0, 0.86, y / TOWER)
		beam(road, item, Vector2(-x, y), Vector2(x, y), 330.0, body)
		beam(road, item, Vector2(-x, y - 130.0), Vector2(x, y - 130.0), 90.0, dark)


static func _draw_truss(
	road: RoadRenderer, n: int, item: Dictionary, zone: Dictionary, step: int, fog: float
) -> void:
	var steel := road.lit("steel", fog, 0.0)
	var dark := road.lit("steel_dark", fog, 0.0)
	var size: int = zone.to - zone.from
	var last := size / TRUSS_EVERY * TRUSS_EVERY
	if step >= last:
		return
	for side: float in [-1.0, 1.0]:
		_side(road, item, side * TOP, TRUSS - 170.0, TRUSS, steel)
	if step % TRUSS_EVERY != 0:
		return
	# Diagonal até o montante seguinte, alternando o sentido.
	var there := RoadWorks.ahead(road, n, TRUSS_EVERY)
	var k: float = road.frame_scale_x * item.p1.scale
	var up := step / TRUSS_EVERY % 2 == 0
	for side: float in [-1.0, 1.0]:
		if not there.is_empty():
			var a := RoadWorks.at(road, item, "p1", side * TOP, 100.0 if up else TRUSS - 100.0)
			var b := RoadWorks.at(road, there, "p1", side * TOP, TRUSS - 100.0 if up else 100.0)
			bar(road, a, b, 80.0 * k, dark)
		beam(road, item, Vector2(side * TOP, 0.0), Vector2(side * TOP, TRUSS), 130.0, steel)
		# Mão-francesa no canto do pórtico.
		beam(
			road, item, Vector2(side * TOP, TRUSS - 520), Vector2(side * 0.82, TRUSS - 60), 80, dark
		)
	beam(road, item, Vector2(-TOP, TRUSS - 70.0), Vector2(TOP, TRUSS - 70.0), 190.0, steel)
	beam(road, item, Vector2(-TOP, TRUSS - 150.0), Vector2(TOP, TRUSS - 150.0), 50.0, dark)
