class_name PixelDetail
extends RefCounted
## Definição da corrida: quantos pixels de desenho cabem em cada pixel do jogo.
##
## Com [member factor] 1 a corrida é desenhada na resolução interna de sempre
## (320x224 a 640x272). Com 2, a SubViewport de cada jogador tem o dobro de
## linhas e colunas, os carros usam a arte em dobro e o chão ganha textura; o HUD
## continua em pixels grandes. Só a corrida muda o fator (veja `Display`): menus
## e cenas ficam sempre em 1.

static var factor := 1


## Verdadeiro na definição alta.
static func is_high() -> bool:
	return factor > 1


## Fator para uma tela ampliada [param zoom] vezes. A divisão tem que ser exata
## para os pixels saírem todos do mesmo tamanho: ampliação 3 (720p) usa 3. Nas
## ímpares maiores (5, 7) fica em 2: a diferença entre pixels vizinhos quase não
## se vê, e desenhar em 5 pesaria demais.
static func for_zoom(zoom: int) -> int:
	if zoom < 2:
		return 1
	return 3 if zoom == 3 else 2


## Amplia uma imagem de pixel art [param times] vezes (1 a 3) sem inventar cores:
## as diagonais ganham degraus menores (algoritmos Scale2x e Scale3x, de Andrea
## Mazzoleni). As laterais emendam uma na outra, como nos fundos repetidos.
static func enlarge(img: Image, times: int) -> Image:
	if times <= 1:
		return img
	var w := img.get_width()
	var h := img.get_height()
	var src := img.get_data().to_int32_array()
	var out := PackedInt32Array()
	out.resize(w * h * times * times)
	var row := w * times
	for y in h:
		var line := y * w
		var above := maxi(y - 1, 0) * w
		var below := mini(y + 1, h - 1) * w
		for x in w:
			var left := posmod(x - 1, w)
			var right := (x + 1) % w
			var e := src[line + x]
			var b := src[above + x]
			var d := src[line + left]
			var f := src[line + right]
			var n := src[below + x]
			var at := y * times * row + x * times
			for j in times:
				for i in times:
					out[at + j * row + i] = e
			if b == n or d == f:
				continue
			var last := times - 1
			if d == b:
				out[at] = d
			if b == f:
				out[at + last] = f
			if d == n:
				out[at + last * row] = d
			if n == f:
				out[at + last * row + last] = f
			if times < 3:
				continue
			var a := src[above + left]
			var c := src[above + right]
			var g := src[below + left]
			var k := src[below + right]
			if (d == b and e != c) or (b == f and e != a):
				out[at + 1] = b
			if (d == b and e != g) or (d == n and e != a):
				out[at + row] = d
			if (b == f and e != k) or (n == f and e != c):
				out[at + row + 2] = f
			if (d == n and e != k) or (n == f and e != g):
				out[at + 2 * row + 1] = n
	return Image.create_from_data(
		w * times, h * times, false, Image.FORMAT_RGBA8, out.to_byte_array()
	)


## Imagem de uma textura do projeto, em RGBA e sem mipmaps.
static func load_rgba(path: String) -> Image:
	return load_as(path, Image.FORMAT_RGBA8)


## O mesmo em outro formato de 8 bits por canal ([param format]).
static func load_as(path: String, format: Image.Format) -> Image:
	var img := (load(path) as Texture2D).get_image()
	img.decompress()
	img.clear_mipmaps()
	img.convert(format)
	return img
