class_name CarSprite
extends RefCounted
## Carro visto de trás em pixel art, em qualquer escala e cor.
##
## O desenho vem de assets/sprites/car_rear.png (gerado por
## tools/art/make_cars.py), com 5 quadros de inclinação para as curvas. A
## carroceria e as lanternas usam cores-marcador trocadas aqui, então um único
## desenho serve para todas as cores e para a lanterna de freio. Escalas
## menores usam mipmaps para os carros distantes não virarem ruído.

const BASE_WIDTH := 80.0  ## Largura do carro (sem contorno) na escala 1.
const SHEET_PATH := "res://assets/sprites/car_rear.png"
const FRAMES := 5
const FRAME_SIZE := Vector2(90, 47)
const ANCHOR := Vector2(45, 45)  ## Centro da base (pneus) dentro do quadro.
const SHADOW := Color(0, 0, 0, 0.35)
const FLAME_OUTER := Color("ff8a00")
const FLAME_INNER := Color("ffe14d")
const BODY_MARKS := [
	Color8(250, 0, 250),
	Color8(200, 0, 200),
	Color8(150, 0, 150),
	Color8(100, 0, 100),
	Color8(60, 0, 60)
]
const LIGHT_MARKS := [Color8(0, 250, 0), Color8(0, 180, 0), Color8(0, 110, 0)]
const LIGHTS_OFF := [Color("c84a3c"), Color("9a2018"), Color("58100c")]
const LIGHTS_ON := [Color("fff0c8"), Color("ff3b30"), Color("b01c14")]

static var _cache := {}
static var _silhouette: ImageTexture


## Desenha o carro com a base centrada em ([param cx], [param by]).
## [param lean] inclina a carroceria (-1 a 1); [param flame] é a fase da chama
## do nitro (negativo = sem nitro).
static func draw(
	ci: CanvasItem,
	cx: float,
	by: float,
	scale: float,
	body: Color,
	lean: float = 0.0,
	braking: bool = false,
	flame: float = -1.0
) -> void:
	if scale * BASE_WIDTH < 2.0:
		return
	if ci.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS:
		ci.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	var s := scale
	ci.draw_rect(Rect2(cx - 38 * s, by - 2 * s, 76 * s, 5 * s), Tint.of(SHADOW))
	if flame >= 0.0:
		_flames(ci, cx, by, s, flame)
	var frame := clampi(roundi(lean * 2.0) + 2, 0, FRAMES - 1)
	var src := Rect2(Vector2(frame * FRAME_SIZE.x, 0), FRAME_SIZE)
	var pos := Vector2(cx, by) - ANCHOR * s
	if s >= 0.9:
		pos = pos.round()
	var dest := Rect2(pos, FRAME_SIZE * s)
	ci.draw_texture_rect_region(texture_for(body, braking), dest, src)
	if Tint.amount > 0.0:
		var fog := Tint.color
		fog.a = Tint.amount
		ci.draw_texture_rect_region(_silhouette_texture(), dest, src, fog)


## Brilho das lanternas à noite ([param level] de 0 a 1), por cima do carro
## já escurecido. Mais forte quando o carro freia.
static func draw_tail_glow(
	ci: CanvasItem, cx: float, by: float, scale: float, level: float, braking := false
) -> void:
	var s := scale
	if s * BASE_WIDTH < 4.0:
		return
	var alpha := (0.55 if braking else 0.3) * level
	var core := Color(1.0, 0.25, 0.15, alpha)
	var halo := Color(1.0, 0.2, 0.1, alpha * 0.4)
	for side in [-1.0, 1.0]:
		var light := Rect2(cx + side * 20.0 * s - 9.0 * s, by - 25.0 * s, 18.0 * s, 4.0 * s)
		ci.draw_rect(light.grow(maxf(1.0, 3.0 * s)), halo)
		ci.draw_rect(light, core)


## Folha de quadros já pintada com a cor da carroceria (com cache).
static func texture_for(body: Color, braking: bool) -> ImageTexture:
	var key := "%s%d" % [body.to_html(false), int(braking)]
	if _cache.has(key):
		return _cache[key]
	var ramp := [
		body.lightened(0.5), body.lightened(0.22), body, body.darkened(0.32), body.darkened(0.58)
	]
	var lights: Array = LIGHTS_ON if braking else LIGHTS_OFF
	var img := (load(SHEET_PATH) as Texture2D).get_image()
	img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a == 0.0:
				continue
			var i := BODY_MARKS.find(Color8(c.r8, c.g8, c.b8))
			if i >= 0:
				img.set_pixel(x, y, ramp[i])
				continue
			i = LIGHT_MARKS.find(Color8(c.r8, c.g8, c.b8))
			if i >= 0:
				img.set_pixel(x, y, lights[i])
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## Silhueta branca usada para aplicar neblina e escuridão por cima do carro.
static func _silhouette_texture() -> ImageTexture:
	if _silhouette == null:
		var img := (load(SHEET_PATH) as Texture2D).get_image()
		img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		for y in img.get_height():
			for x in img.get_width():
				img.set_pixel(x, y, Color(1, 1, 1, img.get_pixel(x, y).a))
		img.generate_mipmaps()
		_silhouette = ImageTexture.create_from_image(img)
	return _silhouette


static func _flames(ci: CanvasItem, cx: float, by: float, s: float, phase: float) -> void:
	var flicker := 3.0 + sin(phase * 60.0) * 2.0
	for side in [-12.0, 12.0]:
		_poly(ci, cx, by, s, [[side - 4, -7], [side + 4, -7], [side, 4 + flicker]], FLAME_OUTER)
		_poly(ci, cx, by, s, [[side - 2, -7], [side + 2, -7], [side, flicker]], FLAME_INNER)


## Polígono com pontos relativos à base do carro, em pixels da escala 1.
static func _poly(ci: CanvasItem, cx: float, by: float, s: float, pts: Array, color: Color) -> void:
	var out := PackedVector2Array()
	for p in pts:
		out.append(Vector2(cx + p[0] * s, by + p[1] * s))
	ci.draw_colored_polygon(out, color)
