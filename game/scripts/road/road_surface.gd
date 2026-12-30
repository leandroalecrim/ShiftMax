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
	"cobble": {"grip": 0.93, "speed": 0.95, "loose": false, "rough": 2.2},
	"wet_dirt": {"grip": 0.74, "speed": 0.8, "loose": true, "rough": 1.6},
	"wet_red_dirt": {"grip": 0.74, "speed": 0.8, "loose": true, "rough": 1.6},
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
	"wet_dirt_light": Color("8a6238"),
	"wet_dirt_dark": Color("805a32"),
	"wet_dirt_mark": Color("553a1f"),
	"wet_red_dirt_light": Color("8c452a"),
	"wet_red_dirt_dark": Color("823e25"),
	"wet_red_dirt_mark": Color("562616"),
	"sand_light": Color("d2b67c"),
	"sand_dark": Color("c8ab70"),
	"sand_mark": Color("a5854e"),
	"cobble_light": Color("efe7d8"),
	"cobble_dark": Color("e8e0d1"),
	"cobble_mark": Color("4a4542"),
	"wood_light": Color("b48a5a"),
	"wood_dark": Color("a47a4c"),
	"wood_mark": Color("54391f"),
}
const FIRST := 100  ## Segmentos de asfalto depois da largada.
const LAST := 150  ## Segmentos de asfalto no fim da volta, onde fica o grid.
const COBBLE_COLUMNS := 16
const BOG := "bog"  ## Atoleiro (veja [RoadHazard]).
const BOG_EVERY := 90  ## Segmentos de lama para cada atoleiro.
const BOG_ROOM := 14  ## Segmentos livres de obstáculos em volta dele.
const NEAR_BAND := 1.5  ## Altura do segmento, em pixels, a partir da qual há detalhe.


## Aplica os pisos de uma corrida. [param plan] é uma lista de [piso] (a volta
## inteira) ou [piso, trechos, segmentos de cada um], na ordem de aplicação: o
## seguinte cobre o anterior (pontes numa estrada de terra).
static func install(track: Track, plan: Array) -> void:
	var count := track.segments.size()
	# Cada cidade usa um desenho de bloco no calçamento: de seis ou de oito lados.
	var octagon := absi(hash(track.track_name)) % 2 == 0
	for entry: Array in plan:
		var id := String(entry[0])
		if not KINDS.has(id):
			push_error("Piso desconhecido: %s" % id)
			continue
		if entry.size() < 3:
			for seg in track.segments:
				seg["surface"] = id
			continue
		for r in stretches(entry, count):
			for k in range(r.x, r.y):
				track.segments[k]["surface"] = id
				track.segments[k]["octagon"] = octagon


## Começo e fim (sem incluir) dos trechos de um piso: um no meio de cada fatia da
## volta. Vazio se ele cobre a volta inteira.
static func stretches(entry: Array, count: int) -> Array[Vector2i]:
	var list: Array[Vector2i] = []
	if entry.size() < 3:
		return list
	var size := int(entry[2])
	var room := count - FIRST - LAST
	for i in int(entry[1]):
		var middle := FIRST + room * (i + 0.5) / int(entry[1])
		var from := maxi(FIRST, int(middle - size / 2.0))
		list.append(Vector2i(from, mini(from + size, count - LAST)))
	return list


## Encharca a terra de uma corrida com chuva: vira lama, com atoleiros. Chamar
## de novo na mesma pista não muda nada. Com [param hidden] (recebe o índice do
## segmento), só mexe onde ela devolve verdadeiro: quando a chuva começa no meio da
## corrida, a lama aparece longe dos olhos do jogador.
static func soak(track: Track, seed_value: int, hidden := Callable()) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d atoleiros" % seed_value)
	var next := rng.randi_range(20, BOG_EVERY)
	for seg in track.segments:
		var id: String = seg.get("surface", "")
		if not id in ["dirt", "red_dirt"]:
			continue
		if hidden.is_valid() and not hidden.call(seg.index):
			continue
		seg.surface = "wet_" + id
		next -= 1
		var size := RoadHazard.size_of(BOG)
		if next > 0 or seg.index < FIRST or seg.index > track.segments.size() - LAST:
			continue
		if _has_room(track, seg.index, size):
			RoadHazard.add(track, BOG, seg.index, RoadHazard.LANES[rng.randi_range(0, 3)])
			next = rng.randi_range(BOG_EVERY / 2, BOG_EVERY * 3 / 2)


## Desfaz [method soak]: a corrida recomeçou com o tempo seco ou a chuva parou. Com
## [param hidden], como lá, só mexe fora da vista; um atoleiro sai inteiro ou fica.
static func dry(track: Track, hidden := Callable()) -> void:
	var stays := func(h: Dictionary) -> bool:
		if h.kind != BOG:
			return true
		return hidden.is_valid() and not (hidden.call(h.index) and hidden.call(h.index + h.size))
	for seg in track.segments:
		if seg.has("hazards"):
			seg.hazards = seg.hazards.filter(stays)
			if seg.hazards.is_empty():
				seg.erase("hazards")
		if not String(seg.get("surface", "")).begins_with("wet_"):
			continue
		if not hidden.is_valid() or hidden.call(seg.index):
			seg.surface = String(seg.surface).trim_prefix("wet_")
	track.hazards = track.hazards.filter(stays)


static func _has_room(track: Track, at: int, size: int) -> bool:
	for k in range(at - BOG_ROOM, at + size + BOG_ROOM):
		if track.segments[k % track.segments.size()].has("hazards"):
			return false
	return track.segments[at + size].has("surface")


## O carro está em terra encharcada: espirra lama.
static func is_muddy(car: CarPhysics) -> bool:
	return not car.offroad and car.surface.begins_with("wet_")


## Cores do chão que não vêm da paleta do tema: pisos, obstáculos e calçadas.
static func ground_colors() -> Dictionary:
	return COLORS.merged(RoadHazard.COLORS).merged(Pothole.COLORS).merged(CityCurb.COLORS).merged(
		RoadFlood.COLORS.merged(BlockGaps.COLORS).merged(RoadWorks.COLORS)
	)


## O segmento é de terra, seca ou encharcada.
static func is_earth(seg: Dictionary) -> bool:
	return String(seg.get("surface", "")).ends_with("dirt")


static func info(seg: Dictionary) -> Dictionary:
	return KINDS.get(seg.get("surface", ""), {})


## O carro está em terra ou areia na pista: levanta poeira.
static func is_loose(car: CarPhysics) -> bool:
	return not car.offroad and bool(KINDS.get(car.surface, {}).get("loose", false))


## Cobre a largura da pista num segmento com a cor do piso dele e, na definição
## alta, a textura. [param piece] é o segmento de onde vem o piso (vazio = o mesmo).
static func pave(road: RoadRenderer, item: Dictionary, color: Color, piece := {}) -> void:
	if PixelDetail.is_high():
		var kind := texture_of(item.seg if piece.is_empty() else piece)
		road.ground_texture.add(kind, item, road.camera_depth, color)
	else:
		road.strip(item, -1.0, 1.0, -1.0, 1.0, color)


## Textura do piso do segmento (veja [GroundTexture]).
static func texture_of(seg: Dictionary) -> String:
	var kind: String = GroundTexture.SURFACES[seg.get("surface", "")]
	return "octagon" if kind == "cobble" and seg.get("octagon", false) else kind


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
			_draw_cobble(road, item, base, mark, near)
			BlockGaps.draw(road, item, fog, light)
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


## Guias dos lados e, na definição clássica, os blocos em fileiras alternadas,
## cada um num tom (na alta eles vêm da textura).
static func _draw_cobble(
	road: RoadRenderer, item: Dictionary, base: Color, mark: Color, near: bool
) -> void:
	if near and not PixelDetail.is_high():
		road.strip(item, -1.0, 1.0, -1.0, 1.0, mark)
		var index: int = item.seg.index
		var size := 2.0 / COBBLE_COLUMNS
		var body := {"p1": RoadPatches.point_at(item, 0.12), "p2": item.p2}
		for i in COBBLE_COLUMNS + index % 2:
			var x := -1.0 + size * (i - 0.5 * (index % 2))
			var from := maxf(x + size * 0.08, -1.0)
			var to := minf(x + size * 0.92, 1.0)
			var tone := base.lerp(mark, 0.12 + 0.17 * (absi(hash(Vector2i(index, i))) % 4))
			road.strip(body, from, to, from, to, tone)
	for side: float in [-1.0, 1.0]:
		road.strip(item, side - 0.03, side + 0.03, side - 0.03, side + 0.03, mark)
