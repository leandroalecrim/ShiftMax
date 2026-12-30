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
## Recorte da borda das copas na definição alta, em pontos.
const LEAF_BUMPS: Array[int] = [0, 1, 1, 0, 0, 2, 1, 0, 1]
const WOOD := Color("7a5234")

var _look: Backdrop._HarborLook
var _rng: RandomNumberGenerator
var _base: Backdrop
## Textura miúda: na definição alta sai de outra sequência, para o cenário não mudar.
var _grain: RandomNumberGenerator
var _detail := 1
## Tamanho de um ponto em pixels do jogo (1 na definição clássica).
var _px := 1.0


## Camadas [distante, próxima] do fundo [param style].
func layers(
	style: String,
	base: Backdrop,
	look: Backdrop._HarborLook,
	rng: RandomNumberGenerator,
	detail := 1
) -> Array[BackdropCanvas]:
	_base = base
	_base._detail = detail
	_detail = detail
	_px = 1.0 / detail
	_grain = rng
	if detail > 1:
		_grain = RandomNumberGenerator.new()
		_grain.seed = rng.seed + 1
	_look = look
	_rng = rng
	return _pair(style)


## As duas camadas do estilo; cada região define as suas.
func _pair(_style: String) -> Array[BackdropCanvas]:
	return []


func _image(h: int) -> BackdropCanvas:
	return BackdropCanvas.new(W, h, _detail)


func _fill(img: BackdropCanvas, x: float, y: float, w: float, h: float, c: Color) -> void:
	img.fill(x, y, w, h, c)


func _put(img: BackdropCanvas, x: float, y: float, c: Color) -> void:
	img.fill(x, y, 1, 1, c)


## Um ponto: o pixel inteiro na definição clássica, uma parte dele na alta.
func _dot(img: BackdropCanvas, x: float, y: float, c: Color) -> void:
	img.put(x, y, c)


## De [param from] até antes de [param to], ponto a ponto. Com [param step], de
## tantos em tantos pixels do jogo.
func _span(from: float, to: float, step := 0.0) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	var pace := step if step > 0.0 else _px
	var count := maxi(ceili((to - from) / pace - 0.001), 0)
	out.resize(count)
	for i in count:
		out[i] = from + i * pace
	return out


## Corta [param v] no ponto mais perto do zero, como int() faz com o pixel.
func _cut(v: float) -> float:
	return int(v * _detail) / float(_detail)


## Resto da divisão contado em pontos, para tramas e pontilhados.
func _mod(v: float, n: int) -> int:
	return roundi(v * _detail) % n


## Sorteio da textura miúda (0 a 1).
func _speck() -> float:
	return _grain.randf()


## Valor de [method _wave] em [param x], que pode ter fração.
func _at(wave: PackedFloat32Array, x: float) -> float:
	return sample(wave, x)


static func sample(wave: PackedFloat32Array, x: float) -> float:
	var i := floori(x)
	var a := wave[posmod(i, W)]
	if x == i:
		return a
	return lerpf(a, wave[posmod(i + 1, W)], x - i)


## Janela: na definição alta ganha verga, peitoril e, se couber, o montante.
func _pane(img: BackdropCanvas, x: float, y: float, w: float, h: float) -> void:
	var c := _window()
	_fill(img, x, y, w, h, c)
	if _detail == 1:
		return
	_fill(img, x, y, w, _px, c.darkened(0.3))
	_fill(img, x - _px, y + h, w + 2.0 * _px, _px, _look.tone(Color("d8d2c4")))
	if w >= 2.0:
		_fill(img, x + floorf(w * _detail / 2.0) * _px, y + _px, _px, h - _px, c.darkened(0.4))
	if w >= 2.0 and h >= 4.0:
		_fill(img, x, y + floorf(h * _detail / 2.0) * _px, w, _px, c.darkened(0.4))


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


func _water(img: BackdropCanvas, top: int) -> void:
	var h := img.get_height()
	var deep := _look.tone(Color("1f8fb8"), 0.05)
	var light := _look.tone(Color("5cc8cc"), 0.05)
	Backdrop.fill_water(img, top, deep, light)
	var foam := _look.tone(Color("f2fafa"), 0.05)
	for i in 70:
		var x := _rng.randi() % W
		var y := _rng.randi_range(top + 1, h - 1)
		Backdrop.draw_wave(img, x, y, _rng.randi_range(2, 6), foam)
	if _look.night > 0.3:
		var glint := _look.glow(Backdrop.WINDOW_LIT).lerp(deep, 0.45)
		for i in 40:
			_fill(img, _rng.randi() % W, _rng.randi_range(top + 1, h - 1), 2, 1, glint)


## Faixa de mar com [param boats] barcos e [param sand] linhas de areia.
func _sea(water: int, boats: int, sand: int) -> BackdropCanvas:
	var img := _image(water + 10 + sand)
	_water(img, 10)
	for i in boats:
		_base._boat(img, _look, _rng, i * W / boats + _rng.randi_range(0, 50), 14)
	if sand > 0:
		_fill(img, 0, 10 + water, W, sand, _look.tone(Color("ecd9a8")))
		_fill(img, 0, 10 + water, W, 1, _look.tone(Color("fbf4e2")))
	return img


func _coconut(img: BackdropCanvas, x: int, bottom: int, tall: int) -> void:
	var trunk := _look.tone(Color("6e5238"))
	var leaf := _look.tone(LEAF)
	var dark := _look.tone(LEAF.darkened(0.3))
	var lean := _rng.randi_range(-2, 2)
	if _detail > 1:
		_fine_coconut(img, Vector2(x, bottom), Vector2(lean, -tall), [trunk, leaf, dark])
		return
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


## Coqueiro na definição alta: tronco fino e curvo com anéis, folhas arqueadas com
## a parte de baixo na sombra e os cocos. [param tones]: tronco, folha e sombra.
func _fine_coconut(img: BackdropCanvas, foot: Vector2, up: Vector2, tones: Array) -> void:
	var tall := -up.y
	for y: float in _span(0, tall):
		var t := y / tall
		var x := foot.x + up.x * t * t
		var ring := roundi(y * _detail) % 3 == 0
		_fill(img, x, foot.y - y, 1, _px, (tones[0] as Color).darkened(0.18 if ring else 0.0))
		_dot(img, x, foot.y - y, (tones[0] as Color).lightened(0.2))
	var top := foot + up
	_fronds(img, top + Vector2(0.5, 0), 5.0, tones[1], tones[2])
	_fill(img, top.x - _px, top.y + _px, 1.0 + _px, 1, _look.tone(Color("7a5a34")))


## Folhas de palmeira que saem de [param c] e caem nas pontas.
func _fronds(img: BackdropCanvas, c: Vector2, size: float, leaf: Color, dark: Color) -> void:
	for k in 7:
		var a := -PI * (k + 0.5) / 7.0
		var along := Vector2(cos(a), sin(a) * 0.7)
		for i: float in _span(0, size):
			var t := i / size
			var at := c + along * i + Vector2(0, t * t * size * 0.55 * (0.5 + absf(along.x)))
			_fill(img, at.x, at.y, _px, _px * 2.0, leaf)
			if t > 0.25 and roundi(i * _detail) % 2 == 0:
				_fill(img, at.x, at.y + _px * 2.0, _px, _px, dark)


func _window() -> Color:
	if _rng.randf() < 0.1 + 0.6 * _look.night:
		return _look.glow(Backdrop.WINDOW_LIT)
	return _look.tone(Color("4a4238"))


## Sobrado com telhado de barro e duas fileiras de janelas.
func _house(
	img: BackdropCanvas, x: float, y: float, w: int, h: int, wall: Color, haze: float
) -> void:
	_fill(img, x, y, w, h, _look.tone(wall, haze))
	_fill(img, x, y, _px, h, _look.tone(wall.lightened(0.3), haze))
	_fill(img, x + w - 1, y, 1, h, _look.tone(wall.darkened(0.35), haze))
	_fill(img, x, y - 2, w, 1, _look.tone(ROOF.lightened(0.15), haze))
	_fill(img, x, y - 1, w, 1, _look.tone(ROOF, haze))
	if _detail > 1:
		_tiles(img, x, y - 2, w, 2, haze)
		_fill(img, x, y, w - 1, _px, _look.tone(wall.darkened(0.3), haze))  # Sombra do beiral.
		_fill(img, x, y + h - 1, w - 1, 1, _look.tone(wall.darkened(0.2), haze))  # Barrado.
	for row in range(2, h - 2, 5):
		for column in range(2, w - 2, 3):
			var c := _window()
			if _detail > 1:
				_shutters(img, x + column, y + row, c, wall, haze)
			else:
				_fill(img, x + column, y + row, 1, 2, c)


## Janela de sobrado na definição alta: moldura clara, folhas de madeira e vidro.
func _shutters(
	img: BackdropCanvas, x: float, y: float, glass: Color, wall: Color, haze: float
) -> void:
	_fill(img, x - _px, y - _px, 1.0 + 2.0 * _px, _px, _look.tone(wall.lightened(0.6), haze))
	_fill(img, x - _px, y, 1.0 + 2.0 * _px, 2, _look.tone(wall.darkened(0.45), haze))
	_fill(img, x, y, 1, 2, glass)
	_fill(img, x, y + 1, 1, _px, glass.darkened(0.3))
	_fill(img, x - _px, y + 2, 1.0 + 2.0 * _px, _px, _look.tone(wall.lightened(0.45), haze))


## Telhas de barro: cumeeira clara e fileiras desencontradas.
func _tiles(img: BackdropCanvas, x: float, y: float, w: float, h: float, haze: float) -> void:
	var groove := _look.tone(ROOF.darkened(0.22), haze)
	var bright := _look.tone(ROOF.lightened(0.24), haze)
	_fill(img, x, y, w, _px, bright)
	for row in range(1, roundi(h * _detail)):
		for column in range(row % 2, roundi(w * _detail), 3):
			_dot(img, x + column * _px, y + row * _px, groove)
	_fill(img, x - _px, y + h - _px, w + 2.0 * _px, _px, groove)


## Ponto mais baixo do relevo sob uma construção de [param w] pixels: é nele que
## ela se apoia, para nenhum canto ficar no ar quando o morro desce.
func _lowest(edge: PackedFloat32Array, x: int, w: int) -> float:
	var low := edge[x]
	for i in range(x, x + w):
		low = minf(low, edge[i % edge.size()])
	return low


## Igreja de duas torres, com [param tall] de altura.
func _church(img: BackdropCanvas, x: int, y: int, tall: int) -> void:
	var white := _look.tone(Color("f6f0e2"))
	var trim := _look.tone(Color("c9b48a"))
	_fill(img, x + 4, y + 8, 12, tall - 8, white)
	for side in [0, 15]:
		_fill(img, x + side, y + 4, 5, tall - 4, white)
		_fill(img, x + side + 4, y + 4, 1, tall - 4, trim)
		_fill(img, x + side + 1, y + 1, 3, 3, trim)
		_put(img, x + side + 2, y, trim)
		_pane(img, x + side + 2, y + 7, 1, 3)
	_fill(img, x + 5, y + 7, 10, 1, trim)
	_fill(img, x + 8, y + 5, 4, 2, white)
	_fill(img, x + 9, y + tall - 7, 3, 7, _look.tone(Color("5a4030")))
	if _detail > 1:
		_fine_church(img, x, y, tall, [white, trim])


## Igreja na definição alta: cúpulas, cruzes, sineiras, óculo e a porta em arco.
func _fine_church(img: BackdropCanvas, x: float, y: float, tall: int, tones: Array) -> void:
	var trim: Color = tones[1]
	var deep := trim.darkened(0.3)
	var glass := _look.tone(Color("4a4238"))
	for side: int in [0, 15]:
		var left := x + side
		_fill(img, left + 2.5 - _px, y - 2.0, _px, 2, deep)  # Cruz.
		_fill(img, left + 2.5 - _px * 2.0, y - 1.5, _px * 3.0, _px, deep)
		_fill(img, left + 1, y + 1, _px, 3, trim.lightened(0.3))
		_fill(img, left - _px, y + 4, 5.0 + 2.0 * _px, _px, trim)  # Cornijas.
		_fill(img, left, y + 4.0 + _px, 5, _px, deep)
		_fill(img, left, y + 12, 5, _px, trim)
		_fill(img, left + 1.5, y + 14, 1, 3, glass)
		_fill(img, left + 1.5, y + 17, 1, _px, trim)
	_fill(img, x + 5, y + 8, 10, _px, deep)
	for px: float in [6.0, 13.0]:
		_fill(img, x + px, y + 10, 1, 3, glass)
		_fill(img, x + px - _px, y + 13, 1.0 + 2.0 * _px, _px, trim)
	_fill(img, x + 9.5, y + 9.5, 1, 1, glass)  # Óculo.
	_fill(img, x + 10.0 - _px, y + 3, _px * 2.0, 2, deep)
	_fill(img, x + 9.0 - _px, y + tall - 7.0 - _px, 3.0 + 2.0 * _px, _px, trim)
	_fill(img, x + 10.5 - _px, y + tall - 7, _px, 7, _look.tone(Color("3a281e")))


## Paredão de torres claras e finas da orla.
func _waterfront(h: int) -> BackdropCanvas:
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
func _tablelands() -> BackdropCanvas:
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


func _mesa(img: BackdropCanvas, x: int, w: int, tall: int, haze: float) -> void:
	var h := img.get_height()
	var foot := int(tall * 0.62)  # Altura em que o paredão encontra a saia.
	var spread := int(foot * 1.5)
	var crack := 0
	var rock := Color("c9825a")
	for i: float in _span(-spread, w + spread):
		var out := maxf(maxf(-i, i - w + 1), 0.0)
		var wall := out == 0.0
		var top := float(tall) if wall else _cut(foot * pow(1.0 - out / spread, 1.5))
		var rough := _cut(1.4 * sin(i * 0.23 + x) + 0.8 * sin(i * 0.61))
		if wall and i == int(i) and i >= crack:
			# Colunas de pedra de largura e tom irregulares.
			crack = int(i) + _rng.randi_range(2, 7)
			rock = Color("c9825a").lerp(Color("9c5a3c"), _rng.randf())
		for y: float in _span(h - top + (rough if wall else 0.0), h):
			var up := h - y
			var c := Color("7aa05c") if _mod(i + y, 5) > 0 else Color("6a9050")
			if wall and up > foot + rough:
				c = rock.lightened(0.12) if up > (foot + tall) / 2 else rock
				if up > tall - 3:
					c = Color("86a85c")
				elif _detail > 1 and (i >= crack - _px or _speck() < 0.07):
					c = rock.darkened(0.22)  # Fendas entre as colunas.
			elif _speck() < 0.14:
				c = Color("4f7a44")
			if i > w * 0.7:
				c = c.darkened(0.2)
			_dot(img, x + i, y, _look.tone(c, haze))


# --- Relevo e mata ------------------------------------------------------------


## Linha de serra: [param edge] é o contorno (0 a 1) somado a [param low].
func _ridge(
	img: BackdropCanvas, edge: PackedFloat32Array, low: int, tall: int, c: Color, haze: float
) -> void:
	var rows := img.image.get_height()
	var body := _look.tone(c, haze)
	var lit := _look.tone(c.lightened(0.14), haze)
	var dark := _look.tone(c.darkened(0.2), haze)
	var crest := _look.tone(c.lightened(0.24), haze)
	var fine := _detail > 1
	var bump := 0
	for column in W * _detail:
		var x := column * _px
		var top := rows - low * _detail - int(_at(edge, x) * tall * _detail)
		if fine:
			# Copas das árvores na crista.
			if column % 3 == 0:
				bump = _grain.randi() % 3
			top -= bump
		var slope := _at(edge, x + 3) - _at(edge, x - 3)
		for y in range(maxi(top, 0), rows):
			var d := y - top
			var tone := body
			if slope > 0.01 and (d < 6 * _detail or (column + y) % 3 == 0):
				tone = lit
			elif slope < -0.01 and (d < 6 * _detail or (column + y) % 2 == 0):
				tone = dark
			if fine:
				# Mata: tufos em fileiras desencontradas, com luz em cima.
				var v := (y + column / 5 * 2) % 4
				if d == 0 and slope > -0.01:
					tone = crest
				elif v == 3 and column % 5 < 3 and slope <= 0.01:
					tone = dark
				elif v == 0 and column % 5 < 2 and slope >= -0.01:
					tone = lit
			img.image.set_pixel(column, y, tone)


## Copa redonda, clara no alto à esquerda.
func _crown(img: BackdropCanvas, cx: float, cy: float, r: int, c: Color, haze: float) -> void:
	var body := _look.tone(c, haze)
	var lit := _look.tone(c.lightened(0.18), haze)
	var dark := _look.tone(c.darkened(0.28), haze)
	if _detail > 1:
		_fine_crown(img, Vector2i(roundi(cx * _detail), roundi(cy * _detail)), r, [body, lit, dark])
		return
	for y in range(-r, r + 1):
		var half := int(sqrt(float(r * r - y * y)) * 1.25)
		for x in range(-half, half + 1):
			var tone := body
			if x + y * 2 < -r and (x + y) % 2 == 0:
				tone = lit
			elif x + y > r / 2:
				tone = dark
			_put(img, cx + x, cy + y, tone)


## Copa na definição alta: borda recortada e tufos de folhas, cada um com a sua
## luz e a sua sombra. [param tones]: folha, luz e sombra.
func _fine_crown(img: BackdropCanvas, at: Vector2i, radius: int, tones: Array) -> void:
	var r := radius * _detail + 1
	var body: Color = tones[0]
	var lit: Color = tones[1]
	var dark: Color = tones[2]
	var deep := dark.darkened(0.16)
	var bright := lit.lightened(0.1)
	var wide := img.image.get_width()
	var tall := img.image.get_height()
	var turn := at.x * 7 + at.y * 3
	for y in range(-r, r + 1):
		var py := at.y + y
		if py < 0 or py >= tall:
			continue
		var bump := LEAF_BUMPS[posmod(y + turn, LEAF_BUMPS.size())]
		var half := int(sqrt(float(r * r - y * y)) * 1.22) - bump
		for x in range(-half, half + 1):
			# Tufos de 4x3 pontos, desencontrados de uma fileira para a outra.
			var row := floori((y + turn) / 3.0)
			var u := posmod(x + turn + row * 2, 4)
			var v := posmod(y + turn, 3)
			var light := -x - y * 2
			var tone := body
			if light > r:
				tone = bright if u < 2 and v == 0 else lit if v < 2 else body
			elif x + y > r / 2:
				tone = deep if v == 2 or u == 3 else dark
			elif v == 0 and u < 2:
				tone = lit
			elif v == 2 and u > 1:
				tone = dark
			img.image.set_pixel(posmod(at.x + x, wide), py, tone)


## Mata fechada até a base: copas de [param low] a [param high] pixels.
func _canopy(img: BackdropCanvas, low: int, high: int, c: Color, haze: float) -> void:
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


func _woods(h: int, haze: float) -> BackdropCanvas:
	var img := _image(h)
	_canopy(img, h / 2, h - 2, JUNGLE, haze)
	return img


func _range(h: int, c: Color) -> BackdropCanvas:
	var img := _image(h)
	_ridge(img, _wave([1, 2, 5]), h / 3, h * 2 / 3 - 1, c, 0.35)
	_ridge(img, _wave([2, 3, 7]), 6, h / 2, c.darkened(0.1), 0.12)
	return img


## Faixa de copas baixas que termina em [param bottom].
func _canopy_strip(img: BackdropCanvas, bottom: int, tall: int) -> void:
	var x := 0
	while x < W:
		var r := _rng.randi_range(2, 3)
		_crown(img, x, bottom - _rng.randi_range(2, tall - r), r, JUNGLE, 0.08)
		x += _rng.randi_range(3, 6)


func _flow(img: BackdropCanvas, top: int, tall: int, c: Color) -> void:
	_fill(img, 0, top, W, tall, _look.tone(c, 0.05))
	if _detail > 1:
		# Ondulação miúda, mais densa e clara perto da margem de cá.
		var ripple := _look.tone(c.lightened(0.14), 0.05)
		var trough := _look.tone(c.darkened(0.1), 0.05)
		for i in 420:
			var at := Vector2(_grain.randf() * W, top + _grain.randf() * (tall - _px))
			_fill(img, at.x, at.y, _grain.randf_range(1.0, 5.0), _px, ripple if i % 2 else trough)
	for i in 80:
		var tone := c.lightened(0.3) if _rng.randf() < 0.6 else c.darkened(0.15)
		var y := _rng.randi_range(top, top + tall - 1)
		var x := _rng.randi() % W
		Backdrop.draw_wave(img, x, y, _rng.randi_range(3, 9), _look.tone(tone, 0.05))


## Barco regional: casco comprido e dois andares abertos com redes.
func _riverboat(img: BackdropCanvas, x: int, y: int) -> void:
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
	if _detail > 1:
		# Guarda-corpo dos andares, redes e a sombra do casco.
		for deck in 2:
			var rail := y - 1.0 - deck * 4
			_fill(img, x + 3 + deck * 2, rail - 1.0, 20 - deck * 5, _px, white)
			for i in range(5 + deck * 2, 21 - deck * 3, 4):
				_fill(img, x + i + _px, rail - 2.0, 1.0 + _px, _px, _look.tone(Color("e0703a")))
		_fill(img, x, y + 2.0 - _px, 26, _px, white.darkened(0.25))
		_fill(img, x + 2, y + 3, 22, _px, trim.darkened(0.5))


## Buriti: palmeira de copa redonda em leque.
func _buriti(img: BackdropCanvas, x: int, bottom: int, tall: int) -> void:
	_fill(img, x, bottom - tall, 2, tall, _look.tone(Color("8a765a")))
	var leaf := _look.tone(LEAF)
	if _detail > 1:
		var top := Vector2(x + 1, bottom - tall)
		_fill(img, x + 2.0 - _px, bottom - tall, _px, tall, _look.tone(Color("6a583f")))
		_fan_leaves(img, top, leaf, _look.tone(LEAF.darkened(0.28)))
		return
	for k in 9:
		var a := TAU * k / 9.0
		for i in 6:
			_put(img, x + int(cos(a) * i), bottom - tall + int(sin(a) * i * 0.8), leaf)


## Folhas em leque, que se abrem em pontas em volta de [param c].
func _fan_leaves(img: BackdropCanvas, c: Vector2, leaf: Color, dark: Color) -> void:
	var glow := leaf.lightened(0.16)
	for k in 11:
		var a := TAU * k / 11.0 + 0.2
		var along := Vector2(cos(a), sin(a) * 0.8)
		for i: float in _span(0.5, 6.0):
			var at := c + along * i
			var tone := dark if along.y > 0.35 else glow if along.y < -0.4 and i > 3.0 else leaf
			_dot(img, at.x, at.y, tone)
			if i > 2.5 and i < 5.5:
				var side := along.orthogonal() * _px
				_dot(img, at.x + side.x, at.y + side.y, tone)
				_dot(img, at.x - side.x, at.y - side.y, dark)


func _canopy_low(img: BackdropCanvas, tall: int) -> void:
	var h := img.get_height()
	_fill(img, 0, h - 5, W, 5, _look.tone(Color("7f9a4e")))
	for i in 60:
		var r := _rng.randi_range(2, 4)
		_crown(img, _rng.randi() % W, h - _rng.randi_range(3, tall), r, Color("5a8a48"), 0.06)


func _canopy_edge(img: BackdropCanvas, tall: int) -> void:
	var h := img.get_height()
	for x in range(0, W, 5):
		_crown(img, x, h - _rng.randi_range(1, tall - 3), 3, LEAF, 0.1)


# --- Serra do Sul e da Mantiqueira ---------------------------------------------


## Araucária: tronco reto e copa em taça, com galhos voltados para cima.
func _araucaria(img: BackdropCanvas, x: int, bottom: int, tall: int) -> void:
	_fill(img, x, bottom - tall, 1, tall, _look.tone(Color("6a4e3a")))
	_fill(img, x + 1, bottom - tall + 4, 1, tall - 4, _look.tone(Color("4a3628")))
	var leaf := Color("2f6a48")
	if _detail > 1:
		_fine_araucaria(img, Vector2(x + 1, bottom - tall), leaf)
		return
	for tier in 3:
		var half := 8 - tier * 2
		var y := bottom - tall + (2 - tier) * 4 + 2
		for i in range(-half, half + 1):
			var lift := i * i / 14
			var c := leaf.lightened(0.14) if i < 0 else leaf
			_fill(img, x + i, y - lift, 1, 2, _look.tone(c))
		_fill(img, x - half - 1, y - half * half / 14 - 1, 2, 2, _look.tone(leaf.darkened(0.15)))
		_fill(img, x + half, y - half * half / 14 - 1, 2, 2, _look.tone(leaf.darkened(0.25)))


## Copa da araucária na definição alta: galhos finos em taça, com um tufo de
## agulhas na ponta de cada um.
func _fine_araucaria(img: BackdropCanvas, top: Vector2, leaf: Color) -> void:
	var body := _look.tone(leaf)
	var lit := _look.tone(leaf.lightened(0.18))
	var dark := _look.tone(leaf.darkened(0.25))
	var bark := _look.tone(Color("5a4232"))
	for tier in 4:
		var reach := 9.0 - tier * 1.9
		var y := top.y + (3 - tier) * 3.0 + 2.5
		for side: int in [-1, 1]:
			for i: float in _span(0, reach):
				var lift := i * i / 13.0
				var at := Vector2(top.x + side * i, y - lift)
				_dot(img, at.x, at.y + _px, bark)
				var needles := 0.6 + 0.9 * i / reach
				_fill(img, at.x, at.y - needles, _px, needles, lit if side < 0 else body)
				if roundi(i * _detail) % 3 == 0:
					_dot(img, at.x, at.y - needles - _px, lit)
					_dot(img, at.x, at.y, dark)
			var tip := Vector2(top.x + side * reach, y - reach * reach / 13.0)
			_fill(img, tip.x - 1.0, tip.y - 1.5, 2, 1.5, body if side < 0 else dark)
			_fill(img, tip.x - 1.0, tip.y - 1.5, 2, _px, lit)


## Chalé de enxaimel, de telhado muito inclinado.
func _chalet(img: BackdropCanvas, x: int, bottom: int) -> void:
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
	_pane(img, x + 6, bottom - 8, 3, 4)
	_pane(img, x + 14, bottom - 8, 3, 4)
	_pane(img, x + 10, bottom - 19, 3, 3)
	if _detail > 1:
		# Travessas do enxaimel, telhas e a jardineira das janelas.
		for i: float in _span(0, 5):
			_dot(img, x + 4.0 + i * 0.5, bottom - 10.5 + i, beam)
			_dot(img, x + 19.5 - i * 0.5, bottom - 10.5 + i, beam)
		_fill(img, x + 3, bottom - 5.5, 18, _px, beam)
		for left: int in [6, 14]:
			_fill(
				img, x + left - _px, bottom - 4, 3.0 + 2.0 * _px, _px, _look.tone(Color("d84a5a"))
			)
			_fill(img, x + left - _px, bottom - 4.0 + _px, 3.0 + 2.0 * _px, _px, _look.tone(LEAF))
