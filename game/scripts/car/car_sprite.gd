class_name CarSprite
extends RefCounted
## Carro visto de trás em pixel art, em qualquer escala e cor.
##
## O desenho vem de assets/sprites/car_rear_<modelo>.png (gerados por
## tools/art/make_cars.py): uma grade com todos os ângulos, do carro virado para
## a esquerda ao virado para a direita, em cada fase de giro das rodas. Nas
## curvas e trocas de faixa aparece a lateral em perspectiva. Cada pixel é o
## número de uma cor da paleta, que o shader consulta: um quarto da memória de
## uma folha RGBA, o que paga os quadros a mais. A carroceria e as lanternas
## usam cores-marcador trocadas aqui, então um único desenho serve para todas
## as cores e para a lanterna de freio. Escalas menores usam mipmaps para os
## carros distantes não virarem ruído.

const BASE_WIDTH := 80.0  ## Largura da traseira (sem contorno) na escala 1.
## Por segundo: quão rápido o desenho acompanha o volante (inclinação suave).
const LEAN_SMOOTH := 4.0
## Rivais: o desenho segue o volante mais devagar e só inclina de verdade em
## curvas fortes (correções leves da IA ficam quase retas).
const RIVAL_LEAN_SMOOTH := 2.0
const RIVAL_LEAN_DEADZONE := 0.25
const RIVAL_LEAN_SCALE := 0.6

## Distância (em unidades da pista) que a roda percorre entre duas fases.
const WHEEL_STEP := Track.SEGMENT_LENGTH * 2.0
const HD_SCALE := 2.0
const META_PATH := "res://data/car_sprites.json"
const SHADER_PATH := "res://shaders/car_recolor.gdshader"
## Alfa do modulate que avisa o shader que o desenho é um carro.
const CAR_ALPHA := 0.997
const CAR_ALPHA_BRAKING := 0.993
## Somado ao verde do modulate, avisa o shader que a folha é de números da paleta.
const INDEXED := 2.0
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

static var _silhouettes := {}  ## Folha -> silhueta branca.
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
	model: int = 0,
	wheel: int = 0
) -> void:
	if scale * BASE_WIDTH < 2.0:
		return
	ensure_filter(ci)
	var s := scale
	var size := frame_size()
	ci.draw_rect(Rect2(cx - 42 * s, by - 3 * s, 84 * s, 5 * s), Tint.of(SHADOW))
	var src := Rect2(Vector2(cell(frame_for(lean), wheel)) * size, size)
	var pos := Vector2(cx, by) - anchor() * s
	if s >= 0.9:
		pos = pos.round()
	var dest := Rect2(pos, size * s)
	use_material(ci)
	var tag := Color(body, CAR_ALPHA_BRAKING if braking else CAR_ALPHA)
	tag.g += INDEXED
	var tex := CarSheet.of(model)
	if PixelDetail.is_high():
		src = Rect2(src.position * HD_SCALE, src.size * HD_SCALE)
	ci.draw_texture_rect_region(tex, dest, src, tag)
	Tint.cover(ci, tex, dest, src, INDEXED)


## Inclinação desejada do desenho de um rival para o volante [param steer].
static func rival_lean(steer: float) -> float:
	var k := maxf(0.0, absf(steer) - RIVAL_LEAN_DEADZONE) / (1.0 - RIVAL_LEAN_DEADZONE)
	return signf(steer) * k * RIVAL_LEAN_SCALE


## Quadro do ângulo para [param lean] de -1 a 1 (o do meio é de frente).
static func frame_for(lean: float) -> int:
	var frames := frame_count()
	var half := (frames - 1) / 2
	return clampi(roundi(lean * half) + half, 0, frames - 1)


## Coluna e linha da grade para o quadro de ângulo [param frame] na fase de roda
## [param wheel].
static func cell(frame: int, wheel: int) -> Vector2i:
	var i := posmod(wheel, wheel_frames()) * frame_count() + frame
	var columns := maxi(1, int(meta().get("columns", 1)))
	return Vector2i(i % columns, i / columns)


## Fase do giro das rodas para um carro que já percorreu [param distance]
## unidades: rodas giram mais rápido quanto mais rápido o carro anda.
static func wheel_phase(distance: float) -> int:
	return posmod(floori(distance / WHEEL_STEP), wheel_frames())


static func wheel_frames() -> int:
	return maxi(1, int(meta().get("wheel_frames", 1)))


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
		var colors := PackedVector3Array()
		for hex: String in meta().get("palette", []):
			var c := Color(hex)
			colors.append(Vector3(c.r, c.g, c.b))
		_material.set_shader_parameter("palette", colors)
		_material.set_shader_parameter("index_step", float(meta().get("index_step", 1)))
	if ci.material != _material:
		ci.material = _material


static func ensure_filter(ci: CanvasItem) -> void:
	if ci.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS:
		ci.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS


## Silhueta branca usada para aplicar neblina e escuridão por cima do carro.
static func silhouette_texture(from: Texture2D) -> ImageTexture:
	if not _silhouettes.has(from):
		var src := from.get_image()
		src.clear_mipmaps()
		var white := Image.create(src.get_width(), src.get_height(), false, Image.FORMAT_RGBA8)
		white.fill(Color.WHITE)
		var img := Image.create(src.get_width(), src.get_height(), false, Image.FORMAT_RGBA8)
		img.blit_rect_mask(white, src, Rect2i(Vector2i.ZERO, src.get_size()), Vector2i.ZERO)
		img.generate_mipmaps()
		_silhouettes[from] = ImageTexture.create_from_image(img)
	return _silhouettes[from]
