class_name CarSprite
extends RefCounted
## Carro visto de trás em pixel art, em qualquer escala e cor.
##
## O desenho vem de assets/sprites/car_rear.png (gerado por
## tools/art/make_cars.py): uma linha por modelo e um quadro por ângulo, do
## carro virado para a esquerda ao virado para a direita, mostrando a lateral
## em perspectiva nas curvas e trocas de faixa. A carroceria e as lanternas
## usam cores-marcador trocadas aqui, então um único desenho serve para todas
## as cores e para a lanterna de freio. Escalas menores usam mipmaps para os
## carros distantes não virarem ruído.

const BASE_WIDTH := 80.0  ## Largura da traseira (sem contorno) na escala 1.
const SHEET_PATH := "res://assets/sprites/car_rear.png"
const META_PATH := "res://data/car_sprites.json"
const SHADER_PATH := "res://shaders/car_recolor.gdshader"
## Alfa do modulate que avisa o shader que o desenho é um carro.
const CAR_ALPHA := 0.997
const CAR_ALPHA_BRAKING := 0.993
const SHADOW := Color(0, 0, 0, 0.35)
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

static var _sheet: Texture2D
static var _silhouette: ImageTexture
static var _meta := {}
static var _material: ShaderMaterial


## Desenha o carro com a base centrada em ([param cx], [param by]).
## [param lean] gira o carro (-1 a 1: frente para a esquerda ou a direita);
## [param model] é a linha da folha (veja [method model_index]).
static func draw(
	ci: CanvasItem,
	cx: float,
	by: float,
	scale: float,
	body: Color,
	lean: float = 0.0,
	braking: bool = false,
	_flame: float = -1.0,
	model: int = 0
) -> void:
	if scale * BASE_WIDTH < 2.0:
		return
	if ci.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS:
		ci.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	var s := scale
	var size := frame_size()
	ci.draw_rect(Rect2(cx - 42 * s, by - 3 * s, 84 * s, 5 * s), Tint.of(SHADOW))
	var src := Rect2(Vector2(frame_for(lean) * size.x, model_row(model) * size.y), size)
	var pos := Vector2(cx, by) - anchor() * s
	if s >= 0.9:
		pos = pos.round()
	var dest := Rect2(pos, size * s)
	use_material(ci)
	var tag := Color(body, CAR_ALPHA_BRAKING if braking else CAR_ALPHA)
	ci.draw_texture_rect_region(sheet(), dest, src, tag)
	if Tint.amount > 0.0:
		var fog := Tint.color
		fog.a = CarSprite.safe_alpha(Tint.amount)
		ci.draw_texture_rect_region(_silhouette_texture(), dest, src, fog)


## Quadro do ângulo para [param lean] de -1 a 1 (o do meio é de frente).
static func frame_for(lean: float) -> int:
	var frames := frame_count()
	var half := (frames - 1) / 2
	return clampi(roundi(lean * half) + half, 0, frames - 1)


static func frame_count() -> int:
	return int(meta().get("frames", 1))


static func frame_size() -> Vector2:
	var f: Array = meta().get("frame", [90, 47])
	return Vector2(f[0], f[1])


static func anchor() -> Vector2:
	var a: Array = meta().get("anchor", [45, 45])
	return Vector2(a[0], a[1])


## Linha da folha do modelo [param id] ("gt", "muscle"...); 0 se não existir.
static func model_index(id: String) -> int:
	return maxi(0, (meta().get("models", []) as Array).find(id))


static func model_count() -> int:
	return maxi(1, (meta().get("models", []) as Array).size())


static func model_row(model: int) -> int:
	return clampi(model, 0, model_count() - 1)


## Pontos de referência do quadro (lanternas ou escapamentos), em pixels da
## escala 1 a partir da base do carro.
static func points(kind: String, model: int, lean: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var models: Array = meta().get("models", [])
	if models.is_empty():
		return out
	var by_model: Dictionary = meta().get(kind, {})
	var frames: Array = by_model.get(models[model_row(model)], [])
	var f := frame_for(lean)
	if f >= frames.size():
		return out
	for p: Array in frames[f]:
		out.append(Vector2(p[0], p[1]))
	return out


static func meta() -> Dictionary:
	if _meta.is_empty():
		var data = JSON.parse_string(FileAccess.get_file_as_string(META_PATH))
		_meta = data if typeof(data) == TYPE_DICTIONARY else {"frames": 1}
	return _meta


## Brilho das lanternas à noite ([param level] de 0 a 1), por cima do carro
## já escurecido. Mais forte quando o carro freia.
static func draw_tail_glow(
	ci: CanvasItem,
	cx: float,
	by: float,
	scale: float,
	level: float,
	braking := false,
	model := 0,
	lean := 0.0
) -> void:
	var s := scale
	if s * BASE_WIDTH < 4.0:
		return
	var alpha := (0.55 if braking else 0.3) * level
	var core := Color(1.0, 0.25, 0.15, alpha)
	var halo := Color(1.0, 0.2, 0.1, alpha * 0.4)
	for p in points("lights", model, lean):
		var c := Vector2(cx, by) + p * s
		var light := Rect2(c - Vector2(5.0, 2.0) * s, Vector2(10.0, 4.0) * s)
		ci.draw_rect(light.grow(maxf(1.0, 3.0 * s)), halo)
		ci.draw_rect(light, core)


## Alfa seguro para outros desenhos no mesmo nó dos carros: valores entre
## 0,98 e 1 são a marca de "carro" do shader e virariam blocos opacos.
static func safe_alpha(a: float) -> float:
	return 0.98 if a > 0.98 and a < 1.0 else a


## Material que recolore os carros; o nó que desenha carros precisa dele
## (posto aqui na primeira vez; chame no _ready para valer já no 1º quadro).
static func use_material(ci: CanvasItem) -> void:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load(SHADER_PATH)
	if ci.material != _material:
		ci.material = _material


static func sheet() -> Texture2D:
	if _sheet == null:
		var img := (load(SHEET_PATH) as Texture2D).get_image()
		img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		_majority_mipmaps(img)
		_sheet = ImageTexture.create_from_image(img)
	return _sheet


## Mipmaps por "voto" (a cor mais comum de cada bloco 2x2), em vez de média:
## as cores-marcador continuam exatas nos carros distantes e o shader
## consegue trocá-las.
static func _majority_mipmaps(img: Image) -> void:
	img.generate_mipmaps()
	var data := img.get_data()
	var w := img.get_width()
	var h := img.get_height()
	for level in range(1, img.get_mipmap_count() + 1):
		var src := img.get_mipmap_offset(level - 1)
		var dst := img.get_mipmap_offset(level)
		var sw := maxi(1, w >> (level - 1))
		var sh := maxi(1, h >> (level - 1))
		var dw := maxi(1, w >> level)
		var dh := maxi(1, h >> level)
		for y in dh:
			for x in dw:
				var picks := {}
				var best := -1
				var best_n := 0
				var opaque := 0
				for k in 4:
					var sx := mini(x * 2 + (k & 1), sw - 1)
					var sy := mini(y * 2 + (k >> 1), sh - 1)
					var i := src + (sy * sw + sx) * 4
					if data[i + 3] == 0:
						continue
					opaque += 1
					var key := data.decode_u32(i)
					var n: int = picks.get(key, 0) + 1
					picks[key] = n
					if n > best_n:
						best_n = n
						best = key
				var o := dst + (y * dw + x) * 4
				data.encode_u32(o, best if opaque >= 2 else 0)
	img.set_data(w, h, true, Image.FORMAT_RGBA8, data)


## Silhueta branca usada para aplicar neblina e escuridão por cima do carro.
static func _silhouette_texture() -> ImageTexture:
	if _silhouette == null:
		var src := sheet().get_image()
		src.clear_mipmaps()
		var white := Image.create(src.get_width(), src.get_height(), false, Image.FORMAT_RGBA8)
		white.fill(Color.WHITE)
		var img := Image.create(src.get_width(), src.get_height(), false, Image.FORMAT_RGBA8)
		img.blit_rect_mask(white, src, Rect2i(Vector2i.ZERO, src.get_size()), Vector2i.ZERO)
		img.generate_mipmaps()
		_silhouette = ImageTexture.create_from_image(img)
	return _silhouette
