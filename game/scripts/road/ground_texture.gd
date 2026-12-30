class_name GroundTexture
extends RefCounted
## Textura em pixel art do chão da corrida na definição alta: asfalto, terra,
## areia, pedra, madeira e o gramado ou a terra dos lados.
##
## As texturas (tools/art/make_ground.py) são tons de cinza que multiplicam a cor
## da paleta, então tema, clima, noite e neblina continuam valendo. O
## [RoadRenderer] pede faixas com [method add] e desenha todas com
## [method flush], uma chamada por textura.

const PATH := "res://assets/sprites/ground_%s.png"
const MEAN := 230.0 / 255.0  ## Tom médio de todas; a cor compensa.
## Os blocos do calçamento são mais escuros, para caber mais contraste; a cor
## deles na paleta é mais clara e compensa.
const BLOCK_MEAN := 153.0 / 255.0
const BLOCKS := ["cobble", "octagon"]
const MIP_GAIN := 1.35  ## Contraste devolvido a cada cópia menor (veja [method texture]).
const MIP_LEVELS := 3  ## Quantas cópias recebem o contraste; mais longe, cintilaria.
const SEGMENTS := 16  ## Segmentos da pista por repetição.
const SLICE := 6.0  ## Altura, em pixels, de cada fatia com perspectiva própria.
const MAX_SLICES := 8
const OVER := "+"  ## Antes do nome: a mesma textura, por cima das outras.
## Textura de cada piso do [RoadSurface].
const SURFACES := {
	"": "road",
	"dirt": "dirt",
	"red_dirt": "dirt",
	"sand": "sand",
	"cobble": "cobble",
	"wet_dirt": "mud",
	"wet_red_dirt": "mud",
	"wood": "wood",
}

static var _textures := {}

var _points := {}
var _uvs := {}
var _colors := {}


## Junta o chão de um segmento entre [param p1] (perto) e [param p2] (longe).
## [param full_width] cobre a tela de 0 até ele; 0 = só a pista, de
## [param from] a [param to] (±1 = bordas).
func add(
	kind: String,
	item: Dictionary,
	camera_depth: float,
	color: Color,
	full_width := 0.0,
	from := -1.0,
	to := 1.0
) -> void:
	if not _points.has(kind):
		_points[kind] = PackedVector2Array()
		_uvs[kind] = PackedVector2Array()
		_colors[kind] = PackedColorArray()
	var p1: Dictionary = item.p1
	var p2: Dictionary = item.p2
	var points: PackedVector2Array = _points[kind]
	var uvs: PackedVector2Array = _uvs[kind]
	var slices := clampi(int((p1.y - p2.y) / SLICE), 1, MAX_SLICES)
	var start: float = float(item.seg.index % SEGMENTS)
	var tint := Color(color.r / MEAN, color.g / MEAN, color.b / MEAN)
	var near := PackedVector2Array()
	for i in slices + 1:
		var t := float(i) / slices
		var y := roundf(lerpf(p1.y, p2.y, t))
		var x := lerpf(p1.x, p2.x, t)
		var w := maxf(lerpf(p1.w, p2.w, t), 1.0)
		# Em linhas iguais na tela a profundidade não anda igual: sai da escala.
		var depth := camera_depth / lerpf(p1.scale, p2.scale, t)
		var v: float = -(start + (depth - p1.depth) / Track.SEGMENT_LENGTH) / SEGMENTS
		var left := x + w * from if full_width <= 0.0 else 0.0
		var right := x + w * to if full_width <= 0.0 else full_width
		var far := PackedVector2Array(
			[
				Vector2(left, y),
				Vector2(right, y),
				Vector2((left - x) / w * 0.5 + 0.5, v),
				Vector2((right - x) / w * 0.5 + 0.5, v),
			]
		)
		if i > 0:
			points.append_array([near[0], near[1], far[1], near[0], far[1], far[0]])
			uvs.append_array([near[2], near[3], far[3], near[2], far[3], far[2]])
		near = far
	_points[kind] = points
	_uvs[kind] = uvs
	var colors: PackedColorArray = _colors[kind]
	var first := colors.size()
	colors.resize(points.size())
	for i in range(first, colors.size()):
		colors[i] = tint
	_colors[kind] = colors


## Junta pedaços do chão de um segmento, por cima das outras texturas. Cada um é um
## quadrilátero de pontos com x em meias larguras da pista (±1 = bordas) e y em
## segmentos (0 a 1).
func add_shapes(kind: String, item: Dictionary, color: Color, shapes: Array) -> void:
	if not _points.has("patch"):
		start_with("patch")  # Os remendos ficam embaixo.
	kind = OVER + kind
	if not _points.has(kind):
		start_with(kind)
	var points: PackedVector2Array = _points[kind]
	var uvs: PackedVector2Array = _uvs[kind]
	var start := float(item.seg.index % SEGMENTS)
	for shape: Array in shapes:
		var on_screen := []
		var on_texture := []
		for point: Vector2 in shape.slice(0, 4):
			on_screen.append(SurfaceEdge.at(item, point))
			on_texture.append(Vector2(point.x * 0.5 + 0.5, -(start + point.y) / SEGMENTS))
		for i: int in [0, 1, 2, 0, 2, 3]:
			points.append(on_screen[i])
			uvs.append(on_texture[i])
	_points[kind] = points
	_uvs[kind] = uvs
	var colors: PackedColorArray = _colors[kind]
	var first := colors.size()
	colors.resize(points.size())
	for i in range(first, colors.size()):
		colors[i] = Color(color.r / MEAN, color.g / MEAN, color.b / MEAN)
	_colors[kind] = colors


## Reserva o lugar de [param kind] embaixo das texturas pedidas depois: num túnel
## ou numa ponte a pista vem antes do gramado.
func start_with(kind: String) -> void:
	_points[kind] = PackedVector2Array()
	_uvs[kind] = PackedVector2Array()
	_colors[kind] = PackedColorArray()


## Desenha o que foi juntado em [param ci] (que precisa repetir texturas).
func flush(ci: CanvasItem) -> void:
	for kind: String in _points:
		var points: PackedVector2Array = _points[kind]
		if points.is_empty():
			continue
		RenderingServer.canvas_item_add_triangle_array(
			ci.get_canvas_item(),
			PackedInt32Array(),
			points,
			_colors[kind],
			_uvs[kind],
			PackedInt32Array(),
			PackedFloat32Array(),
			texture(kind.trim_prefix(OVER)).get_rid()
		)
	_points.clear()
	_uvs.clear()
	_colors.clear()


static func texture(kind: String) -> Texture2D:
	if not _textures.has(kind):
		var img := (load(PATH % kind) as Texture2D).get_image()
		img.decompress()
		img.clear_mipmaps()
		img.convert(Image.FORMAT_L8)
		_textures[kind] = ImageTexture.create_from_image(_with_mipmaps(img, kind))
	return _textures[kind]


## Cópias menores para a distância. A média de vizinhos apagaria a textura já a
## poucos metros do carro, então cada cópia recupera parte do contraste.
static func _with_mipmaps(img: Image, kind: String) -> Image:
	var mean := BLOCK_MEAN if kind in BLOCKS else MEAN
	var gain := 1.0 if kind in BLOCKS else MIP_GAIN
	var data := img.get_data()
	var size := img.get_size()
	var small := img
	var level := 0
	while size.x > 1 or size.y > 1:
		size = Vector2i(maxi(size.x / 2, 1), maxi(size.y / 2, 1))
		level += 1
		small = small.duplicate()
		small.resize(size.x, size.y, Image.INTERPOLATE_BILINEAR)
		if level <= MIP_LEVELS and gain > 1.0:
			# O contraste do Godot gira em torno de 0,5; o brilho traz a média de volta.
			small.adjust_bcs((0.5 + (mean - 0.5) / gain) / mean, gain, 1.0)
		data.append_array(small.get_data())
	return Image.create_from_data(img.get_width(), img.get_height(), true, img.get_format(), data)
