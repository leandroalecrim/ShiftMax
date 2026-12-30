class_name BackdropNorte
extends BackdropRegion
## Fundos das corridas do Norte (Tocantins, Pará e Amazonas).
##
## "pasto": capoeira e gado atrás da cerca. "ruinas": serra e a igreja de
## pedra inacabada de Natividade. "jalapao": mesas de pedra e dunas douradas.
## "lago": Palmas, com a serra e a ponte sobre o lago. "castanhal": mata com
## castanheiras acima das copas e o encontro de dois rios. "atalaia": farol,
## mar e barracas em palafitas. "ver_o_peso": mercado de ferro e barcos na
## baía. "ponta_de_areia": morro verde e praia branca de rio. "bumbodromo":
## arquibancadas do boi vermelho e do boi azul. "igapo": mata alagada e casas
## flutuantes. "cachoeiras": quedas d'água na mata. "manaus": teatro de cúpula
## e o encontro das águas escuras com as barrentas.

const STYLES := [
	"pasto",
	"ruinas",
	"jalapao",
	"lago",
	"castanhal",
	"atalaia",
	"ver_o_peso",
	"ponta_de_areia",
	"bumbodromo",
	"igapo",
	"cachoeiras",
	"manaus"
]
const RED := Color("d8323a")
const BLUE := Color("2f62c8")


func _pair(style: String) -> Array[BackdropCanvas]:
	var out: Array[BackdropCanvas] = []
	match style:
		"pasto":
			out = [_woods(26, 0.3), _pasture()]
		"ruinas":
			out = [_range(52, Color("6f8a5a")), _ruins()]
		"jalapao":
			out = [_tablelands(), _golden_dunes()]
		"lago":
			out = [_lake_city(), _lake_bridge()]
		"castanhal":
			out = [_nut_forest(), _river_bank(Color("a88a5c"), 2)]
		"atalaia":
			out = [_lighthouse_sea(), _stilt_bars()]
		"ver_o_peso":
			out = [_waterfront(50), _iron_market()]
		"ponta_de_areia":
			out = [_green_hill(), _sandbar()]
		"bumbodromo":
			out = [_woods(22, 0.35), _arena()]
		"igapo":
			out = [_woods(34, 0.3), _flooded_forest()]
		"cachoeiras":
			out = [_waterfalls(), _understory()]
		_:
			out = [_theater_city(), _meeting_of_waters()]
	return out


# --- Matas --------------------------------------------------------------------


## Castanheiras: tronco reto e claro, copa muito acima da mata.
func _nut_forest() -> BackdropCanvas:
	var h := 58
	var img := _image(h)
	_canopy(img, 16, 26, JUNGLE.lightened(0.05), 0.3)
	var x := 14
	while x < W - 10:
		var top := _rng.randi_range(8, 20)
		_fill(img, x - 1, top, 3, h - top, _look.tone(Color("a08c74"), 0.15))
		_fill(img, x + 1, top, 1, h - top, _look.tone(Color("6e5c4a"), 0.15))
		for side in [-1, 1]:
			for i in 6:
				_put(img, x + side * i, top + 8 - i, _look.tone(Color("8a765e"), 0.15))
			_crown(img, x + side * 6, top + 2, 5, JUNGLE, 0.12)
		_crown(img, x, top, 6, JUNGLE.lightened(0.05), 0.12)
		x += _rng.randi_range(34, 72)
	_canopy(img, 9, 15, JUNGLE.darkened(0.1), 0.1)
	return img


## Rio barrento ou escuro, com margem de mata e [param boats] barcos.
func _river_bank(water: Color, boats: int) -> BackdropCanvas:
	var img := _image(20)
	_canopy_strip(img, 9, 7)
	_flow(img, 9, 8, water)
	for i in boats:
		_riverboat(img, i * W / boats + _rng.randi_range(30, 150), 14)
	_fill(img, 0, 17, W, 3, _look.tone(Color("5a8a42")))
	return img


## Árvores dentro d'água e casas flutuantes de madeira.
func _flooded_forest() -> BackdropCanvas:
	var h := 32
	var img := _image(h)
	_flow(img, h - 9, 9, Color("5a5a3c"))
	var x := 0
	while x < W:
		var r := _rng.randi_range(3, 6)
		var top := _rng.randi_range(1, 9)
		_fill(img, x, top + r, 1 + r / 4, h - 7 - top - r, _look.tone(Color("8a7a62")))
		# Reflexo do tronco.
		_fill(img, x, h - 6, 1, 4, _look.tone(Color("3a3f2c")))
		_crown(img, x, top + r, r, JUNGLE.lightened(_rng.randf() * 0.15), 0.05)
		x += _rng.randi_range(7, 19)
	for i in 4:
		_floating_house(img, i * 128 + _rng.randi_range(10, 90), h - 5)
	return img


func _floating_house(img: BackdropCanvas, x: int, y: int) -> void:
	var wall: Color = [Color("4f9ac0"), Color("e0b04a"), Color("cf6a58"), Color("8ab87a")][
		_rng.randi() % 4
	]
	_fill(img, x - 2, y, 24, 2, _look.tone(WOOD.darkened(0.2)))
	_fill(img, x + 1, y - 7, 17, 7, _look.tone(wall))
	_fill(img, x + 1, y - 7, 1, 7, _look.tone(wall.lightened(0.3)))
	for i in 3:
		_fill(
			img, x - 1 + i, y - 8 - i, 21 - i * 2, 1, _look.tone(Color("b8bcc0").darkened(i * 0.1))
		)
	_fill(img, x + 8, y - 5, 3, 5, _look.tone(WOOD.darkened(0.35)))
	_pane(img, x + 3, y - 5, 3, 2)
	_pane(img, x + 13, y - 5, 3, 2)


## Paredão coberto de mata com quedas d'água largas e espuma na base.
func _waterfalls() -> BackdropCanvas:
	var h := 54
	var img := _image(h)
	var edge := _wave([1, 2, 4])
	_canopy(img, 34, 52, JUNGLE.lightened(0.05), 0.28)
	var drops := [40, 158, 300, 414]
	for i in drops.size():
		var x: int = drops[i]
		var w := _rng.randi_range(18, 34)
		var top := h - 38 + int(edge[x] * 8.0)
		for px: float in _span(-7, w + 7):
			var rough := _cut(2.0 * sin(px * 0.7 + x))
			var c := Color("6a5a4c") if _mod(px * 3, 7) > 2 else Color("83705e")
			_fill(img, x + px, top + rough, _px, h - top, _look.tone(c, 0.12))
		for px: float in _span(0, w):
			if floori(px) % 9 == 7:
				continue
			for y: float in _span(top - 1, h):
				var bright := _mod(px * 5 + _cut(y / 3.0), 4)
				var c := Color("f6fbfc") if bright < 2 else Color("c4dfe8")
				_dot(img, x + px, y, _look.tone(c, 0.06))
		# Mata que avança sobre as bordas da pedra.
		for k in 12:
			var bx := x + (-8 if k % 2 == 0 else w + 7) + _rng.randi_range(-3, 3)
			_crown(img, bx, top - 1 + k * 3, 4, JUNGLE.lightened(0.05), 0.15)
		for k in 16:
			var fx := x + _rng.randi_range(-8, w + 6)
			_fill(img, fx, h - _rng.randi_range(2, 7), 4, 2, _look.tone(Color("eaf4f6"), 0.05))
	return img


## Folhagem larga da beira da mata, com palmeiras de açaí.
func _understory() -> BackdropCanvas:
	var h := 30
	var img := _image(h)
	_canopy(img, 6, 11, JUNGLE.darkened(0.12), 0.0)
	var x := 5
	while x < W:
		_acai(img, x, h - 3, _rng.randi_range(12, 21))
		x += _rng.randi_range(16, 44)
	return img


## Açaizeiro: touceira de troncos finos com folhas caídas.
func _acai(img: BackdropCanvas, x: int, bottom: int, tall: int) -> void:
	if _detail > 1:
		for stem in 3:
			var lean := stem * 4 - 4
			var top := bottom - tall + (stem * 5) % 9
			for y: float in _span(top, bottom):
				var bend := lean * float(bottom - y) / tall
				_fill(img, x + bend, y, 2.0 * _px, _px, _look.tone(Color("9a8a70")))
				if roundi(y * _detail) % 4 == 0:
					_fill(img, x + bend, y, 2.0 * _px, _px, _look.tone(Color("c4b89c")))
			var green := _look.tone(LEAF.lightened(0.05 * stem))
			_fronds(img, Vector2(x + lean, top), 7.0, green, green.darkened(0.25))
		return
	for stem in 2:
		var lean := stem * 5 - 2
		var top := bottom - tall + stem * 5
		for y in range(top, bottom):
			var t := float(bottom - y) / tall
			_put(img, x + int(lean * t), y, _look.tone(Color("9a8a70")))
		var leaf := _look.tone(LEAF.lightened(0.06 * stem))
		for side in [-1, 1]:
			for i in 7:
				_put(img, x + lean + side * i, top + i * i / 7 - 1, leaf)
				_put(img, x + lean + side * i / 2, top - 2 + i * i / 9, leaf)


# --- Tocantins ----------------------------------------------------------------


## Pasto com cerca, bois brancos e buritis.
func _pasture() -> BackdropCanvas:
	var h := 24
	var img := _image(h)
	_fill(img, 0, h - 6, W, 6, _look.tone(Color("86b04e")))
	_fill(img, 0, h - 6, W, 1, _look.tone(Color("a8c86a")))
	var x := 20
	while x < W:
		_buriti(img, x, h - 5, _rng.randi_range(10, 16))
		x += _rng.randi_range(40, 90)
	for i in 13:
		_zebu(img, i * 39 + _rng.randi_range(0, 22), h - 3 + _rng.randi() % 2)
	for px in range(0, W, 16):
		_fill(img, px, h - 7, 1, 6, _look.tone(WOOD))
	for wire in 2:
		_fill(img, 0, h - 6 + wire * 2, W, 1, _look.tone(Color("6f6a58")))
	return img


func _zebu(img: BackdropCanvas, x: int, y: int) -> void:
	var hide := _look.tone(Color("f0ece0") if _rng.randf() < 0.75 else Color("a8714a"))
	var dark := _look.tone(Color("8a8274"))
	_fill(img, x, y - 5, 9, 3, hide)
	_fill(img, x + 6, y - 6, 2, 1, hide)
	_fill(img, x + 9, y - 5, 2, 2, hide)
	_put(img, x + 10, y - 6, dark)
	for leg in [0, 2, 6, 8]:
		_fill(img, x + leg, y - 2, 1, 2, dark)
	if _detail > 1:
		# Pernas mais finas, barriga na sombra, orelha e rabo.
		_fill(img, x + 1, y - 2.0 - _px, 7, _px, hide.darkened(0.25))
		_fill(img, x, y - 5, 9, _px, hide.lightened(0.3))
		_fill(img, x - _px, y - 5, _px, 2.0 + _px, dark)
		_dot(img, x + 9, y - 5, dark)
		_dot(img, x + 10.0 + _px, y - 4.0 - _px, Color("2a2420"))


## A igreja de pedra sem telhado, entre casas baixas e mangueiras.
func _ruins() -> BackdropCanvas:
	var h := 36
	var img := _image(h)
	_canopy_low(img, 9)
	var x := 0
	while x < W:
		var w := _rng.randi_range(14, 24)
		if absi(x - 128) > 44 and absi(x - 384) > 44 and _rng.randf() < 0.7:
			_house(img, x, h - 10, w, 10, HOUSES[_rng.randi() % HOUSES.size()], 0.0)
		x += w + _rng.randi_range(2, 14)
	for left in [104, 360]:
		_stone_church(img, left, h - 34)
	return img


func _stone_church(img: BackdropCanvas, x: int, y: int) -> void:
	var h := img.get_height()
	for px in 48:
		# Empena partida: sobe até o meio e cai em degraus.
		var gable := 16 - absi(px - 24) if absi(px - 24) < 15 else 0
		var crumble := int(2.0 * sin(px * 1.3) + 1.5 * sin(px * 0.45))
		var top := y + 17 - gable + crumble
		for py in range(top, h):
			var brick := (px / 4 + py / 3) % 3
			var c := Color("a8896a").lerp(Color("7a6350"), brick * 0.35)
			if (py % 3 == 0) or (px + (py / 3) * 2) % 5 == 0:
				c = c.darkened(0.22)
			_put(img, x + px, py, _look.tone(c))
	var hole := _look.tone(_look.palette.sky_horizon)
	for arch: Array in [[20, 18, 8, 16], [7, 22, 5, 7], [36, 22, 5, 7], [22, 10, 4, 5]]:
		_fill(img, x + arch[0], y + arch[1], arch[2], arch[3], hole)
		_fill(img, x + arch[0] + 1, y + arch[1] - 1, arch[2] - 2, 1, hole)


## Dunas douradas do Jalapão com veredas de buriti.
func _golden_dunes() -> BackdropCanvas:
	var h := 22
	var img := _image(h)
	var edge := _wave([2, 3, 7])
	for x: float in _span(0, W):
		var tall := _cut(4.0 + _at(edge, x) * 13.0)
		var slope := _at(edge, x + 2) - _at(edge, x - 2)
		for y: float in _span(h - tall, h):
			var c := Color("e8a850") if slope > 0.0 else Color("c07c38")
			if y - h + tall < 2:
				c = Color("f8cc7a")
			elif _mod(x + y, 2) == 0 and absf(slope) < 0.02:
				c = Color("d89444")
			_dot(img, x, y, _look.tone(c))
	for i in 9:
		_buriti(img, i * 57 + _rng.randi_range(0, 30), h - 1, _rng.randi_range(9, 14))
	_fill(img, 0, h - 2, W, 2, _look.tone(Color("9a9a4a")))
	return img


## Serra do Lajeado e as torres espaçadas de Palmas.
func _lake_city() -> BackdropCanvas:
	var h := 48
	var img := _image(h)
	_ridge(img, _wave([1, 2, 4]), 18, 26, Color("5f8a62"), 0.35)
	var x := 130
	while x < 420:
		var w := _rng.randi_range(8, 13)
		var top := _rng.randi_range(12, 32)
		_base._building(
			img, _look, _rng, x, top, w, h, TOWERS[_rng.randi() % TOWERS.size()], 0.1, true
		)
		x += w + _rng.randi_range(3, 18)
	_canopy_edge(img, 7)
	return img


## Ponte baixa e comprida sobre o lago, com postes.
func _lake_bridge() -> BackdropCanvas:
	var h := 22
	var img := _image(h)
	_water(img, h - 11)
	var deck := h - 14
	_fill(img, 0, deck, W, 2, _look.tone(Color("e6e8e6")))
	_fill(img, 0, deck + 2, W, 1, _look.tone(Color("8a9298")))
	for x in range(4, W, 18):
		_fill(img, x, deck + 3, 3, 6, _look.tone(Color("b4bcc0")))
		_fill(img, x + 2, deck + 3, 1, 6, _look.tone(Color("7a848c")))
	for x in range(12, W, 36):
		_fill(img, x, deck - 7, 1, 7, _look.tone(Color("6a7278")))
		_fill(img, x - 2, deck - 7, 5, 1, _look.glow(Color("ffe9a0")))
	for i in 3:
		_base._boat(img, _look, _rng, i * 170 + _rng.randi_range(0, 90), h - 2)
	return img


# --- Pará ---------------------------------------------------------------------


## Mar aberto e largo, com o farol na ponta.
func _lighthouse_sea() -> BackdropCanvas:
	var h := 44
	var img := _image(h)
	_water(img, h - 11)
	for x: float in _span(330, 440):
		var u := (x - 385) / 55.0
		var tall := _cut(7.0 * sqrt(1.0 - u * u))
		_fill(img, x, h - 11 - tall, _px, tall + 1, _look.tone(Color("5a9a5a"), 0.15))
	for y: float in _span(8, h - 14):
		var half := 2 + floori((y - 8) / 12.0)
		var band := floori((y - 8) / 6.0) % 2 == 0
		var c := _look.tone(Color("f6f4ec") if band else RED, 0.1)
		_fill(img, 384 - half, y, half * 2 + 1, _px, c)
	_fill(img, 382, 3, 5, 5, _look.glow(Color("ffe9a0")))
	_fill(img, 381, 2, 7, 1, _look.tone(Color("3a3f4a"), 0.1))
	return img


## Barracas de praia sobre estacas, com escada e telhado de palha.
func _stilt_bars() -> BackdropCanvas:
	var h := 28
	var img := _image(h)
	_fill(img, 0, h - 5, W, 5, _look.tone(Color("e2cfa0")))
	_fill(img, 0, h - 5, W, 1, _look.tone(Color("f6ecd0")))
	var x := 6
	while x < W - 34:
		var w := _rng.randi_range(24, 34)
		_stilt_hut(img, x, h - 2, w)
		x += w + _rng.randi_range(14, 52)
	return img


func _stilt_hut(img: BackdropCanvas, x: int, bottom: int, w: int) -> void:
	var floor_y := bottom - 10
	for px in range(1, w, 5):
		_fill(img, x + px, floor_y, 1, 10, _look.tone(WOOD))
	_fill(img, x + 1, floor_y + 5, w - 2, 1, _look.tone(WOOD.darkened(0.2)))
	_fill(img, x, floor_y, w, 1, _look.tone(WOOD.lightened(0.2)))
	_fill(img, x + 2, floor_y - 6, w - 4, 6, _look.tone(Color("5a4632")))
	var paint: Color = [Color("e8b04a"), Color("3f9ac0"), Color("d8685a")][_rng.randi() % 3]
	_fill(img, x + 2, floor_y - 3, w - 4, 3, _look.tone(paint))
	for i in range(4, w - 4, 6):
		_pane(img, x + i, floor_y - 5, 3, 2)
	for i in 6:
		var straw := Color("c8a45c").darkened(i * 0.05)
		_fill(img, x + 5 - i, floor_y - 12 + i, w - 10 + i * 2, 1, _look.tone(straw))
		if _detail > 1:
			for px: float in _span(5 - i, w - 5 + i):
				if _speck() < 0.4:
					_fill(img, x + px, floor_y - 12 + i, _px, 1, _look.tone(straw.darkened(0.2)))
	for i in 8:
		_put(img, x + w + i / 2, floor_y + i, _look.tone(WOOD))


## Mercado azul de ferro com quatro torres, casario e velas no cais.
func _iron_market() -> BackdropCanvas:
	var h := 40
	var img := _image(h)
	_flow(img, h - 9, 9, Color("8c7a58"))
	_fill(img, 0, h - 11, W, 3, _look.tone(Color("a8a294")))
	var x := 0
	while x < W:
		var w := _rng.randi_range(12, 18)
		var tall := _rng.randi_range(9, 13)
		_house(img, x, h - 11 - tall, w, tall, HOUSES[_rng.randi() % HOUSES.size()], 0.05)
		x += w
	for left in [90, 346]:
		_market(img, left, h - 11)
	for i in 9:
		_sailboat(img, i * 57 + _rng.randi_range(0, 34), h - 4)
	return img


func _market(img: BackdropCanvas, x: int, bottom: int) -> void:
	var wall := _look.tone(Color("7fa8c8"))
	var pale := _look.tone(Color("c4d8e4"))
	var roof := _look.tone(Color("4a6a8a"))
	_fill(img, x, bottom - 12, 70, 12, wall)
	for i in 4:
		_fill(img, x - 1 + i, bottom - 13 - i, 72 - i * 2, 1, roof)
	for px in range(9, 62, 7):
		_fill(img, x + px, bottom - 9, 4, 6, pale)
		_pane(img, x + px + 1, bottom - 8, 2, 5)
	for side in [-3, 64]:
		_fill(img, x + side, bottom - 18, 9, 18, wall)
		_fill(img, x + side, bottom - 18, 1, 18, pale)
		_pane(img, x + side + 3, bottom - 14, 3, 6)
		# Pináculo de escamas.
		for i in 10:
			var half := maxi(0, 5 - i / 2)
			_fill(img, x + side + 4 - half, bottom - 19 - i, half * 2 + 1, 1, roof)
		_put(img, x + side + 4, bottom - 29, pale)
	if _detail > 1:
		# Escamas dos pináculos, juntas do telhado e o lambrequim do beiral.
		for side in [-3, 64]:
			for i in 9:
				var half := maxi(0, 4 - i / 2)
				for px in range(-half, half + 1):
					_dot(img, x + side + 4.0 + px + (i % 2) * _px, bottom - 19 - i, pale)
		for px in range(1, 69, 3):
			_fill(img, x + px, bottom - 16, _px, 3, roof.darkened(0.2))
		for px: float in _span(0, 70, 2.0 * _px):
			_dot(img, x + px, bottom - 12, pale)


func _sailboat(img: BackdropCanvas, x: int, y: int) -> void:
	var sail: Color = [Color("e2703a"), Color("3a8ac0"), Color("e8c04a"), Color("c8443c")][
		_rng.randi() % 4
	]
	for i in 11:
		_fill(img, x + 5 - i / 2, y - 13 + i, 1 + i * 2 / 3, 1, _look.tone(sail))
	_fill(img, x + 5, y - 14, 1, 14, _look.tone(WOOD))
	_fill(img, x, y - 1, 14, 2, _look.tone(Color("3a7a9a")))
	_fill(img, x, y - 1, 14, 1, _look.tone(Color("f0ece0")))


## Morro verde isolado e a outra margem do Tapajós, baixa e longe.
func _green_hill() -> BackdropCanvas:
	var h := 44
	var img := _image(h)
	_water(img, h - 9)
	for x: float in _span(0, W):
		var bank := 4 + _cut(2.0 * sin(x * TAU * 3.0 / W))
		_fill(img, x, h - 9 - bank, _px, bank, _look.tone(JUNGLE, 0.4))
	for x: float in _span(50, 270):
		var u := (x - 150) / 110.0
		var tall := _cut(34.0 * exp(-u * u * 5.0) + 3.0)
		for y: float in _span(h - 9 - tall, h - 8):
			var c := Color("5f9a4c")
			if u > 0.05 + sin(y * 0.6) * 0.05:
				c = Color("457c3e")
			if _speck() < 0.16:
				c = c.darkened(0.2)
			_dot(img, x, y, _look.tone(c, 0.12))
	return img


## Praia branca de rio: areia, cabanas de palha, canoas e água azul.
func _sandbar() -> BackdropCanvas:
	var h := 22
	var img := _image(h)
	_fill(img, 0, h - 11, W, 11, _look.tone(Color("2f9ac4")))
	_fill(img, 0, h - 8, W, 1, _look.tone(Color("7ad4dc")))
	var edge := _wave([1, 3, 6])
	for x: float in _span(0, W):
		var y := h - 6 + _cut(_at(edge, x) * 3.0)
		_fill(img, x, y - 1, _px, 1, _look.tone(Color("a8e6e4")))
		_fill(img, x, y, _px, h - y, _look.tone(Color("f6eed8")))
	for i in 7:
		var x := i * 73 + _rng.randi_range(0, 40)
		_fill(img, x + 6, h - 12, 1, 10, _look.tone(WOOD))
		for k in 5:
			var straw := Color("c8a45c").darkened(k * 0.06)
			_fill(img, x + 6 - k * 2, h - 16 + k, 1 + k * 4, 1, _look.tone(straw))
	for i in 5:
		var x := i * 102 + _rng.randi_range(0, 60)
		var hull: Color = [RED, BLUE, Color("e8c04a")][_rng.randi() % 3]
		_fill(img, x, h - 7, 14, 1, _look.tone(hull))
		_fill(img, x + 2, h - 6, 10, 1, _look.tone(hull.darkened(0.3)))
	return img


# --- Amazonas -----------------------------------------------------------------


## Arena do festival: arquibancada vermelha, azul, refletores e bandeiras.
func _arena() -> BackdropCanvas:
	var h := 46
	var img := _image(h)
	_canopy_low(img, 10)
	for half in 2:
		var team := RED if half == 0 else BLUE
		var left := half * 256 + 16
		for step in 8:
			var y := h - 4 - step * 3
			var x0 := left + step * 4
			var w := 224 - step * 8
			_fill(img, x0, y - 3, w, 3, _look.tone(team.darkened(0.1 + 0.04 * step), 0.04))
			for px in range(x0, x0 + w, 2):
				var fan := _rng.randf()
				if fan < 0.42:
					var c := Color("f4e8d8") if fan < 0.16 else team.lightened(0.3)
					_put(img, px, y - 3, _look.glow(c).lerp(_look.tone(c), 0.6))
		_fill(img, left + 32, h - 31, 160, 2, _look.tone(Color("e8eaec"), 0.04))
		# Emblema do boi: coração vermelho ou estrela azul.
		_emblem(img, left + 112, h - 19, half == 0)
		for px in range(left + 34, left + 190, 13):
			_fill(img, px, h - 37, 1, 7, _look.tone(Color("c8ccd0")))
			_fill(img, px + 1, h - 37, 5, 3, _look.tone(team))
		for tower in [left - 6, left + 226]:
			_fill(img, tower, 5, 2, h - 5, _look.tone(Color("8a9298")))
			_fill(img, tower - 4, 1, 10, 4, _look.glow(Color("fff4c8")))
	return img


func _emblem(img: BackdropCanvas, cx: int, cy: int, heart: bool) -> void:
	_fill(img, cx - 13, cy - 9, 27, 18, _look.tone(Color("f4f4f0")))
	for y: float in _span(-7, 8):
		for x: float in _span(-8, 9):
			var inside := false
			if heart:
				var u := x / 7.0
				var v := -(y - 1) / 6.5
				var k := u * u + v * v - 1.0
				inside = k * k * k - u * u * v * v * v < 0.0
			else:
				var a := atan2(y, x) + PI / 2.0
				var spike := absf(fposmod(a, TAU / 5.0) - TAU / 10.0) / (TAU / 10.0)
				inside = Vector2(x, y).length() < 3.0 + 5.0 * spike * spike
			if inside:
				_dot(img, cx + x, cy + y, _look.tone(RED if heart else BLUE))


## Torres de Manaus e o teatro cor-de-rosa com a cúpula de escamas.
func _theater_city() -> BackdropCanvas:
	var h := 56
	var img := _image(h)
	var x := 0
	while x < W:
		var w := _rng.randi_range(7, 12)
		var top := _rng.randi_range(12, 34)
		var tone := TOWERS[_rng.randi() % TOWERS.size()]
		_base._building(img, _look, _rng, x, top, w, h, tone, 0.3, false)
		x += w + _rng.randi_range(0, 8)
	_canopy_edge(img, 12)
	for left in [70, 326]:
		_theater(img, left, h)
	return img


func _theater(img: BackdropCanvas, x: int, bottom: int) -> void:
	var wall := _look.tone(Color("d8887c"))
	var white := _look.tone(Color("f6ece0"))
	var shade := _look.tone(Color("a8605a"))
	_fill(img, x, bottom - 26, 80, 26, wall)
	_fill(img, x + 72, bottom - 26, 8, 26, shade)
	_fill(img, x - 1, bottom - 27, 82, 2, white)
	_fill(img, x, bottom - 14, 80, 1, white)
	for px in range(4, 76, 8):
		for row in 2:
			_fill(img, x + px, bottom - 23 + row * 12, 4, 8, white)
			_pane(img, x + px + 1, bottom - 22 + row * 12, 2, 7)
	# Frontão e cúpula verde, amarela e azul.
	for i in 7:
		_fill(img, x + 26 + i * 2, bottom - 28 - i, 28 - i * 4, 1, white)
	_fill(img, x + 28, bottom - 36, 24, 6, white)
	var scales: Array[Color] = [Color("2a8a5a"), Color("e8c040"), Color("2f68b0")]
	for y in 14:
		var half := int(13.0 * sqrt(1.0 - pow((13.0 - y) / 14.0, 2.0)))
		for px in range(-half, half + 1):
			var c := scales[posmod(px / 3 + y / 3, 3)]
			_put(img, x + 40 + px, bottom - 50 + y, _look.tone(c.darkened(0.2) if px > 5 else c))
	_fill(img, x + 38, bottom - 54, 5, 4, white)
	_fill(img, x + 40, bottom - 56, 1, 3, _look.tone(Color("e8c040")))
	if _detail > 1:
		# Balaustrada, colunas do frontão e as cornijas.
		for px: float in _span(0, 80, 1.0):
			_fill(img, x + px, bottom - 28, _px, 1, white)
		_fill(img, x, bottom - 28.0 - _px, 80, _px, white)
		_fill(img, x, bottom - 25, 80, _px, shade)
		_fill(img, x, bottom - 13, 80, _px, shade)
		for px in range(30, 52, 4):
			_fill(img, x + px, bottom - 35, 2, 5, wall)
			_fill(img, x + px, bottom - 35, _px, 5, shade)


## Encontro das águas: rio Negro escuro de um lado, Solimões do outro.
func _meeting_of_waters() -> BackdropCanvas:
	var h := 22
	var img := _image(h)
	_flow(img, h - 12, 6, Color("2c3440"))
	_flow(img, h - 7, 7, Color("b89462"))
	var edge := _wave([3, 7, 13])
	for x: float in _span(0, W):
		var y := h - 8 + _cut(_at(edge, x) * 4.0)
		_fill(img, x, h - 9, 1, maxi(0, y - h + 9), _look.tone(Color("2c3440"), 0.05))
		_dot(img, x, y, _look.tone(Color("e8d8b0")))
	for i in 3:
		_riverboat(img, i * 170 + _rng.randi_range(10, 120), h - 8)
	return img
