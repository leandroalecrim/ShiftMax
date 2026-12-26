class_name PodiumLook
extends RefCounted
## O que muda de um estado para outro no pódio ([PodiumCutscene]): quem faz a
## festa, o piso, os degraus, a grade, o que pende no alto e a torcida.
##
## Cada estado é uma entrada de data/podium_looks.json; as peças que ela nomeia
## (piso "cobble", degrau "colonial"...) são desenhadas aqui, para que outros
## estados as reaproveitem com outras cores. Músicos e dançarinos vêm de
## tools/art/make_podium_party.py.

const LOOKS_PATH := "res://data/podium_looks.json"
const PARTY_META := "res://data/podium_party.json"
const SPRITES := "res://assets/sprites/%s.png"
const LARGE := "podium_party"
const SMALL := "podium_party_small"
const FPS := 9.0  ## Quadros por segundo de quem dança.
const COBBLE := Color("8a7f78")
const GRASS := Color("5f8a3e")
const EARTH := Color("9a7048")
const WOOD := Color("7a5030")
const IRON := Color("20242e")

## Contorno do escudo de rodovia, em volta do centro.
const SHIELD: Array[Vector2] = [
	Vector2(-10, -9),
	Vector2(10, -9),
	Vector2(10, 1),
	Vector2(6, 7),
	Vector2(0, 11),
	Vector2(-6, 7),
	Vector2(-10, 1)
]

static var _looks := {}
static var _party := {}

var greeting := ""
var party: Array = []
var sides: Array = []
var step := ""
var steps: Array[Color] = []
var garland := ""
var driver_hat := ""
var skins: Array[Color] = []
var shirts: Array[Color] = []
var confetti: Array[Color] = []
var confetti_size := Vector2(3, 2)
var fireworks := false
var _floor := ""
var _fence := ""
var _hats := {}
var _ground: ImageTexture
var _ground_size := Vector2i.ZERO


static func looks() -> Dictionary:
	if _looks.is_empty():
		_looks = JSON.parse_string(FileAccess.get_file_as_string(LOOKS_PATH))
	return _looks


static func party_meta() -> Dictionary:
	if _party.is_empty():
		_party = JSON.parse_string(FileAccess.get_file_as_string(PARTY_META))
	return _party


## Visual do estado [param id], ou null se ele ainda usa o pódio comum.
static func for_state(id: String) -> PodiumLook:
	if not looks().has(id):
		return null
	var look := PodiumLook.new()
	look._load(looks()[id])
	return look


func _load(d: Dictionary) -> void:
	greeting = d.greeting
	party = d.party
	sides = d.sides
	step = d.step
	steps = _colors(d.steps)
	garland = d.garland
	driver_hat = d.driver_hat
	skins = _colors(d.skins)
	shirts = _colors(d.shirts)
	confetti = _colors(d.confetti)
	confetti_size = Vector2(d.confetti_size[0], d.confetti_size[1])
	fireworks = d.fireworks
	_floor = d.floor
	_fence = d.fence
	_hats = d.hats


static func _colors(hexes: Array) -> Array[Color]:
	var out: Array[Color] = []
	for hex: String in hexes:
		out.append(Color(hex))
	return out


# --- Quem faz a festa ---------------------------------------------------------


## Desenha a figura [param id] com os pés em [param feet]; [param phase]
## desencontra os quadros de duas figuras iguais.
static func draw_figure(
	ci: CanvasItem, sheet: String, id: String, feet: Vector2, time: float, phase := 0
) -> void:
	var meta := party_meta()
	var size := Vector2(meta.sheets[sheet].frame[0], meta.sheets[sheet].frame[1])
	var anchor := Vector2(meta.sheets[sheet].anchor[0], meta.sheets[sheet].anchor[1])
	var frame := posmod(floori(time * FPS) + phase, int(meta.frames))
	var half := size.x * 0.3
	for k in 3:
		var w := half * (1.0 - k * 0.22)
		ci.draw_rect(
			Rect2((feet + Vector2(-w, k - 1)).floor(), Vector2(w * 2.0, 3 - k)),
			Color(0, 0, 0, 0.22)
		)
	var src := Rect2(Vector2(frame, int(meta.rows[id])) * size, size)
	ci.draw_texture_rect_region(
		UiKit.texture(SPRITES % sheet), Rect2((feet - anchor).floor(), size), src
	)


## Largura de uma figura da folha [param sheet].
static func figure_width(sheet: String) -> float:
	return party_meta().sheets[sheet].frame[0]


# --- Piso ---------------------------------------------------------------------


## Piso da praça, de [param y] até embaixo. Fica pronto numa textura.
func draw_floor(ci: CanvasItem, full: Vector2, y: float) -> void:
	var size := Vector2i(int(full.x), int(full.y - y))
	if _ground == null or _ground_size != size:
		_ground_size = size
		var img := Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		if _floor == "cobble":
			_cobble(img, rng)
		else:
			_grass(img, rng)
		_ground = ImageTexture.create_from_image(img)
	ci.draw_texture(_ground, Vector2(0, y))


## Calçamento de pedra irregular, com as pedras crescendo para perto.
static func _cobble(img: Image, rng: RandomNumberGenerator) -> void:
	img.fill(COBBLE.darkened(0.55))
	var y := 1.0
	var tall := 2.6
	while y < img.get_height():
		var x := -rng.randf() * tall * 2.0
		while x < img.get_width():
			var w := tall * rng.randf_range(1.5, 2.3)
			var c := COBBLE.lerp(Color("a08a70"), rng.randf() * 0.6)
			c = c.darkened(rng.randf_range(0.08, 0.34))
			var stone := Rect2i(int(x), int(y), maxi(2, int(w) - 1), maxi(1, int(tall) - 1))
			img.fill_rect(stone, c)
			if tall > 4.0:
				var top := Rect2i(stone.position, Vector2i(stone.size.x - 1, 1))
				img.fill_rect(top, c.lightened(0.2))
				for px: int in [stone.position.x, stone.end.x - 1]:
					if px >= 0 and px < img.get_width():
						img.set_pixel(px, stone.position.y, COBBLE.darkened(0.5))
			x += w
		y += tall
		tall *= 1.16


## Gramado com tufos e a terra batida onde se dança.
static func _grass(img: Image, rng: RandomNumberGenerator) -> void:
	var size := Vector2(img.get_size())
	img.fill(GRASS.darkened(0.18))
	for y in img.get_height():
		var v := (y - size.y * 0.52) / (size.y * 0.42)
		if absf(v) < 1.0:
			var half := 172.0 * sqrt(1.0 - v * v) + rng.randf_range(-5.0, 5.0)
			var x0 := maxi(0, int(size.x / 2.0 - half))
			var x1 := mini(img.get_width(), int(size.x / 2.0 + half))
			img.fill_rect(Rect2i(x0, y, x1 - x0, 1), EARTH.darkened(0.12))
	for i in int(size.x * size.y / 16.0):
		var at := Vector2i(rng.randi() % img.get_width(), rng.randi() % img.get_height())
		var here := img.get_pixelv(at)
		var near := 1 + at.y / 24
		if here.g > here.r:
			var c := GRASS.lightened(0.14) if rng.randf() < 0.5 else GRASS.darkened(0.36)
			img.fill_rect(Rect2i(at, Vector2i(1, near + 1)), c)
		elif rng.randf() < 0.45:
			var c := EARTH.lightened(0.12) if rng.randf() < 0.5 else EARTH.darkened(0.28)
			img.fill_rect(Rect2i(at, Vector2i(near + 1, 1)), c)


# --- Grade e enfeites do alto -------------------------------------------------


## Divisa entre a torcida e a praça, com a base em [param y].
func draw_fence(ci: CanvasItem, full: Vector2, y: float, time: float) -> void:
	if _fence == "ribbons":
		_ribbon_fence(ci, full, y, time)
	else:
		_corral(ci, full, y)


## Gradil de ferro coberto de fitas amarradas, que balançam.
func _ribbon_fence(ci: CanvasItem, full: Vector2, y: float, time: float) -> void:
	for x in range(0, int(full.x), 4):
		ci.draw_rect(Rect2(x, y - 13, 1, 14), IRON)
	for bar: float in [-13.0, -1.0]:
		ci.draw_rect(Rect2(0, y + bar, full.x, 2), IRON)
	for i in int(full.x / 2.0):
		var h := PodiumCutscene._hash(i + 900)
		if h % 5 == 0:
			continue
		var color := confetti[h % confetti.size()].darkened(0.08)
		var tall := 5 + h % 6
		var sway := roundf(sin(time * 3.4 + i * 0.35))
		ci.draw_rect(Rect2(i * 2, y - 13, 1, tall * 0.5), color.lightened(0.2))
		ci.draw_rect(Rect2(i * 2 + sway, y - 13 + tall * 0.5, 1, tall * 0.5), color)


## Cerca de mangueira: moirões e duas travessas de madeira.
func _corral(ci: CanvasItem, full: Vector2, y: float) -> void:
	for rail: float in [-11.0, -5.0]:
		ci.draw_rect(Rect2(0, y + rail - 1, full.x, 5), UiKit.INK)
		ci.draw_rect(Rect2(0, y + rail, full.x, 3), WOOD)
		ci.draw_rect(Rect2(0, y + rail, full.x, 1), WOOD.lightened(0.25))
	var x := fposmod(floorf(full.x / 2.0), 36.0) - 36.0
	while x < full.x:
		ci.draw_rect(Rect2(x - 1, y - 16, 7, 18), UiKit.INK)
		ci.draw_rect(Rect2(x, y - 15, 5, 16), WOOD.darkened(0.15))
		ci.draw_rect(Rect2(x, y - 15, 2, 16), WOOD.lightened(0.15))
		x += 36.0


## Enfeite [param i] do varal, pendurado em [param at].
func draw_hanging(ci: CanvasItem, at: Vector2, i: int, time: float) -> void:
	if garland == "ribbons":
		for k in 3:
			var h := PodiumCutscene._hash(i * 3 + k)
			var tall := 7 + h % 8
			var color := confetti[h % confetti.size()]
			for part in 3:
				var sway := roundf(sin(time * 2.6 + i * 0.8 + k - part * 0.7) * part * 0.9)
				ci.draw_rect(
					Rect2(at.x - 5 + k * 5 + sway, at.y + part * tall / 3.0, 2, ceilf(tall / 3.0)),
					color.darkened(0.12 * (part % 2))
				)
		return
	var glow := 0.8 + 0.2 * sin(time * 5.0 + i * 2.3)
	var warm := Color("ffd27a")
	ci.draw_circle(at + Vector2(0, 5), 7.0, Color(warm, 0.16 * glow))
	ci.draw_circle(at + Vector2(0, 5), 4.0, Color(warm, 0.3 * glow))
	ci.draw_rect(Rect2(at.x - 1, at.y, 2, 3), IRON)
	ci.draw_rect(Rect2(at.x - 1, at.y + 3, 3, 4), warm.lightened(0.5 * glow))


# --- Torcida e pilotos --------------------------------------------------------


## Chapéu ou turbante de uma pessoa da torcida ([param h] a identifica).
func draw_crowd_hat(ci: CanvasItem, at: Vector2, h: int, dim: float) -> void:
	if (h / 5) % int(_hats.every) != 0:
		return
	if _hats.kind == "turban":
		var white := Color("f4f1ea").darkened(dim)
		ci.draw_rect(Rect2(at + Vector2(0, -2), Vector2(6, 3)), white)
		ci.draw_rect(Rect2(at + Vector2(2, -3), Vector2(3, 1)), white.darkened(0.1))
		return
	var felt := Color("4a3428") if h % 3 else Color("8a7050")
	ci.draw_rect(Rect2(at + Vector2(-2, 0), Vector2(10, 1)), felt.darkened(dim + 0.2))
	ci.draw_rect(Rect2(at + Vector2(1, -2), Vector2(4, 2)), felt.darkened(dim))


## Chapéu do piloto, com [param at] no alto da cabeça dele.
func draw_driver_hat(ci: CanvasItem, at: Vector2) -> void:
	if driver_hat != "wide":
		return
	ci.draw_rect(Rect2(at + Vector2(-8, 1), Vector2(16, 4)), UiKit.INK)
	ci.draw_rect(Rect2(at + Vector2(-5, -4), Vector2(10, 6)), UiKit.INK)
	ci.draw_rect(Rect2(at + Vector2(-4, -3), Vector2(8, 5)), Color("5a4030"))
	ci.draw_rect(Rect2(at + Vector2(-4, -3), Vector2(3, 5)), Color("7a5a44"))
	ci.draw_rect(Rect2(at + Vector2(-4, 1), Vector2(8, 1)), UiKit.INK)
	ci.draw_rect(Rect2(at + Vector2(-7, 2), Vector2(14, 2)), Color("6a4c38"))


# --- Degraus ------------------------------------------------------------------


## Frente do degrau [param i]: [param rect] vai do tampo até a base final, e o
## que passa de [param limit] ainda está dentro do vão.
func draw_step_face(ci: CanvasItem, i: int, rect: Rect2, limit: float) -> void:
	var clip := func(x: float, y: float, w: float, h: float, c: Color) -> void:
		var bottom := minf(rect.position.y + y + h, limit)
		var top := rect.position.y + y
		if bottom > top:
			ci.draw_rect(Rect2(rect.position.x + x, top, w, bottom - top), c)
	if step == "colonial":
		_colonial_face(clip, steps[i], rect.size)
	else:
		_stone_face(clip, steps[i], rect.size, i)


## Casarão: parede colorida, cimalha e portas verdes com moldura branca.
static func _colonial_face(clip: Callable, wall: Color, size: Vector2) -> void:
	var white := Color("f4efe2")
	clip.call(0.0, 0.0, size.x, size.y, wall)
	clip.call(0.0, 3.0, size.x, 2.0, white)
	clip.call(0.0, 5.0, size.x, 1.0, wall.darkened(0.3))
	for x: float in [0.0, size.x - 3.0]:
		clip.call(x, 5.0, 3.0, size.y, white.darkened(0.12 if x > 0.0 else 0.0))
	clip.call(3.0, size.y - 2.0, size.x - 6.0, 2.0, wall.darkened(0.35))
	var tall := size.y - 9.0
	for x: float in [7.0, 20.0, size.x - 29.0, size.x - 16.0]:
		clip.call(x + 1.0, 8.0, 7.0, 1.0, white)
		clip.call(x, 9.0, 9.0, tall, white)
		clip.call(x + 2.0, 9.0, 5.0, 1.0, Color("2f6a58"))
		clip.call(x + 1.0, 10.0, 7.0, tall, Color("2f6a58"))
		clip.call(x + 4.0, 10.0, 1.0, tall, Color("1e4a3e"))
		clip.call(x + 1.0, 10.0 + tall * 0.45, 7.0, 1.0, Color("4a8a74"))


## Pedra da serra com tampo de madeira e cachos de uva.
static func _stone_face(clip: Callable, stone: Color, size: Vector2, seed_value: int) -> void:
	clip.call(0.0, 0.0, size.x, size.y, stone.darkened(0.5))
	var row := 0
	var y := 7.0
	while y < size.y:
		var x := -3.0 * (row % 2)
		var k := 0
		while x < size.x:
			var h := PodiumCutscene._hash(seed_value * 97 + row * 31 + k)
			var w := 8.0 + h % 7
			var x0 := maxf(x, 0.0)
			var x1 := minf(x + w - 1.0, size.x)
			if x1 > x0:
				var tone := stone.darkened((h % 5) * 0.06)
				clip.call(x0, y, x1 - x0, 6.0, tone)
				clip.call(x0, y, x1 - x0, 1.0, tone.lightened(0.18))
			x += w
			k += 1
		y += 7.0
		row += 1
	clip.call(0.0, 3.0, size.x, 4.0, WOOD)
	clip.call(0.0, 6.0, size.x, 1.0, WOOD.darkened(0.45))
	for x: float in [2.0, 15.0, size.x - 29.0, size.x - 16.0]:
		for leaf: Vector2 in [Vector2(0, 2), Vector2(5, 4), Vector2(9, 1)]:
			clip.call(x + leaf.x, leaf.y, 5.0, 4.0, Color("3f8a3e"))
			clip.call(x + leaf.x, leaf.y, 3.0, 1.0, Color("6ab84e"))
		for line in 3:
			for k in 3 - line:
				var at := Vector2(x + 4.0 + k * 3.0 + line * 1.5, 7.0 + line * 2.5)
				clip.call(floorf(at.x), floorf(at.y), 3.0, 3.0, Color("5a2a78"))
				clip.call(floorf(at.x), floorf(at.y), 1.0, 1.0, Color("b084d8"))


# --- Placas de estrada --------------------------------------------------------


## Placa de rodovia: verde com filete branco, ou amarela com filete preto.
static func sign_plate(ci: CanvasItem, rect: Rect2, yellow := false) -> void:
	var face := Color("ffc526") if yellow else Color("0d6b3f")
	var edge := UiKit.INK if yellow else Color("f2f6ee")
	_rounded(ci, Rect2(rect.position + Vector2(1, 2), rect.size), UiKit.INK)
	_rounded(ci, rect.grow(1), UiKit.INK)
	_rounded(ci, rect, face)
	_rounded(ci, rect.grow(-1), edge)
	_rounded(ci, rect.grow(-2), face)


static func _rounded(ci: CanvasItem, r: Rect2, c: Color) -> void:
	ci.draw_rect(Rect2(r.position + Vector2(1, 0), r.size - Vector2(2, 0)), c)
	ci.draw_rect(Rect2(r.position + Vector2(0, 1), r.size - Vector2(0, 2)), c)


## Escudo de rodovia com a sigla do estado, centrado em [param c].
static func shield(ci: CanvasItem, c: Vector2, text: String) -> void:
	for ring: Array in [
		[2.0, UiKit.INK], [1.0, Color("f2f6ee")], [0.0, UiKit.INK], [-1.0, Color("f2f6ee")]
	]:
		var g: float = ring[0]
		var points := PackedVector2Array()
		for p: Vector2 in SHIELD:
			points.append(c + p + p.sign() * g)
		ci.draw_colored_polygon(points, ring[1])
	var w := UiKit.text_width(text, 8)
	ci.draw_string(
		PixelFont.get_font(),
		(c + Vector2(-w / 2.0 + 0.5, 4)).floor(),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		8,
		UiKit.INK
	)
