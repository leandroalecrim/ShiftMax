class_name RoadSurface
extends RefCounted
## Pisos da pista além do asfalto: terra, terra vermelha, areia, calçamento de
## pedra e ponte de madeira.
##
## [method install] guarda o id do piso em `surface` de cada segmento (sem o
## campo = asfalto). As cores entram na paleta do [RoadRenderer], então clima e
## hora do dia valem para elas também.

## `grip` multiplica a aderência e `speed` a velocidade máxima; `loose` é piso
## solto (levanta poeira, abafa o pneu) e `rough` o quanto o carro treme.
const KINDS := {
	"dirt": {"grip": 0.88, "speed": 0.94, "loose": true, "rough": 1.2},
	"red_dirt": {"grip": 0.88, "speed": 0.94, "loose": true, "rough": 1.2},
	"sand": {"grip": 0.84, "speed": 0.9, "loose": true, "rough": 1.0},
	"cobble": {"grip": 0.93, "speed": 0.95, "loose": false, "rough": 1.4},
	"wood": {"grip": 0.95, "speed": 0.97, "loose": false, "rough": 1.4},
}
## Cor clara, cor escura e cor das marcas (trilhos, juntas) de cada piso.
const COLORS := {
	"dirt_light": Color("b8925c"),
	"dirt_dark": Color("ae8953"),
	"dirt_mark": Color("94713f"),
	"red_dirt_light": Color("b5653a"),
	"red_dirt_dark": Color("ab5d34"),
	"red_dirt_mark": Color("8c4826"),
	"sand_light": Color("d2b67c"),
	"sand_dark": Color("c8ab70"),
	"sand_mark": Color("a5854e"),
	"cobble_light": Color("aaa49b"),
	"cobble_dark": Color("9c968d"),
	"cobble_mark": Color("4e4a48"),
	"wood_light": Color("b48a5a"),
	"wood_dark": Color("a47a4c"),
	"wood_mark": Color("54391f"),
}
const FIRST := 100  ## Segmentos de asfalto depois da largada.
const LAST := 150  ## Segmentos de asfalto no fim da volta, onde fica o grid.
const COBBLE_COLUMNS := 18
const NEAR_BAND := 1.5  ## Altura do segmento, em pixels, a partir da qual há detalhe.


## Aplica os pisos de uma corrida. [param plan] é uma lista de [piso] (a volta
## inteira) ou [piso, trechos, segmentos de cada um], na ordem de aplicação: o
## seguinte cobre o anterior (pontes numa estrada de terra).
static func install(track: Track, plan: Array) -> void:
	var count := track.segments.size()
	for entry: Array in plan:
		var id := String(entry[0])
		if not KINDS.has(id):
			push_error("Piso desconhecido: %s" % id)
			continue
		if entry.size() < 3:
			for seg in track.segments:
				seg["surface"] = id
			continue
		var stretches := int(entry[1])
		var size := int(entry[2])
		var room := count - FIRST - LAST
		for i in stretches:
			# Um trecho no meio de cada fatia da volta.
			var middle := FIRST + room * (i + 0.5) / stretches
			var from := maxi(FIRST, int(middle - size / 2.0))
			for k in range(from, mini(from + size, count - LAST)):
				track.segments[k]["surface"] = id


## Cores do chão que não vêm da paleta do tema: pisos, obstáculos e calçadas.
static func ground_colors() -> Dictionary:
	return COLORS.merged(RoadHazard.COLORS).merged(CityStreets.COLORS)


static func info(seg: Dictionary) -> Dictionary:
	return KINDS.get(seg.get("surface", ""), {})


## O carro está em terra ou areia na pista: levanta poeira.
static func is_loose(car: CarPhysics) -> bool:
	return not car.offroad and bool(KINDS.get(car.surface, {}).get("loose", false))


## Cobre a largura da pista num segmento com a cor do piso dele e, na definição
## alta, a textura.
static func pave(road: RoadRenderer, item: Dictionary, color: Color) -> void:
	if PixelDetail.is_high():
		var kind: String = GroundTexture.SURFACES[item.seg.get("surface", "")]
		road.ground_texture.add(kind, item, road.camera_depth, color)
	else:
		road.strip(item, -1.0, 1.0, -1.0, 1.0, color)


## Desenha um segmento da pista neste piso, no lugar do asfalto e das faixas.
static func draw(road: RoadRenderer, item: Dictionary, fog: float, light: float) -> void:
	var seg: Dictionary = item.seg
	var id: String = seg.surface
	var tone := "_dark" if seg.dark else "_light"
	var base := road.lit(id + tone, fog, light)
	var mark := road.lit(id + "_mark", fog, light)
	var near: bool = item.p1.y - item.p2.y >= NEAR_BAND * PixelDetail.factor
	# Tábuas atravessadas: uma clara, uma escura.
	var plank: bool = id == "wood" and seg.index % 2 == 0
	pave(road, item, base.lerp(mark, 0.45) if plank else base)
	match id:
		"cobble":
			_draw_cobble(road, item, mark, near)
		"wood":
			# Duas trilhas de tábua corrida e guarda-rodas.
			for x: float in [-0.5, 0.5]:
				road.strip(item, x - 0.2, x + 0.2, x - 0.2, x + 0.2, mark)
				road.strip(item, x - 0.18, x + 0.18, x - 0.18, x + 0.18, base.lightened(0.12))
			for side: float in [-1.0, 1.0]:
				road.strip(item, side - 0.05, side + 0.05, side - 0.05, side + 0.05, mark)
		_:
			_draw_tracks(road, item, base, mark, near)


## Trilhos dos pneus e pedrinhas soltas.
static func _draw_tracks(
	road: RoadRenderer, item: Dictionary, base: Color, mark: Color, near: bool
) -> void:
	var soft := base.lerp(mark, 0.55)
	for x: float in [-0.62, -0.32, 0.32, 0.62]:
		road.strip(item, x - 0.06, x + 0.06, x - 0.06, x + 0.06, soft)
	for side: float in [-1.0, 1.0]:
		road.strip(item, side - 0.04, side + 0.04, side - 0.04, side + 0.04, mark)
	if not near:
		return
	var h := absi(hash(item.seg.index))
	for i in 3:
		var x := float(h % 180 - 90) / 100.0
		h /= 180
		road.strip(item, x, x + 0.03, x, x + 0.03, mark if i % 2 == 0 else base.lightened(0.2))


## Pedras em xadrez, com as juntas escuras.
static func _draw_cobble(road: RoadRenderer, item: Dictionary, mark: Color, near: bool) -> void:
	for side: float in [-1.0, 1.0]:
		road.strip(item, side - 0.03, side + 0.03, side - 0.03, side + 0.03, mark)
	if not near:
		return
	var size := 2.0 / COBBLE_COLUMNS
	var tone := Color(mark, 0.7)
	for i in range(item.seg.index % 2, COBBLE_COLUMNS, 2):
		var x := -1.0 + i * size
		road.strip(item, x, x + size, x, x + size, tone)
