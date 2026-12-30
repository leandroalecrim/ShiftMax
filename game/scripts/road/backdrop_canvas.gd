class_name BackdropCanvas
extends RefCounted
## Tela em que os fundos das cidades são desenhados.
##
## As medidas são sempre em pixels do jogo, mas podem ter fração: com
## [member detail] 2 ou 3 (definição alta, veja [PixelDetail]) cada pixel do jogo
## vira 2x2 ou 3x3 pontos e as formas ganham contorno e textura mais finos. Com 1
## o desenho é o da definição clássica. A largura emenda nela mesma.

var detail := 1
## Tamanho de um ponto em pixels do jogo.
var dot := 1.0
var image: Image
var _width := 0
var _height := 0


func _init(width: int, height: int, times := 1) -> void:
	detail = maxi(times, 1)
	dot = 1.0 / detail
	_width = width
	_height = height
	image = Image.create(width * detail, height * detail, false, Image.FORMAT_RGBA8)


## Altura em pixels do jogo.
func get_height() -> int:
	return _height


func is_fine() -> bool:
	return detail > 1


## Retângulo; o que passa de um lado aparece do outro.
func fill(x: float, y: float, w: float, h: float, c: Color) -> void:
	var left := roundi(x * detail)
	var top := maxi(roundi(y * detail), 0)
	var wide := mini(roundi((x + w) * detail) - left, image.get_width())
	var tall := mini(roundi((y + h) * detail), image.get_height()) - top
	if wide <= 0 or tall <= 0:
		return
	left = posmod(left, image.get_width())
	image.fill_rect(Rect2i(left, top, wide, tall), c)
	var over := left + wide - image.get_width()
	if over > 0:
		image.fill_rect(Rect2i(0, top, over, tall), c)


## Um ponto só, o menor que a definição permite.
func put(x: float, y: float, c: Color) -> void:
	var at := roundi(y * detail)
	if at >= 0 and at < image.get_height():
		image.set_pixel(posmod(roundi(x * detail), image.get_width()), at, c)


## Arredonda os degraus do que foi desenhado em pixels inteiros (Scale2x, de
## Andrea Mazzoleni), sem mexer no que já tem pontos finos.
func smooth() -> void:
	if detail == 1:
		return
	var n := detail
	var row := image.get_width()
	var src := image.get_data().to_int32_array()
	var out := src.duplicate()
	var last := n - 1
	for y in range(1, _height - 1):
		var line := y * n * row
		for x in _width:
			var at := line + x * n
			var e := src[at]
			var up := src[at - row]
			var down := src[at + n * row]
			if up == down:
				continue
			var left := src[at - 1 if x > 0 else at + row - 1]
			var right := src[at + n if x < _width - 1 else at + n - row]
			if left == right:
				continue
			# Só blocos de uma cor: os outros já foram feitos na definição alta.
			var end := at + last * row
			if src[at + last] != e or src[end] != e or src[end + last] != e:
				continue
			if left == up:
				out[at] = up
			if right == up:
				out[at + last] = up
			if left == down:
				out[end] = down
			if right == down:
				out[end + last] = down
	image = Image.create_from_data(
		row, image.get_height(), false, Image.FORMAT_RGBA8, out.to_byte_array()
	)
