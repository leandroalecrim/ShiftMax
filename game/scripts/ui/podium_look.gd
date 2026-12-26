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
const SAND := Color("e6cf9c")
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

## Chapéus: largura da aba, largura e altura da copa, duas cores e a fita.
const HATS := {
	"wide": [10, 4, 2, "5a4030", "8a7050", "040507"],
	"turban": [6, 6, 2, "f4f1ea", "f4f1ea", "9cc4e4"],
	"straw": [10, 4, 2, "e6c878", "d8b45c", "c8463a"],
	"panama": [8, 4, 2, "f4f1ea", "e8e0cc", "d8343c"],
	"leather": [8, 6, 3, "9a6434", "7a4a24", "ffc83c"],
	"alpine": [6, 4, 3, "3f6a48", "7a5230", "ffc83c"],
	"cap": [6, 4, 2, "4a5068", "d8343c", "d8343c"],
	"flowers": [6, 6, 2, "e8485a", "ffc83c", "2f8ad0"],
}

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
var _ground_color := COBBLE
var _trim := Color("2f6a58")  ## Portas, faixas e desenhos dos degraus.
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


## Visual do estado [param id].
static func for_state(id: String) -> PodiumLook:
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
	_ground_color = Color(d.get("ground", "8a7f78"))
	_trim = Color(d.get("trim", "2f6a58"))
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
	var number := int(meta.figures[id])
	var columns := int(meta.columns)
	var cell := Vector2(number % columns * int(meta.frames) + frame, number / columns)
	var src := Rect2(cell * size, size)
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
		match _floor:
			"cobble":
				_cobble(img, rng, _ground_color)
			"grass":
				_grass(img, rng)
			"earth":
				_loose(img, rng, _ground_color)
			"planks":
				_planks(img, rng, _ground_color)
			_:
				_mosaic(img, _floor)
		_ground = ImageTexture.create_from_image(img)
	ci.draw_texture(_ground, Vector2(0, y))


## Calçamento de pedra irregular, com as pedras crescendo para perto.
static func _cobble(img: Image, rng: RandomNumberGenerator, base: Color) -> void:
	img.fill(base.darkened(0.55))
	var y := 1.0
	var tall := 2.6
	while y < img.get_height():
		var x := -rng.randf() * tall * 2.0
		while x < img.get_width():
			var w := tall * rng.randf_range(1.5, 2.3)
			var c := base.lerp(Color("a08a70"), rng.randf() * 0.6)
			c = c.darkened(rng.randf_range(0.08, 0.34))
			var stone := Rect2i(int(x), int(y), maxi(2, int(w) - 1), maxi(1, int(tall) - 1))
			img.fill_rect(stone, c)
			if tall > 4.0:
				var top := Rect2i(stone.position, Vector2i(stone.size.x - 1, 1))
				img.fill_rect(top, c.lightened(0.2))
				for px: int in [stone.position.x, stone.end.x - 1]:
					if px >= 0 and px < img.get_width():
						img.set_pixel(px, stone.position.y, base.darkened(0.5))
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


## Areia ou terra batida, com ondulações e pedrinhas.
static func _loose(img: Image, rng: RandomNumberGenerator, base: Color) -> void:
	img.fill(base.darkened(0.08))
	for i in img.get_width() * img.get_height() / 26:
		var at := Vector2i(rng.randi() % img.get_width(), rng.randi() % img.get_height())
		var near := 1 + at.y / 16
		var c := base.lightened(0.18) if rng.randf() < 0.5 else base.darkened(0.2)
		img.fill_rect(Rect2i(at, Vector2i(near * rng.randi_range(1, 4), 1)), c)


## Tablado de tábuas que correm para o fundo.
static func _planks(img: Image, rng: RandomNumberGenerator, base: Color) -> void:
	var cx := img.get_width() / 2.0
	var tones: Array[Color] = []
	for i in 97:
		tones.append(base.darkened(rng.randf_range(0.05, 0.3)))
	for y in img.get_height():
		var scale := 6.0 + y * 0.32
		for x in img.get_width():
			var u := (x - cx) / scale
			var plank := floori(u)
			var joint := posmod(plank * 37 + int(260.0 / (y + 7.0) * 3.0), 29) == 0
			var c := tones[posmod(plank * 31, 97)]
			if (u - plank) * scale < 1.0 or joint:
				c = base.darkened(0.55)
			elif (u - plank) * scale < 2.0:
				c = c.lightened(0.14)
			img.set_pixel(x, y, c)


## Calçadão de pedra portuguesa: "waves" (ondas), "triangles" (losangos
## partidos) ou "pinecones" (pinhões), em preto e branco e em perspectiva.
static func _mosaic(img: Image, pattern: String) -> void:
	var white := Color("dcd8cc")
	var black := Color("3a3c44")
	var cx := img.get_width() / 2.0
	for y in img.get_height():
		var depth := 900.0 / (y + 12.0)
		for x in img.get_width():
			var u := (x - cx) * depth / 480.0
			var v := depth / 2.4
			var ink := false
			match pattern:
				"waves":
					ink = fposmod(v * 0.5 + sin(u * 2.6) * 0.32, 1.0) < 0.5
				"triangles":
					var a := fposmod(u, 1.0)
					var b := fposmod(v * 0.8, 1.0)
					ink = (a + b < 1.0) == (posmod(floori(u) + floori(v * 0.8), 2) == 0)
				_:
					var row := floori(v * 0.8)
					var a := fposmod(u + 0.5 * posmod(row, 2), 1.0) - 0.5
					var b := fposmod(v * 0.8, 1.0)
					ink = absf(a) < 0.34 * sin(PI * pow(b, 0.6)) and b > 0.08
			var c := black if ink else white
			# Ao longe o desenho se funde; de perto aparecem as pedrinhas.
			c = c.lerp(Color("9a988f"), clampf(1.0 - y / 22.0, 0.0, 0.85))
			img.set_pixel(x, y, c.darkened((PodiumCutscene._hash(x / 2 + y / 2 * 701) % 5) * 0.03))


# --- Grade e enfeites do alto -------------------------------------------------


## Divisa entre a torcida e a praça, com a base em [param y].
func draw_fence(ci: CanvasItem, full: Vector2, y: float, time: float) -> void:
	match _fence:
		"ribbons":
			_ribbon_fence(ci, full, y, time)
		"corral":
			_corral(ci, full, y)
		"rope":
			_rope(ci, full, y)
		"flowers":
			_flower_boxes(ci, full, y)
		_:
			_cloth(ci, full, y)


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


## Estacas ligadas por corda.
static func _rope(ci: CanvasItem, full: Vector2, y: float) -> void:
	var rope := Color("d8b878")
	var x := fposmod(floorf(full.x / 2.0), 30.0) - 30.0
	while x < full.x:
		for k in 15:
			var sag := roundf(4.0 * sin(PI * k / 14.0))
			for row: float in [-11.0, -5.0]:
				ci.draw_rect(Rect2(x + 1 + k * 2, y + row + sag - 1, 2, 4), UiKit.INK)
				ci.draw_rect(
					Rect2(x + 1 + k * 2, y + row + sag, 2, 2), rope.darkened(0.2 * (k % 2))
				)
		ci.draw_rect(Rect2(x - 2, y - 15, 6, 17), UiKit.INK)
		ci.draw_rect(Rect2(x - 1, y - 14, 4, 15), WOOD)
		ci.draw_rect(Rect2(x - 1, y - 14, 1, 15), WOOD.lightened(0.3))
		x += 30.0


## Cerca branca com floreiras.
func _flower_boxes(ci: CanvasItem, full: Vector2, y: float) -> void:
	ci.draw_rect(Rect2(0, y - 6, full.x, 8), UiKit.INK)
	ci.draw_rect(Rect2(0, y - 5, full.x, 6), WOOD.lightened(0.1))
	ci.draw_rect(Rect2(0, y - 5, full.x, 1), WOOD.lightened(0.4))
	for i in int(full.x / 4.0) + 1:
		var h := PodiumCutscene._hash(i + 300)
		var up := h % 3
		ci.draw_rect(Rect2(i * 4 - 1, y - 9 - up, 5, 5 + up), Color("2f6a38"))
		ci.draw_rect(Rect2(i * 4, y - 10 - up, 3, 3), confetti[h % confetti.size()])
		ci.draw_rect(Rect2(i * 4 + 1, y - 9 - up, 1, 1), Color("fff2b0"))


## Grade forrada de pano, em gomos nas cores da festa.
func _cloth(ci: CanvasItem, full: Vector2, y: float) -> void:
	ci.draw_rect(Rect2(0, y - 13, full.x, 15), UiKit.INK)
	var x := fposmod(floorf(full.x / 2.0), 20.0) - 20.0
	var i := 0
	while x < full.x:
		var color := confetti[i % confetti.size()].darkened(0.06)
		ci.draw_rect(Rect2(x, y - 12, 20, 9), color)
		ci.draw_rect(Rect2(x + 3, y - 3, 14, 3), color)
		ci.draw_rect(Rect2(x, y - 12, 20, 1), color.lightened(0.35))
		ci.draw_rect(Rect2(x + 9, y - 9, 2, 8), color.darkened(0.25))
		ci.draw_rect(Rect2(x + 19, y - 12, 1, 9), color.darkened(0.4))
		x += 20.0
		i += 1


## Enfeite [param i] do varal, pendurado em [param at].
func draw_hanging(ci: CanvasItem, at: Vector2, i: int, time: float) -> void:
	var color := confetti[posmod(i, confetti.size())]
	var sway := roundf(sin(time * 3.0 + i) * 1.2)
	match garland:
		"ribbons":
			_hang_ribbons(ci, at, i, time)
		"lamps":
			_hang_lamp(ci, at, i, time)
		"flags":  # Bandeirinhas de São João, com o corte embaixo.
			var points := PackedVector2Array()
			for p: Vector2 in [
				Vector2(-5, 0),
				Vector2(5, 0),
				Vector2(5 + sway, 11),
				Vector2(sway, 7),
				Vector2(sway - 5, 11)
			]:
				points.append(at + p)
			ci.draw_colored_polygon(points, color)
			ci.draw_rect(Rect2(at + Vector2(-5, 0), Vector2(10, 1)), color.lightened(0.4))
		"umbrellas":
			_hang_umbrella(ci, at + Vector2(sway * 0.5, 0).round(), i)
		"feathers":
			for side in [-1, 0, 1]:
				var tint := confetti[posmod(i + side, confetti.size())]
				var tip := at + Vector2(side * 4 + sway, 11 - absi(side) * 2)
				ci.draw_line(at, tip, tint.darkened(0.25), 3.0)
				ci.draw_line(at, tip - Vector2(0, 2), tint.lightened(0.25), 1.0)
		"rings":  # Mandalas de capim dourado.
			var c := at + Vector2(sway * 0.5, 6).round()
			for ring in 4:
				var gold := Color("b87818") if ring % 2 == 0 else Color("ffd45a")
				ci.draw_circle(c, 6.0 - ring * 1.6, gold)
		"flowers":
			for k in 5:
				var petal := Vector2.from_angle(TAU * k / 5.0 + 0.3) * 3.2 + Vector2(sway, 5)
				ci.draw_circle(at + petal, 2.6, color)
			ci.draw_circle(at + Vector2(sway, 5), 1.8, Color("fff0a0"))
		_:  # Flâmulas triangulares.
			ci.draw_colored_polygon(
				PackedVector2Array(
					[at + Vector2(-5, 0), at + Vector2(5, 0), at + Vector2(sway, 11)]
				),
				color
			)


func _hang_ribbons(ci: CanvasItem, at: Vector2, i: int, time: float) -> void:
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


static func _hang_lamp(ci: CanvasItem, at: Vector2, i: int, time: float) -> void:
	var glow := 0.8 + 0.2 * sin(time * 5.0 + i * 2.3)
	var warm := Color("ffd27a")
	ci.draw_circle(at + Vector2(0, 5), 7.0, Color(warm, 0.16 * glow))
	ci.draw_circle(at + Vector2(0, 5), 4.0, Color(warm, 0.3 * glow))
	ci.draw_rect(Rect2(at.x - 1, at.y, 2, 3), IRON)
	ci.draw_rect(Rect2(at.x - 1, at.y + 3, 3, 4), warm.lightened(0.5 * glow))


## Sombrinha de frevo pendurada, em gomos de quatro cores.
func _hang_umbrella(ci: CanvasItem, at: Vector2, i: int) -> void:
	for row in 5:
		var half: int = [2, 4, 6, 7, 7][row]
		for k in 4:
			var x0 := roundf(-half + half * k / 2.0)
			var x1 := roundf(-half + half * (k + 1) / 2.0)
			var c := confetti[(k + i) % confetti.size()].darkened(0.04 * row)
			ci.draw_rect(Rect2(at.x + x0, at.y + row, x1 - x0, 1), c)
	ci.draw_rect(Rect2(at.x, at.y + 5, 1, 5), Color("e8ecf2"))


# --- Torcida e pilotos --------------------------------------------------------


## Chapéu ou turbante de uma pessoa da torcida ([param h] a identifica).
func draw_crowd_hat(ci: CanvasItem, at: Vector2, h: int, dim: float) -> void:
	if (h / 5) % int(_hats.every) != 0:
		return
	var kind: Array = HATS.get(_hats.kind, HATS.wide)
	var felt := Color(kind[3 + h % 2]).darkened(dim)
	ci.draw_rect(Rect2(at + Vector2(3 - kind[0] / 2, 0), Vector2(kind[0], 1)), felt.darkened(0.2))
	ci.draw_rect(Rect2(at + Vector2(3 - kind[1] / 2, -kind[2]), Vector2(kind[1], kind[2])), felt)


## Chapéu do piloto, com [param at] no alto da cabeça dele.
func draw_driver_hat(ci: CanvasItem, at: Vector2) -> void:
	if not HATS.has(driver_hat):
		return
	var kind: Array = HATS[driver_hat]
	var felt := Color(kind[3])
	var brim := int(kind[0]) / 2 + 2
	ci.draw_rect(Rect2(at + Vector2(-brim - 1, 1), Vector2(brim * 2 + 2, 4)), UiKit.INK)
	ci.draw_rect(Rect2(at + Vector2(-5, -4), Vector2(10, 6)), UiKit.INK)
	ci.draw_rect(Rect2(at + Vector2(-4, -3), Vector2(8, 5)), felt)
	ci.draw_rect(Rect2(at + Vector2(-4, -3), Vector2(3, 5)), felt.lightened(0.2))
	ci.draw_rect(Rect2(at + Vector2(-4, 1), Vector2(8, 1)), Color(kind[5]))
	ci.draw_rect(Rect2(at + Vector2(-brim, 2), Vector2(brim * 2, 2)), felt.lightened(0.08))


# --- Degraus ------------------------------------------------------------------


## Frente do degrau [param i]: [param rect] vai do tampo até a base final, e o
## que passa de [param limit] ainda está dentro do vão.
func draw_step_face(ci: CanvasItem, i: int, rect: Rect2, limit: float) -> void:
	var clip := func(x: float, y: float, w: float, h: float, c: Color) -> void:
		var bottom := minf(rect.position.y + y + h, limit)
		var top := rect.position.y + y
		if bottom > top:
			ci.draw_rect(Rect2(rect.position.x + x, top, w, bottom - top), c)
	match step:
		"colonial":
			_colonial_face(clip, steps[i], rect.size, _trim)
		"stone":
			_stone_face(clip, steps[i], rect.size, i)
		"boards":
			_board_face(clip, steps[i], rect.size, _trim)
		"timber":
			_timber_face(clip, steps[i], rect.size, _trim)
		"concrete":
			_concrete_face(clip, steps[i], rect.size, confetti)
		_:
			_pattern_face(clip, steps[i], rect.size, _trim, step)


## Casarão: parede colorida, cimalha e portas da cor [param door], com moldura branca.
static func _colonial_face(clip: Callable, wall: Color, size: Vector2, door: Color) -> void:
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
		clip.call(x + 2.0, 9.0, 5.0, 1.0, door)
		clip.call(x + 1.0, 10.0, 7.0, tall, door)
		clip.call(x + 4.0, 10.0, 1.0, tall, door.darkened(0.3))
		clip.call(x + 1.0, 10.0 + tall * 0.45, 7.0, 1.0, door.lightened(0.2))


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


## Tábuas deitadas, com pregos e faixa pintada na cor [param band].
static func _board_face(clip: Callable, wood: Color, size: Vector2, band: Color) -> void:
	var y := 3.0
	var row := 0
	while y < size.y:
		var tone := wood.darkened(0.08 * (row % 3))
		clip.call(0.0, y, size.x, 6.0, tone)
		clip.call(0.0, y, size.x, 1.0, tone.lightened(0.22))
		clip.call(0.0, y + 5.0, size.x, 1.0, wood.darkened(0.5))
		clip.call(20.0 + 37.0 * (row % 2), y, 1.0, 6.0, wood.darkened(0.45))
		y += 6.0
		row += 1
	for x: float in [2.0, size.x - 12.0]:
		clip.call(x, 3.0, 10.0, size.y, band)
		clip.call(x, 3.0, 1.0, size.y, band.lightened(0.3))
		clip.call(x + 9.0, 3.0, 1.0, size.y, band.darkened(0.35))
		for k in 4:
			clip.call(x + 4.0, 6.0 + k * 9.0, 2.0, 2.0, Color("f4efe2"))


## Enxaimel: parede clara com vigas de madeira cruzadas e floreira.
static func _timber_face(clip: Callable, wall: Color, size: Vector2, beam: Color) -> void:
	clip.call(0.0, 0.0, size.x, size.y, wall)
	for x: float in [0.0, 15.0, 30.0, size.x - 34.0, size.x - 19.0, size.x - 4.0]:
		clip.call(x, 3.0, 4.0, size.y, beam)
		clip.call(x, 3.0, 1.0, size.y, beam.lightened(0.25))
	clip.call(0.0, 3.0, size.x, 3.0, beam)
	clip.call(0.0, size.y - 3.0, size.x, 3.0, beam.darkened(0.15))
	var tall := size.y - 9.0
	for k in int(tall):
		var u := k / tall * 11.0
		clip.call(4.0 + u, 6.0 + k, 2.0, 1.0, beam)
		clip.call(size.x - 6.0 - u, 6.0 + k, 2.0, 1.0, beam)
	for k in 5:
		for left: float in [18.0, size.x - 33.0]:
			var c := Color("e8344a") if k % 2 else Color("ffd45a")
			clip.call(left + k * 3.0, 5.0, 3.0, 3.0, Color("2f7a3c"))
			clip.call(left + k * 3.0, 4.0, 2.0, 2.0, c)


## Concreto com pichação colorida.
static func _concrete_face(
	clip: Callable, wall: Color, size: Vector2, colors: Array[Color]
) -> void:
	clip.call(0.0, 0.0, size.x, size.y, wall)
	clip.call(0.0, 3.0, size.x, 1.0, wall.lightened(0.25))
	clip.call(0.0, size.y - 3.0, size.x, 3.0, wall.darkened(0.3))
	for left: float in [4.0, size.x - 32.0]:
		for k in 7:
			var h := PodiumCutscene._hash(int(left) + k * 13)
			var tall := minf(6.0 + h % 9, size.y - 10.0)
			var c := colors[(k + int(left)) % colors.size()]
			clip.call(left + k * 4.0 - 1.0, 6.0 + h % 3, 6.0, tall + 2.0, UiKit.INK)
			clip.call(left + k * 4.0, 7.0 + h % 3, 4.0, tall, c)
			clip.call(left + k * 4.0, 7.0 + h % 3, 2.0, 2.0, c.lightened(0.5))


## Desenho repetido dos dois lados do número, na cor [param ink]: "tiles"
## (azulejo), "marajoara" (gregas), "woven" (capim trançado), "waves"
## (calçadão) ou "wedges" (gomos de sombrinha, com as cores da festa).
func _pattern_face(clip: Callable, wall: Color, size: Vector2, ink: Color, kind: String) -> void:
	clip.call(0.0, 0.0, size.x, size.y, wall)
	const SIDE := 32
	for y in range(4, int(size.y) - 2, 1):
		var run := 0
		var last := Color.TRANSPARENT
		for x in SIDE + 1:
			var c := _pattern_at(kind, x, y - 4, wall, ink) if x < SIDE else Color.TRANSPARENT
			if c != last:
				if last.a > 0.0 and last != wall:
					clip.call(float(x - run), float(y), float(run), 1.0, last)
					clip.call(size.x - x, float(y), float(run), 1.0, last)
				run = 0
				last = c
			run += 1
	for x: float in [float(SIDE), size.x - SIDE - 1.0]:
		clip.call(x, 3.0, 1.0, size.y, ink.darkened(0.2))
	clip.call(0.0, size.y - 2.0, size.x, 2.0, ink.darkened(0.3))


func _pattern_at(kind: String, x: int, y: int, wall: Color, ink: Color) -> Color:
	match kind:
		"tiles":
			var a := absi(x % 8 - 4)
			var b := absi(y % 8 - 4)
			if x % 8 == 0 or y % 8 == 0:
				return wall.darkened(0.2)
			return ink if a + b == 3 or a + b == 0 else (ink.lightened(0.45) if a == b else wall)
		"marajoara":
			const KEY: Array[String] = [
				"########",
				"#......#",
				"#.####.#",
				"#.#..#.#",
				"#.#.##.#",
				"#.#....#",
				"#.######",
				"#......."
			]
			return ink if KEY[y % 8][x % 8] == "#" else wall
		"woven":
			var d := int(Vector2(x % 16 - 7.5, y % 16 - 7.5).length())
			return ink if d % 2 == 0 and d < 8 else wall
		"waves":
			return ink if posmod(y + roundi(sin(x * 0.4) * 2.5), 8) < 4 else wall
	return confetti[posmod((x + y / 3) / 5, confetti.size())]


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
