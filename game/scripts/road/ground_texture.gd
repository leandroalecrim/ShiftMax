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

var _batches := {}  ## [Batch] de cada textura, guardado de um quadro para o outro.
var _order: Array[Batch] = []  ## Os deste quadro, do que fica embaixo ao de cima.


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
	var p1: Dictionary = item.p1
	var p2: Dictionary = item.p2
	var x1: float = p1.x
	var y1: float = p1.y
	var w1: float = p1.w
	var x2: float = p2.x
	var y2: float = p2.y
	var w2: float = p2.w
	var scale1: float = p1.scale
	var scale2: float = p2.scale
	var depth1: float = p1.depth
	var slices := clampi(int((y1 - y2) / SLICE), 1, MAX_SLICES)
	var start: float = float(item.seg.index % SEGMENTS)
	var batch := _batch(kind)
	var at := batch.grow(slices * 4, Color(color.r / MEAN, color.g / MEAN, color.b / MEAN))
	var points := batch.points  # A mesma lista, não uma cópia.
	var uvs := batch.uvs
	for i in slices + 1:
		var t := float(i) / slices
		var y := roundf(lerpf(y1, y2, t))
		var x := lerpf(x1, x2, t)
		var w := maxf(lerpf(w1, w2, t), 1.0)
		# Em linhas iguais na tela a profundidade não anda igual: sai da escala.
		var depth := camera_depth / lerpf(scale1, scale2, t)
		var v: float = -(start + (depth - depth1) / Track.SEGMENT_LENGTH) / SEGMENTS
		var left := x + w * from if full_width <= 0.0 else 0.0
		var right := x + w * to if full_width <= 0.0 else full_width
		var a := Vector2(left, y)
		var b := Vector2(right, y)
		var a_uv := Vector2((left - x) / w * 0.5 + 0.5, v)
		var b_uv := Vector2((right - x) / w * 0.5 + 0.5, v)
		# A linha fecha a fatia de trás e abre a da frente.
		if i > 0:
			points[at + 2] = b
			points[at + 3] = a
			uvs[at + 2] = b_uv
			uvs[at + 3] = a_uv
			at += 4
		if i < slices:
			points[at] = a
			points[at + 1] = b
			uvs[at] = a_uv
			uvs[at + 1] = b_uv


## Junta pedaços do chão de um segmento, por cima das outras texturas. Cada um é um
## quadrilátero de pontos com x em meias larguras da pista (±1 = bordas) e y em
## segmentos (0 a 1).
func add_shapes(kind: String, item: Dictionary, color: Color, shapes: Array) -> void:
	_batch("patch")  # Os remendos ficam embaixo.
	var batch := _batch(OVER + kind)
	var start := float(item.seg.index % SEGMENTS)
	var tint := Color(color.r / MEAN, color.g / MEAN, color.b / MEAN)
	var at := batch.grow(shapes.size() * 4, tint)
	var points := batch.points
	var uvs := batch.uvs
	# Quase todos os pontos ficam em poucas linhas: guarda o chão da última.
	var row := NAN
	var ground := {}
	for shape: Array in shapes:
		for i in 4:
			var point: Vector2 = shape[i]
			if point.y != row:
				row = point.y
				ground = RoadPatches.point_at(item, row)
			points[at] = Vector2(ground.x + ground.w * point.x, ground.y)
			uvs[at] = Vector2(point.x * 0.5 + 0.5, -(start + point.y) / SEGMENTS)
			at += 1


## Reserva o lugar de [param kind] embaixo das texturas pedidas depois: num túnel
## ou numa ponte a pista vem antes do gramado.
func start_with(kind: String) -> void:
	_batch(kind)


func _batch(kind: String) -> Batch:
	var batch: Batch = _batches.get(kind)
	if batch == null:
		batch = Batch.new(kind)
		_batches[kind] = batch
	if not batch.waiting:
		batch.waiting = true
		_order.append(batch)
	return batch


## Desenha o que foi juntado em [param ci] (que precisa repetir texturas).
func flush(ci: CanvasItem) -> void:
	for batch in _order:
		batch.flush(ci.get_canvas_item())
	_order.clear()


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


## Quadriláteros de uma textura, com espaço que só cresce: refazer as listas a cada
## quadro custava caro.
class Batch:
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var waiting := false  ## Já está na fila deste quadro.
	var _colors := PackedColorArray()
	var _indices := PackedInt32Array()
	var _count := 0
	var _texture: String

	func _init(kind: String) -> void:
		_texture = kind.trim_prefix(OVER)

	## Abre lugar para [param amount] pontos da cor [param tint]; devolve o primeiro.
	func grow(amount: int, tint: Color) -> int:
		var first := _count
		_count += amount
		if points.size() < _count:
			var from := points.size()
			var size := maxi(_count * 2, 256)
			points.resize(size)
			uvs.resize(size)
			_colors.resize(size)
			for k in range(from, size, 4):
				_indices.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
		for k in range(first, _count):
			_colors[k] = tint
		return first

	func flush(canvas: RID) -> void:
		waiting = false
		if _count == 0:
			return
		RenderingServer.canvas_item_add_triangle_array(
			canvas,
			_indices.slice(0, _count / 4 * 6),
			points.slice(0, _count),
			_colors.slice(0, _count),
			uvs.slice(0, _count),
			PackedInt32Array(),
			PackedFloat32Array(),
			GroundTexture.texture(_texture).get_rid()
		)
		_count = 0
