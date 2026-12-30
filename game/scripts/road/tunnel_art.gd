class_name TunnelArt
extends RefCounted
## Desenho dos túneis: as paredes e o teto de cada segmento e, na entrada, a
## encosta com a boca. Estilos: "hill" (morro com boca de concreto), "rock"
## (aberto na pedra, sem revestimento) e "city" (passagem sob uma avenida).

const HALF := 1.22  ## Meia largura do vão, em meias larguras da pista.
## Contorno do vão, da parede esquerda ao meio do teto (o resto é espelhado):
## x em meias larguras e altura em unidades de mundo.
const ARCH := [[1.22, 0], [1.22, 700], [1.22, 1550], [1.02, 2250], [0.62, 2700], [0.2, 2860]]
const ROUGH := [[1.22, 0], [1.3, 800], [1.18, 1500], [0.98, 2350], [0.5, 2640], [0.22, 2950]]
const BOX := [[1.22, 0], [1.22, 700], [1.22, 1950], [1.21, 2000], [0.7, 2000], [0.2, 2000]]
## Cor de cada painel entre dois pontos do contorno.
const PANELS := ["tunnel_tile", "tunnel_wall", "tunnel_wall", "tunnel_roof", "tunnel_roof"]
const LAMP := Color("fff0c2")
const LAMP_PANEL := 3
const FAR := 40  ## Daqui em diante as paredes são desenhadas de STEP em STEP.
const STEP := 4
const RISE := 40.0  ## Segmentos em que a encosta cresce ao entrar no desenho.
## Silhueta da encosta e do muro da boca: [x, altura].
const HILL := [
	[-11.0, 0],
	[-8.6, 1500],
	[-6.6, 2500],
	[-4.6, 4300],
	[-2.7, 5000],
	[-0.8, 6100],
	[0.9, 6500],
	[2.6, 5500],
	[4.4, 4700],
	[6.2, 2900],
	[8.4, 1900],
	[11.0, 0],
]
const WALL := [[-3.4, 0], [-3.39, 900], [-2.0, 3300], [2.0, 3300], [3.39, 900], [3.4, 0]]
const STREET := [[-12.0, 0], [-11.99, 2750], [11.99, 2750], [12.0, 0]]
const TREES := [
	["tree", -6.4],
	["bush", -5.0],
	["tree", -3.4],
	["bush", -1.7],
	["tree", 0.1],
	["bush", 1.7],
	["tree", 3.3],
	["tree", 5.0],
	["bush", 6.9]
]
const ROCK_BUSHES := [["bush", -5.4], ["bush", -2.2], ["bush", 0.6], ["bush", 3.8], ["bush", 7.0]]
const AVENUE := [["apartment", -7.6], ["tree", -4.6], ["tree", 3.4], ["apartment", 6.6]]


static func draw(road: RoadRenderer, n: int, item: Dictionary, fog: float) -> void:
	var seg: Dictionary = item.seg
	var zone: Dictionary = seg.works
	var step: int = seg.index - zone.from
	var end := item
	if n == road.projected.size() - 1:
		_close_end(road, item, zone, fog)
	if n > FAR and step % STEP != 0:
		# A não ser no começo do trecho visível, o grupo já cobre este segmento.
		if n - step % STEP > FAR:
			return
	elif n > FAR:
		# O grupo para no fim do túnel ou do que está à vista.
		var last := mini(n + mini(STEP, zone.to - seg.index), road.projected.size()) - 1
		end = road.projected[last]
	_draw_tube(road, item, end, zone, step, fog)
	if step == 0:
		_draw_mouth(road, n, item, zone, fog)


## Tampa escura onde o desenho acaba antes do túnel.
static func _close_end(road: RoadRenderer, item: Dictionary, zone: Dictionary, fog: float) -> void:
	var high: float = outline(zone.style)[-1][1]
	_plate(road, item, -HALF, 0.0, HALF, high, road.lit("tunnel_roof", fog, 0.0))


static func outline(style: String) -> Array:
	match style:
		"rock":
			return ROUGH
		"city":
			return BOX
	return ARCH


static func _draw_tube(
	road: RoadRenderer, item: Dictionary, end: Dictionary, zone: Dictionary, step: int, fog: float
) -> void:
	var shape := outline(zone.style)
	var rock: bool = zone.style == "rock"
	# Placas de três em três segmentos, para a parede passar depressa.
	var tone := 1.0 if step / 3 % 2 == 0 else 0.9
	var lamp: bool = step % RoadWorks.LAMP_EVERY == RoadWorks.LAMP_AT
	for i in PANELS.size():
		var color := road.lit("tunnel_rock" if rock else PANELS[i], fog, 0.0)
		var shaped := tone
		if rock:
			shaped = 0.78 + 0.3 * _roll(zone.from + step / 2, i)
		color = Color(color.r * shaped, color.g * shaped, color.b * shaped)
		for side: float in [-1.0, 1.0]:
			var x1: float = shape[i][0] * side
			var x2: float = shape[i + 1][0] * side
			var y1: float = shape[i][1]
			var y2: float = shape[i + 1][1]
			_panel(road, item, end, x1, y1, x2, y2, color)
			if i == 0 and not rock:
				# Rodapé escuro e, a cada placa, um olho de gato.
				_panel(road, item, end, x1, 0.0, x1, 170.0, color.darkened(0.45))
				if step % 6 == 0:
					var cat := road.lit("warning", fog, 0.0).lightened(0.25)
					_panel(road, item, end, x1, 330.0, x1, 430.0, cat)
			if lamp and i == LAMP_PANEL:
				_panel(
					road,
					item,
					end,
					lerpf(x1, x2, 0.25),
					lerpf(y1, y2, 0.25),
					lerpf(x1, x2, 0.75),
					lerpf(y1, y2, 0.75),
					LAMP
				)
	var last: Array = shape[-1]
	var top := road.lit("tunnel_rock" if rock else "tunnel_roof", fog, 0.0).darkened(0.12)
	_panel(road, item, end, -last[0], last[1], last[0], last[1], top)


static func _panel(
	road: RoadRenderer,
	item: Dictionary,
	end: Dictionary,
	x1: float,
	y1: float,
	x2: float,
	y2: float,
	color: Color
) -> void:
	# As contas de [method RoadWorks.at] direto aqui: um túnel tem centenas de placas.
	var p1: Dictionary = item.p1
	var p2: Dictionary = end.p2
	var near: float = road.frame_scale_x * p1.scale
	var far: float = road.frame_scale_x * p2.scale
	var ax: float = p1.x
	var ay: float = p1.y
	var bx: float = p2.x
	var by: float = p2.y
	var clip: float = item.clip
	var far_clip: float = end.clip
	road.quad_points(
		Vector2(ax + near * x1 * Track.ROAD_WIDTH, minf(ay - near * y1, clip)),
		Vector2(ax + near * x2 * Track.ROAD_WIDTH, minf(ay - near * y2, clip)),
		Vector2(bx + far * x2 * Track.ROAD_WIDTH, minf(by - far * y2, far_clip)),
		Vector2(bx + far * x1 * Track.ROAD_WIDTH, minf(by - far * y1, far_clip)),
		color
	)


static func _roll(index: int, what: int) -> float:
	return absi(hash(Vector2i(index, what))) % 1000 / 1000.0


## A encosta, o muro e o acabamento da boca.
static func _draw_mouth(
	road: RoadRenderer, n: int, item: Dictionary, zone: Dictionary, fog: float
) -> void:
	# A luz aqui é a de fora.
	RoadWorks.set_light(road, {})
	fog = road.fog_amount(n)
	var light := 0.0
	var grow := clampf((road.draw_distance - n) / RISE, 0.0, 1.0)
	var shape := outline(zone.style)
	var plants := TREES
	match zone.style:
		"city":
			_wall(road, item, STREET, shape, grow, road.lit("portal", fog, light))
			_dress_street(road, item, shape, fog, grow)
			plants = AVENUE
		"rock":
			var stone := road.lit("cliff", fog, light)
			_wall(road, item, HILL, shape, grow, stone)
			_dress_rock(road, item, zone, stone, grow)
			plants = ROCK_BUSHES
		_:
			# Na areia e no cerrado o morro é de mata, não da cor do chão.
			var green: bool = road.palette.grass_dark.g > road.palette.grass_dark.r
			var grass := road.lit("grass_dark" if green else "forest", fog, light).darkened(0.12)
			_wall(road, item, HILL, shape, grow, grass)
			_dress_hill(road, item, zone, grass, grow)
			var concrete := road.lit("portal", fog, light)
			_wall(road, item, WALL, shape, grow, concrete)
			_dress_wall(road, item, shape, concrete, fog, grow)
	_draw_plants(road, item, zone, plants, grow)


## Parede de frente com a silhueta [param top] e o vão [param hole] no meio.
static func _wall(
	road: RoadRenderer, item: Dictionary, top: Array, hole: Array, grow: float, color: Color
) -> void:
	var xs := PackedFloat32Array()
	for p: Array in top:
		if absf(p[0]) > HALF:
			xs.append(p[0])
	for p: Array in hole:
		xs.append(p[0])
		xs.append(-p[0])
	xs.sort()
	for i in xs.size() - 1:
		var a := xs[i]
		var b := xs[i + 1]
		if b - a < 0.001:
			continue
		var inside: bool = absf((a + b) / 2.0) < hole[0][0]
		var low_a := height_at(hole, absf(a)) if inside else 0.0
		var low_b := height_at(hole, absf(b)) if inside else 0.0
		road.quad_points(
			RoadWorks.at(road, item, "p1", a, low_a),
			RoadWorks.at(road, item, "p1", b, low_b),
			RoadWorks.at(road, item, "p1", b, maxf(low_b, _top_at(top, b) * grow)),
			RoadWorks.at(road, item, "p1", a, maxf(low_a, _top_at(top, a) * grow)),
			color
		)


## Altura do vão [param hole] a [param x] do meio (o ponto mais alto ali).
static func height_at(hole: Array, x: float) -> float:
	for i in range(hole.size() - 1, 0, -1):
		if x <= hole[i][0]:
			return hole[i][1]
		if x < hole[i - 1][0]:
			var t: float = (x - hole[i][0]) / (hole[i - 1][0] - hole[i][0])
			return lerpf(hole[i][1], hole[i - 1][1], t)
	return hole[2][1] if x <= hole[0][0] else 0.0


static func _top_at(top: Array, x: float) -> float:
	for i in top.size() - 1:
		if x <= top[i + 1][0]:
			var t: float = clampf((x - top[i][0]) / (top[i + 1][0] - top[i][0]), 0.0, 1.0)
			return lerpf(top[i][1], top[i + 1][1], t)
	return 0.0


## Retângulo de frente na boca, de ([param x1], [param y1]) a ([param x2], [param y2]).
static func _plate(
	road: RoadRenderer, item: Dictionary, x1: float, y1: float, x2: float, y2: float, color: Color
) -> void:
	road.quad_points(
		RoadWorks.at(road, item, "p1", x1, y1),
		RoadWorks.at(road, item, "p1", x2, y1),
		RoadWorks.at(road, item, "p1", x2, y2),
		RoadWorks.at(road, item, "p1", x1, y2),
		color
	)


## Luz no alto da encosta e manchas de mato mais claras e mais escuras.
static func _dress_hill(
	road: RoadRenderer, item: Dictionary, zone: Dictionary, grass: Color, grow: float
) -> void:
	_draw_ridge(road, item, grass.lightened(0.16), grow)
	for i in 34:
		var x := -9.0 + 18.0 * _roll(zone.from + i, 1)
		var y := _top_at(HILL, x) * (0.08 + 0.74 * _roll(zone.from + i, 2))
		var w := 0.22 + 0.4 * _roll(zone.from + i, 3)
		if absf(x) < HALF + w and y < 3200.0:
			continue  # Não tapa o vão.
		var color := grass.lightened(0.1) if i % 2 == 0 else grass.darkened(0.16)
		_plate(road, item, x - w, y * grow, x + w, (y + 110.0) * grow, color)
		_plate(road, item, x - w * 0.6, (y + 110.0) * grow, x + w * 0.5, (y + 200.0) * grow, color)


static func _draw_ridge(road: RoadRenderer, item: Dictionary, color: Color, grow: float) -> void:
	for i in HILL.size() - 1:
		var a: Array = HILL[i]
		var b: Array = HILL[i + 1]
		road.quad_points(
			RoadWorks.at(road, item, "p1", a[0], a[1] * 0.93 * grow),
			RoadWorks.at(road, item, "p1", b[0], b[1] * 0.93 * grow),
			RoadWorks.at(road, item, "p1", b[0], b[1] * grow),
			RoadWorks.at(road, item, "p1", a[0], a[1] * grow),
			color
		)


## Camadas e fendas da pedra, com uma sombra em volta da boca.
static func _dress_rock(
	road: RoadRenderer, item: Dictionary, zone: Dictionary, stone: Color, grow: float
) -> void:
	_draw_ridge(road, item, stone.lightened(0.16), grow)
	for i in 46:
		var x := -9.0 + 18.0 * _roll(zone.from + i, 1)
		var y := _top_at(HILL, x) * (0.05 + 0.8 * _roll(zone.from + i, 2))
		var w := 0.25 + 0.6 * _roll(zone.from + i, 3)
		if absf(x) < HALF + w + 0.1 and y < 3100.0:
			continue
		var color := stone.lightened(0.12) if i % 3 == 0 else stone.darkened(0.2)
		_plate(road, item, x - w, y * grow, x + w, (y + 80.0) * grow, color)
		if i % 2 == 0:
			_plate(road, item, x, (y - 420.0) * grow, x + 0.06, y * grow, stone.darkened(0.28))
	_draw_ring(road, item, ROUGH, 1.1, stone.darkened(0.32))


## Moldura em volta do vão, [param size] vezes maior que ele.
static func _draw_ring(
	road: RoadRenderer, item: Dictionary, shape: Array, size: float, color: Color
) -> void:
	for i in shape.size() - 1:
		for side: float in [-1.0, 1.0]:
			var a: Array = shape[i]
			var b: Array = shape[i + 1]
			road.quad_points(
				RoadWorks.at(road, item, "p1", a[0] * side, a[1]),
				RoadWorks.at(road, item, "p1", b[0] * side, b[1]),
				RoadWorks.at(road, item, "p1", b[0] * side * size, b[1] * size),
				RoadWorks.at(road, item, "p1", a[0] * side * size, a[1] * size),
				color
			)
	var top: Array = shape[-1]
	_plate(road, item, -top[0] * size, top[1], top[0] * size, top[1] * size, color)


## Muro de concreto: juntas, escorridos, cornija, moldura do arco e as faixas
## amarelas e pretas dos dois lados.
static func _dress_wall(
	road: RoadRenderer, item: Dictionary, shape: Array, concrete: Color, fog: float, grow: float
) -> void:
	for x: float in [-2.7, -1.95, 1.95, 2.7]:
		_plate(
			road, item, x, 0.0, x + 0.03, _top_at(WALL, x) * 0.97 * grow, concrete.darkened(0.25)
		)
	for i in 9:
		var x := -1.9 + 3.8 * _roll(i, 7)
		var drop := 200.0 + 500.0 * _roll(i, 8)
		if 3300.0 - drop > height_at(shape, absf(x)):
			_plate(road, item, x, 3300.0 - drop, x + 0.07, 3300.0, concrete.darkened(0.14))
	if grow >= 1.0:
		_plate(road, item, -2.08, 3300.0, 2.08, 3480.0, concrete.lightened(0.18))
		_plate(road, item, -2.08, 3250.0, 2.08, 3300.0, concrete.darkened(0.35))
	_draw_ring(road, item, shape, 1.09, concrete.lightened(0.12))
	_draw_stripes(road, item, fog)


## Marcadores de perigo ao lado do vão.
static func _draw_stripes(road: RoadRenderer, item: Dictionary, fog: float) -> void:
	for side: float in [-1.0, 1.0]:
		for i in 6:
			var color := road.lit("warning" if i % 2 == 0 else "warning_dark", fog, 0.0)
			var x := side * (HALF + 0.22)
			_plate(road, item, x - 0.09, 250.0 + i * 170.0, x + 0.09, 420.0 + i * 170.0, color)


## Avenida por cima: vigas, pilares, a faixa zebrada da altura máxima e a grade.
static func _dress_street(
	road: RoadRenderer, item: Dictionary, shape: Array, fog: float, grow: float
) -> void:
	var concrete := road.lit("portal", fog, 0.0)
	var dark := road.lit("portal_dark", fog, 0.0)
	var top: float = STREET[1][1] * grow
	for i in 14:
		var x := -11.4 + i * 1.75
		if absf(x) > HALF + 0.3:
			_plate(road, item, x - 0.09, 0.0, x + 0.09, top, concrete.darkened(0.14))
	_plate(road, item, -12.0, 0.0, -HALF, 260.0, dark)
	_plate(road, item, HALF, 0.0, 12.0, 260.0, dark)
	if grow < 1.0:
		return
	_plate(road, item, -12.0, top - 130.0, 12.0, top, concrete.lightened(0.16))
	_plate(road, item, -12.0, top - 180.0, 12.0, top - 130.0, dark)
	var low: float = shape[-1][1]
	var bars := 16
	for i in bars:
		var x := -HALF + 2.0 * HALF * i / bars
		var color := road.lit("warning" if i % 2 == 0 else "warning_dark", fog, 0.0)
		_plate(road, item, x, low, x + 2.0 * HALF / bars, low + 210.0, color)
	var steel := road.lit("steel", fog, 0.0)
	for i in 41:
		var x := -12.0 + i * 0.6
		_plate(road, item, x - 0.02, top, x + 0.02, top + 420.0, steel)
	_plate(road, item, -12.0, top + 380.0, 12.0, top + 440.0, steel.lightened(0.15))
	_plate(road, item, -12.0, top + 180.0, 12.0, top + 215.0, steel)
	_draw_stripes(road, item, fog)


## Árvores e prédios em cima da encosta, por trás da silhueta.
static func _draw_plants(
	road: RoadRenderer, item: Dictionary, zone: Dictionary, plants: Array, grow: float
) -> void:
	if grow < 1.0:
		return
	var top := STREET if zone.style == "city" else HILL
	road.flush_ground()
	var k: float = road.frame_scale_x * item.p1.scale
	for plant: Array in plants:
		var foot := RoadWorks.at(road, item, "p1", plant[1], _top_at(top, plant[1]) * 0.95)
		if foot.y < item.clip:
			SceneryCatalog.draw(road, plant[0], foot.x, foot.y, k, plant[1] < 0.0)
