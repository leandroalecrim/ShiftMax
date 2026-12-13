class_name Backdrop
extends RefCounted
## Fundo em camadas no estilo 16 bits: céu em degradê com pontilhado
## (dithering), serra distante com faces iluminadas e morros próximos com
## vegetação. As camadas são imagens geradas uma vez por paleta e repetidas
## na horizontal com paralaxe. O estilo "harbor" troca as serras por uma
## cidade com prédios (camada distante) e, à frente, um rio com cais,
## guindastes e embarcações (camada próxima).

const TILE_W := 512
const FAR_H := 40
const NEAR_H := 22
const HARBOR_FAR_H := 50
const HARBOR_NEAR_H := 32
const HARBOR_WATER_H := 11
## Cor de referência dos prédios de dia; quanto mais escura a paleta (tarde,
## noite, tempestade), mais escuros os prédios e mais janelas acesas.
const HARBOR_REF := Color("8796a8")
const WINDOW_LIT := Color("ffd98a")
## Matriz de Bayer 4x4 para o pontilhado do degradê.
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

var sky: ImageTexture
var far: ImageTexture
var near: ImageTexture


## Gera as camadas. [param fog] (0 a 1) mistura tudo com [param fog_color].
## [param style]: "" (serras) ou "harbor" (cidade, rio e porto).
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


# --- Cidade com rio e porto --------------------------------------------------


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


## Duas fileiras de prédios: a de trás mais alta e apagada pela distância, a
## da frente com cores mais firmes. Luz vem da esquerda; janelas em grade.
func _skyline(look: _HarborLook, rng: RandomNumberGenerator) -> Image:
	var h := HARBOR_FAR_H
	var img := Image.create(TILE_W, h, false, Image.FORMAT_RGBA8)
	var back: Array[Color] = [Color("7f9bbd"), Color("a3adb9"), Color("c4b79f"), Color("8fa7a4")]
	var front: Array[Color] = [
		Color("4f6f99"),
		Color("b8a888"),
		Color("7d8898"),
		Color("d5dade"),
		Color("9a5a48"),
		Color("3e5878")
	]
	for row in 2:
		var haze := 0.3 if row == 0 else 0.04
		var x := rng.randi_range(0, 6)
		while x < TILE_W:
			var w := rng.randi_range(12, 28) if row == 0 else rng.randi_range(9, 24)
			var top := rng.randi_range(4, 26) if row == 0 else rng.randi_range(16, 38)
			var palette_row := back if row == 0 else front
			var base: Color = palette_row[rng.randi() % palette_row.size()]
			_building(img, look, rng, x, top, w, h, base, haze, row == 1)
			x += w + (rng.randi_range(-3, 2) if row == 0 else rng.randi_range(0, 5))
	# Um arranha-céu marcante com antena, sempre na fileira de trás.
	var tx := rng.randi_range(60, TILE_W - 60)
	_building(img, look, rng, tx, 1, 14, h, Color("6f8fb8"), 0.3, false)
	_fill(img, tx + 6, 0, 1, 2, look.tone(Color("cfd5dc"), 0.3))
	return img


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
	var lit := look.tone(base.lightened(0.22), haze)
	var shade := look.tone(base.darkened(0.25), haze)
	var glass := look.tone(Color("33475f"), haze)
	var sky_glass := look.tone(Color("9fc3dc"), haze + 0.1)
	var shape := rng.randi() % 4  # 0 reto, 1 escalonado, 2 telhado inclinado, 3 recuo
	_fill(img, x, top, w, h - top, body)
	_fill(img, x, top, maxi(1, w / 5), h - top, lit)
	_fill(img, x + w - maxi(1, w / 6), top, maxi(1, w / 6), h - top, shade)
	match shape:
		1:
			_fill(img, x + w / 4, top - 4, w / 2, 4, body)
			_fill(img, x + w / 4, top - 4, w / 2, 1, lit)
		2:
			for i in mini(w / 2, 5):
				_fill(img, x + i, top - 1 - i, w - i * 2, 1, shade if i % 2 else body)
		3:
			_fill(img, x + w - w / 3, top - 6, w / 3, 6, body)
	_fill(img, x, top, w, 1, lit)
	# Janelas: colunas de 1 px a cada 2 ou 3, faixas a cada 3.
	var step_x := 2 if detailed else 3
	var reflect := rng.randf() < 0.35
	for yy in range(top + 2, h - 2, 3):
		for xx in range(x + 1 + maxi(1, w / 5), x + w - 2, step_x):
			var c := sky_glass if reflect and (yy + xx) % 5 != 0 else glass
			if rng.randf() < 0.05 + 0.4 * look.night:
				c = look.glow(WINDOW_LIT)
			_put(img, xx, yy, c)
			if detailed:
				_put(img, xx, yy + 1, c.darkened(0.15))
	_fill(img, x - 1, top, 1, h - top, look.tone(Color("1a1e26"), haze + 0.2))


## Rio na base, cais do outro lado com guindastes, contêineres e galpões, e
## barcos: um cargueiro atracado, veleiros e uma lancha com esteira.
func _harbor(look: _HarborLook, rng: RandomNumberGenerator) -> Image:
	var h := HARBOR_NEAR_H
	var img := Image.create(TILE_W, h, false, Image.FORMAT_RGBA8)
	var water_top := h - HARBOR_WATER_H
	var quay_top := water_top - 2
	# Água: mais escura junto ao cais, mais clara perto da margem de cá.
	var deep := look.tone(Color("1f4d74"))
	var shallow := deep.lerp(look.palette.sky_horizon, 0.3)
	var shine := shallow.lerp(Color.WHITE, 0.5).lerp(look.fog_color, look.fog)
	for y in range(water_top, h):
		var t := float(y - water_top) / (HARBOR_WATER_H - 1)
		for x in TILE_W:
			var threshold: float = (BAYER[(y % 4) * 4 + (x % 4)] + 0.5) / 16.0
			img.set_pixel(x, y, shallow if t > threshold else deep)
	for i in 110:
		var y := rng.randi_range(water_top + 2, h - 1)
		_fill(img, rng.randi() % TILE_W, y, rng.randi_range(2, 6), 1, shine)
	if look.night > 0.3:
		var glint := look.glow(WINDOW_LIT).lerp(deep, 0.45)
		for i in int(60 * look.night):
			var y := rng.randi_range(water_top + 1, h - 1)
			_fill(img, rng.randi() % TILE_W, y, rng.randi_range(1, 3), 1, glint)
	# Cais.
	var concrete := look.tone(Color("a7a9aa"))
	_fill(img, 0, quay_top, TILE_W, 2, concrete)
	_fill(img, 0, quay_top, TILE_W, 1, concrete.lightened(0.15))
	_fill(img, 0, water_top, TILE_W, 1, deep.darkened(0.3))
	for x in range(0, TILE_W, 9):
		_put(img, x, quay_top + 1, look.tone(Color("2a2d33")))
	# Galpões e pátios de contêineres.
	var x := 0
	while x < TILE_W:
		var kind := rng.randi() % 3
		if kind == 0:
			var w := rng.randi_range(16, 26)
			var roof := look.tone(Color("7d8790"))
			_fill(img, x, quay_top - 5, w, 5, look.tone(Color("b9b4a8")))
			_fill(img, x, quay_top - 6, w, 1, roof)
			for d in range(x + 2, x + w - 2, 5):
				_fill(img, d, quay_top - 3, 2, 3, look.tone(Color("5a5f66")))
			x += w + rng.randi_range(4, 10)
		else:
			var cols := rng.randi_range(3, 6)
			for cx in cols:
				for cy in rng.randi_range(1, 3):
					_container(img, look, rng, x + cx * 5, quay_top - 2 - cy * 2)
			x += cols * 5 + rng.randi_range(5, 12)
	# Guindastes de pórtico.
	for i in 3:
		_crane(img, look, i * TILE_W / 3 + rng.randi_range(10, 60), quay_top)
	# Cargueiro atracado e barcos no rio.
	_ship(img, look, rng, rng.randi_range(0, 60), water_top)
	_ship(img, look, rng, rng.randi_range(260, 320), water_top)
	for i in 5:
		_sailboat(
			img,
			look,
			rng,
			i * TILE_W / 5 + rng.randi_range(0, 60),
			water_top + rng.randi_range(4, 7)
		)
	for i in 2:
		_motorboat(img, look, rng, rng.randi() % TILE_W, water_top + rng.randi_range(5, 8))
	return img


func _container(img: Image, look: _HarborLook, rng: RandomNumberGenerator, x: int, y: int) -> void:
	var colors: Array[Color] = [
		Color("c0392b"), Color("2e86c1"), Color("e0a526"), Color("27ae60"), Color("e8e8e8")
	]
	var c := look.tone(colors[rng.randi() % colors.size()])
	_fill(img, x, y, 4, 2, c)
	_put(img, x + 3, y, c.darkened(0.3))
	_put(img, x + 3, y + 1, c.darkened(0.3))


func _crane(img: Image, look: _HarborLook, x: int, ground: int) -> void:
	var red := look.tone(Color("d8552a"))
	var dark := look.tone(Color("8f3216"))
	_fill(img, x, ground - 16, 1, 16, red)
	_fill(img, x + 7, ground - 16, 1, 16, dark)
	_fill(img, x, ground - 9, 8, 1, dark)
	# Lança comprida, cabine e cabos.
	_fill(img, x - 6, ground - 17, 22, 1, red)
	_fill(img, x + 2, ground - 20, 3, 3, red)
	_fill(img, x + 3, ground - 21, 1, 1, look.glow(Color("ff3b30")) if look.night > 0.3 else red)
	_fill(img, x - 4, ground - 16, 1, 5, look.tone(Color("3a3d44")))
	_fill(img, x - 5, ground - 11, 3, 1, look.tone(Color("3a3d44")))


func _ship(
	img: Image, look: _HarborLook, rng: RandomNumberGenerator, x: int, water_top: int
) -> void:
	var w := rng.randi_range(56, 74)
	var hull := look.tone(Color("24324d"))
	var stripe := look.tone(Color("b33a2e"))
	var y := water_top + 2  # linha d'água
	for i in 5:
		var inset := 0 if i < 3 else i - 2
		_fill(img, x + inset, y - 4 + i, w - inset * 2 - (4 - i if i < 4 else 0), 1, hull)
	_fill(img, x + 1, y, w - 2, 1, stripe)
	_fill(img, x, y - 4, w - 4, 1, hull.lightened(0.2))
	# Contêineres no convés.
	var cx := x + 3
	while cx < x + w - 22:
		for cy in rng.randi_range(1, 2):
			_container(img, look, rng, cx, y - 6 - cy * 2)
		cx += 5
	# Superestrutura branca com janelas na popa e chaminé.
	var bx := x + w - 18
	var white := look.tone(Color("eef0f2"))
	_fill(img, bx, y - 11, 9, 7, white)
	_fill(img, bx + 8, y - 11, 1, 7, white.darkened(0.2))
	for wy in [y - 10, y - 7]:
		for wx in range(bx + 1, bx + 8, 2):
			_put(
				img,
				wx,
				wy,
				look.glow(WINDOW_LIT) if look.night > 0.3 else look.tone(Color("2a3a50"))
			)
	_fill(img, bx + 3, y - 14, 3, 3, look.tone(Color("c9442c")))
	_fill(img, bx + 3, y - 14, 3, 1, look.tone(Color("1d1f24")))
	# Reflexo escuro do casco na água.
	_fill(img, x + 2, y + 1, w - 6, 1, hull.lerp(look.palette.sky_horizon, 0.3).darkened(0.1))


func _sailboat(img: Image, look: _HarborLook, rng: RandomNumberGenerator, x: int, y: int) -> void:
	var hull := look.tone(Color("f2f2f0"))
	var sail_colors: Array[Color] = [Color("fbfbf8"), Color("f3e7c9"), Color("e85d4a")]
	var sail := look.tone(sail_colors[rng.randi() % sail_colors.size()])
	_fill(img, x, y - 1, 8, 1, hull)
	_fill(img, x + 1, y, 6, 1, hull.darkened(0.2))
	_fill(img, x + 3, y - 10, 1, 9, look.tone(Color("6b5a48")))
	for i in 8:
		_fill(img, x + 4, y - 9 + i, 1 + i / 2, 1, sail)
	for i in 6:
		_put(img, x + 2 - i / 3, y - 7 + i, sail.darkened(0.1))
	_fill(img, x + 1, y + 1, 6, 1, hull.lerp(look.palette.sky_horizon, 0.5))


func _motorboat(img: Image, look: _HarborLook, rng: RandomNumberGenerator, x: int, y: int) -> void:
	var hull := look.tone(Color("d23b2f") if rng.randf() < 0.5 else Color("f0f0ee"))
	_fill(img, x, y - 1, 9, 1, hull)
	_fill(img, x + 1, y, 8, 1, hull.darkened(0.25))
	_fill(img, x + 4, y - 3, 3, 2, look.tone(Color("eef0f2")))
	_put(img, x + 6, y - 3, look.tone(Color("2a3a50")))
	# Esteira branca atrás.
	var foam := look.tone(Color("ffffff")).lerp(look.palette.sky_horizon, 0.2)
	_fill(img, x - 8, y, 8, 1, foam)
	_fill(img, x - 14, y + 1, 5, 1, foam)
	_put(img, x - 5, y - 1, foam)
