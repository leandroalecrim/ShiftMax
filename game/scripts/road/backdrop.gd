class_name Backdrop
extends RefCounted
## Fundo em camadas no estilo 16 bits: céu em degradê com pontilhado
## (dithering), serra distante com faces iluminadas e morros próximos com
## vegetação. As camadas são imagens geradas uma vez por paleta e repetidas
## na horizontal com paralaxe. Os fundos de cada cidade do campeonato ficam nas
## classes por região, que herdam de [BackdropRegion].

const TILE_W := 512
const FAR_H := 40
const NEAR_H := 22
const HARBOR_NEAR_H := 22
const HARBOR_WATER_H := 10
## Cor de referência dos prédios de dia; quanto mais escura a paleta (tarde,
## noite, tempestade), mais escuros os prédios e mais janelas acesas.
const HARBOR_REF := Color("7f9e98")
const WINDOW_LIT := Color("ffd98a")
## Matriz de Bayer 4x4 para o pontilhado do degradê.
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

var sky: ImageTexture
var far: ImageTexture
var near: ImageTexture
var _detail := 1


## Gera as camadas. [param fog] (0 a 1) mistura tudo com [param fog_color].
## [param style]: "" (serras) ou o estilo de uma das regiões do Brasil.
## [param detail] é o fator da definição alta ([PixelDetail]): as camadas são
## desenhadas com mais pontos ([BackdropCanvas]); o céu já é feito no tamanho
## pedido em [param size].
func build(
	size: Vector2i,
	horizon: int,
	palette: Dictionary,
	fog: float,
	fog_color: Color,
	seed_value: int,
	style := "",
	detail := 1
) -> void:
	sky = ImageTexture.create_from_image(_sky(size.x, horizon, palette))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	if _build_region(style, palette, fog, fog_color, rng, detail):
		return
	_detail = detail
	far = _layer(_ridge(FAR_H, palette.hills_far, fog * 0.85, fog_color, rng, [2, 5, 9], 0.0))
	near = _layer(_ridge(NEAR_H, palette.hills_near, fog * 0.7, fog_color, rng, [3, 7, 11], 1.0))


static func _layer(img: BackdropCanvas) -> ImageTexture:
	img.smooth()
	return ImageTexture.create_from_image(img.image)


## Fundo de uma corrida do Brasil; false se nenhuma região tem [param style].
func _build_region(
	style: String,
	palette: Dictionary,
	fog: float,
	fog_color: Color,
	rng: RandomNumberGenerator,
	detail: int
) -> bool:
	var look := _HarborLook.new(palette, fog * 0.3, fog_color)
	for region: GDScript in [
		BackdropNordeste, BackdropNorte, BackdropCentroOeste, BackdropSudeste, BackdropSul
	]:
		if style in region.STYLES:
			var pair: Array[BackdropCanvas] = region.new().layers(style, self, look, rng, detail)
			far = _layer(pair[0])
			near = _layer(pair[1])
			return true
	return false


## Desenha uma camada repetida, com a base em [param base_y].
static func draw_layer(
	ci: CanvasItem,
	tex: Texture2D,
	base_y: float,
	shift: float,
	width: float,
	modulate := Color.WHITE
) -> void:
	var x := -fposmod(shift, tex.get_width())
	var y := roundf(base_y - tex.get_height())
	while x < width:
		ci.draw_texture(tex, Vector2(roundf(x), y), modulate)
		x += tex.get_width()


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
) -> BackdropCanvas:
	var img := BackdropCanvas.new(TILE_W, h, _detail)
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
	var step := img.dot
	for column in TILE_W * img.detail:
		var x := column * step
		var here := BackdropRegion.sample(heights, x)
		var top := roundf((1.0 - (here - lo) / (hi - lo)) * (h - 4) * img.detail) * step + 2.0
		var slope := (
			BackdropRegion.sample(heights, x + 1.0) - BackdropRegion.sample(heights, x - 1.0)
		)
		for line in range(roundi(top * img.detail), h * img.detail):
			var c := mid
			var depth := line * step - top
			var even := (column + line) % 2 == 0
			if slope > 0.004:
				c = light if depth < 10 or (depth < 14 and even) else mid
			elif slope < -0.004:
				c = dark if depth < 12 or (depth < 16 and even) else mid
			if depth < step * 0.5:
				c = edge
			elif bushes > 0.0 and depth > 1 and rng.randf() < 0.08 * bushes:
				c = speck
			elif img.is_fine():
				# Tufos de mata em fileiras desencontradas.
				var row := (line + column / 5 * 2) % 4
				if row == 3 and column % 5 < 3 and slope <= 0.004:
					c = dark
				elif row == 0 and column % 5 < 2 and slope >= -0.004:
					c = light
			img.image.set_pixel(column, line, c)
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


static func _put(img: BackdropCanvas, x: float, y: float, c: Color) -> void:
	img.fill(x, y, 1, 1, c)


static func _fill(img: BackdropCanvas, x: float, y: float, w: float, h: float, c: Color) -> void:
	img.fill(x, y, w, h, c)


func _building(
	img: BackdropCanvas,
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
			if img.is_fine():
				_fine_window(img, style, Vector2i(xx, yy), c, [body, lit], xx - x)
			else:
				_put(img, xx, yy, c)
	if img.is_fine():
		_fine_facade(img, Rect2i(x, top, w, h - top), [body, lit, shade])
	_fill(img, x - 1, top, 1, h - top, look.tone(Color("1a1e26"), haze + 0.2))


## Janela na definição alta, no lugar do pixel [param at]: em [param style] 0, vão
## alto com peitoril claro; em 1, faixa de vidro com montantes; em 2, vidro com o
## reflexo de um lado e a laje entre os andares. [param tones]: parede e parede
## iluminada.
static func _fine_window(
	img: BackdropCanvas, style: int, at: Vector2i, c: Color, tones: Array, column: int
) -> void:
	var dot := img.dot
	match style:
		0:
			img.fill(at.x, at.y - dot, 1, 1.0 + dot, c)
			img.fill(at.x, at.y - dot, 1, dot, c.darkened(0.25))
			img.fill(at.x, at.y + 1, 1, dot, tones[1])
		1:
			img.fill(at.x, at.y, 1, 1, c)
			img.fill(at.x, at.y, 1, dot, c.lightened(0.16))
			img.fill(at.x, at.y - dot, 1, dot, (tones[0] as Color).darkened(0.14))
			if column % 2 == 0:
				img.fill(at.x, at.y, dot, 1, tones[0])
		_:
			img.fill(at.x, at.y, 1, 1.0 - dot, c)
			img.fill(at.x, at.y, dot, 1.0 - dot, c.lightened(0.18))


## Acabamento da fachada na definição alta: platibanda, quinas e a sombra da
## cobertura. [param tones]: parede, parede iluminada e parede na sombra.
static func _fine_facade(img: BackdropCanvas, box: Rect2i, tones: Array) -> void:
	var dot := img.dot
	var x := box.position.x
	var y := box.position.y
	var w := box.size.x
	var side := maxi(1, w / 6)
	img.fill(x, y + 1, w, dot, tones[2])
	img.fill(x, y, w, dot, (tones[1] as Color).lightened(0.2))
	img.fill(x + w - side, y + 1, dot, box.size.y, (tones[0] as Color).lerp(tones[2], 0.5))
	# Antena e casa de máquinas, no alto dos prédios largos.
	if w >= 9:
		img.fill(x + w / 3, y - 1.0 - dot, 2, 1.0 + dot, tones[2])
		img.fill(x + w / 3, y - 1.0 - dot, 2, dot, tones[1])
		img.fill(x + w / 3 + 2.0 + dot, y - 3, dot, 3, tones[2])


## Rio na base com ondulações brancas, margem distante, ponte comprida com
## pilares e guarda-corpo pontilhado, e barcos pequenos com mastros.
func _harbor(look: _HarborLook, rng: RandomNumberGenerator) -> BackdropCanvas:
	var h := HARBOR_NEAR_H
	var img := BackdropCanvas.new(TILE_W, h, _detail)
	var water_top := h - HARBOR_WATER_H
	var deep := look.tone(Color("6ea7d4"), 0.05)
	var light := deep.lerp(look.palette.sky_horizon, 0.3)
	var foam := look.tone(Color("f4f8fb"), 0.05)
	fill_water(img, water_top, deep, light)
	for i in 120:
		var y := rng.randi_range(water_top + 1, h - 1)
		draw_wave(img, rng.randi() % TILE_W, y, rng.randi_range(2, 7), foam)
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


## Água em degradê pontilhado, de [param deep] em cima a [param light] na base.
static func fill_water(img: BackdropCanvas, top: int, deep: Color, light: Color) -> void:
	var first := top * img.detail
	var rows := img.image.get_height()
	for y in range(first, rows):
		var t := float(y - first) / maxf(rows - first - 1, 1)
		for x in img.image.get_width():
			var threshold: float = (BAYER[(y % 4) * 4 + (x % 4)] + 0.5) / 16.0
			img.image.set_pixel(x, y, light if t > threshold else deep)


## Crista de onda; na definição alta, um traço fino que se parte nas pontas.
static func draw_wave(img: BackdropCanvas, x: float, y: float, w: float, c: Color) -> void:
	if not img.is_fine():
		img.fill(x, y, w, 1, c)
		return
	img.fill(x + 0.5, y, w - 1.0, img.dot, c)
	img.fill(x - 0.5, y + img.dot, w * 0.4, img.dot, c)
	img.fill(x + w * 0.7, y + img.dot, w * 0.5, img.dot, c)


func _bridge(
	img: BackdropCanvas, look: _HarborLook, rng: RandomNumberGenerator, water_top: int
) -> void:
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


func _boat(
	img: BackdropCanvas, look: _HarborLook, rng: RandomNumberGenerator, x: int, y: int
) -> void:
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
	if img.is_fine():
		# Friso do casco, vigias e o vidro da cabine.
		_fill(img, x, y - 1.0 + img.dot, w, img.dot, look.tone(Color("3a6a94")))
		var pane := maxi(1, w / 3 - 1)
		_fill(img, x + w / 3 + img.dot, y - 3.0 + img.dot, pane, img.dot, hull.darkened(0.6))
