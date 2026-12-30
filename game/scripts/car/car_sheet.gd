class_name CarSheet
extends RefCounted
## Texturas dos carros vistos de trás, montadas na primeira vez que são usadas.
##
## Há uma folha por modelo, de um canal só: cada pixel é o número de uma cor da
## paleta de data/car_sprites.json (veja [CarSprite] e o shader dos carros).

const SHEET_PATH := "res://assets/sprites/car_rear_%s.png"
const MIPS_PATH := "res://assets/sprites/car_rear_%s_mips.png"
## Folha em dobro da definição alta: um nível acima da folha normal.
const HD_PATH := "res://assets/sprites/car_rear_%s_hd.png"

static var _sheets := {}  ## Modelo -> folha.
static var _hd_sheets := {}


## Folha do modelo na definição atual. A primeira chamada monta as de todos os
## modelos, para um rival não engasgar a corrida quando aparece.
static func of(model: int) -> Texture2D:
	var sheets := _hd_sheets if PixelDetail.is_high() else _sheets
	if sheets.is_empty():
		for row in CarSprite.model_count():
			sheets[row] = _build(row)
	return sheets[CarSprite.model_row(model)]


## Na definição alta, a folha em dobro com a normal e os mipmaps dela como níveis
## seguintes: os carros distantes continuam com os mesmos desenhos.
static func _build(row: int) -> Texture2D:
	var img := index_image(row)
	if PixelDetail.is_high():
		var top := PixelDetail.load_as(HD_PATH % CarSprite.meta().models[row], Image.FORMAT_R8)
		img = _with_levels(top, img)
	return ImageTexture.create_from_image(img)


## Folha normal do modelo [param row], de um canal só, com os mipmaps.
static func index_image(row: int) -> Image:
	var name: String = CarSprite.meta().models[row]
	return with_mips(SHEET_PATH % name, MIPS_PATH % name, CarSprite.meta(), Image.FORMAT_R8)


## A imagem [param top] com os níveis de [param rest] embaixo dela.
static func _with_levels(top: Image, rest: Image) -> Image:
	var data := top.get_data()
	data.append_array(rest.get_data())
	return Image.create_from_data(top.get_width(), top.get_height(), true, top.get_format(), data)


## Folha com os mipmaps prontos (arquivo _mips, gerados por voto da cor mais
## comum de cada bloco 2x2 em vez de média): as cores-marcador continuam
## exatas nos carros distantes e o shader consegue trocá-las.
static func with_mips(
	path: String, mips_path: String, info: Dictionary, format := Image.FORMAT_RGBA8
) -> Image:
	var img := PixelDetail.load_as(path, format)
	var levels: Array = info.get("mip_levels", [])
	if levels.is_empty() or not ResourceLoader.exists(mips_path):
		return img
	var mips := PixelDetail.load_as(mips_path, format)
	var data := img.get_data()
	var y := 0
	for lv: Array in levels:
		var rect := Rect2i(0, y, int(lv[0]), int(lv[1]))
		data.append_array(mips.get_region(rect).get_data())
		y += rect.size.y
	return Image.create_from_data(img.get_width(), img.get_height(), true, format, data)
