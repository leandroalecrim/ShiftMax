class_name Backdrop
extends RefCounted
## Fundo em camadas no estilo 16 bits: céu em degradê com pontilhado
## (dithering), serra distante com faces iluminadas e morros próximos com
## vegetação. As camadas são imagens geradas uma vez por paleta e repetidas
## na horizontal com paralaxe. O estilo "harbor" troca as serras por
## colinas arredondadas com uma cidade (densa à esquerda, baixa e espaçada à
## direita) na camada distante e, na próxima, uma ponte comprida sobre um rio
## com barcos. O estilo "mesa" mostra um grande monólito de rocha no centro
## e, à frente, árvores de copa achatada sobre uma faixa de terra detalhada.
## O estilo "midnight" é um horizonte noturno quase todo escuro: à direita,
## uma encosta escura com textura e pontos índigo no topo e nas vertentes; à
## esquerda, silhuetas verticais pequenas rente ao horizonte. O estilo
## "rain_city" é uma cidade de prédios baixos e médios cinza e pretos,
## agrupados à direita e esparsos à esquerda, com uma ponte metálica em arco
## no extremo direito, sob céu nublado. O estilo "plain" deixa o horizonte
## limpo, só com o céu. O estilo "city_strip" é uma fileira contínua de
## prédios baixos e médios (cinza, laranja-bege, castanho e preto, com
## janelas) e, logo abaixo, uma faixa estreita azul-clara e lilás. O estilo
## "metro" é uma cidade densa de ponta a ponta, com arranha-céus, e colinas
## suaves verde-acinzentadas atrás dos prédios no centro-esquerda. O estilo
## "treeline" tem colinas suaves verdes, verde-oliva e verde-acinzentadas
## com textura e, rente ao gramado, uma faixa contínua de árvores densas. O
## estilo "snow_peaks" tem uma colina arredondada verde-escura à esquerda,
## picos altos e escarpados cobertos de neve ao centro e à direita, uma faixa
## de árvores escuras na base e uma pequena construção vermelha. Os fundos
## das regiões do Brasil ficam nas classes que herdam de [BackdropRegion].

const TILE_W := 512
const FAR_H := 40
const NEAR_H := 22
const HARBOR_FAR_H := 56
const HARBOR_NEAR_H := 22
const HARBOR_WATER_H := 10
## Cor de referência dos prédios de dia; quanto mais escura a paleta (tarde,
## noite, tempestade), mais escuros os prédios e mais janelas acesas.
const HARBOR_REF := Color("7f9e98")
const WINDOW_LIT := Color("ffd98a")
const MESA_FAR_H := 58
const MESA_NEAR_H := 16
const MESA_BAND_H := 5
const MIDNIGHT_FAR_H := 52
const RAIN_CITY_FAR_H := 40
const RAIN_CITY_NEAR_H := 3
const STRIP_FAR_H := 34
const STRIP_BAND_H := 5
const METRO_FAR_H := 60
const TREELINE_FAR_H := 44
const TREELINE_NEAR_H := 12
const PEAKS_FAR_H := 64
const PEAKS_NEAR_H := 10
const MIDNIGHT_NEAR_H := 10
## Pontos e reflexos da encosta noturna (azul-arroxeado e índigo).
const INDIGO: Array[Color] = [Color("8a7cf0"), Color("5d52c8"), Color("3b3a8c")]
## Matriz de Bayer 4x4 para o pontilhado do degradê.
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

var sky: ImageTexture
var far: ImageTexture
var near: ImageTexture


## Gera as camadas. [param fog] (0 a 1) mistura tudo com [param fog_color].
## [param style]: "" (serras), "harbor" (cidade, ponte e rio), "mesa"
## (monólito de rocha com árvores na frente) ou "midnight" (encosta escura
## com pontos índigo e silhuetas no horizonte).
func build(
	size: Vector2i,
	horizon: int,
	palette: Dictionary,
	fog: float,
	fog_color: Color,
	seed_value: int,
	style := ""
) -> void:
	sky = ImageTexture.create_from_image(_sky(size.x, horizon, palette))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	if _build_city(style, palette, fog, fog_color, rng):
		return
	if style == "midnight":
		var night_look := _HarborLook.new(palette, fog * 0.25, fog_color)
		far = ImageTexture.create_from_image(_night_slope(night_look, rng))
		near = ImageTexture.create_from_image(_night_marks(night_look, rng))
		return
	if style == "mesa":
		var mesa_look := _HarborLook.new(palette, fog * 0.4, fog_color)
		far = ImageTexture.create_from_image(_monolith(mesa_look, rng))
		near = ImageTexture.create_from_image(_savanna(mesa_look, rng))
		return
	if style == "harbor":
		var look := _HarborLook.new(palette, fog, fog_color)
		far = ImageTexture.create_from_image(_skyline(look, rng))
		near = ImageTexture.create_from_image(_harbor(look, rng))
		return
	far = ImageTexture.create_from_image(
		_ridge(FAR_H, palette.hills_far, fog * 0.85, fog_color, rng, [2, 5, 9], 0.0)
	)
	near = ImageTexture.create_from_image(
		_ridge(NEAR_H, palette.hills_near, fog * 0.7, fog_color, rng, [3, 7, 11], 1.0)
	)


## Fundos de cidade, de horizonte limpo e de colinas com árvores;
## false se [param style] não é um deles.
func _build_city(
	style: String, palette: Dictionary, fog: float, fog_color: Color, rng: RandomNumberGenerator
) -> bool:
	var look := _HarborLook.new(palette, fog * 0.3, fog_color)
	var empty := Image.create(TILE_W, 1, false, Image.FORMAT_RGBA8)
	for region: GDScript in [BackdropNordeste, BackdropNorte, BackdropCentroOeste, BackdropSudeste]:
		if style in region.STYLES:
			var pair: Array[Image] = region.new().layers(style, self, look, rng)
			far = ImageTexture.create_from_image(pair[0])
			near = ImageTexture.create_from_image(pair[1])
			return true
	match style:
		"metro":
			far = ImageTexture.create_from_image(_metro(look, rng))
			near = ImageTexture.create_from_image(empty)
		"city_strip":
			far = ImageTexture.create_from_image(_city_row(look, rng))
			near = ImageTexture.create_from_image(_city_band(look, rng))
		"plain":
			# Horizonte limpo: só o céu, sem serras nem prédios.
			far = ImageTexture.create_from_image(empty)
			near = far
		"rain_city":
			far = ImageTexture.create_from_image(_rain_city(look, rng))
			near = ImageTexture.create_from_image(_rain_ground(look))
		"treeline":
			far = ImageTexture.create_from_image(_soft_hills(look, rng))
			near = ImageTexture.create_from_image(_tree_band(look, rng))
		"snow_peaks":
			far = ImageTexture.create_from_image(_snow_peaks(look, rng))
			near = ImageTexture.create_from_image(_dark_trees(look, rng))
		_:
			return false
	return true


## Desenha uma camada repetida, com a base em [param base_y].
static func draw_layer(
	ci: CanvasItem,
	tex: Texture2D,
	base_y: float,
	shift: float,
	width: float,
	modulate := Color.WHITE
) -> void:
	var x := -fposmod(shift, TILE_W)
	var y := roundf(base_y - tex.get_height())
	while x < width:
		ci.draw_texture(tex, Vector2(roundf(x), y), modulate)
		x += TILE_W


func _sky(w: int, h: int, palette: Dictionary) -> Image:
	var img := Image.create(maxi(w, 1), maxi(h, 1), false, Image.FORMAT_RGBA8)
	var levels := 10
	var top: Color = palette.sky_top
	var bottom: Color = palette.sky_horizon
	for y in h:
		var t := float(y) / maxf(h - 1, 1) * (levels - 1)
		var band := floori(t)
		var frac := t - band
		var c0 := top.lerp(bottom, band / float(levels - 1))
		var c1 := top.lerp(bottom, mini(band + 1, levels - 1) / float(levels - 1))
		for x in w:
			var threshold: float = (BAYER[(y % 4) * 4 + (x % 4)] + 0.5) / 16.0
			img.set_pixel(x, y, c1 if frac > threshold else c0)
	return img


## Serra repetível: senoides com períodos que dividem TILE_W. Faces voltadas
## para a esquerda ficam claras; [param bushes] espalha vegetação escura.
func _ridge(
	h: int,
	base: Color,
	fog: float,
	fog_color: Color,
	rng: RandomNumberGenerator,
	periods: Array,
	bushes: float
) -> Image:
	var img := Image.create(TILE_W, h, false, Image.FORMAT_RGBA8)
	var phases: Array[float] = []
	for p in periods:
		phases.append(rng.randf() * TAU)
	var heights := PackedFloat32Array()
	for x in TILE_W:
		var v := 0.0
		for i in periods.size():
			v += sin(TAU * periods[i] * x / TILE_W + phases[i]) / (i + 1.0)
		heights.append(v)
	var lo := 1e9
	var hi := -1e9
	for v in heights:
		lo = minf(lo, v)
		hi = maxf(hi, v)
	var light := base.lightened(0.18).lerp(fog_color, fog)
	var mid := base.lerp(fog_color, fog)
	var dark := base.darkened(0.22).lerp(fog_color, fog)
	var edge := base.lightened(0.35).lerp(fog_color, fog)
	var speck := base.darkened(0.35).lerp(fog_color, fog)
	for x in TILE_W:
		var top := int(roundf((1.0 - (heights[x] - lo) / (hi - lo)) * (h - 4))) + 2
		var slope := heights[(x + 1) % TILE_W] - heights[(x - 1 + TILE_W) % TILE_W]
		for y in range(top, h):
			var c := mid
			var depth := y - top
			if slope > 0.004:
				c = light if depth < 10 or (depth < 14 and (x + y) % 2 == 0) else mid
			elif slope < -0.004:
				c = dark if depth < 12 or (depth < 16 and (x + y) % 2 == 0) else mid
			if depth == 0:
				c = edge
			elif bushes > 0.0 and depth > 1 and rng.randf() < 0.08 * bushes:
				c = speck
			img.set_pixel(x, y, c)
	return img


# --- Cidade, ponte e rio ----------------------------------------------------


## Cores do porto a partir da paleta do momento (dia, tarde, noite, neblina).
class _HarborLook:
	var light := 1.0  ## Brilho relativo ao dia (0,12 a 1,25).
	var night := 0.0  ## 0 de dia, 1 à noite (céu escuro): janelas acesas.
	var palette: Dictionary
	var fog: float
	var fog_color: Color

	func _init(p: Dictionary, f: float, fc: Color) -> void:
		palette = p
		fog = f
		fog_color = fc
		light = clampf(
			(p.hills_far as Color).get_luminance() / HARBOR_REF.get_luminance(), 0.12, 1.25
		)
		night = clampf((0.2 - (p.sky_top as Color).get_luminance()) / 0.15, 0.0, 1.0)

	## [param c] na luz do momento; [param haze] puxa para a cor do horizonte.
	func tone(c: Color, haze := 0.0) -> Color:
		var lit := Color(c.r * light, c.g * light, c.b * light)
		lit = lit.lerp(palette.hills_far, 0.12).lerp(palette.sky_horizon, haze)
		return lit.lerp(fog_color, fog)

	## Luz própria (janela, farol): não escurece e, à noite, atravessa a escuridão.
	func glow(c: Color) -> Color:
		return c.lerp(fog_color, fog * 0.8 * (1.0 - night))


static func _put(img: Image, x: int, y: int, c: Color) -> void:
	if y >= 0 and y < img.get_height():
		img.set_pixel(posmod(x, img.get_width()), y, c)


static func _fill(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			_put(img, xx, yy, c)


## Colinas arredondadas ao longo do horizonte e, na frente delas, a cidade:
## núcleo denso de prédios altos na primeira metade do quadro e blocos baixos
## e espaçados no resto, deixando as colinas aparecerem.
func _skyline(look: _HarborLook, rng: RandomNumberGenerator) -> Image:
	var h := HARBOR_FAR_H
	var img := Image.create(TILE_W, h, false, Image.FORMAT_RGBA8)
	_hills(img, look, rng)
	var tall: Array[Color] = [
		Color("a3a7ab"), Color("b5ad9c"), Color("2c3036"), Color("2f5b5c"), Color("8e959c")
	]
	var low: Array[Color] = [Color("9da2a6"), Color("bdb39f"), Color("3a3e44")]
	# Fileira de trás (mais apagada) e da frente, no núcleo denso.
	for row in 2:
		var haze := 0.28 if row == 0 else 0.06
		var x := rng.randi_range(0, 4)
		while x < 230:
			var w := rng.randi_range(9, 20)
			var top := rng.randi_range(2, 22) if row == 0 else rng.randi_range(14, 36)
			# Mais alto no meio do núcleo, como um centro financeiro.
			top = int(top * (0.7 + 0.6 * absf(x - 115.0) / 115.0))
			_building(img, look, rng, x, top, w, h, tall[rng.randi() % tall.size()], haze, row == 1)
			x += w + (rng.randi_range(-2, 1) if row == 0 else rng.randi_range(0, 3))
	# Construção baixa e espaçada à direita.
	var x := 230 + rng.randi_range(6, 14)
	while x < TILE_W - 8:
		var w := rng.randi_range(8, 18)
		_building(
			img,
			look,
			rng,
			x,
			rng.randi_range(22, 32),
			w,
			h,
			low[rng.randi() % low.size()],
			0.08,
			true
		)
		x += w + rng.randi_range(10, 30)
	return img


func _hills(img: Image, look: _HarborLook, rng: RandomNumberGenerator) -> void:
	var h := img.get_height()
	var base := look.tone(Color("5f9a8a"), 0.2)
	var lit := look.tone(Color("7bb3a0"), 0.2)
	var dark := look.tone(Color("4c8074"), 0.2)
	var heights := PackedFloat32Array()
	heights.resize(TILE_W)
	heights.fill(8.0)
	# Morros como arcos largos que se somam (pontas arredondadas).
	var x := -20
	while x < TILE_W:
		var r := rng.randf_range(30.0, 64.0)
		var top := rng.randf_range(20.0, 36.0)
		for i in range(int(x - r), int(x + r) + 1):
			var u := (i - x) / r
			var v := top * sqrt(maxf(0.0, 1.0 - u * u))
			var k := posmod(i, TILE_W)
			heights[k] = maxf(heights[k], v)
		x += int(r * rng.randf_range(0.8, 1.3))
	for i in TILE_W:
		var top := h - int(heights[i])
		var slope := heights[(i + 1) % TILE_W] - heights[(i - 1 + TILE_W) % TILE_W]
		for y in range(top, h):
			var c := base
			var d := y - top
			if slope > 0.05 and d < 6:
				c = lit if d < 4 or (i + y) % 2 == 0 else base
			elif slope < -0.05 and d < 6:
				c = dark if d < 4 or (i + y) % 2 == 0 else base
			if d == 0:
				c = lit
			img.set_pixel(i, y, c)


func _building(
	img: Image,
	look: _HarborLook,
	rng: RandomNumberGenerator,
	x: int,
	top: int,
	w: int,
	h: int,
	base: Color,
	haze: float,
	detailed: bool
) -> void:
	var body := look.tone(base, haze)
	var dark_body := base.get_luminance() < 0.3
	var lit := look.tone(base.lightened(0.25 if dark_body else 0.18), haze)
	var shade := look.tone(base.darkened(0.25), haze)
	var mark := look.tone(base.lightened(0.45) if dark_body else base.darkened(0.4), haze)
	_fill(img, x, top, w, h - top, body)
	_fill(img, x, top, maxi(1, w / 5), h - top, lit)
	_fill(img, x + w - maxi(1, w / 6), top, maxi(1, w / 6), h - top, shade)
	match rng.randi() % 4:
		1:
			_fill(img, x + w / 4, top - 4, w / 2, 4, body)
			_fill(img, x + w / 4, top - 4, w / 2, 1, lit)
		2:
			_fill(img, x + w / 2, top - 5, 1, 5, shade)
		3:
			_fill(img, x + w - w / 3, top - 5, w / 3, 5, body)
	_fill(img, x, top, w, 1, lit)
	# Janelas em pontos, faixas horizontais ou linhas verticais.
	var style := rng.randi() % 3
	for yy in range(top + 2, h - 1):
		for xx in range(x + 1 + maxi(1, w / 5), x + w - 1 - maxi(1, w / 6)):
			var on := false
			match style:
				0:
					on = (yy - top) % 3 == 2 and (xx - x) % (2 if detailed else 3) == 0
				1:
					on = (yy - top) % 4 == 3
				2:
					on = (xx - x) % 3 == 1 and (yy - top) % 6 != 0
			if not on:
				continue
			var c := mark
			if rng.randf() < 0.04 + 0.4 * look.night:
				c = look.glow(WINDOW_LIT)
			_put(img, xx, yy, c)
	_fill(img, x - 1, top, 1, h - top, look.tone(Color("1a1e26"), haze + 0.2))


## Rio na base com ondulações brancas, margem distante, ponte comprida com
## pilares e guarda-corpo pontilhado, e barcos pequenos com mastros.
func _harbor(look: _HarborLook, rng: RandomNumberGenerator) -> Image:
	var h := HARBOR_NEAR_H
	var img := Image.create(TILE_W, h, false, Image.FORMAT_RGBA8)
	var water_top := h - HARBOR_WATER_H
	var deep := look.tone(Color("6ea7d4"), 0.05)
	var light := deep.lerp(look.palette.sky_horizon, 0.3)
	var foam := look.tone(Color("f4f8fb"), 0.05)
	for y in range(water_top, h):
		var t := float(y - water_top) / (HARBOR_WATER_H - 1)
		for x in TILE_W:
			var threshold: float = (BAYER[(y % 4) * 4 + (x % 4)] + 0.5) / 16.0
			img.set_pixel(x, y, light if t > threshold else deep)
	for i in 120:
		var y := rng.randi_range(water_top + 1, h - 1)
		_fill(img, rng.randi() % TILE_W, y, rng.randi_range(2, 7), 1, foam)
	if look.night > 0.3:
		var glint := look.glow(WINDOW_LIT).lerp(deep, 0.45)
		for i in int(60 * look.night):
			var y := rng.randi_range(water_top + 1, h - 1)
			_fill(img, rng.randi() % TILE_W, y, rng.randi_range(1, 3), 1, glint)
	# Margem do outro lado.
	_fill(img, 0, water_top - 1, TILE_W, 1, look.tone(Color("6d8a6a")))
	_fill(img, 0, water_top, TILE_W, 1, deep.darkened(0.2))
	# Barcos (antes da ponte, que passa por cima dos mais altos).
	for i in 7:
		var bx := i * TILE_W / 7 + rng.randi_range(0, 50)
		_boat(img, look, rng, bx, water_top + rng.randi_range(3, 8))
	_bridge(img, look, rng, water_top)
	return img


func _bridge(img: Image, look: _HarborLook, rng: RandomNumberGenerator, water_top: int) -> void:
	var deck := look.tone(Color("a9adb0"))
	var under := look.tone(Color("6f7478"))
	var rail := look.tone(Color("33373d"))
	var y := water_top - 9  # tabuleiro
	# Quase toda a largura; uma abertura curta para a emenda do quadro.
	var gap_start := rng.randi_range(380, 440)
	for x in TILE_W:
		if x >= gap_start and x < gap_start + 36:
			continue
		_put(img, x, y - 1, rail if x % 4 == 0 else deck.lightened(0.1))
		_put(img, x, y, deck)
		_put(img, x, y + 1, deck)
		_put(img, x, y + 2, under)
		if x % 4 == 2:
			_put(img, x, y + 1, rail)
	# Pilares até a água, com sombra.
	for x in range(8, TILE_W, 26):
		if x >= gap_start - 3 and x < gap_start + 39:
			continue
		_fill(img, x, y + 3, 3, water_top - y - 2, under)
		_fill(img, x + 2, y + 3, 1, water_top - y - 2, rail)
		_fill(img, x - 1, water_top + 1, 5, 1, under.lerp(look.palette.sky_horizon, 0.3))
	# Postes de luz em cima do tabuleiro.
	for x in range(14, TILE_W, 52):
		if x >= gap_start and x < gap_start + 36:
			continue
		_fill(img, x, y - 4, 1, 3, rail)
		_put(img, x + 1, y - 4, look.glow(WINDOW_LIT) if look.night > 0.3 else rail)


func _boat(img: Image, look: _HarborLook, rng: RandomNumberGenerator, x: int, y: int) -> void:
	var white := rng.randf() < 0.6
	var hull := look.tone(Color("f2f3f4") if white else Color("8f969c"))
	var w := rng.randi_range(6, 11)
	_fill(img, x, y - 1, w, 1, hull)
	_fill(img, x + 1, y, w - 2, 1, hull.darkened(0.25))
	var cabin := look.tone(Color("e4e7ea") if white else Color("6b7177"))
	_fill(img, x + w / 3, y - 3, maxi(2, w / 3), 2, cabin)
	if rng.randf() < 0.6:
		# Mastro (veleiro ou estrutura alta).
		var mast := rng.randi_range(5, 9)
		_fill(img, x + w / 2, y - 1 - mast, 1, mast, look.tone(Color("5a5f66")))
		if rng.randf() < 0.5:
			for i in mast - 2:
				_fill(img, x + w / 2 + 1, y - mast + i, 1 + i / 2, 1, look.tone(Color("f7f7f4")))
	_fill(img, x + 1, y + 1, w - 2, 1, hull.lerp(look.palette.sky_horizon, 0.5))


# --- Monólito e savana -------------------------------------------------------


## Um morro de rocha arredondado e alongado no centro do quadro, em ferrugem e
## ocre, com sulcos verticais e diagonais e a face esquerda iluminada.
func _monolith(look: _HarborLook, rng: RandomNumberGenerator) -> Image:
	var h := MESA_FAR_H
	var img := Image.create(TILE_W, h, false, Image.FORMAT_RGBA8)
	var ramp: Array[Color] = [
		look.tone(Color("f0a85c")),
		look.tone(Color("d8792e")),
		look.tone(Color("b4561c")),
		look.tone(Color("8e3f14")),
		look.tone(Color("63290b")),
	]
	var cx := TILE_W / 2.0
	var half := 118.0
	# Sulcos: posições fixas com inclinação própria.
	var grooves: Array[Vector2] = []
	for i in 34:
		grooves.append(Vector2(rng.randf_range(-half, half), rng.randf_range(-0.35, 0.35)))
	for x in TILE_W:
		var u := (x - cx) / half
		if absf(u) >= 1.0:
			continue
		# Topo largo e arredondado, laterais íngremes (superelipse).
		var top_h := (h - 3) * pow(1.0 - pow(absf(u), 3.2), 0.38)
		top_h *= 1.0 + 0.04 * sin(x * 0.21) + 0.03 * sin(x * 0.073 + 1.3)
		var top := h - int(top_h)
		for y in range(maxi(top, 0), h):
			var v := float(y - top) / maxf(top_h, 1.0)
			var light := -u * 0.7 - v * 0.5 + 0.35
			var idx := 0 if light > 0.75 else 1 if light > 0.35 else 2 if light > -0.1 else 3
			if v > 0.85:
				idx = mini(4, idx + 1)
			for g in grooves:
				var gx := cx + g.x + g.y * (y - top)
				if absf(x - gx) < 0.8 and v > 0.08:
					idx = mini(4, idx + 1)
					break
			if (x + y * 3) % 11 == 0 and v > 0.1:
				idx = mini(4, idx + 1)
			img.set_pixel(x, y, ramp[idx])
		img.set_pixel(x, maxi(top, 0), ramp[0] if u < 0.2 else ramp[1])
	return img


## Faixa de transição na base (terra com pedras escuras, marrons e claras) e,
## em cima dela, árvores de copa achatada com tronco fino e arbustos baixos.
func _savanna(look: _HarborLook, rng: RandomNumberGenerator) -> Image:
	var h := MESA_NEAR_H
	var img := Image.create(TILE_W, h, false, Image.FORMAT_RGBA8)
	var band_top := h - MESA_BAND_H
	var soil: Array[Color] = [
		look.tone(Color("d9a873")),
		look.tone(Color("a8703f")),
		look.tone(Color("6e4424")),
		look.tone(Color("2f2a26")),
	]
	for y in range(band_top, h):
		for x in TILE_W:
			var r := rng.randf()
			var c: Color = soil[1]
			if r < 0.18:
				c = soil[0]
			elif r < 0.42:
				c = soil[2]
			elif r < 0.5:
				c = soil[3]
			img.set_pixel(x, y, c)
	_fill(img, 0, band_top, TILE_W, 1, soil[2])
	var leaf: Array[Color] = [look.tone(Color("6f9a4a")), look.tone(Color("4c7536"))]
	var gray: Array[Color] = [look.tone(Color("6b716d")), look.tone(Color("3d4340"))]
	var trunk := look.tone(Color("3a2a1c"))
	var x := rng.randi_range(0, 8)
	while x < TILE_W:
		if rng.randf() < 0.55:
			# Árvore de copa achatada (tipo acácia).
			var cw := rng.randi_range(7, 14)
			var th := rng.randi_range(4, 8)
			var ground := band_top
			var crown: Array[Color] = leaf if rng.randf() < 0.65 else gray
			_fill(img, x + cw / 2, ground - th, 1, th, trunk)
			_put(img, x + cw / 2 - 1, ground - th + 1, trunk)
			_put(img, x + cw / 2 + 1, ground - th + 2, trunk)
			var ct := ground - th - 3
			_fill(img, x + 1, ct, cw - 2, 1, crown[0])
			_fill(img, x, ct + 1, cw, 1, crown[0])
			_fill(img, x, ct + 2, cw, 1, crown[1])
			_fill(img, x + 2, ct + 3, cw - 4, 1, crown[1])
			x += cw + rng.randi_range(3, 16)
		else:
			# Arbusto baixo.
			var bw := rng.randi_range(3, 6)
			var bc: Array[Color] = leaf if rng.randf() < 0.5 else gray
			_fill(img, x + 1, band_top - 2, bw - 2, 1, bc[0])
			_fill(img, x, band_top - 1, bw, 1, bc[1])
			x += bw + rng.randi_range(2, 10)
	return img


# --- Horizonte noturno -------------------------------------------------------


## Encosta escura à direita do quadro: sobe devagar a partir do centro, tem o
## topo irregular e desce mais rápido. Textura em pontos e, no topo e nas
## vertentes, reflexos em azul-arroxeado e índigo que não somem na escuridão.
func _night_slope(look: _HarborLook, rng: RandomNumberGenerator) -> Image:
	var h := MIDNIGHT_FAR_H
	var img := Image.create(TILE_W, h, false, Image.FORMAT_RGBA8)
	var base: Color = (look.palette.hills_far as Color).lerp(look.fog_color, look.fog)
	var dark := base.darkened(0.45)
	var grain := base.lightened(0.12)
	var start := 150.0
	var peak := 290.0
	var stop := 372.0
	var heights := PackedFloat32Array()
	heights.resize(TILE_W)
	for x in TILE_W:
		var v := 0.0
		if x > start and x < stop:
			if x <= peak:
				v = pow((x - start) / (peak - start), 1.6)
			else:
				v = 1.0 - pow((x - peak) / (stop - peak), 1.3)
			v *= h - 6
			v += 1.5 * sin(x * 0.37) + 1.2 * sin(x * 0.11 + 0.6)
		# Um morrote baixo e distante no outro lado do quadro.
		var u := (x - 450.0) / 34.0
		if absf(u) < 1.0:
			v = maxf(v, 7.0 * sqrt(1.0 - u * u))
		heights[x] = maxf(v, 0.0)
	for x in TILE_W:
		var top := h - int(roundf(heights[x]))
		if heights[x] < 1.0:
			continue
		var slope := heights[(x + 1) % TILE_W] - heights[(x - 1 + TILE_W) % TILE_W]
		for y in range(top, h):
			var d := y - top
			var c := base
			# Face voltada para a direita na sombra; textura em pontos.
			if slope < -0.3 and d < 10:
				c = dark
			elif (x * 7 + y * 13) % 17 == 0 or rng.randf() < 0.05:
				c = grain
			elif rng.randf() < 0.08:
				c = dark
			img.set_pixel(x, y, c)
		# Reflexos índigo: densos no topo, espalhados pelas vertentes.
		if rng.randf() < 0.55:
			_put(img, x, top, look.glow(INDIGO[rng.randi() % 2]))
		if heights[x] > 8.0 and rng.randf() < 0.35:
			var yy := top + rng.randi_range(1, mini(16, h - top - 1))
			_put(img, x, yy, look.glow(INDIGO[1 + rng.randi() % 2]))
	return img


## Silhuetas verticais discretas rente ao horizonte, na metade esquerda do
## quadro (postes, mastros, árvores finas), mais escuras que o céu.
func _night_marks(look: _HarborLook, rng: RandomNumberGenerator) -> Image:
	var h := MIDNIGHT_NEAR_H
	var img := Image.create(TILE_W, h, false, Image.FORMAT_RGBA8)
	var ink := Color("040508")
	var dim := (look.palette.hills_near as Color).lerp(look.fog_color, look.fog)
	var x := rng.randi_range(8, 16)
	while x < 130:
		var tall := rng.randi_range(3, h - 1)
		var c := ink if rng.randf() < 0.6 else dim
		_fill(img, x, h - tall, 1, tall, c)
		match rng.randi() % 3:
			0:
				_fill(img, x - 1, h - tall, 3, 1, c)  # poste com travessa
			1:
				_fill(img, x - 1, h - tall + 1, 3, 2, c)  # árvore fina
		x += rng.randi_range(6, 20)
	# Um ou outro ponto escuro mais à direita, quase invisível.
	for i in 6:
		var mx := rng.randi_range(380, TILE_W - 4)
		_fill(img, mx, h - 2, 1, 2, ink)
	return img


# --- Cidade na chuva ---------------------------------------------------------


## Prédios baixos e médios em cinza e preto: esparsos na metade esquerda do
## quadro, agrupados à direita, e uma ponte metálica em arco logo depois.
func _rain_city(look: _HarborLook, rng: RandomNumberGenerator) -> Image:
	var h := RAIN_CITY_FAR_H
	var img := Image.create(TILE_W, h, false, Image.FORMAT_RGBA8)
	var tones: Array[Color] = [
		Color("8c9096"), Color("6b7076"), Color("2a2d32"), Color("4a4e55"), Color("a2a6aa")
	]
	# Esparsos à esquerda (e depois da ponte, para a emenda do quadro).
	for span in [[4, 160], [360, TILE_W - 6]]:
		var x: int = span[0] + rng.randi_range(0, 10)
		while x < span[1]:
			var w := rng.randi_range(6, 14)
			var top := rng.randi_range(h - 14, h - 5)
			_building(img, look, rng, x, top, w, h, tones[rng.randi() % tones.size()], 0.2, false)
			x += w + rng.randi_range(8, 30)
	# Grupo denso à direita: duas fileiras, a de trás mais apagada.
	for row in 2:
		var x := 168 + rng.randi_range(0, 6)
		while x < 268:
			var w := rng.randi_range(7, 16)
			var top := rng.randi_range(4, 18) if row == 0 else rng.randi_range(12, 28)
			var haze := 0.3 if row == 0 else 0.08
			_building(
				img, look, rng, x, top, w, h, tones[rng.randi() % tones.size()], haze, row == 1
			)
			x += w + (rng.randi_range(-2, 1) if row == 0 else rng.randi_range(0, 4))
	_arch_bridge(img, look, 276, 350, h)
	return img


## Ponte metálica: arco treliçado sobre um tabuleiro reto, com pendurais.
func _arch_bridge(img: Image, look: _HarborLook, x0: int, x1: int, h: int) -> void:
	var steel := look.tone(Color("9ba1a8"), 0.15)
	var dark := look.tone(Color("5b6068"), 0.15)
	var deck_y := h - 6
	var rise := 16.0
	for x in range(x0, x1 + 1):
		var u := (x - x0) / float(x1 - x0) * 2.0 - 1.0
		var top := deck_y - int(roundf(rise * (1.0 - u * u)))
		_put(img, x, top, steel)
		_put(img, x, top + 1, dark)
		if x % 5 == 0 and top + 2 < deck_y:
			_fill(img, x, top + 2, 1, deck_y - top - 2, dark)
		_put(img, x, deck_y, steel)
		_put(img, x, deck_y + 1, dark)
	# Pilares nas pontas até o chão.
	for px in [x0, x1]:
		_fill(img, px - 1, deck_y, 3, h - deck_y, dark)


## Faixa fina de chão escuro no horizonte, por baixo dos prédios.
func _rain_ground(look: _HarborLook) -> Image:
	var img := Image.create(TILE_W, RAIN_CITY_NEAR_H, false, Image.FORMAT_RGBA8)
	var ground := look.tone(Color("3c4630"), 0.1)
	_fill(img, 0, 0, TILE_W, RAIN_CITY_NEAR_H, ground)
	_fill(img, 0, 0, TILE_W, 1, ground.darkened(0.3))
	return img


# --- Fileira de prédios ------------------------------------------------------


## Prédios baixos e médios lado a lado em todo o quadro, com duas fileiras
## (a de trás mais alta e apagada) e janelas.
func _city_row(look: _HarborLook, rng: RandomNumberGenerator) -> Image:
	var h := STRIP_FAR_H
	var img := Image.create(TILE_W, h, false, Image.FORMAT_RGBA8)
	var tones: Array[Color] = [
		Color("9a9ea4"),
		Color("d39a5e"),
		Color("c9b18c"),
		Color("7a5236"),
		Color("2c2e33"),
		Color("6f747b")
	]
	for row in 2:
		var x := rng.randi_range(-4, 2)
		while x < TILE_W:
			var w := rng.randi_range(8, 18)
			var top := rng.randi_range(2, 14) if row == 0 else rng.randi_range(12, 24)
			var haze := 0.25 if row == 0 else 0.05
			var tone := tones[rng.randi() % tones.size()]
			_building(img, look, rng, x, top, w, h, tone, haze, row == 1)
			x += w + (rng.randi_range(0, 3) if row == 0 else rng.randi_range(-1, 2))
	return img


## Faixa estreita azul-clara e lilás com cinza e pequenos detalhes escuros,
## entre a base dos prédios e o gramado.
func _city_band(look: _HarborLook, rng: RandomNumberGenerator) -> Image:
	var h := STRIP_BAND_H
	var img := Image.create(TILE_W, h, false, Image.FORMAT_RGBA8)
	var rows: Array[Color] = [
		look.tone(Color("8f96a3")),
		look.tone(Color("b9c8e6")),
		look.tone(Color("b7a9d8")),
		look.tone(Color("a7b6d6")),
		look.tone(Color("7d8290")),
	]
	for y in h:
		_fill(img, 0, y, TILE_W, 1, rows[y])
	var ink := look.tone(Color("2a2c34"))
	for i in 70:
		_fill(img, rng.randi() % TILE_W, rng.randi_range(1, h - 2), rng.randi_range(1, 3), 1, ink)
	return img


# --- Metrópole ---------------------------------------------------------------


## Colinas suaves verde-acinzentadas no centro-esquerda do quadro e, na
## frente, uma cidade densa de ponta a ponta: prédios médios e arranha-céus
## em cinza, castanho, bege, laranja e lilás.
func _metro(look: _HarborLook, rng: RandomNumberGenerator) -> Image:
	var h := METRO_FAR_H
	var img := Image.create(TILE_W, h, false, Image.FORMAT_RGBA8)
	var hill := look.tone(Color("8aa39a"), 0.25)
	var hill_lit := look.tone(Color("9db5ab"), 0.25)
	for x in TILE_W:
		var u := (x - 150.0) / 140.0
		if absf(u) >= 1.0:
			continue
		var top := h - int(52.0 * (1.0 - u * u) + 4.0 * sin(x * 0.09))
		for y in range(maxi(top, 0), h):
			img.set_pixel(x, y, hill_lit if y - top < 2 and u < 0.0 else hill)
	var tones: Array[Color] = [
		Color("9a9ea4"),
		Color("7a5a40"),
		Color("cbb592"),
		Color("d9904e"),
		Color("a896c8"),
		Color("5f646b"),
		Color("2e3036")
	]
	for row in 2:
		var x := rng.randi_range(-4, 2)
		while x < TILE_W:
			var w := rng.randi_range(7, 16)
			var top := 0
			if row == 0:
				# Arranha-céus espalhados na fileira de trás.
				top = rng.randi_range(4, 16) if rng.randf() < 0.35 else rng.randi_range(18, 30)
			else:
				top = rng.randi_range(28, 46)
			var haze := 0.22 if row == 0 else 0.04
			var tone := tones[rng.randi() % tones.size()]
			_building(img, look, rng, x, top, w, h, tone, haze, row == 1)
			x += w + (rng.randi_range(-1, 2) if row == 0 else rng.randi_range(-1, 1))
	return img


# --- Colinas e faixa de árvores ---------------------------------------------


## Colinas suaves e largas ao longo de todo o horizonte, em verde, verde-oliva
## e verde-acinzentado (as de trás mais apagadas), com pontilhado de textura.
func _soft_hills(look: _HarborLook, rng: RandomNumberGenerator) -> Image:
	var h := TREELINE_FAR_H
	var img := Image.create(TILE_W, h, false, Image.FORMAT_RGBA8)
	var layers := [
		[Color("8fa89a"), 0.3, 40.0, [1, 3]],
		[Color("7e9a5a"), 0.15, 30.0, [2, 5]],
		[Color("5f8f4a"), 0.0, 20.0, [3, 7]],
	]
	for layer in layers:
		var base: Color = layer[0]
		var top_h: float = layer[2]
		var f0: float = layer[3][0]
		var f1: float = layer[3][1]
		var mid := look.tone(base, layer[1])
		var lit := look.tone(base.lightened(0.14), layer[1])
		var dark := look.tone(base.darkened(0.18), layer[1])
		var p0 := rng.randf() * TAU
		var p1 := rng.randf() * TAU
		for x in TILE_W:
			var a := TAU * x / TILE_W
			var v := 0.5 + 0.32 * sin(f0 * a + p0) + 0.18 * sin(f1 * a + p1)
			var top := h - int(roundf(top_h * clampf(v, 0.08, 1.0)))
			var slope := cos(f0 * a + p0) * f0 + 0.5 * cos(f1 * a + p1) * f1
			for y in range(top, h):
				var c := mid
				var d := y - top
				if d == 0:
					c = lit
				elif slope > 0.0 and d < 8 and (x + y) % 2 == 0:
					c = lit
				elif slope < 0.0 and d < 8 and (x + y) % 2 == 0:
					c = dark
				elif (x * 7 + y * 13) % 23 == 0:
					c = dark
				img.set_pixel(x, y, c)
	return img


## Faixa contínua de copas densas rente ao gramado: verde-escuro com topos
## verde-claros e sombras pretas entre as árvores.
func _tree_band(look: _HarborLook, rng: RandomNumberGenerator) -> Image:
	var h := TREELINE_NEAR_H
	var img := Image.create(TILE_W, h, false, Image.FORMAT_RGBA8)
	var shadow := look.tone(Color("0f1a10"))
	var dark := look.tone(Color("1f4a22"))
	var mid := look.tone(Color("2f6e2c"))
	var lit := look.tone(Color("6fae4a"))
	_fill(img, 0, h - 4, TILE_W, 4, shadow)
	var x := -3
	while x < TILE_W + 3:
		var r := rng.randi_range(3, 6)
		var top := rng.randi_range(0, 4)
		for i in range(-r, r + 1):
			var u := float(i) / r
			var cap := top + int(roundf(r * 0.8 * (1.0 - sqrt(1.0 - u * u))))
			for y in range(cap, h - 2):
				var c := mid
				if y - cap < 2 and u < 0.3:
					c = lit if (x + i + y) % 2 == 0 or y == cap else mid
				elif u > 0.55 or y > h - 5:
					c = dark
				_put(img, x + i, y, c)
		x += r + rng.randi_range(1, 4)
	for i in 120:
		_put(img, rng.randi() % TILE_W, rng.randi_range(4, h - 3), shadow)
	return img


# --- Montanhas nevadas ------------------------------------------------------


## Colina arredondada verde-escura com textura de mata no começo do quadro e,
## no resto, picos altos e escarpados com neve branca, faces sombreadas em
## azul-acinzentado e rocha aparecendo na base.
func _snow_peaks(look: _HarborLook, rng: RandomNumberGenerator) -> Image:
	var h := PEAKS_FAR_H
	var img := Image.create(TILE_W, h, false, Image.FORMAT_RGBA8)
	var heights := PackedFloat32Array()
	heights.resize(TILE_W)
	heights.fill(0.0)
	# Picos: triângulos irregulares que se somam (o mais alto vence).
	var x := 150
	while x < TILE_W + 40:
		var peak := rng.randf_range(30.0, 60.0)
		var half := rng.randf_range(26.0, 48.0)
		for i in range(int(x - half), int(x + half) + 1):
			var u := absf(i - x) / half
			var v := peak * (1.0 - u) + rng.randf_range(-1.5, 1.5)
			var k := posmod(i, TILE_W)
			if k >= 140 or i >= TILE_W:
				heights[k] = maxf(heights[k], v)
		x += int(half * rng.randf_range(0.7, 1.2))
	var snow := look.tone(Color("f2f5f8"), 0.1)
	var snow_shade := look.tone(Color("aab6c8"), 0.1)
	var rock := look.tone(Color("6f7a8a"), 0.15)
	for i in TILE_W:
		var top := h - int(heights[i])
		var slope := heights[(i + 1) % TILE_W] - heights[(i - 1 + TILE_W) % TILE_W]
		for y in range(maxi(top, 0), h):
			var d := y - top
			var c := snow if slope >= 0.0 else snow_shade
			# Rocha nas encostas baixas e em listras nas faces sombreadas.
			if y > h - 14 + int(3.0 * sin(i * 0.3)):
				c = rock if (i + y) % 3 != 0 else snow_shade
			elif slope < 0.0 and d > 6 and (i * 3 + y) % 7 == 0:
				c = rock
			img.set_pixel(i, y, c)
	# Colina arredondada verde-escura à esquerda, na frente dos picos.
	var green := look.tone(Color("2f5a3c"), 0.1)
	var green_lit := look.tone(Color("4d7a5a"), 0.1)
	var green_gray := look.tone(Color("5f7a6c"), 0.15)
	for i in range(0, 170):
		var u := (i - 75.0) / 95.0
		if absf(u) >= 1.0:
			continue
		var top := h - int(34.0 * sqrt(1.0 - u * u))
		for y in range(top, h):
			var c := green
			if y - top < 2:
				c = green_lit
			elif (i * 5 + y * 3) % 11 < 3:
				c = green_lit if u < 0.0 else green_gray
			elif (i + y) % 5 == 0:
				c = green_gray
			img.set_pixel(i, y, c)
	return img


## Faixa de árvores escuras na base das montanhas, com uma pequena
## construção vermelha perto da pista.
func _dark_trees(look: _HarborLook, rng: RandomNumberGenerator) -> Image:
	var h := PEAKS_NEAR_H
	var img := Image.create(TILE_W, h, false, Image.FORMAT_RGBA8)
	var dark := look.tone(Color("1c2e26"))
	var mid := look.tone(Color("2c4436"))
	_fill(img, 0, h - 3, TILE_W, 3, dark)
	var x := 0
	while x < TILE_W:
		var tall := rng.randi_range(4, h - 1)
		var half := rng.randi_range(1, 3)
		for y in range(h - tall, h):
			var spread := int(float(y - (h - tall)) / tall * half + 0.5)
			for i in range(-spread, spread + 1):
				_put(img, x + i, y, mid if i < 0 else dark)
		x += half * 2 + rng.randi_range(0, 2)
	# Construção vermelha pequena: parede e telhado escuro.
	var hx := 300
	_fill(img, hx, h - 6, 9, 6, look.tone(Color("b0302a")))
	_fill(img, hx - 1, h - 7, 11, 1, look.tone(Color("5a1a18")))
	_fill(img, hx + 3, h - 3, 2, 3, look.tone(Color("3a1010")))
	return img
