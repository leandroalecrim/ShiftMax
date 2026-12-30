class_name BackdropCentroOeste
extends BackdropRegion
## Fundos das corridas do Centro-Oeste (Mato Grosso, Mato Grosso do Sul e
## Goiás).
##
## "lavoura": silos e soja em fileiras até a mata. "pantanal": planície
## alagada com tuiuiús. "veu_de_noiva": paredão vermelho e a queda comprida da
## Chapada. "cuiaba": torres e a arena. "eucaliptos": fileiras de eucalipto e
## a fábrica de celulose. "porto_geral": casario de Corumbá no barranco do rio.
## "rio_claro": serra e água transparente de Bonito. "ipes": Campo Grande com
## ipês floridos. "veadeiros": o morro da Baleia e a vereda de buritis.
## "termas": hotéis e toboáguas de Caldas Novas. "pirineus": a matriz de
## Pirenópolis ao pé da serra. "art_deco": torres de Goiânia e o relógio.

const STYLES := [
	"lavoura",
	"pantanal",
	"veu_de_noiva",
	"cuiaba",
	"eucaliptos",
	"porto_geral",
	"rio_claro",
	"ipes",
	"veadeiros",
	"termas",
	"pirineus",
	"art_deco"
]
const IPE_YELLOW := Color("f0c42e")
const IPE_PURPLE := Color("b45ac0")
const ROCK := Color("c8623c")


func _pair(style: String) -> Array[BackdropCanvas]:
	var out: Array[BackdropCanvas] = []
	match style:
		"lavoura":
			out = [_silos(), _crops()]
		"pantanal":
			out = [_woods(20, 0.4), _wetland()]
		"veu_de_noiva":
			out = [_red_cliff(), _scrub()]
		"cuiaba":
			out = [_arena_city(), _riverside()]
		"eucaliptos":
			out = [_pulp_mill(), _eucalyptus_rows()]
		"porto_geral":
			out = [_port_town(), _paraguay_river()]
		"rio_claro":
			out = [_range(44, Color("4f8a58")), _clear_river()]
		"ipes":
			out = [_waterfront(44), _ipe_row()]
		"veadeiros":
			out = [_whale_hill(), _vereda()]
		"termas":
			out = [_hotels(), _water_park()]
		"pirineus":
			out = [_range(54, Color("6a8a5c")), _colonial_town()]
		_:
			out = [_waterfront(58), _deco_park()]
	return out


# --- Mato Grosso --------------------------------------------------------------


## Mata ao longe e baterias de silos metálicos.
func _silos() -> BackdropCanvas:
	var h := 42
	var img := _image(h)
	_canopy(img, 9, 15, JUNGLE, 0.4)
	for group in [30, 214, 392]:
		var x: int = group
		for i in _rng.randi_range(3, 5):
			var w := _rng.randi_range(12, 15)
			_silo(img, x, _rng.randi_range(19, 24), w)
			x += w + 2
		# Elevador de grãos com o tubo inclinado até os silos.
		_fill(img, x + 1, 4, 4, h - 4, _look.tone(Color("a8b0b4"), 0.12))
		_fill(img, x + 4, 4, 1, h - 4, _look.tone(Color("747c82"), 0.12))
		_fill(img, x, 2, 6, 3, _look.tone(Color("c8a03a"), 0.12))
		for i in x - int(group):
			_put(
				img, x - i, 6 + i * 10 / maxi(1, x - int(group)), _look.tone(Color("8a9298"), 0.12)
			)
	return img


func _silo(img: BackdropCanvas, x: int, tall: int, w: int) -> void:
	var h := img.get_height()
	for px: float in _span(0, w):
		var u := float(px) / w
		var c := Color("d8dde0") if u < 0.35 else Color("b0b8be") if u < 0.7 else Color("8a939a")
		var roof := _cut(5.0 * (1.0 - absf(u - 0.5) * 2.0))
		_fill(img, x + px, h - tall, _px, tall, _look.tone(c, 0.12))
		_fill(img, x + px, h - tall - roof, _px, roof, _look.tone(c.darkened(0.12), 0.12))
	for y: float in _span(h - tall + 3, h, 4):
		_fill(img, x, y, w, 1, _look.tone(Color("949ca2"), 0.12))


## Soja em fileiras que se abrem, com colheitadeiras e a terra vermelha.
func _crops() -> BackdropCanvas:
	var h := 18
	var img := _image(h)
	for y in range(4, h):
		var band := (y * y / 9) % 2 == 0
		var c := Color("6ba83e") if band else Color("4f8a34")
		_fill(img, 0, y, W, 1, _look.tone(c))
	for i in 150:
		var y := _rng.randi_range(5, h - 1)
		_fill(img, _rng.randi() % W, y, 3, 1, _look.tone(Color("8cc454")))
	for i in 3:
		var x := i * 170 + _rng.randi_range(20, 110)
		_fill(img, x, 6, 34, 3, _look.tone(Color("b0683a")))
		_fill(img, x + 2, 1, 12, 6, _look.tone(Color("d8442e")))
		_fill(img, x + 10, 0, 5, 4, _look.tone(Color("9ac4d8")))
		_fill(img, x + 14, 5, 5, 3, _look.tone(Color("e8c040")))
		_fill(img, x + 3, 6, 3, 3, _look.tone(Color("2a2c32")))
		_fill(img, x + 10, 6, 3, 3, _look.tone(Color("2a2c32")))
	return img


## Planície alagada: capins, lagoas, carandás e tuiuiús.
func _wetland() -> BackdropCanvas:
	var h := 26
	var img := _image(h)
	_fill(img, 0, h - 10, W, 10, _look.tone(Color("86a848")))
	for i in 14:
		var y := _rng.randi_range(h - 8, h - 2)
		var w := _rng.randi_range(30, 90)
		var x := _rng.randi_range(0, W - w)
		_fill(img, x + 3, y - 1, w - 6, 1, _look.tone(Color("9ad0dc")))
		_fill(img, x, y, w, 2, _look.tone(Color("5a9cc0")))
	for i in 120:
		var x := _rng.randi() % W
		_fill(img, x, h - _rng.randi_range(2, 11), 1, 3, _look.tone(Color("a8bc5c")))
	for i in 9:
		_buriti(img, i * 57 + _rng.randi_range(0, 40), h - 8, _rng.randi_range(9, 15))
	for i in 7:
		_jabiru(img, i * 73 + _rng.randi_range(0, 50), h - _rng.randi_range(2, 5))
	return img


## Tuiuiú: ave branca e alta, de cabeça preta e colar vermelho.
func _jabiru(img: BackdropCanvas, x: int, y: int) -> void:
	_fill(img, x, y - 4, 1, 4, _look.tone(Color("2a2c34")))
	_fill(img, x + 2, y - 4, 1, 4, _look.tone(Color("2a2c34")))
	_fill(img, x - 2, y - 7, 6, 3, _look.tone(Color("f6f4ec")))
	_fill(img, x + 3, y - 9, 1, 2, _look.tone(Color("d8323a")))
	_fill(img, x + 3, y - 12, 2, 3, _look.tone(Color("24262e")))
	_fill(img, x + 5, y - 11, 3, 1, _look.tone(Color("24262e")))


## Paredão vermelho de ponta a ponta, com a queda fina e alta no meio.
func _red_cliff() -> BackdropCanvas:
	var h := 62
	var img := _image(h)
	var edge := _wave([1, 2, 5])
	var bay := _wave([2, 5, 9])
	var crack := _wave([13, 29, 47])
	for x: float in _span(0, W):
		var tall := _cut(40.0 + _at(edge, x) * 14.0)
		var foot := _cut(12.0 + _at(bay, x) * 12.0)
		for y: float in _span(h - tall, h):
			var up := h - y
			var c := Color("6a9a50") if _mod(x + y, 4) > 0 else Color("4f7f42")
			if up > foot:
				c = ROCK.lerp(Color("e09a62"), clampf(float(up - foot) / 34.0, 0.0, 1.0) * 0.7)
				if _at(crack, x) < 0.34:
					c = c.darkened(0.28)
				elif _at(crack, x) > 0.68:
					c = c.lightened(0.12)
				if _mod(up + _cut(_at(crack, x) * 4.0), 9) == 0:
					c = c.darkened(0.14)
			if up > tall - 3:
				c = Color("6f9f4e")
			_dot(img, x, y, _look.tone(c, 0.12))
	for x: int in [120, 376]:
		var top := h - int(40.0 + edge[x] * 14.0) + 2
		for y: float in _span(top, h - 5):
			var w := 3 + floori((y - top) / 14.0)
			_fill(img, x - w / 2, y, w, _px, _look.tone(Color("f4fafb"), 0.05))
			var shade := _look.tone(Color("bcd8e4"), 0.05)
			for strand in _detail:
				var at := _mod(_cut(y / 2.0) + strand * 1.5, w * _detail) * _px
				_dot(img, x - w / 2 + at, y, shade)
		for i in 12:
			var fx := x + _rng.randi_range(-9, 6)
			_fill(img, fx, h - _rng.randi_range(4, 9), 4, 2, _look.tone(Color("e4f0f2"), 0.08))
	return img


## Cerrado: árvores tortas e baixas, moitas e cupinzeiros.
func _scrub() -> BackdropCanvas:
	var h := 15
	var img := _image(h)
	_fill(img, 0, h - 4, W, 4, _look.tone(Color("9aa04e")))
	var x := 3
	while x < W:
		var kind := _rng.randf()
		if kind < 0.45:
			var tall := _rng.randi_range(6, 10)
			_fill(img, x, h - tall, 1, tall - 2, _look.tone(Color("5e4a36")))
			_put(img, x + 1, h - tall / 2 - 2, _look.tone(Color("5e4a36")))
			_crown(img, x, h - tall - 1, 3, Color("6f8f3e"), 0.0)
			_crown(img, x + 4, h - tall + 1, 2, Color("7f9a48"), 0.0)
		elif kind < 0.6:
			_fill(img, x, h - 6, 3, 4, _look.tone(Color("a85a38")))
			_fill(img, x + 1, h - 7, 1, 1, _look.tone(Color("c87850")))
		else:
			_crown(img, x, h - 4, 2, Color("8a9a48"), 0.0)
		x += _rng.randi_range(6, 15)
	return img


## Torres de Cuiabá e a arena de arquibancada curva com treliças.
func _arena_city() -> BackdropCanvas:
	var img := _waterfront(50)
	for left in [150, 406]:
		_stadium(img, left, 50)
	return img


func _stadium(img: BackdropCanvas, x: int, bottom: int) -> void:
	var frame := _look.tone(Color("e8ecee"))
	var shade := _look.tone(Color("9aa4aa"))
	for px in 92:
		var u := (px - 46) / 46.0
		var tall := int(26.0 + 5.0 * u * u)
		_fill(img, x + px, bottom - tall, 1, tall, _look.tone(Color("3f6a48")))
		_fill(img, x + px, bottom - tall - 1, 1, 5, frame)
		if px % 7 == 0:
			_fill(img, x + px, bottom - tall, 2, tall, frame)
		elif (px + bottom) % 3 == 0:
			_fill(img, x + px, bottom - tall + 5, 1, tall - 7, shade)
	for px: int in [2, 30, 60, 88]:
		_fill(img, x + px, bottom - 38, 2, 12, shade)
		_fill(img, x + px - 3, bottom - 41, 8, 4, _look.glow(Color("fff4c8")))


## Beira do rio Cuiabá: calçadão, mangueiras e água.
func _riverside() -> BackdropCanvas:
	var h := 18
	var img := _image(h)
	_flow(img, h - 7, 7, Color("8a7a58"))
	_fill(img, 0, h - 9, W, 2, _look.tone(Color("d8ccb4")))
	var x := 4
	while x < W:
		_fill(img, x, h - 13, 1, 5, _look.tone(WOOD))
		_crown(img, x, h - 14, 3, LEAF.darkened(0.1), 0.0)
		x += _rng.randi_range(9, 24)
	return img


# --- Mato Grosso do Sul -------------------------------------------------------


## Fábrica de celulose: galpões, chaminés listradas e vapor.
func _pulp_mill() -> BackdropCanvas:
	var h := 50
	var img := _image(h)
	_canopy(img, 8, 13, Color("5f8a5a"), 0.4)
	for left in [60, 316]:
		for block: Array in [[0, 15, 40], [30, 22, 26], [58, 12, 44], [96, 18, 20]]:
			var x: int = left + block[0]
			_fill(img, x, h - block[1], block[2], block[1], _look.tone(Color("b8c4cc"), 0.2))
			_fill(img, x, h - block[1], block[2], 2, _look.tone(Color("dfe6ea"), 0.2))
			for px in range(3, block[2] - 2, 5):
				_pane(img, x + px, h - block[1] + 5, 2, 2)
		for px: int in [40, 70, 84]:
			var top := 10 + px % 9
			for y in range(top, h - 8):
				var red := (y - top) / 5 % 2 == 0 and y < top + 20
				var c := Color("d8483a") if red else Color("e8e6e0")
				_fill(img, left + px, y, 4, 1, _look.tone(c, 0.15))
			for i in 7:
				var puff := _look.tone(Color("f4f6f8"), 0.25)
				_fill(img, left + px + i * 4, maxi(0, top - 3 - i), 7, 3, puff)
	return img


## Eucaliptos plantados em fileiras: troncos claros e copas estreitas.
func _eucalyptus_rows() -> BackdropCanvas:
	var h := 38
	var img := _image(h)
	_fill(img, 0, h - 4, W, 4, _look.tone(Color("b07a4a")))
	var x := 0
	while x < W:
		if posmod(x, 256) > 62 and posmod(x, 256) < 170:
			x += 5  # Clareira: a fábrica aparece entre os talhões.
			continue
		var top := _rng.randi_range(1, 7)
		var trunk := Color("d8d0c0") if _rng.randf() < 0.6 else Color("b0a490")
		_fill(img, x, top + 6, 1, h - top - 8, _look.tone(trunk))
		for y: float in _span(top, top + 19):
			var half := _cut(2.6 * sin((y - top + 1) / 20.0 * PI)) + 1.0
			for px: float in _span(-half, half + _px):
				if _speck() < 0.72:
					var c := Color("6a9a78") if px < 0 else Color("4a7a5c")
					_dot(img, x + px, y, _look.tone(c))
		if _detail > 1:
			_fill(img, x + _px, top + 6, 1.0 - _px, h - top - 8, _look.tone(trunk.darkened(0.2)))
			for y in range(top + 9, h - 3, 4):
				_fill(img, x, y, 1, _px, _look.tone(trunk.darkened(0.35)))
		x += _rng.randi_range(4, 7)
	return img


## Barranco claro do porto, com o casario embaixo e a cidade no alto.
func _port_town() -> BackdropCanvas:
	var h := 64
	var img := _image(h)
	var edge := _wave([1, 3, 6])
	_ridge(img, _wave([1, 2, 3]), 34, 29, Color("7a7a70"), 0.45)
	for x: float in _span(0, W):
		var top := h - 37 - _cut(_at(edge, x) * 5.0)
		for y: float in _span(top, h):
			var c := (
				Color("e0d0a8") if _mod(_cut(x / 3.0) + _cut(y / 5.0), 4) > 0 else Color("c4b088")
			)
			if y < top + 4 or _speck() < 0.12:
				c = Color("5f9a4c")
			_dot(img, x, y, _look.tone(c, 0.12))
	var x := 0
	while x < W:
		var w := _rng.randi_range(9, 15)
		var tall := _rng.randi_range(7, 12)
		if _rng.randf() < 0.75:
			var wall := HOUSES[_rng.randi() % HOUSES.size()]
			_house(img, x, h - 39 - tall, w, tall + 4, wall, 0.12)
		x += w + _rng.randi_range(0, 9)
	x = 3
	while x < W - 16:
		var w := _rng.randi_range(16, 26)
		_house(img, x, h - 25, w, 25, HOUSES[_rng.randi() % HOUSES.size()], 0.0)
		x += w + (_rng.randi_range(0, 2) if _rng.randf() < 0.8 else 14)
	return img


## Rio Paraguai com camalotes e barcos de pesca.
func _paraguay_river() -> BackdropCanvas:
	var h := 14
	var img := _image(h)
	_flow(img, 2, h - 2, Color("6a8a8c"))
	_fill(img, 0, 0, W, 2, _look.tone(Color("a89a80")))
	for i in 10:
		var x := _rng.randi() % W
		var y := _rng.randi_range(5, h - 2)
		_fill(img, x, y, _rng.randi_range(8, 22), 2, _look.tone(Color("4f9a48")))
		_fill(img, x + 3, y - 1, 2, 1, _look.tone(Color("b48ad0")))
	for i in 3:
		_riverboat(img, i * 170 + _rng.randi_range(10, 120), h - 5)
	return img


## Rio transparente: pedras, cascatinhas de tufa e mata na margem.
func _clear_river() -> BackdropCanvas:
	var h := 28
	var img := _image(h)
	_fill(img, 0, h - 12, W, 12, _look.tone(Color("2fa8b8")))
	_canopy_strip_at(img, h - 11, 14)
	for i in 80:
		var y := _rng.randi_range(h - 9, h - 1)
		var c := Color("7ae0dc") if _rng.randf() < 0.7 else Color("1f7f98")
		Backdrop.draw_wave(img, _rng.randi() % W, y, _rng.randi_range(3, 10), _look.tone(c))
	for i in 8:
		var x := i * 64 + _rng.randi_range(0, 30)
		var w := _rng.randi_range(16, 32)
		for px in w:
			var drop := _rng.randi_range(4, 6)
			_fill(img, x + px, h - 9, 1, drop, _look.tone(Color("eef9fa")))
		_fill(img, x - 1, h - 10, w + 2, 1, _look.tone(Color("c8b48a")))
	return img


## Mata de copas grandes com a base em [param bottom].
func _canopy_strip_at(img: BackdropCanvas, bottom: int, tall: int) -> void:
	_fill(img, 0, bottom - 5, W, 5, _look.tone(JUNGLE.darkened(0.25)))
	var x := 0
	while x < W:
		var r := _rng.randi_range(3, 5)
		var c := LEAF.lerp(JUNGLE, _rng.randf())
		_crown(img, x, bottom - _rng.randi_range(4, tall - r), r, c, 0.03)
		x += _rng.randi_range(4, 7)


## Avenida de ipês floridos e palmeiras.
func _ipe_row() -> BackdropCanvas:
	var h := 26
	var img := _image(h)
	_fill(img, 0, h - 4, W, 4, _look.tone(Color("5fa048")))
	var x := 6
	while x < W:
		var kind := _rng.randf()
		var c := IPE_PURPLE if kind < 0.4 else IPE_YELLOW if kind < 0.7 else LEAF
		_ipe(img, x, h - 3, _rng.randi_range(13, 19), c)
		x += _rng.randi_range(13, 27)
	return img


func _ipe(img: BackdropCanvas, x: int, bottom: int, tall: int, c: Color) -> void:
	_fill(img, x, bottom - tall + 5, 2, tall - 5, _look.tone(Color("6a5444")))
	_crown(img, x - 4, bottom - tall + 6, 3, c.darkened(0.08), 0.0)
	_crown(img, x + 5, bottom - tall + 6, 3, c.darkened(0.12), 0.0)
	_crown(img, x + 1, bottom - tall + 3, 4, c, 0.0)
	for i in 6:
		_put(img, x + _rng.randi_range(-7, 8), bottom, _look.tone(c))


# --- Goiás --------------------------------------------------------------------


## O morro da Baleia: dorso comprido de pedra e campo, com a serra atrás.
func _whale_hill() -> BackdropCanvas:
	var h := 56
	var img := _image(h)
	_ridge(img, _wave([1, 2, 5]), 12, 20, Color("7a8f86"), 0.45)
	var stone := _wave([11, 23, 41])
	for x: float in _span(110, 420):
		var u := (x - 110) / 310.0
		# Cabeça alta e redonda à esquerda, dorso que cai devagar até a cauda.
		var tall := 46.0 * pow(sin(minf(u / 0.3, 1.0) * PI / 2.0), 0.6)
		if u > 0.3:
			tall = 46.0 * pow(1.0 - (u - 0.3) / 0.7, 0.8)
		var top := h - _cut(tall + 1.5 * sin(x * 0.21))
		for y: float in _span(top, h):
			var up := h - y
			var c := Color("8fa652") if _mod(x * 3 + y, 7) > 0 else Color("6f8a44")
			if up > 14 + _cut(_at(stone, x + up * 2) * 26.0):
				c = Color("a89c88") if u < 0.35 else Color("8a8074")
			if u > 0.45 and _mod(x + y, 2) == 0:
				c = c.darkened(0.14)
			_dot(img, x, y, _look.tone(c, 0.14))
	return img


## Vereda: linha de buritis no campo úmido e flores do cerrado.
func _vereda() -> BackdropCanvas:
	var h := 27
	var img := _image(h)
	_fill(img, 0, h - 7, W, 7, _look.tone(Color("a8b454")))
	_fill(img, 0, h - 8, W, 1, _look.tone(Color("c8cc78")))
	var x := 3
	while x < W:
		_crown(img, x, h - 8, 2, Color("4f8a44"), 0.0)
		x += _rng.randi_range(5, 12)
	x = 8
	while x < W:
		for i in _rng.randi_range(2, 5):
			_buriti(img, x, h - 7, _rng.randi_range(10, 18))
			x += _rng.randi_range(5, 10)
		x += _rng.randi_range(14, 52)
	for i in 90:
		var c := Color("f4f0e4") if _rng.randf() < 0.6 else Color("c86ab4")
		_put(img, _rng.randi() % W, h - _rng.randi_range(1, 6), _look.tone(c))
	return img


## Hotéis de Caldas Novas e o topo plano da serra.
func _hotels() -> BackdropCanvas:
	var h := 50
	var img := _image(h)
	for x: float in _span(0, W):
		var u := absf(x - 256.0) / 256.0
		var tall := _cut(27.0 * smoothstep(1.0, 0.55, u)) + 10
		_fill(img, x, h - tall, _px, tall, _look.tone(Color("5f8a5e"), 0.4))
		_fill(img, x, h - tall, _px, 2, _look.tone(Color("7aa070"), 0.4))
	var x := 5
	while x < W - 24:
		var w := _rng.randi_range(14, 24)
		var top := _rng.randi_range(8, 26)
		var wall: Color = [Color("f0e0c0"), Color("e8a878"), Color("d8e4e8"), Color("f4f0e8")][
			_rng.randi() % 4
		]
		_base._building(img, _look, _rng, x, top, w, h, wall, 0.08, true)
		x += w + _rng.randi_range(6, 26)
	return img


## Parque de águas quentes: toboáguas coloridos, piscinas e vapor.
func _water_park() -> BackdropCanvas:
	var h := 32
	var img := _image(h)
	_fill(img, 0, h - 6, W, 6, _look.tone(Color("e4d8bc")))
	for left in [24, 200, 366]:
		var pool: int = left
		_fill(img, pool + 34, h - 5, 80, 4, _look.tone(Color("2fb0d0")))
		_fill(img, pool + 38, h - 5, 70, 1, _look.tone(Color("9aeaf0")))
		for i in 3:
			_fill(img, pool + i * 9, 5, 1, h - 9, _look.tone(Color("a8b0b8")))
		_fill(img, pool - 2, 4, 24, 2, _look.tone(Color("d8dde0")))
		for i in 9:
			_fill(img, pool + 9 - i, 3 - i / 3, 1 + i * 2 - i, 1, _look.tone(Color("e2483c")))
		var paints: Array[Color] = [Color("e8483c"), Color("f2c838"), Color("3a8ad0")]
		for k in 3:
			var tone := _look.tone(paints[k])
			for px in 62:
				var t := px / 61.0
				var y := 6 + int(t * (h - 14)) + int(3.0 * sin(t * TAU * 1.5 + k * 1.8))
				_fill(img, pool + 18 + px, mini(y, h - 6), 1, 3, tone)
		for i in 7:
			var steam := _look.tone(Color("f8fafa"), 0.1)
			_fill(
				img, pool + 40 + _rng.randi_range(0, 64), h - _rng.randi_range(8, 17), 5, 1, steam
			)
	return img


## A matriz de duas torres quadradas entre casas brancas de janela azul.
func _colonial_town() -> BackdropCanvas:
	var h := 38
	var img := _image(h)
	_canopy_low(img, 15)
	var x := 0
	while x < W:
		var w := _rng.randi_range(15, 24)
		_white_house(img, x, h - _rng.randi_range(10, 12), w)
		x += w + (_rng.randi_range(0, 3) if _rng.randf() < 0.75 else 14)
	for left in [90, 346]:
		_mother_church(img, left, h)
	return img


func _white_house(img: BackdropCanvas, x: int, y: int, w: int) -> void:
	var trims: Array[Color] = [Color("2f6ab0"), Color("2a8a5a"), Color("c8483c"), Color("e0a030")]
	var trim := _look.tone(trims[_rng.randi() % trims.size()])
	var h := img.get_height()
	_fill(img, x, y, w, h - y, _look.tone(Color("f6f2e6")))
	_fill(img, x + w - 1, y, 1, h - y, _look.tone(Color("c4bca8")))
	for i in 3:
		_fill(img, x - 1 + i, y - 1 - i, w + 2 - i * 2, 1, _look.tone(ROOF.lightened(i * 0.06)))
	for px in range(2, w - 3, 5):
		var door := px == 7
		_fill(img, x + px, y + 3, 3, h - y - 3 if door else 4, trim)
		if _detail > 1:
			_fill(
				img, x + px - _px, y + 3.0 - _px, 3.0 + 2.0 * _px, _px, _look.tone(Color("d8d2c0"))
			)
			_fill(img, x + px + 1, y + 4, 1, 2, _window())
			_fill(img, x + px + 1.5 - _px * 0.5, y + 3, _px, 4, trim.darkened(0.35))
	if _detail > 1:
		_tiles(img, x - 1, y - 2, w + 2, 2, 0.0)
		_fill(img, x, y, w - 1, _px, _look.tone(Color("bdb6a4")))
		_fill(img, x, h - 1.0 - _px, w, _px, trim)


func _mother_church(img: BackdropCanvas, x: int, bottom: int) -> void:
	var white := _look.tone(Color("f8f4ea"))
	var shade := _look.tone(Color("c8c0ae"))
	var blue := _look.tone(Color("2f6ab0"))
	_fill(img, x + 9, bottom - 24, 30, 24, white)
	for i in 8:
		_fill(img, x + 9 + i * 2, bottom - 25 - i, 30 - i * 4, 1, _look.tone(ROOF))
	for side in [0, 36]:
		_fill(img, x + side, bottom - 30, 12, 30, white)
		_fill(img, x + side + 10, bottom - 30, 2, 30, shade)
		for i in 4:
			_fill(img, x + side - 1 + i, bottom - 31 - i, 14 - i * 2, 1, _look.tone(ROOF))
		_fill(img, x + side + 4, bottom - 27, 3, 5, blue)
		_fill(img, x + side + 4, bottom - 15, 3, 5, blue)
	for px: int in [15, 22, 29]:
		_fill(img, x + px, bottom - 19, 4, 6, blue)
	_fill(img, x + 21, bottom - 10, 6, 10, _look.tone(Color("6a4428")))
	if _detail > 1:
		# Folhas das portas e janelas, cornijas e as telhas em fileiras.
		_fill(img, x + 24.0 - _px, bottom - 10, _px, 10, _look.tone(Color("3a2416")))
		for px: int in [15, 22, 29]:
			_fill(img, x + px + 2.0 - _px, bottom - 19, _px, 6, _look.tone(Color("1f4a80")))
			_fill(img, x + px - _px, bottom - 19.0 - _px, 4.0 + 2.0 * _px, _px, shade)
		for side in [0, 36]:
			_fill(img, x + side - _px, bottom - 19, 12.0 + 2.0 * _px, _px, shade)
			_fill(img, x + side + 6.0 - _px, bottom - 36, _px, 2, shade)
			_fill(img, x + side + 5.5 - _px, bottom - 35.5, 1.0 + _px, _px, shade)
			for i in 4:
				_fill(
					img,
					x + side - 1 + i,
					bottom - 31 - i,
					14 - i * 2,
					_px,
					_look.tone(ROOF.darkened(0.2))
				)
		for i in 8:
			_fill(
				img, x + 9 + i * 2, bottom - 25 - i, 30 - i * 4, _px, _look.tone(ROOF.darkened(0.2))
			)


## Parque com lago, ipês e o relógio art déco de Goiânia.
func _deco_park() -> BackdropCanvas:
	var h := 34
	var img := _image(h)
	_water(img, h - 6)
	_fill(img, 0, h - 9, W, 3, _look.tone(Color("5fa048")))
	var x := 4
	while x < W:
		var c := IPE_YELLOW if _rng.randf() < 0.35 else LEAF.darkened(_rng.randf() * 0.15)
		_ipe(img, x, h - 7, _rng.randi_range(11, 16), c)
		x += _rng.randi_range(11, 24)
	for left in [120, 376]:
		var tower: int = left
		var pale := _look.tone(Color("f4ecd8"))
		var dark := _look.tone(Color("b0a488"))
		_fill(img, tower - 5, h - 10, 20, 3, pale)
		for step in 3:
			var w := 10 - step * 2
			_fill(img, tower + step, h - 16 - step * 7, w, 8, pale)
			_fill(img, tower + step + w - 2, h - 16 - step * 7, 2, 8, dark)
			_fill(img, tower + step + w / 2 - 1, h - 15 - step * 7, 1, 6, dark)
		_fill(img, tower + 2, h - 33, 6, 5, _look.glow(Color("fff2c0")))
		_fill(img, tower + 4, h - 32, 1, 3, _look.tone(Color("2a2c34")))
	return img
