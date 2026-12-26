class_name BackdropNordeste
extends RefCounted
## Fundos das corridas do Nordeste, no mesmo formato de camadas do [Backdrop].
##
## "cidade_alta": encosta de Salvador, com o casario no alto, o elevador e o
## farol, sobre a baía. "recife": torres da orla e a ponte comprida sobre o
## rio. "orla": torres de Fortaleza atrás da praia. "praia": mar aberto com
## velas de jangada e coqueiral. "falesia": paredão vermelho e o mar.
## "dunas": areia clara e lagoas. "serrote": morros de pedra isolados e
## caatinga. "velho_chico": serrotes baixos e o rio São Francisco. "casario":
## ladeira de casas coloridas com igrejas. "cocais": mata de babaçu.
## "chapada": mesas de pedra com paredões.

const STYLES := [
	"cidade_alta",
	"recife",
	"orla",
	"praia",
	"falesia",
	"dunas",
	"serrote",
	"velho_chico",
	"casario",
	"cocais",
	"chapada"
]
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
	var out: Array[Image] = []
	match style:
		"cidade_alta":
			out = [_upper_city(), _sea(12, 7, 0)]
		"recife":
			out = [_waterfront(56), base._harbor(look, rng)]
		"orla":
			out = [_waterfront(50), _palm_beach(16, true)]
		"praia":
			out = [_open_sea(), _palm_beach(18, false)]
		"falesia":
			out = [_cliffs(), _sea(9, 1, 4)]
		"dunas":
			out = [_dunes(), _lagoons()]
		"serrote":
			out = [_inselbergs(42), _caatinga()]
		"velho_chico":
			out = [_inselbergs(36), _river()]
		"casario":
			out = [_hill_town(), _roofs()]
		"cocais":
			out = [_low_forest(), _babassu()]
		_:
			out = [_tablelands(), _cerrado()]
	return out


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


# --- Água e praia -------------------------------------------------------------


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


## Mar até o horizonte, uma ponta de terra e jangadas de vela triangular.
func _open_sea() -> Image:
	var img := _image(30)
	var top := 18
	for x in range(300, 440):
		var u := (x - 370) / 70.0
		var hill := int(9.0 * sqrt(1.0 - u * u) * (0.8 + 0.2 * sin(x * 0.3)))
		_fill(img, x, top - hill, 1, hill, _look.tone(Color("5a9a78"), 0.35))
	_water(img, top)
	for i in 6:
		var x := i * 84 + _rng.randi_range(4, 50)
		var y := top + _rng.randi_range(2, 8)
		_raft(img, x, y, _rng.randi_range(8, 14))
	return img


func _raft(img: Image, x: int, y: int, size: int) -> void:
	var sail := _look.tone([Color("f8f4ea"), Color("e8823c"), Color("f2cf4a")][_rng.randi() % 3])
	for i in size:
		_fill(img, x - i / 2, y - size + i, 1 + i / 2, 1, sail)
	_fill(img, x + 1, y - size, 1, size, _look.tone(Color("5a4030")))
	_fill(img, x - size / 2 - 1, y, size, 1, _look.tone(Color("7a4f30")))


## Areia clara com coqueiros; [param sparse] deixa a cidade aparecer.
func _palm_beach(h: int, sparse: bool) -> Image:
	var img := _image(h)
	var sand := 4
	_fill(img, 0, h - sand, W, sand, _look.tone(Color("efdfb4")))
	_fill(img, 0, h - sand, W, 1, _look.tone(Color("fbf6e6")))
	var x := 0
	while x < W:
		_coconut(img, x, h - 2, _rng.randi_range(h - 9, h - 4))
		x += _rng.randi_range(14, 34) if sparse else _rng.randi_range(5, 20)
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


# --- Cidades ------------------------------------------------------------------


## Encosta verde com o casario no alto, o elevador e o farol na ponta.
func _upper_city() -> Image:
	var h := 60
	var img := _image(h)
	var edge := _wave([1, 3, 7])
	var green := _look.tone(Color("4f8f56"), 0.1)
	var dark := _look.tone(Color("356e42"), 0.1)
	for x in W:
		var fall := 1.0 - smoothstep(330.0, 400.0, x) * (1.0 - smoothstep(470.0, 508.0, x))
		var top := h - int((20.0 + 5.0 * edge[x]) * fall) - 6
		for y in range(top, h):
			img.set_pixel(x, y, dark if _rng.randf() < 0.28 else green)
	var x := 4
	while x < 326:
		var w := _rng.randi_range(8, 14)
		var tall := _rng.randi_range(9, 16)
		_house(img, x, h - 25 - tall, w, tall + 6, HOUSES[_rng.randi() % HOUSES.size()], 0.08)
		x += w
	_church(img, 60, h - 58, 34)
	_church(img, 262, h - 56, 32)
	# Cidade Baixa: armazéns no pé da encosta.
	x = 2
	while x < 350:
		var w := _rng.randi_range(12, 22)
		_house(img, x, h - _rng.randi_range(8, 12), w, 14, HOUSES[_rng.randi() % 4], 0.0)
		x += w + _rng.randi_range(0, 8)
	# Elevador: torre clara, passarela até a encosta.
	var pale := _look.tone(Color("f0e8d4"))
	var shade := _look.tone(Color("b8ae98"))
	_fill(img, 150, h - 50, 9, 50, pale)
	_fill(img, 157, h - 50, 2, 50, shade)
	_fill(img, 159, h - 44, 26, 4, pale)
	_fill(img, 159, h - 40, 26, 1, shade)
	for y in range(h - 46, h - 4, 5):
		_fill(img, 153, y, 2, 3, _window())
	# Farol da Barra na ponta de pedra.
	_fill(img, 412, h - 7, 44, 7, _look.tone(Color("8a7a66")))
	_fill(img, 418, h - 12, 32, 5, pale)
	for y in range(h - 36, h - 12):
		var ring := (y - h + 36) / 5 % 2 == 0
		_fill(img, 430, y, 6, 1, _look.tone(Color("20242c") if ring else Color("f4f4f0")))
	_fill(img, 431, h - 40, 4, 4, _look.glow(Color("ffe9a0")))
	_fill(img, 430, h - 41, 6, 1, _look.tone(Color("20242c")))
	return img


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


## Ladeira verde coberta de casas coloridas, com duas igrejas no alto.
func _hill_town() -> Image:
	var h := 54
	var img := _image(h)
	var edge := _wave([1, 2, 5])
	for x in W:
		var top := h - 12 - int(edge[x] * 24.0)
		for y in range(top, h):
			var c := LEAF.darkened(0.25) if _rng.randf() < 0.3 else LEAF
			img.set_pixel(x, y, _look.tone(c, 0.15))
	for row in 3:
		var x := _rng.randi_range(0, 6)
		while x < W - 12:
			var w := _rng.randi_range(8, 13)
			var ground := h - int((12.0 + edge[x] * 24.0) * (1.0 - row * 0.36)) + 4
			var tall := _rng.randi_range(6, 9)
			var wall := HOUSES[_rng.randi() % HOUSES.size()]
			_house(img, x, ground - tall, w, tall, wall, 0.16 - row * 0.07)
			x += w + (_rng.randi_range(4, 16) if row < 2 else _rng.randi_range(0, 5))
	var best := 0
	for x in range(20, W - 40):
		if edge[x] > edge[best]:
			best = x
	_church(img, best, 0, 24)
	_church(img, (best + 190) % (W - 30), h - 44, 24)
	return img


## Telhados de barro e coqueiros logo à frente.
func _roofs() -> Image:
	var h := 16
	var img := _image(h)
	var x := 0
	while x < W:
		var w := _rng.randi_range(14, 24)
		var tall := _rng.randi_range(5, 8)
		_house(img, x, h - tall, w, tall, HOUSES[_rng.randi() % HOUSES.size()], 0.0)
		if _rng.randf() < 0.4:
			_coconut(img, x + w + 3, h - 1, h - 4)
			x += 7
		x += w
	return img


# --- Areia e pedra ------------------------------------------------------------


## Dunas claras: face iluminada à esquerda e crista marcada.
func _dunes() -> Image:
	var h := 36
	var img := _image(h)
	for layer in 2:
		var edge := _wave([2, 5, 3] if layer == 0 else [3, 4, 7])
		var haze := 0.3 if layer == 0 else 0.05
		var lit := _look.tone(Color("fbf3dc"), haze)
		var mid := _look.tone(Color("ecdcb4"), haze)
		var dark := _look.tone(Color("cbb184"), haze)
		for x in W:
			var tall := int(8.0 + edge[x] * (26.0 if layer == 0 else 15.0))
			var slope := edge[(x + 2) % W] - edge[posmod(x - 2, W)]
			for y in range(h - tall, h):
				var d := y - h + tall
				var c := mid
				if slope > 0.004:
					c = lit if d < 12 or (x + y) % 2 == 0 else mid
				elif slope < -0.004:
					c = dark if d < 7 or (d < 12 and (x + y) % 2 == 0) else mid
				if d == 0:
					c = lit
				img.set_pixel(x, y, c)
	return img


## Lagoas entre as dunas e tufos baixos de restinga.
func _lagoons() -> Image:
	var h := 9
	var img := _image(h)
	_fill(img, 0, 3, W, h - 3, _look.tone(Color("f1e4c0")))
	var x := 6
	while x < W - 40:
		var w := _rng.randi_range(34, 90)
		_fill(img, x + 4, 4, w - 8, 1, _look.tone(Color("5fd0cc")))
		_fill(img, x, 5, w, 2, _look.tone(Color("2fa9bc")))
		_fill(img, x + 6, 7, w - 12, 1, _look.tone(Color("5fd0cc")))
		x += w + _rng.randi_range(14, 40)
	for i in 34:
		var bx := _rng.randi() % W
		_fill(img, bx, 1, _rng.randi_range(3, 8), 2, _look.tone(LEAF.darkened(0.1)))
	return img


## Falésia vermelha em camadas, com ravinas e mato no alto.
func _cliffs() -> Image:
	var h := 44
	var img := _image(h)
	var edge := _wave([1, 3, 8])
	var gully := _wave([9, 17, 31])
	var strata: Array[Color] = [
		Color("f0c890"), Color("e08a52"), Color("cc5f38"), Color("b84a30"), Color("e2a068")
	]
	for x in W:
		var tall := int(20.0 + edge[x] * 14.0 - gully[x] * 5.0)
		for y in range(h - tall, h):
			var band := int((y + gully[x] * 5.0) / 6.0) % strata.size()
			var c := strata[band]
			if gully[x] < 0.3:
				c = c.darkened(0.25)
			elif gully[x] > 0.72:
				c = c.lightened(0.14)
			img.set_pixel(x, y, _look.tone(c, 0.05))
		_fill(img, x, h - tall - 2, 1, 2, _look.tone(LEAF, 0.05))
	return img


## Morros de granito isolados, de topo redondo, sobre a planície seca.
func _inselbergs(h: int) -> Image:
	var img := _image(h)
	_fill(img, 0, h - 4, W, 4, _look.tone(Color("a08a5e"), 0.25))
	var x := _rng.randi_range(10, 40)
	while x < W + 20:
		var half := _rng.randi_range(22, 60)
		var tall := _rng.randi_range(h / 3, h - 3)
		var skew := _rng.randf_range(-0.35, 0.35)
		for i in range(-half, half + 1):
			var u := float(i) / half
			var v := pow(maxf(0.0, 1.0 - absf(pow(absf(u), 2.4))), 0.6) * (1.0 + skew * u)
			var top := int(tall * minf(v, 1.0))
			for y in range(h - top, h):
				var c := Color("a08470")
				if u < -0.25:
					c = Color("c4a68a")
				elif u > 0.35:
					c = Color("7a6258")
				if (i * 5 + y * 3) % 13 == 0 or (i + int(sin(y * 0.4) * 2.0)) % 11 == 0:
					c = c.darkened(0.16)
				_put(img, x + i, y, _look.tone(c, 0.12))
		x += half + _rng.randi_range(30, 90)
	return img


## Caatinga: moitas cinzentas, galhos secos e mandacarus.
func _caatinga() -> Image:
	var h := 14
	var img := _image(h)
	_fill(img, 0, h - 3, W, 3, _look.tone(Color("9a7a4c")))
	var x := 0
	while x < W:
		var kind := _rng.randf()
		if kind < 0.16:
			_mandacaru(img, x + 3, h - 2, _rng.randi_range(7, 11))
			x += 9
			continue
		var w := _rng.randi_range(4, 11)
		var c := Color("8d8468") if kind < 0.6 else Color("6f7d48")
		_fill(img, x + 1, h - 6, w - 2, 1, _look.tone(c.lightened(0.15)))
		_fill(img, x, h - 5, w, 2, _look.tone(c))
		_fill(img, x + w / 2, h - 3, 1, 2, _look.tone(Color("4a3a2a")))
		x += w + _rng.randi_range(0, 8)
	return img


func _mandacaru(img: Image, x: int, bottom: int, tall: int) -> void:
	var c := _look.tone(Color("4a7a48"))
	_fill(img, x, bottom - tall, 1, tall, c)
	_fill(img, x - 2, bottom - tall / 2, 5, 1, c)
	_fill(img, x - 2, bottom - tall + 1, 1, tall / 2, c)
	_fill(img, x + 2, bottom - tall + 2, 1, tall / 2 - 1, c)


## O São Francisco: rio largo, margem verde irrigada e barcos.
func _river() -> Image:
	var img := _image(20)
	_fill(img, 0, 5, W, 3, _look.tone(Color("5c9a48")))
	for i in 90:
		var x := _rng.randi() % W
		_fill(img, x, _rng.randi_range(2, 5), _rng.randi_range(2, 7), 3, _look.tone(LEAF))
	_water(img, 8)
	for i in 3:
		_base._boat(img, _look, _rng, i * 170 + _rng.randi_range(10, 90), 13)
	_fill(img, 0, 17, W, 3, _look.tone(Color("b08a54")))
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


## Cerrado de altitude: moitas verdes e pedras claras.
func _cerrado() -> Image:
	var h := 10
	var img := _image(h)
	_fill(img, 0, h - 3, W, 3, _look.tone(Color("7f9a4e")))
	var x := 0
	while x < W:
		var w := _rng.randi_range(4, 12)
		var c := Color("5a8a48") if _rng.randf() < 0.75 else Color("b0a088")
		_fill(img, x + 1, h - 7, w - 2, 1, _look.tone(c.lightened(0.2)))
		_fill(img, x, h - 6, w, 4, _look.tone(c))
		x += w + _rng.randi_range(0, 6)
	return img


# --- Mata dos cocais ----------------------------------------------------------


func _low_forest() -> Image:
	var h := 24
	var img := _image(h)
	var edge := _wave([2, 5, 11])
	for x in W:
		var top := h - 8 - int(edge[x] * 12.0)
		for y in range(top, h):
			var c := Color("4f8f5c") if _rng.randf() < 0.75 else Color("3d7448")
			img.set_pixel(x, y, _look.tone(c, 0.3))
	return img


## Babaçus: tronco reto e folhas compridas voltadas para o alto.
func _babassu() -> Image:
	var h := 30
	var img := _image(h)
	_fill(img, 0, h - 5, W, 5, _look.tone(Color("3f7f3e")))
	var x := 0
	while x < W:
		var tall := _rng.randi_range(10, 18)
		var leaf := _look.tone(LEAF.lightened(0.05) if _rng.randf() < 0.5 else LEAF.darkened(0.2))
		_fill(img, x, h - 3 - tall, 2, tall, _look.tone(Color("7a6248")))
		for k in 7:
			var a := -PI * (0.12 + 0.127 * k)
			for i in 9:
				var bend := i * i * 0.05 * absf(cos(a))
				_put(img, x + int(cos(a) * i), h - 3 - tall + int(sin(a) * i + bend), leaf)
		x += _rng.randi_range(9, 22)
	return img
