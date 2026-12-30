class_name BackdropNordeste
extends BackdropRegion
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


func _pair(style: String) -> Array[BackdropCanvas]:
	var out: Array[BackdropCanvas] = []
	match style:
		"cidade_alta":
			out = [_upper_city(), _sea(12, 7, 0)]
		"recife":
			out = [_waterfront(56), _base._harbor(_look, _rng)]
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


# --- Água e praia -------------------------------------------------------------


## Mar até o horizonte, uma ponta de terra e jangadas de vela triangular.
func _open_sea() -> BackdropCanvas:
	var img := _image(30)
	var top := 18
	for x: float in _span(300, 440):
		var u := (x - 370) / 70.0
		var hill := _cut(9.0 * sqrt(1.0 - u * u) * (0.8 + 0.2 * sin(x * 0.3)))
		_fill(img, x, top - hill, _px, hill, _look.tone(Color("5a9a78"), 0.35))
	_water(img, top)
	for i in 6:
		var x := i * 84 + _rng.randi_range(4, 50)
		var y := top + _rng.randi_range(2, 8)
		_raft(img, x, y, _rng.randi_range(8, 14))
	return img


func _raft(img: BackdropCanvas, x: int, y: int, size: int) -> void:
	var sail := _look.tone([Color("f8f4ea"), Color("e8823c"), Color("f2cf4a")][_rng.randi() % 3])
	for i in size:
		_fill(img, x - i / 2, y - size + i, 1 + i / 2, 1, sail)
	_fill(img, x + 1, y - size, 1, size, _look.tone(Color("5a4030")))
	_fill(img, x - size / 2 - 1, y, size, 1, _look.tone(Color("7a4f30")))
	if _detail > 1:
		# Costuras da vela, verga e a sombra da jangada na água.
		for i in range(3, size - 1, 3):
			_fill(img, x - i / 2, y - size + i, 1 + i / 2, _px, sail.darkened(0.14))
		_fill(img, x - size / 2 - 1, y, size, _px, _look.tone(Color("a8754a")))
		_fill(img, x - size / 2, y + 1, size - 2, _px, _look.tone(Color("2a6a80")))


## Areia clara com coqueiros; [param sparse] deixa a cidade aparecer.
func _palm_beach(h: int, sparse: bool) -> BackdropCanvas:
	var img := _image(h)
	var sand := 4
	_fill(img, 0, h - sand, W, sand, _look.tone(Color("efdfb4")))
	_fill(img, 0, h - sand, W, 1, _look.tone(Color("fbf6e6")))
	var x := 0
	while x < W:
		_coconut(img, x, h - 2, _rng.randi_range(h - 9, h - 4))
		x += _rng.randi_range(14, 34) if sparse else _rng.randi_range(5, 20)
	return img


# --- Cidades ------------------------------------------------------------------


## Encosta verde com o casario no alto, o elevador e o farol na ponta.
func _upper_city() -> BackdropCanvas:
	var h := 60
	var img := _image(h)
	var edge := _wave([1, 3, 7])
	var green := _look.tone(Color("4f8f56"), 0.1)
	var dark := _look.tone(Color("356e42"), 0.1)
	for x: float in _span(0, W):
		var fall := 1.0 - smoothstep(330.0, 400.0, x) * (1.0 - smoothstep(470.0, 508.0, x))
		var top := h - _cut((20.0 + 5.0 * _at(edge, x)) * fall) - 6
		for y: float in _span(top, h):
			img.put(x, y, dark if _speck() < 0.28 else green)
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
	if _detail > 1:
		# Frisos da torre, as janelas da passarela e o mirante no alto.
		for column: int in [2, 5]:
			_fill(img, 150 + column, h - 48, _px, 48, shade)
		_fill(img, 149, h - 51, 11, 1, pale)
		_fill(img, 149, h - 50, 11, _px, shade)
		for column in range(161, 184, 3):
			_fill(img, column, h - 43, 2, 1.0 + _px, _look.tone(Color("5a7a8a")))
	for y: float in _span(h - 46, h - 4, 5):
		_pane(img, 153, y, 2, 3)
	# Farol da Barra na ponta de pedra.
	_fill(img, 412, h - 7, 44, 7, _look.tone(Color("8a7a66")))
	_fill(img, 418, h - 12, 32, 5, pale)
	for y: float in _span(h - 36, h - 12):
		var ring := floori((y - h + 36) / 5.0) % 2 == 0
		_fill(img, 430, y, 6, 1, _look.tone(Color("20242c") if ring else Color("f4f4f0")))
	_fill(img, 431, h - 40, 4, 4, _look.glow(Color("ffe9a0")))
	_fill(img, 430, h - 41, 6, 1, _look.tone(Color("20242c")))
	return img


## Ladeira verde coberta de casas coloridas, com duas igrejas no alto.
func _hill_town() -> BackdropCanvas:
	var h := 58
	var img := _image(h)
	var edge := _wave([1, 2, 5])
	for x: float in _span(0, W):
		var top := h - 12 - _cut(_at(edge, x) * 24.0)
		for y: float in _span(top, h):
			var c := LEAF.darkened(0.25) if _speck() < 0.3 else LEAF
			img.put(x, y, _look.tone(c, 0.15))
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
	for left: int in [best, (best + 190) % (W - 30)]:
		_church(img, left, h - 12 - int(_lowest(edge, left, 20) * 24.0) - 21, 24)
	return img


## Telhados de barro e coqueiros logo à frente.
func _roofs() -> BackdropCanvas:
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
func _dunes() -> BackdropCanvas:
	var h := 36
	var img := _image(h)
	for layer in 2:
		var edge := _wave([2, 5, 3] if layer == 0 else [3, 4, 7])
		var haze := 0.3 if layer == 0 else 0.05
		var lit := _look.tone(Color("fbf3dc"), haze)
		var mid := _look.tone(Color("ecdcb4"), haze)
		var dark := _look.tone(Color("cbb184"), haze)
		for x: float in _span(0, W):
			var tall := _cut(8.0 + _at(edge, x) * (26.0 if layer == 0 else 15.0))
			var slope := _at(edge, x + 2) - _at(edge, x - 2)
			for y: float in _span(h - tall, h):
				var d := y - h + tall
				var c := mid
				if slope > 0.004:
					c = lit if d < 12 or _mod(x + y, 2) == 0 else mid
				elif slope < -0.004:
					c = dark if d < 7 or (d < 12 and _mod(x + y, 2) == 0) else mid
				if d == 0:
					c = lit
				img.put(x, y, c)
	return img


## Lagoas entre as dunas e tufos baixos de restinga.
func _lagoons() -> BackdropCanvas:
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
func _cliffs() -> BackdropCanvas:
	var h := 44
	var img := _image(h)
	var edge := _wave([1, 3, 8])
	var gully := _wave([9, 17, 31])
	var strata: Array[Color] = [
		Color("f0c890"), Color("e08a52"), Color("cc5f38"), Color("b84a30"), Color("e2a068")
	]
	for x: float in _span(0, W):
		var tall := _cut(20.0 + _at(edge, x) * 14.0 - _at(gully, x) * 5.0)
		for y: float in _span(h - tall, h):
			var band := int((y + _at(gully, x) * 5.0) / 6.0) % strata.size()
			var c := strata[band]
			if _at(gully, x) < 0.3:
				c = c.darkened(0.25)
			elif _at(gully, x) > 0.72:
				c = c.lightened(0.14)
			if _detail > 1 and (_mod(y + _at(gully, x) * 3.0, 5) == 0 or _speck() < 0.08):
				c = c.darkened(0.12)  # Camadas finas da rocha.
			img.put(x, y, _look.tone(c, 0.05))
		_fill(img, x, h - tall - 2, _px, 2, _look.tone(LEAF, 0.05))
	return img


## Morros de granito isolados, de topo redondo, sobre a planície seca.
func _inselbergs(h: int) -> BackdropCanvas:
	var img := _image(h)
	_fill(img, 0, h - 4, W, 4, _look.tone(Color("a08a5e"), 0.25))
	var x := _rng.randi_range(10, 40)
	while x < W + 20:
		var half := _rng.randi_range(22, 60)
		var tall := _rng.randi_range(h / 3, h - 3)
		var skew := _rng.randf_range(-0.35, 0.35)
		for i: float in _span(-half, half + 1):
			var u := float(i) / half
			var v := pow(maxf(0.0, 1.0 - absf(pow(absf(u), 2.4))), 0.6) * (1.0 + skew * u)
			var top := _cut(tall * minf(v, 1.0))
			for y: float in _span(h - top, h):
				var c := Color("a08470")
				if u < -0.25:
					c = Color("c4a68a")
				elif u > 0.35:
					c = Color("7a6258")
				if _mod(i * 5 + y * 3, 13) == 0 or _mod(i + _cut(sin(y * 0.4) * 2.0), 11) == 0:
					c = c.darkened(0.16)
				_dot(img, x + i, y, _look.tone(c, 0.12))
		x += half + _rng.randi_range(30, 90)
	return img


## Caatinga: moitas cinzentas, galhos secos e mandacarus.
func _caatinga() -> BackdropCanvas:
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
		if _detail > 1:
			_twigs(img, Rect2(x, h - 6, w, 3), c)
		x += w + _rng.randi_range(0, 8)
	return img


## Galhos e folhas miúdas que saem da moita, na definição alta.
func _twigs(img: BackdropCanvas, box: Rect2, c: Color) -> void:
	var lit := _look.tone(c.lightened(0.28))
	var dark := _look.tone(c.darkened(0.3))
	for x: float in _span(box.position.x, box.end.x):
		if _speck() < 0.45:
			_fill(img, x, box.position.y - _px, _px, _px * _grain.randi_range(1, 2), lit)
		_dot(img, x, box.position.y + _grain.randf() * box.size.y, lit if _speck() < 0.4 else dark)


func _mandacaru(img: BackdropCanvas, x: int, bottom: int, tall: int) -> void:
	var c := _look.tone(Color("4a7a48"))
	_fill(img, x, bottom - tall, 1, tall, c)
	_fill(img, x - 2, bottom - tall / 2, 5, 1, c)
	_fill(img, x - 2, bottom - tall + 1, 1, tall / 2, c)
	_fill(img, x + 2, bottom - tall + 2, 1, tall / 2 - 1, c)
	if _detail > 1:
		var rib := c.lightened(0.22)
		_fill(img, x, bottom - tall, _px, tall, rib)
		_fill(img, x - 2, bottom - tall + 1, _px, tall / 2, rib)
		_fill(img, x + 2, bottom - tall + 2, _px, tall / 2 - 1, rib)


## O São Francisco: rio largo, margem verde irrigada e barcos.
func _river() -> BackdropCanvas:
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


## Cerrado de altitude: moitas verdes e pedras claras.
func _cerrado() -> BackdropCanvas:
	var h := 10
	var img := _image(h)
	_fill(img, 0, h - 3, W, 3, _look.tone(Color("7f9a4e")))
	var x := 0
	while x < W:
		var w := _rng.randi_range(4, 12)
		var c := Color("5a8a48") if _rng.randf() < 0.75 else Color("b0a088")
		_fill(img, x + 1, h - 7, w - 2, 1, _look.tone(c.lightened(0.2)))
		_fill(img, x, h - 6, w, 4, _look.tone(c))
		if _detail > 1:
			_twigs(img, Rect2(x, h - 7, w, 4), c)
		x += w + _rng.randi_range(0, 6)
	return img


# --- Mata dos cocais ----------------------------------------------------------


func _low_forest() -> BackdropCanvas:
	var h := 24
	var img := _image(h)
	var edge := _wave([2, 5, 11])
	for x: float in _span(0, W):
		var top := h - 8 - _cut(_at(edge, x) * 12.0)
		for y: float in _span(top, h):
			var c := Color("4f8f5c") if _speck() < 0.75 else Color("3d7448")
			img.put(x, y, _look.tone(c, 0.3))
	return img


## Babaçus: tronco reto e folhas compridas voltadas para o alto.
func _babassu() -> BackdropCanvas:
	var h := 30
	var img := _image(h)
	_fill(img, 0, h - 5, W, 5, _look.tone(Color("3f7f3e")))
	var x := 0
	while x < W:
		var tall := _rng.randi_range(10, 18)
		var leaf := _look.tone(LEAF.lightened(0.05) if _rng.randf() < 0.5 else LEAF.darkened(0.2))
		_fill(img, x, h - 3 - tall, 2, tall, _look.tone(Color("7a6248")))
		if _detail > 1:
			for y: float in _span(h - 3 - tall, h - 3, 2.0 * _px):
				_fill(img, x + _px, y, 2.0 - _px, _px, _look.tone(Color("5e4a36")))
			_plume(img, Vector2(x + 1, h - 3 - tall), leaf)
			x += _rng.randi_range(9, 22)
			continue
		for k in 7:
			var a := -PI * (0.12 + 0.127 * k)
			for i in 9:
				var bend := i * i * 0.05 * absf(cos(a))
				_put(img, x + int(cos(a) * i), h - 3 - tall + int(sin(a) * i + bend), leaf)
		x += _rng.randi_range(9, 22)
	return img


## Folhas compridas do babaçu na definição alta, com os folíolos pendurados.
func _plume(img: BackdropCanvas, c: Vector2, leaf: Color) -> void:
	var dark := leaf.darkened(0.25)
	var lit := leaf.lightened(0.16)
	for k in 8:
		var a := -PI * (0.1 + 0.114 * k)
		for i: float in _span(0, 9.0):
			var at := c + Vector2(cos(a) * i, sin(a) * i + i * i * 0.05 * absf(cos(a)))
			_dot(img, at.x, at.y, lit)
			_dot(img, at.x, at.y + _px, leaf)
			if i > 1.5:
				_dot(img, at.x, at.y + 2.0 * _px, dark if roundi(i * _detail) % 2 else leaf)
