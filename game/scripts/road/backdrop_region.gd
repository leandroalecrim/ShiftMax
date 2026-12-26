class_name BackdropRegion
extends RefCounted
## Base dos fundos por região do Brasil: água, vegetação, casario, torres e
## mesas de pedra que mais de uma região usa. Cada região herda e monta os seus
## estilos em [method _pair].

const W := Backdrop.TILE_W
const HOUSES: Array[Color] = [
	Color("e8b04a"),
	Color("d8685a"),
	Color("5a9fc4"),
	Color("e6dcc6"),
	Color("7db07a"),
	Color("d98aa0"),
	Color("c98a4e")
]
const TOWERS: Array[Color] = [
	Color("eef0f0"), Color("d8dde0"), Color("c4ccd2"), Color("e6dcc8"), Color("a9bcc8")
]
const ROOF := Color("a8512f")
const LEAF := Color("3f8a44")
const JUNGLE := Color("2f7a42")
const WOOD := Color("7a5234")

var _look: Backdrop._HarborLook
var _rng: RandomNumberGenerator
var _base: Backdrop


## Camadas [distante, próxima] do fundo [param style].
func layers(
	style: String, base: Backdrop, look: Backdrop._HarborLook, rng: RandomNumberGenerator
) -> Array[Image]:
	_base = base
	_look = look
	_rng = rng
	return _pair(style)


## As duas camadas do estilo; cada região define as suas.
func _pair(_style: String) -> Array[Image]:
	return []


func _image(h: int) -> Image:
	return Image.create(W, h, false, Image.FORMAT_RGBA8)


func _fill(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	Backdrop._fill(img, x, y, w, h, c)


func _put(img: Image, x: int, y: int, c: Color) -> void:
	Backdrop._put(img, x, y, c)


## Contorno repetível: soma de senoides, de 0 a 1.
func _wave(periods: Array) -> PackedFloat32Array:
	var phases: Array[float] = []
	for p in periods:
		phases.append(_rng.randf() * TAU)
	var out := PackedFloat32Array()
	var lo := 1e9
	var hi := -1e9
	for x in W:
		var v := 0.0
		for i in periods.size():
			v += sin(TAU * periods[i] * x / W + phases[i]) / (i + 1.0)
		out.append(v)
		lo = minf(lo, v)
		hi = maxf(hi, v)
	for x in W:
		out[x] = (out[x] - lo) / (hi - lo)
	return out


func _water(img: Image, top: int) -> void:
	var h := img.get_height()
	var deep := _look.tone(Color("1f8fb8"), 0.05)
	var light := _look.tone(Color("5cc8cc"), 0.05)
	for y in range(top, h):
		var t := float(y - top) / maxf(h - top - 1, 1)
		for x in W:
			var threshold: float = (Backdrop.BAYER[(y % 4) * 4 + (x % 4)] + 0.5) / 16.0
			img.set_pixel(x, y, light if t > threshold else deep)
	var foam := _look.tone(Color("f2fafa"), 0.05)
	for i in 70:
		_fill(
			img, _rng.randi() % W, _rng.randi_range(top + 1, h - 1), _rng.randi_range(2, 6), 1, foam
		)
	if _look.night > 0.3:
		var glint := _look.glow(Backdrop.WINDOW_LIT).lerp(deep, 0.45)
		for i in 40:
			_fill(img, _rng.randi() % W, _rng.randi_range(top + 1, h - 1), 2, 1, glint)


## Faixa de mar com [param boats] barcos e [param sand] linhas de areia.
func _sea(water: int, boats: int, sand: int) -> Image:
	var img := _image(water + 10 + sand)
	_water(img, 10)
	for i in boats:
		_base._boat(img, _look, _rng, i * W / boats + _rng.randi_range(0, 50), 14)
	if sand > 0:
		_fill(img, 0, 10 + water, W, sand, _look.tone(Color("ecd9a8")))
		_fill(img, 0, 10 + water, W, 1, _look.tone(Color("fbf4e2")))
	return img


func _coconut(img: Image, x: int, bottom: int, tall: int) -> void:
	var trunk := _look.tone(Color("6e5238"))
	var leaf := _look.tone(LEAF)
	var dark := _look.tone(LEAF.darkened(0.3))
	var lean := _rng.randi_range(-2, 2)
	for i in tall:
		_put(img, x + lean * i / tall, bottom - i, trunk)
	var tx := x + lean
	var ty := bottom - tall
	_fill(img, tx - 3, ty, 7, 1, leaf)
	_fill(img, tx - 1, ty - 1, 3, 1, leaf)
	for side in [-1, 1]:
		_put(img, tx + side * 4, ty + 1, dark)
		_put(img, tx + side * 2, ty + 1, dark)
		_put(img, tx + side * 3, ty - 1, leaf)


func _window() -> Color:
	if _rng.randf() < 0.1 + 0.6 * _look.night:
		return _look.glow(Backdrop.WINDOW_LIT)
	return _look.tone(Color("4a4238"))


## Sobrado com telhado de barro e duas fileiras de janelas.
func _house(img: Image, x: int, y: int, w: int, h: int, wall: Color, haze: float) -> void:
	_fill(img, x, y, w, h, _look.tone(wall, haze))
	_fill(img, x, y, 1, h, _look.tone(wall.lightened(0.3), haze))
	_fill(img, x + w - 1, y, 1, h, _look.tone(wall.darkened(0.35), haze))
	_fill(img, x, y - 2, w, 1, _look.tone(ROOF.lightened(0.15), haze))
	_fill(img, x, y - 1, w, 1, _look.tone(ROOF, haze))
	for yy in range(y + 2, y + h - 2, 5):
		for xx in range(x + 2, x + w - 2, 3):
			_fill(img, xx, yy, 1, 2, _window())


## Igreja de duas torres, com [param tall] de altura.
func _church(img: Image, x: int, y: int, tall: int) -> void:
	var white := _look.tone(Color("f6f0e2"))
	var trim := _look.tone(Color("c9b48a"))
	_fill(img, x + 4, y + 8, 12, tall - 8, white)
	for side in [0, 15]:
		_fill(img, x + side, y + 4, 5, tall - 4, white)
		_fill(img, x + side + 4, y + 4, 1, tall - 4, trim)
		_fill(img, x + side + 1, y + 1, 3, 3, trim)
		_put(img, x + side + 2, y, trim)
		_fill(img, x + side + 2, y + 7, 1, 3, _window())
	_fill(img, x + 5, y + 7, 10, 1, trim)
	_fill(img, x + 8, y + 5, 4, 2, white)
	_fill(img, x + 9, y + tall - 7, 3, 7, _look.tone(Color("5a4030")))


## Paredão de torres claras e finas da orla.
func _waterfront(h: int) -> Image:
	var img := _image(h)
	for row in 2:
		var x := _rng.randi_range(0, 3)
		while x < W - 4:
			var w := _rng.randi_range(6, 12)
			var middle := absf(fposmod(x, 256.0) - 128.0) / 128.0
			var top := int(_rng.randi_range(2, 16) + 14.0 * middle) + row * 10
			var haze := 0.3 if row == 0 else 0.08
			var tone := TOWERS[_rng.randi() % TOWERS.size()]
			_base._building(img, _look, _rng, x, top, w, h, tone, haze, row == 1)
			x += w + (_rng.randi_range(0, 2) if row == 0 else _rng.randi_range(1, 9))
	return img


## Mesas de pedra: topo plano, paredão curto e saia verde que se abre.
func _tablelands() -> Image:
	var img := _image(62)
	var x := _rng.randi_range(0, 20)
	while x < W - 60:
		_mesa(img, x, _rng.randi_range(60, 120), _rng.randi_range(40, 58), 0.4)
		x += _rng.randi_range(130, 190)
	x = _rng.randi_range(40, 80)
	while x < W - 40:
		_mesa(img, x, _rng.randi_range(30, 74), _rng.randi_range(28, 46), 0.08)
		x += _rng.randi_range(130, 200)
	return img


func _mesa(img: Image, x: int, w: int, tall: int, haze: float) -> void:
	var h := img.get_height()
	var foot := int(tall * 0.62)  # Altura em que o paredão encontra a saia.
	var spread := int(foot * 1.5)
	var crack := 0
	var rock := Color("c9825a")
	for i in range(-spread, w + spread):
		var out := maxi(maxi(-i, i - w + 1), 0)
		var wall := out == 0
		var top := tall if wall else int(foot * pow(1.0 - float(out) / spread, 1.5))
		var rough := int(1.4 * sin(i * 0.23 + x) + 0.8 * sin(i * 0.61))
		if wall and i >= crack:
			# Colunas de pedra de largura e tom irregulares.
			crack = i + _rng.randi_range(2, 7)
			rock = Color("c9825a").lerp(Color("9c5a3c"), _rng.randf())
		for y in range(h - top + (rough if wall else 0), h):
			var up := h - y
			var c := Color("7aa05c") if (i + y) % 5 > 0 else Color("6a9050")
			if wall and up > foot + rough:
				c = rock.lightened(0.12) if up > (foot + tall) / 2 else rock
				if up > tall - 3:
					c = Color("86a85c")
			elif _rng.randf() < 0.14:
				c = Color("4f7a44")
			if i > w * 0.7:
				c = c.darkened(0.2)
			_put(img, x + i, y, _look.tone(c, haze))


# --- Relevo e mata ------------------------------------------------------------


## Linha de serra: [param edge] é o contorno (0 a 1) somado a [param low].
func _ridge(
	img: Image, edge: PackedFloat32Array, low: int, tall: int, c: Color, haze: float
) -> void:
	var h := img.get_height()
	var body := _look.tone(c, haze)
	var lit := _look.tone(c.lightened(0.14), haze)
	var dark := _look.tone(c.darkened(0.2), haze)
	for x in W:
		var top := h - low - int(edge[x] * tall)
		var slope := edge[(x + 3) % W] - edge[posmod(x - 3, W)]
		for y in range(maxi(top, 0), h):
			var d := y - top
			var tone := body
			if slope > 0.01 and (d < 6 or (x + y) % 3 == 0):
				tone = lit
			elif slope < -0.01 and (d < 6 or (x + y) % 2 == 0):
				tone = dark
			img.set_pixel(x, y, tone)


## Copa redonda, clara no alto à esquerda.
func _crown(img: Image, cx: int, cy: int, r: int, c: Color, haze: float) -> void:
	var body := _look.tone(c, haze)
	var lit := _look.tone(c.lightened(0.18), haze)
	var dark := _look.tone(c.darkened(0.28), haze)
	for y in range(-r, r + 1):
		var half := int(sqrt(float(r * r - y * y)) * 1.25)
		for x in range(-half, half + 1):
			var tone := body
			if x + y * 2 < -r and (x + y) % 2 == 0:
				tone = lit
			elif x + y > r / 2:
				tone = dark
			_put(img, cx + x, cy + y, tone)


## Mata fechada até a base: copas de [param low] a [param high] pixels.
func _canopy(img: Image, low: int, high: int, c: Color, haze: float) -> void:
	var h := img.get_height()
	_fill(img, 0, h - low + 2, W, low, _look.tone(c.darkened(0.2), haze))
	for row in 2:
		var x := _rng.randi_range(-3, 3)
		while x < W + 3:
			var r := _rng.randi_range(3, 5)
			var top := _rng.randi_range(low, high) if row == 0 else _rng.randi_range(low / 2, low)
			var tone := c.lerp(Color("8aa84a"), _rng.randf() * 0.25).darkened(_rng.randf() * 0.15)
			_fill(
				img, x - r + 1, h - top + r, r * 2 - 1, top - r, _look.tone(c.darkened(0.2), haze)
			)
			_crown(img, x, h - top + r, r, tone, haze)
			x += _rng.randi_range(4, 8)


func _woods(h: int, haze: float) -> Image:
	var img := _image(h)
	_canopy(img, h / 2, h - 2, JUNGLE, haze)
	return img


func _range(h: int, c: Color) -> Image:
	var img := _image(h)
	_ridge(img, _wave([1, 2, 5]), h / 3, h * 2 / 3 - 1, c, 0.35)
	_ridge(img, _wave([2, 3, 7]), 6, h / 2, c.darkened(0.1), 0.12)
	return img


## Faixa de copas baixas que termina em [param bottom].
func _canopy_strip(img: Image, bottom: int, tall: int) -> void:
	var x := 0
	while x < W:
		var r := _rng.randi_range(2, 3)
		_crown(img, x, bottom - _rng.randi_range(2, tall - r), r, JUNGLE, 0.08)
		x += _rng.randi_range(3, 6)


func _flow(img: Image, top: int, tall: int, c: Color) -> void:
	_fill(img, 0, top, W, tall, _look.tone(c, 0.05))
	for i in 80:
		var tone := c.lightened(0.3) if _rng.randf() < 0.6 else c.darkened(0.15)
		var y := _rng.randi_range(top, top + tall - 1)
		_fill(img, _rng.randi() % W, y, _rng.randi_range(3, 9), 1, _look.tone(tone, 0.05))


## Barco regional: casco comprido e dois andares abertos com redes.
func _riverboat(img: Image, x: int, y: int) -> void:
	var white := _look.tone(Color("f4f4ee"))
	var trim := _look.tone([Color("2f62c8"), Color("2a8a5a"), Color("d8323a")][_rng.randi() % 3])
	_fill(img, x, y, 26, 2, white)
	_fill(img, x + 2, y + 2, 22, 1, trim)
	for deck in 2:
		var top := y - 4 - deck * 4
		_fill(img, x + 2 + deck * 2, top, 22 - deck * 5, 1, white)
		_fill(img, x + 3 + deck * 2, top + 1, 20 - deck * 5, 3, _look.tone(Color("4a5a66")))
		for i in range(3 + deck * 2, 22 - deck * 3, 4):
			_fill(img, x + i, top + 1, 1, 3, white)
			_put(img, x + i + 1, top + 2, _window())
	_fill(img, x + 1, y - 1, 24, 1, trim)


## Buriti: palmeira de copa redonda em leque.
func _buriti(img: Image, x: int, bottom: int, tall: int) -> void:
	_fill(img, x, bottom - tall, 2, tall, _look.tone(Color("8a765a")))
	var leaf := _look.tone(LEAF)
	for k in 9:
		var a := TAU * k / 9.0
		for i in 6:
			_put(img, x + int(cos(a) * i), bottom - tall + int(sin(a) * i * 0.8), leaf)


func _canopy_low(img: Image, tall: int) -> void:
	var h := img.get_height()
	_fill(img, 0, h - 5, W, 5, _look.tone(Color("7f9a4e")))
	for i in 60:
		var r := _rng.randi_range(2, 4)
		_crown(img, _rng.randi() % W, h - _rng.randi_range(3, tall), r, Color("5a8a48"), 0.06)


func _canopy_edge(img: Image, tall: int) -> void:
	var h := img.get_height()
	for x in range(0, W, 5):
		_crown(img, x, h - _rng.randi_range(1, tall - 3), 3, LEAF, 0.1)


# --- Serra do Sul e da Mantiqueira ---------------------------------------------


## Araucária: tronco reto e copa em taça, com galhos voltados para cima.
func _araucaria(img: Image, x: int, bottom: int, tall: int) -> void:
	_fill(img, x, bottom - tall, 1, tall, _look.tone(Color("6a4e3a")))
	_fill(img, x + 1, bottom - tall + 4, 1, tall - 4, _look.tone(Color("4a3628")))
	var leaf := Color("2f6a48")
	for tier in 3:
		var half := 8 - tier * 2
		var y := bottom - tall + (2 - tier) * 4 + 2
		for i in range(-half, half + 1):
			var lift := i * i / 14
			var c := leaf.lightened(0.14) if i < 0 else leaf
			_fill(img, x + i, y - lift, 1, 2, _look.tone(c))
		_fill(img, x - half - 1, y - half * half / 14 - 1, 2, 2, _look.tone(leaf.darkened(0.15)))
		_fill(img, x + half, y - half * half / 14 - 1, 2, 2, _look.tone(leaf.darkened(0.25)))


## Chalé de enxaimel, de telhado muito inclinado.
func _chalet(img: Image, x: int, bottom: int) -> void:
	var beam := _look.tone(Color("5a3a28"))
	var wall := _look.tone(Color("f2e8d2"))
	_fill(img, x + 3, bottom - 11, 18, 11, wall)
	for i in 13:
		_fill(img, x + i, bottom - 10 - i, 24 - i * 2, 1, wall if i > 1 else beam)
		_fill(img, x + i - 1, bottom - 10 - i, 2, 1, _look.tone(Color("a8482f")))
		_fill(img, x + 23 - i, bottom - 10 - i, 2, 1, _look.tone(Color("7a3424")))
	for px: int in [3, 11, 20]:
		_fill(img, x + px, bottom - 11, 1, 11, beam)
	_fill(img, x + 7, bottom - 15, 10, 1, beam)
	_fill(img, x + 6, bottom - 8, 3, 4, _window())
	_fill(img, x + 14, bottom - 8, 3, 4, _window())
	_fill(img, x + 10, bottom - 19, 3, 3, _window())
