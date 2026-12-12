class_name Backdrop
extends RefCounted
## Fundo em camadas no estilo 16 bits: céu em degradê com pontilhado
## (dithering), serra distante com faces iluminadas e morros próximos com
## vegetação. As camadas são imagens geradas uma vez por paleta e repetidas
## na horizontal com paralaxe.

const TILE_W := 512
const FAR_H := 40
const NEAR_H := 22
## Matriz de Bayer 4x4 para o pontilhado do degradê.
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

var sky: ImageTexture
var far: ImageTexture
var near: ImageTexture


## Gera as camadas. [param fog] (0 a 1) mistura tudo com [param fog_color].
func build(
	size: Vector2i, horizon: int, palette: Dictionary, fog: float, fog_color: Color, seed_value: int
) -> void:
	sky = ImageTexture.create_from_image(_sky(size.x, horizon, palette))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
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
