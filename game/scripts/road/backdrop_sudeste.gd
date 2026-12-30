class_name BackdropSudeste
extends BackdropRegion
## Fundos das corridas do Sudeste (Minas Gerais, Rio de Janeiro e São Paulo).
##
## "canions": paredões de Capitólio sobre a água verde, com lanchas.
## "diamantina": serra de pedra e o passadiço azul. "ouro_preto": o pico do
## Itacolomi e igrejas nas ladeiras. "pampulha": abóbadas da igreja na lagoa e
## as torres de Belo Horizonte. "arraial": ilhas e mar turquesa. "paraty": a
## serra, o casario e os barcos coloridos. "petropolis": Dedo de Deus, catedral
## e o Palácio de Cristal. "rio": Pão de Açúcar, Corcovado e a orla.
## "mantiqueira": Pedra do Baú e chalés entre araucárias. "maria_fumaca":
## cafezal e o trem a vapor de Campinas. "porto": guindastes e navios de
## Santos. "paulista": torres com antenas, a ponte estaiada e o museu.

const STYLES := [
	"canions",
	"diamantina",
	"ouro_preto",
	"pampulha",
	"arraial",
	"paraty",
	"petropolis",
	"rio",
	"mantiqueira",
	"maria_fumaca",
	"porto",
	"paulista"
]
const GRANITE := Color("8a8078")
const SERRA := Color("4a7f5c")


func _pair(style: String) -> Array[BackdropCanvas]:
	var out: Array[BackdropCanvas] = []
	match style:
		"canions":
			out = [_canyon_walls(), _green_lake()]
		"diamantina":
			out = [_crystal_range(), _skywalk_town()]
		"ouro_preto":
			out = [_itacolomi(), _baroque_slopes()]
		"pampulha":
			out = [_waterfront(54), _vaulted_church()]
		"arraial":
			out = [_cape_islands(), _white_beach()]
		"paraty":
			out = [_range(56, SERRA), _bay_town()]
		"petropolis":
			out = [_organ_peaks(), _imperial_city()]
		"rio":
			out = [_sugarloaf(), _long_beach()]
		"mantiqueira":
			out = [_bau_rock(), _chalets()]
		"maria_fumaca":
			out = [_coffee_hills(), _steam_train()]
		"porto":
			out = [_waterfront(46), _harbor_cranes()]
		_:
			out = [_avenue_towers(), _cable_bridge()]
	return out


# --- Minas Gerais -------------------------------------------------------------


## Paredões de quartzito em lâminas, com fendas e quedas finas.
func _canyon_walls() -> BackdropCanvas:
	var h := 58
	var img := _image(h)
	var edge := _wave([1, 2, 5])
	var cut := _wave([4, 9, 15])
	for x: float in _span(0, W):
		var tall := _cut(30.0 + _at(edge, x) * 22.0)
		if _at(cut, x) < 0.2:
			tall = _cut(tall * 0.62)
		for y: float in _span(h - tall, h):
			var shift := _at(edge, x) * 9.0
			var layer := floori((y + (shift if _detail > 1 else float(int(shift)))) / 3.0)
			var c := Color("d0a878") if layer % 3 == 0 else Color("b88a5e")
			if layer % 5 == 0:
				c = Color("9a6e4c")
			if _at(cut, x) < 0.24:
				c = c.darkened(0.34)
			elif _at(cut, x) > 0.75:
				c = c.lightened(0.14)
			if (floori(x) * 7 + layer * 13) % 17 == 0:
				c = c.darkened(0.2)
			elif _detail > 1 and _mod(y + _at(edge, x) * 9.0, 3) == 0:
				c = c.darkened(0.1)  # Lâminas finas do quartzito.
			_dot(img, x, y, _look.tone(c, 0.1))
		_fill(img, x, h - tall - 2, _px, 3, _look.tone(Color("5f8f48"), 0.1))
	for x: int in [70, 236, 372]:
		var top := h - int(30.0 + edge[x] * 22.0) * (62 if cut[x] < 0.2 else 100) / 100
		for y: float in _span(top, h):
			_fill(img, x, y, 3 + floori((y - top) / 16.0), _px, _look.tone(Color("f2fafa"), 0.05))
	return img


## Represa verde com lanchas e o rastro delas.
func _green_lake() -> BackdropCanvas:
	var h := 15
	var img := _image(h)
	_fill(img, 0, 2, W, h - 2, _look.tone(Color("2f9a7c")))
	_fill(img, 0, 2, W, 1, _look.tone(Color("8ae0c0")))
	for i in 90:
		var c := Color("6ad0ac") if _rng.randf() < 0.65 else Color("1f7a64")
		var y := _rng.randi_range(3, h - 1)
		Backdrop.draw_wave(img, _rng.randi() % W, y, _rng.randi_range(3, 10), _look.tone(c))
	for i in 5:
		var x := i * 102 + _rng.randi_range(0, 60)
		var y := _rng.randi_range(6, 11)
		_fill(img, x, y, 13, 2, _look.tone(Color("f6f6f2")))
		_fill(img, x + 13, y, 2, 1, _look.tone(Color("f6f6f2")))
		_fill(img, x + 5, y - 2, 4, 2, _look.tone(Color("4a90b0")))
		_fill(img, x - 14, y + 1, 14, 1, _look.tone(Color("d8f4ea")))
	return img


## Serra dos Cristais: crista de pedra clara, partida em blocos.
func _crystal_range() -> BackdropCanvas:
	var h := 52
	var img := _image(h)
	_ridge(img, _wave([1, 2, 4]), 16, 26, Color("8a9a90"), 0.45)
	var edge := _wave([2, 5, 9])
	var chunk := _wave([23, 37, 61])
	for x: float in _span(0, W):
		var tall := _cut(16.0 + _at(edge, x) * 20.0 + _at(chunk, x) * 5.0)
		for y: float in _span(h - tall, h):
			var d := y - h + tall
			var c := Color("b8b0a0") if _at(chunk, x) > 0.5 else Color("948a7c")
			if d > 8 + _cut(_at(chunk, x + d) * 9.0):
				c = Color("7f9a56") if _mod(x + y, 3) > 0 else Color("6a8748")
			elif d < 2:
				c = Color("d8d2c2")
			_dot(img, x, y, _look.tone(c, 0.14))
	return img


## Casas brancas e o passadiço azul de madeira entre dois sobrados.
func _skywalk_town() -> BackdropCanvas:
	var h := 34
	var img := _image(h)
	_canopy_low(img, 9)
	var x := 0
	while x < W:
		var w := _rng.randi_range(14, 22)
		_townhouse(img, x, h - _rng.randi_range(10, 15), w)
		x += w + (0 if _rng.randf() < 0.7 else _rng.randi_range(4, 12))
	for left in [80, 336]:
		var blue := _look.tone(Color("3a78b8"))
		_townhouse(img, left, h - 25, 28)
		_townhouse(img, left + 48, h - 25, 28)
		_fill(img, left + 28, h - 22, 20, 9, blue)
		_fill(img, left + 27, h - 24, 22, 2, _look.tone(ROOF))
		_fill(img, left + 28, h - 14, 20, 1, _look.tone(Color("244e80")))
		for px in range(30, 47, 5):
			_pane(img, left + px, h - 20, 3, 4)
	return img


## Sobrado branco de janelas coloridas e telha de barro.
func _townhouse(img: BackdropCanvas, x: int, y: int, w: int) -> void:
	var trims: Array[Color] = [Color("2f6ab0"), Color("2a7a52"), Color("a83a34"), Color("c88a2c")]
	var trim := _look.tone(trims[_rng.randi() % trims.size()])
	var h := img.get_height()
	_fill(img, x, y, w, h - y, _look.tone(Color("f4f0e4")))
	_fill(img, x + w - 1, y, 1, h - y, _look.tone(Color("bcb4a2")))
	for i in 2:
		_fill(img, x - 1 + i, y - 1 - i, w + 2 - i * 2, 1, _look.tone(ROOF.lightened(i * 0.1)))
	for py in range(y + 2, h - 3, 7):
		for px in range(2, w - 3, 5):
			_fill(img, x + px, py, 3, 4, trim)
			_put(img, x + px + 1, py + 1, _window())
			if _detail > 1:
				_fill(
					img, x + px - _px, py - _px, 3.0 + 2.0 * _px, _px, _look.tone(Color("cfc6b0"))
				)
				_fill(img, x + px - _px, py + 4, 3.0 + 2.0 * _px, _px, _look.tone(Color("cfc6b0")))
				_fill(img, x + px + 1.5 - _px * 0.5, py + 1, _px, 3, trim.darkened(0.4))
	if _detail > 1:
		_tiles(img, x - 1, y - 2, w + 2, 2, 0.0)
		_fill(img, x, y, w - 1, _px, _look.tone(Color("bdb6a4")))
		_fill(img, x, h - 1, w, 1, _look.tone(Color("a89c88")))


## Pico do Itacolomi: a pedra inclinada ao lado do cume.
func _itacolomi() -> BackdropCanvas:
	var h := 62
	var img := _image(h)
	_ridge(img, _wave([1, 2, 5]), 18, 20, Color("6f8f80"), 0.4)
	for x: float in _span(150, 330):
		var u := (x - 240) / 90.0
		var tall := 26.0 * (1.0 - absf(u)) + 14.0
		if x > 214 and x < 244:
			tall += 16.0 * (1.0 - absf(x - 229) / 16.0)
		if x > 246 and x < 258:
			tall += 11.0 - absf(x - 254) * 0.9  # A pedra menor, encostada.
		for y: float in _span(h - _cut(tall), h):
			var up := h - y
			var c := Color("8f8a80") if x < 240 else Color("6e6a64")
			if up < 34 + _cut(3.0 * sin(x * 0.4)):
				c = Color("6a8f58") if x < 240 else Color("547848")
			_dot(img, x, y, _look.tone(c, 0.24))
	return img


## Ladeiras de casas brancas com três igrejas barrocas.
func _baroque_slopes() -> BackdropCanvas:
	var h := 46
	var img := _image(h)
	var edge := _wave([2, 3, 5])
	for x: float in _span(0, W):
		var top := h - 9 - _cut(_at(edge, x) * 14.0)
		for y: float in _span(top, h):
			_dot(img, x, y, _look.tone(LEAF.darkened(0.3 if _speck() < 0.3 else 0.08), 0.05))
	for row in 2:
		var x := _rng.randi_range(0, 5)
		while x < W - 12:
			var w := _rng.randi_range(9, 14)
			var ground := h - int((8.0 + edge[x] * 14.0) * (0.95 - row * 0.6))
			_townhouse_small(img, x, ground - 7, w, ground + 2)
			x += w + _rng.randi_range(0, 6)
	for left: int in [54, 226, 398]:
		_church(img, left, h - 16 - int(edge[left + 10] * 14.0) - 14, 26)
	return img


func _townhouse_small(img: BackdropCanvas, x: int, y: int, w: int, bottom: int) -> void:
	_fill(img, x, y, w, bottom - y, _look.tone(Color("f4f0e4")))
	_fill(img, x + w - 1, y, 1, bottom - y, _look.tone(Color("bcb4a2")))
	_fill(img, x - 1, y - 1, w + 2, 1, _look.tone(ROOF))
	_fill(img, x, y - 2, w, 1, _look.tone(ROOF.lightened(0.15)))
	var trim := Color("2f6ab0") if _rng.randf() < 0.5 else Color("a83a34")
	for px in range(2, w - 2, 4):
		_fill(img, x + px, y + 2, 2, 3, _look.tone(trim))
		if _detail > 1:
			_fill(
				img, x + px - _px, y + 2.0 - _px, 2.0 + 2.0 * _px, _px, _look.tone(Color("cfc6b0"))
			)
			_fill(img, x + px + 1.0 - _px, y + 2, _px, 3, _look.tone(trim.darkened(0.45)))
	if _detail > 1:
		_tiles(img, x - 1, y - 2, w + 2, 2, 0.0)
		_fill(img, x, y, w - 1, _px, _look.tone(Color("bdb6a4")))


## A igreja de abóbadas onduladas e azulejo azul, na beira da lagoa.
func _vaulted_church() -> BackdropCanvas:
	var h := 32
	var img := _image(h)
	_water(img, h - 8)
	_fill(img, 0, h - 11, W, 3, _look.tone(Color("5fa048")))
	var x := 0
	while x < W:
		if absi(posmod(x, 256) - 128) > 46:
			var r := _rng.randi_range(3, 5)
			_fill(img, x, h - 15, 1, 5, _look.tone(WOOD))
			_crown(img, x, h - 14 - r, r, LEAF, 0.0)
		x += _rng.randi_range(8, 17)
	for left in [92, 348]:
		var start: int = left
		for vault: Array in [[0, 13, 9], [13, 28, 20], [41, 14, 11], [55, 12, 8]]:
			for px: int in vault[1]:
				var u: float = (px + 0.5) / vault[1] * 2.0 - 1.0
				var tall := int(vault[2] * sqrt(1.0 - u * u))
				var tx: int = start + vault[0] + px
				_fill(img, tx, h - 10 - tall, 1, tall, _look.tone(Color("5a8ac8")))
				if (px + tall) % 3 == 0:
					_fill(img, tx, h - 8 - tall, 1, maxi(0, tall - 3), _look.tone(Color("dcecf6")))
				_fill(img, tx, h - 11 - tall, 1, 2, _look.tone(Color("f8f8f4")))
		# Torre fina e separada, mais larga no alto.
		for y in 24:
			var half := 3 - y / 9
			_fill(img, start - 10 - half, h - 34 + y, half * 2, 1, _look.tone(Color("f0eee6")))
	return img


# --- Rio de Janeiro -----------------------------------------------------------


## Mar turquesa com o pontal e a ilha de pedra.
func _cape_islands() -> BackdropCanvas:
	var h := 46
	var img := _image(h)
	for y in range(h - 14, h):
		var t := float(y - h + 14) / 13.0
		var c := Color("1f7fc4").lerp(Color("3fd0d0"), t)
		_fill(img, 0, y, W, 1, _look.tone(c, 0.05))
	for i in 50:
		var y := _rng.randi_range(h - 12, h - 1)
		Backdrop.draw_wave(
			img, _rng.randi() % W, y, _rng.randi_range(2, 7), _look.tone(Color("d8f8f6"))
		)
	_islet(img, 20, 150, 26)
	_islet(img, 214, 96, 15)
	_islet(img, 356, 130, 31)
	return img


## Ilha de [param w] de largura com encosta verde e base de pedra.
func _islet(img: BackdropCanvas, x: int, w: int, tall: int) -> void:
	var base := img.get_height() - 12
	for px: float in _span(0, w):
		var u := (px + 0.5) / w
		var top := tall * pow(sin(u * PI), 0.7) * (0.72 + 0.28 * sin(u * 7.0 + x))
		for y: float in _span(base - _cut(top), base):
			var c := Color("5f8f50") if u < 0.55 else Color("487440")
			if base - y < 5 + _cut(2.0 * sin(px * 0.6)):
				c = Color("b09878") if u < 0.55 else Color("8a7660")
			elif _speck() < 0.14:
				c = c.darkened(0.2)
			_dot(img, x + px, y, _look.tone(c, 0.16))


## Areia muito branca com barracas e barcos de pesca.
func _white_beach() -> BackdropCanvas:
	var h := 14
	var img := _image(h)
	_fill(img, 0, h - 5, W, 5, _look.tone(Color("f6f0e2")))
	_fill(img, 0, h - 6, W, 1, _look.tone(Color("b8f0ec")))
	for i in 16:
		var x := i * 32 + _rng.randi_range(0, 20)
		if _rng.randf() < 0.4:
			_painted_boat(img, x, h - 4)
			continue
		var c: Color = [Color("e2483c"), Color("f2c838"), Color("3a8ad0")][_rng.randi() % 3]
		_fill(img, x + 3, h - 9, 1, 6, _look.tone(Color("d8d2c4")))
		_fill(img, x, h - 9, 7, 1, _look.tone(c))
		_fill(img, x + 1, h - 10, 5, 1, _look.tone(c.lightened(0.2)))
	return img


## Barco de madeira pintada, com casinha e mastro.
func _painted_boat(img: BackdropCanvas, x: int, y: int) -> void:
	var paints: Array[Color] = [
		Color("e2483c"), Color("2f8ac8"), Color("f0c040"), Color("3aa070"), Color("e8783a")
	]
	var hull := paints[_rng.randi() % paints.size()]
	_fill(img, x, y - 2, 19, 1, _look.tone(Color("f6f2e8")))
	_fill(img, x + 1, y - 1, 17, 1, _look.tone(hull))
	_fill(img, x + 3, y, 13, 1, _look.tone(hull.darkened(0.25)))
	_fill(img, x + 5, y - 6, 7, 4, _look.tone(Color("f6f2e8")))
	_pane(img, x + 6, y - 5, 2, 2)
	_pane(img, x + 9, y - 5, 2, 2)
	_fill(img, x + 4, y - 7, 9, 1, _look.tone(hull))
	_fill(img, x + 14, y - 9, 1, 7, _look.tone(WOOD))
	if _detail > 1:
		_fill(img, x, y - 2.0 + _px, 19, _px, _look.tone(hull.lightened(0.3)))
		_fill(img, x + 14.0 + _px, y - 9, 1.0 - _px, 7, _look.tone(WOOD.darkened(0.35)))
		for i: float in _span(0, 5):
			_dot(img, x + 14.0 + i, y - 8.5 + i * 1.2, _look.tone(Color("8a8478")))  # Cabo.
		_fill(img, x + 4, y + 1, 11, _px, _look.tone(Color("2f5a68")))


## Casario baixo na água, igreja do cais e barcos coloridos.
func _bay_town() -> BackdropCanvas:
	var h := 38
	var img := _image(h)
	_canopy_strip_low(img, h - 12)
	_fill(img, 0, h - 10, W, 2, _look.tone(Color("b8ac98")))
	_flow(img, h - 9, 9, Color("4a94a8"))
	var x := 0
	while x < W:
		var w := _rng.randi_range(12, 20)
		var tall := _rng.randi_range(7, 11)
		_townhouse_small(img, x, h - 10 - tall, w, h - 10)
		x += w + (_rng.randi_range(0, 2) if _rng.randf() < 0.8 else 12)
	for left in [104, 360]:
		var church: int = left
		var white := _look.tone(Color("fbf8f0"))
		var stone := _look.tone(Color("b0a48c"))
		_fill(img, church, h - 27, 20, 17, white)
		for i in 7:
			_fill(img, church + 1 + i, h - 28 - i, 18 - i * 2, 1, white)
		_fill(img, church + 20, h - 34, 9, 24, white)
		for i in 5:
			_fill(img, church + 20 + i, h - 35 - i / 2, 9 - i * 2, 1, stone)
		_pane(img, church + 23, h - 31, 3, 5)
		_fill(img, church, h - 27, 1, 17, stone)
		_fill(img, church + 8, h - 17, 4, 7, _look.tone(Color("2f6ab0")))
		_fill(img, church + 4, h - 24, 3, 4, _look.tone(Color("2f6ab0")))
		_fill(img, church + 13, h - 24, 3, 4, _look.tone(Color("2f6ab0")))
	for i in 11:
		_painted_boat(img, i * 46 + _rng.randi_range(0, 24), h - _rng.randi_range(2, 5))
	return img


func _canopy_strip_low(img: BackdropCanvas, bottom: int) -> void:
	var x := 0
	while x < W:
		var r := _rng.randi_range(3, 5)
		_crown(img, x, bottom - _rng.randi_range(5, 12), r, JUNGLE.lightened(0.06), 0.1)
		x += _rng.randi_range(4, 8)


## Serra dos Órgãos: agulhas de granito e o Dedo de Deus.
func _organ_peaks() -> BackdropCanvas:
	var h := 66
	var img := _image(h)
	_ridge(img, _wave([1, 2, 5]), 14, 16, Color("6a8f86"), 0.42)
	# centro, meia largura, altura
	for peak: Array in [
		[96, 26, 38], [140, 20, 46], [186, 14, 63], [226, 24, 44], [278, 32, 36], [420, 40, 34]
	]:
		var half: int = peak[1]
		for px: float in _span(-half - 14, half + 15):
			var u := absf(px) / half
			var tall := float(peak[2]) * maxf(0.0, 1.0 - pow(u, 1.5 if half < 15 else 2.1))
			tall = maxf(tall, 20.0 - absf(px) * 0.36)
			for y: float in _span(h - _cut(tall), h):
				var c := GRANITE.lightened(0.14) if px < -half * 0.2 else GRANITE
				if px > half * 0.35:
					c = GRANITE.darkened(0.24)
				if _mod(px + _cut(y / 4.0), 6) == 0:
					c = c.darkened(0.12)
				if h - y < 19 + _cut(3.0 * sin(px * 0.5)):
					c = SERRA if px < half * 0.35 else SERRA.darkened(0.2)
				_dot(img, _cut(peak[0]) + px, y, _look.tone(c, 0.24))
	return img


## Mata, casarões, a catedral de agulha e a estufa de cristal.
func _imperial_city() -> BackdropCanvas:
	var h := 48
	var img := _image(h)
	_canopy(img, 11, 18, SERRA, 0.06)
	for i in 8:
		var x := i * 64 + _rng.randi_range(0, 26)
		var wall: Color = [Color("e8a0a0"), Color("f0dca0"), Color("e4e0d4")][_rng.randi() % 3]
		_house(img, x, h - 14, 22, 14, wall, 0.0)
	for left in [70, 326]:
		_spire_church(img, left, h)
	for left in [178, 434]:
		var glass: int = left
		var pale := _look.tone(Color("d4ecf0"))
		var iron := _look.tone(Color("5a7a80"))
		for px in 40:
			var u := (px - 19.5) / 20.0
			var tall := int(9.0 + 8.0 * sqrt(maxf(0.0, 1.0 - u * u * 2.4)))
			_fill(img, glass + px, h - tall, 1, tall, pale)
			_put(img, glass + px, h - tall, iron)
			if px % 5 == 0:
				_fill(img, glass + px, h - tall, 1, tall, iron)
		for y: int in [4, 9]:
			_fill(img, glass, h - y, 40, 1, iron)
	return img


func _spire_church(img: BackdropCanvas, x: int, bottom: int) -> void:
	var stone := _look.tone(Color("c4bcae"))
	var dark := _look.tone(Color("8a8478"))
	_fill(img, x + 12, bottom - 21, 38, 21, stone)
	for i in 6:
		_fill(img, x + 12, bottom - 22 - i, 38 - i, 1, _look.tone(Color("6a7a80")))
	for px in range(17, 48, 7):
		_fill(img, x + px, bottom - 16, 3, 10, dark)
		_put(img, x + px + 1, bottom - 17, dark)
	_fill(img, x, bottom - 30, 12, 30, stone)
	_fill(img, x + 10, bottom - 30, 2, 30, dark)
	_pane(img, x + 4, bottom - 27, 3, 7)
	_fill(img, x + 4, bottom - 9, 4, 9, _look.tone(Color("5a4030")))
	for i in 17:
		var half := int(6.0 * (1.0 - i / 17.0))
		_fill(img, x + 6 - half, bottom - 31 - i, half * 2 + 1, 1, stone if i % 4 else dark)


## Corcovado com a estátua, morros e o Pão de Açúcar com o bondinho.
func _sugarloaf() -> BackdropCanvas:
	var h := 68
	var img := _image(h)
	_ridge(img, _wave([1, 3, 5]), 12, 16, Color("6a958c"), 0.42)
	# Corcovado: sobe devagar e cai de repente à direita.
	for x: float in _span(20, 176):
		var u := (x - 20) / 156.0
		var tall := 54.0 * pow(sin(minf(u / 0.62, 1.0) * PI / 2.0), 1.7)
		if u > 0.62:
			tall = 54.0 * pow(maxf(0.0, 1.0 - (u - 0.62) / 0.38), 0.6)
		for y: float in _span(h - _cut(tall), h):
			var c := SERRA if u < 0.62 else SERRA.darkened(0.16)
			if u > 0.6 and h - y > 20 and _mod(x + _cut(y / 3.0), 7) < 3:
				c = GRANITE
			elif _speck() < 0.14:
				c = c.darkened(0.2)
			_dot(img, x, y, _look.tone(c, 0.18))
	var top := h - 54
	var pale := _look.tone(Color("f0ece0"), 0.05)
	_fill(img, 116, top - 9, 2, 10, pale)
	_fill(img, 112, top - 7, 10, 1, pale)
	_put(img, 116, top - 10, pale)
	_dome(img, 300, 30, 50, 2.6)
	_dome(img, 356, 34, 25, 2.2)
	_dome(img, 452, 38, 34, 2.0)
	for i in 60:
		var y := h - 50 + int(i * 25.0 / 60.0)
		_put(img, 302 + i, y, _look.tone(Color("3a4048"), 0.1))
	_fill(img, 330, h - 36, 6, 3, _look.tone(Color("f0c838")))
	return img


## Morro de granito arredondado, com mata no pé.
func _dome(img: BackdropCanvas, cx: int, half: int, tall: int, power: float) -> void:
	var h := img.get_height()
	for px: float in _span(-half, half + 1):
		var u := absf(px) / (half + 0.5)
		var top := _cut(tall * pow(1.0 - pow(u, power), 0.7))
		for y: float in _span(h - top, h):
			var c := GRANITE.lightened(0.12) if px < -half * 0.15 else GRANITE
			if px > half * 0.4:
				c = GRANITE.darkened(0.22)
			if _mod(px + _cut(3.0 * sin(y * 0.2)), 9) == 0:
				c = c.darkened(0.14)
			if h - y < 11 + _cut(3.0 * sin(px * 0.45)):
				c = SERRA
			_dot(img, cx + px, y, _look.tone(c, 0.12))


## Orla: prédios, areia, guarda-sóis e o mar.
func _long_beach() -> BackdropCanvas:
	var h := 32
	var img := _image(h)
	var x := 0
	while x < W:
		var w := _rng.randi_range(9, 16)
		if posmod(x, 256) < 190:
			var top := _rng.randi_range(4, 12)
			var tone := TOWERS[_rng.randi() % TOWERS.size()]
			_base._building(img, _look, _rng, x, top, w, h - 9, tone, 0.04, true)
		x += w + _rng.randi_range(0, 3)
	_fill(img, 0, h - 10, W, 10, _look.tone(Color("f0e0b8")))
	for px in range(0, W, 14):
		_coconut(img, px + _rng.randi_range(0, 8), h - 8, _rng.randi_range(6, 9))
	for i in 34:
		var c: Color = [Color("e2483c"), Color("f2c838"), Color("3a8ad0"), Color("f4f4f0")][
			_rng.randi() % 4
		]
		var px := _rng.randi() % W
		var y := _rng.randi_range(h - 7, h - 5)
		_fill(img, px, y, 5, 1, _look.tone(c))
		_fill(img, px + 1, y - 1, 3, 1, _look.tone(c.lightened(0.2)))
	_fill(img, 0, h - 3, W, 3, _look.tone(Color("2f9ac0")))
	_fill(img, 0, h - 3, W, 1, _look.tone(Color("f4fafa")))
	return img


# --- São Paulo ----------------------------------------------------------------


## Pedra do Baú: bloco de pedra alto no meio da serra.
func _bau_rock() -> BackdropCanvas:
	var h := 62
	var img := _image(h)
	_ridge(img, _wave([1, 2, 5]), 20, 18, Color("6a8f8a"), 0.42)
	for x: float in _span(150, 380):
		var u := (x - 150) / 230.0
		var tall := 34.0 * sin(u * PI)
		var rock := x > 232 and x < 296
		if rock:
			tall += 20.0 + 2.0 * sin(x * 0.5)
		elif x >= 300 and x < 318:
			tall += 10.0
		for y: float in _span(h - _cut(tall), h):
			var c := SERRA if x < 262 else SERRA.darkened(0.14)
			var up := h - y
			if (rock and up > 30) or (x >= 300 and x < 318 and up > 32):
				c = Color("a89888") if x < 262 else Color("7c7066")
				if _mod(x + _cut(y / 5.0), 8) == 0:
					c = c.darkened(0.18)
			elif _speck() < 0.14:
				c = c.darkened(0.2)
			_dot(img, x, y, _look.tone(c, 0.2))
	return img


## Chalés de enxaimel entre araucárias.
func _chalets() -> BackdropCanvas:
	var h := 38
	var img := _image(h)
	_canopy(img, 6, 11, Color("3f7a4c"), 0.0)
	var x := 8
	while x < W:
		_araucaria(img, x, h - 3, _rng.randi_range(19, 33))
		x += _rng.randi_range(16, 40)
	for i in 8:
		_chalet(img, i * 64 + _rng.randi_range(0, 34), h)
	return img


## Trem a vapor sobre o aterro, com vagões e fumaça.
func _steam_train() -> BackdropCanvas:
	var h := 30
	var img := _image(h)
	_fill(img, 0, h - 5, W, 5, _look.tone(Color("8a6a4a")))
	_fill(img, 0, h - 6, W, 1, _look.tone(Color("9aa0a4")))
	for x in range(0, W, 5):
		_fill(img, x, h - 5, 2, 1, _look.tone(Color("5a4630")))
	for left in [30, 286]:
		var x: int = left
		for car in 4:
			var cx := x + car * 27
			_fill(img, cx, h - 15, 25, 8, _look.tone(Color("9a3a34")))
			_fill(img, cx - 1, h - 17, 27, 2, _look.tone(Color("c8c0b0")))
			_fill(img, cx, h - 9, 25, 1, _look.tone(Color("e8c040")))
			for px in range(2, 23, 5):
				_pane(img, cx + px, h - 14, 3, 3)
			for px: int in [3, 19]:
				_fill(img, cx + px, h - 8, 4, 2, _look.tone(Color("2a2c32")))
		var nose := x + 108
		var iron := _look.tone(Color("2c3038"))
		_fill(img, nose, h - 18, 11, 12, iron)
		_fill(img, nose - 1, h - 19, 13, 2, _look.tone(Color("a83a34")))
		_pane(img, nose + 3, h - 16, 5, 4)
		_fill(img, nose + 11, h - 14, 24, 7, iron)
		_fill(img, nose + 11, h - 14, 24, 1, _look.tone(Color("6a7078")))
		_fill(img, nose + 29, h - 20, 4, 6, iron)
		_fill(img, nose + 28, h - 21, 6, 1, _look.tone(Color("d8a83c")))
		_fill(img, nose + 19, h - 17, 4, 3, _look.tone(Color("d8a83c")))
		_fill(img, nose + 35, h - 9, 4, 3, _look.tone(Color("a83a34")))
		for px: int in [2, 12, 19, 27]:
			_fill(img, nose + px, h - 9, 5, 4, _look.tone(Color("a83a34")))
			_fill(img, nose + px + 1, h - 8, 3, 2, iron)
		if _detail > 1:
			_fine_wheels(img, nose, h)
		for i in 9:
			var smoke := _look.tone(Color("e8ecee").darkened(i * 0.02), 0.1)
			_fill(img, nose + 24 - i * 7, maxi(0, 8 - i), 9, 3 + i / 4, smoke)
	return img


## Rodas com aros, bielas e cintas da caldeira, na definição alta.
func _fine_wheels(img: BackdropCanvas, x: float, bottom: int) -> void:
	var iron := _look.tone(Color("1c2026"))
	var red := _look.tone(Color("d8584c"))
	for px: int in [2, 12, 19, 27]:
		var c := Vector2(x + px + 2.5 - _px * 0.5, bottom - 7.0 - _px * 0.5)
		_fill(img, x + px, bottom - 9, 5, 4, iron)
		for k in 40:
			var a := TAU * k / 40.0
			_dot(img, c.x + cos(a) * 2.0, c.y + sin(a) * 2.0, red)
		for r: float in _span(-2, 2):
			_dot(img, c.x + r, c.y, red)
			_dot(img, c.x, c.y + r, red)
	_fill(img, x + 14, bottom - 7.0 - _px, 16, _px, _look.tone(Color("c8ccd0")))
	for px in range(14, 34, 5):
		_fill(img, x + px, bottom - 14, _px, 6, _look.tone(Color("8a9098")))


## Morros de cafezal em curvas de nível e a cidade no horizonte.
func _coffee_hills() -> BackdropCanvas:
	var h := 46
	var img := _image(h)
	var x := 40
	while x < 470:
		var w := _rng.randi_range(7, 11)
		var tone := TOWERS[_rng.randi() % TOWERS.size()]
		_base._building(img, _look, _rng, x, _rng.randi_range(6, 20), w, h, tone, 0.36, false)
		x += w + _rng.randi_range(2, 14)
	var edge := _wave([1, 2, 3])
	for px: float in _span(0, W):
		var tall := _cut(14.0 + _at(edge, px) * 15.0)
		for y: float in _span(h - tall, h):
			var d := y - h + tall
			var row := _mod(d + _cut(_at(edge, px + 40) * 5.0), 4)
			var c := Color("3f7a3c") if row < 2 else Color("a8764a")
			if row == 0 and _mod(px, 3) == 0:
				c = Color("5a9a4c")
			_dot(img, px, y, _look.tone(c, 0.08))
	return img


## Cais com guindastes, pilhas de contêineres e um navio.
func _harbor_cranes() -> BackdropCanvas:
	var h := 44
	var img := _image(h)
	_flow(img, h - 7, 7, Color("4a7a8c"))
	_fill(img, 0, h - 9, W, 2, _look.tone(Color("a8a69e")))
	var paints: Array[Color] = [
		Color("c8443c"), Color("2f6ab0"), Color("e08a2f"), Color("3a8a5a"), Color("d8d8d4")
	]
	for x in range(0, W, 13):
		for level in _rng.randi_range(0, 3):
			var c := paints[_rng.randi() % paints.size()]
			_fill(img, x, h - 13 - level * 4, 12, 4, _look.tone(c))
			_fill(img, x, h - 13 - level * 4, 12, 1, _look.tone(c.lightened(0.2)))
			_fill(img, x + 11, h - 13 - level * 4, 1, 4, _look.tone(c.darkened(0.3)))
			if _detail > 1:
				_corrugate(img, Rect2(x, h - 12 - level * 4, 11, 3), c)
	for left in [150, 406]:
		_cargo_ship(img, left, h - 4, paints)
	for left in [18, 86, 274, 342]:
		_crane(img, left, h - 9)
	return img


## Chapa ondulada do contêiner, na definição alta.
func _corrugate(img: BackdropCanvas, box: Rect2, c: Color) -> void:
	for x: float in _span(box.position.x + _px, box.end.x, 2.0 * _px):
		_fill(
			img, x, box.position.y + _px, _px, box.size.y - 2.0 * _px, _look.tone(c.darkened(0.16))
		)
	_fill(img, box.position.x, box.end.y - _px, box.size.x, _px, _look.tone(c.darkened(0.4)))


func _crane(img: BackdropCanvas, x: int, bottom: int) -> void:
	var paint := _look.tone(Color("e8a030"))
	var dark := _look.tone(Color("a86a20"))
	for leg: int in [0, 14]:
		_fill(img, x + leg, bottom - 25, 2, 25, paint)
		_fill(img, x + leg + 1, bottom - 25, 1, 25, dark)
	_fill(img, x, bottom - 12, 16, 1, dark)
	_fill(img, x - 6, bottom - 27, 46, 2, paint)
	_fill(img, x - 6, bottom - 25, 46, 1, dark)
	_fill(img, x + 7, bottom - 34, 2, 8, paint)
	for i in 30:
		_put(img, x + 8 + i, bottom - 34 + i * 7 / 30, dark)
	for i in 13:
		_put(img, x + 7 - i, bottom - 34 + i * 7 / 13, dark)
	_fill(img, x + 28, bottom - 24, 1, 9, dark)
	_fill(img, x + 24, bottom - 15, 9, 3, _look.tone(Color("c8443c")))


func _cargo_ship(img: BackdropCanvas, x: int, y: int, paints: Array[Color]) -> void:
	for i in 9:
		var c := Color("a83a34") if i > 5 else Color("2a3a50")
		_fill(img, x + i / 2, y - 9 + i, 104 - i, 1, _look.tone(c))
	_fill(img, x + 4, y - 24, 13, 15, _look.tone(Color("f0f0ea")))
	for row in 3:
		_pane(img, x + 5, y - 22 + row * 4, 11, 1)
	_fill(img, x + 7, y - 28, 5, 4, _look.tone(Color("e08a2f")))
	for px in range(20, 90, 10):
		for level in _rng.randi_range(1, 4):
			var c := paints[_rng.randi() % paints.size()]
			_fill(img, x + px, y - 12 - level * 3, 9, 3, _look.tone(c))
			_fill(img, x + px + 8, y - 12 - level * 3, 1, 3, _look.tone(c.darkened(0.3)))
			if _detail > 1:
				_corrugate(img, Rect2(x + px, y - 12 - level * 3, 8, 3), c)
	if _detail > 1:
		_fill(img, x + 1, y - 9, 102, _px, _look.tone(Color("e8e8e0")))
		_fill(img, x + 3, y - 3.0 - _px, 95, _px, _look.tone(Color("f0f0ea")))


## Paredão de torres com antenas altas e acesas.
func _avenue_towers() -> BackdropCanvas:
	var h := 72
	var img := _image(h)
	var tones: Array[Color] = [
		Color("b8bcc0"), Color("8a949c"), Color("c8b8a0"), Color("6a7680"), Color("d8d8d2")
	]
	for row in 2:
		var x := -3
		while x < W:
			var w := _rng.randi_range(8, 15)
			var top := _rng.randi_range(14, 34) + row * 13
			var tone := tones[_rng.randi() % tones.size()]
			_base._building(img, _look, _rng, x, top, w, h, tone, 0.3 - row * 0.22, row == 1)
			x += w + _rng.randi_range(0, 2)
	for left: int in [58, 140, 262, 330, 452]:
		var tall := _rng.randi_range(20, 30)
		var base := 32
		for y in tall:
			var half := y / 9
			var c := Color("e2483c") if y / 4 % 2 == 0 else Color("f0f0ec")
			if _detail > 1:
				# Treliça: montantes finos e uma diagonal por lance.
				_fill(img, left - half, base - tall + y, _px, 1, _look.tone(c, 0.08))
				_fill(img, left + half, base - tall + y, _px, 1, _look.tone(c, 0.08))
				for k in _detail:
					var u := (y % 4 + k * _px) / 4.0
					var at := lerpf(left - half, left + half, u if y / 4 % 2 else 1.0 - u)
					_dot(img, at, base - tall + y + k * _px, _look.tone(c, 0.08))
				if y % 4 == 0:
					_fill(img, left - half, base - tall + y, half * 2, _px, _look.tone(c, 0.08))
				continue
			_put(img, left - half, base - tall + y, _look.tone(c, 0.08))
			_put(img, left + half, base - tall + y, _look.tone(c, 0.08))
			if y % 4 == 0:
				_fill(img, left - half, base - tall + y, half * 2 + 1, 1, _look.tone(c, 0.08))
		_fill(img, left, base - tall - 1, 1, 2, _look.glow(Color("ff5a4a")))
	return img


## Ponte estaiada de mastro em X e o museu suspenso em pilares vermelhos.
func _cable_bridge() -> BackdropCanvas:
	var h := 46
	var img := _image(h)
	var x := 0
	while x < W:
		_crown(img, x, h - _rng.randi_range(5, 8), _rng.randi_range(2, 4), LEAF.darkened(0.1), 0.0)
		x += _rng.randi_range(6, 13)
	_fill(img, 0, h - 5, W, 5, _look.tone(Color("7a8288")))
	_fill(img, 0, h - 5, W, 1, _look.tone(Color("b8bec2")))
	var mast: int = 128
	var pale := _look.tone(Color("e4e6e4"))
	for i in range(3, 66, 5):
		# Cabos amarelos, das pontas do X até o tabuleiro.
		for side in [-1, 1]:
			for k in 34 * _detail:
				var t := k / (34.0 * _detail - 1.0)
				var cx := _cut(lerpf(mast + side * 9, mast + side * (12 + i), t))
				var cy := _cut(lerpf(3 + i / 6, h - 9, t))
				_dot(img, cx, cy, _look.tone(Color("f0c838")))
	for y in range(0, h - 4):
		var spread := absi(y - 25) * 10 / 25
		_fill(img, mast - spread - 2, y, 5, 1, pale)
		_put(img, mast - spread + 2, y, _look.tone(Color("7a8084")))
		_fill(img, mast + spread - 2, y, 5, 1, _look.tone(Color("ccd0d0")))
		_put(img, mast + spread + 2, y, _look.tone(Color("7a8084")))
	_fill(img, mast - 88, h - 10, 176, 2, _look.tone(Color("d0d4d4")))
	_fill(img, mast - 88, h - 8, 176, 1, _look.tone(Color("8a9094")))
	var left := 330
	var red := _look.tone(Color("d8342e"))
	for px: int in [0, 82]:
		_fill(img, left + px, h - 27, 5, 23, red)
		_fill(img, left + px + 4, h - 27, 1, 23, _look.tone(Color("8f1f1c")))
	_fill(img, left - 2, h - 28, 91, 3, red)
	_fill(img, left + 2, h - 24, 83, 11, _look.tone(Color("b8bcb8")))
	_fill(img, left + 2, h - 22, 83, 6, _look.tone(Color("3a5a70")))
	for px in range(4, 84, 5):
		_fill(
			img,
			left + px,
			h - 22,
			3,
			6,
			_window() if _rng.randf() < 0.5 else _look.tone(Color("5a86a0"))
		)
	return img
