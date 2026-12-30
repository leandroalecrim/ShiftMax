class_name PixelFont
extends RefCounted
## Fonte pixelada original do jogo, montada a partir da folha gerada por
## tools/art/make_font.py. Tamanho base 10 com escala inteira arredondada:
## até 14 sai em 1x, de 15 a 24 em 2x e de 25 em diante em 3x, sem suavização.

## Carregado com load(): na primeira importação (CI) o PNG ainda não existe
## como recurso quando os scripts são analisados.
const SHEET_PATH := "res://assets/fonts/pixel_font.png"
const META_PATH := "res://data/pixel_font.json"
const BASE_SIZE := 10
const SPACE_ADVANCE := 4
## Fonte de destaque (negrito, tools/art/make_display_font.py): botões,
## placas e títulos. Tamanho base 16 em 1x; 32 sai em 2x.
const DISPLAY_SHEET_PATH := "res://assets/fonts/display_font.png"
const DISPLAY_META_PATH := "res://data/display_font.json"
const DISPLAY_SIZE := 16
const DISPLAY_SPACING := 2
## Fonte miúda (tools/art/make_small_font.py) para o que importa menos no HUD.
## Só tem os caracteres do câmbio e dos tempos. Tamanho base 6 em 1x.
const SMALL_SHEET_PATH := "res://assets/fonts/small_font.png"
const SMALL_META_PATH := "res://data/small_font.json"
const SMALL_SIZE := 6

static var _font: FontFile
static var _display: FontFile
static var _small: FontFile


## Fonte pronta (criada na primeira chamada).
static func get_font() -> FontFile:
	if _font == null:
		_font = _build(META_PATH, SHEET_PATH, BASE_SIZE, 1, SPACE_ADVANCE)
	return _font


## Fonte de destaque, mais grossa e espaçada, com acentos que cabem em
## botões de 18 pixels.
static func get_display_font() -> FontFile:
	if _display == null:
		_display = _build(DISPLAY_META_PATH, DISPLAY_SHEET_PATH, DISPLAY_SIZE, DISPLAY_SPACING, 6)
	return _display


## Fonte miúda, de 5 pixels de altura.
static func get_small_font() -> FontFile:
	if _small == null:
		_small = _build(SMALL_META_PATH, SMALL_SHEET_PATH, SMALL_SIZE, 1, 3)
	return _small


## Faz da fonte pixelada a fonte padrão de todo o jogo.
static func install() -> void:
	ThemeDB.fallback_font = get_font()


static func _build(
	meta_path: String, sheet_path: String, base_size: int, spacing: int, space_advance: int
) -> FontFile:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(meta_path))
	var cell := Vector2(meta.cell[0], meta.cell[1])
	var columns: int = meta.columns
	var ascent: float = meta.ascent
	var font := FontFile.new()
	font.fixed_size = base_size
	font.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	var key := Vector2i(base_size, 0)
	font.set_texture_image(0, key, 0, (load(sheet_path) as Texture2D).get_image())
	font.set_cache_ascent(0, base_size, ascent)
	font.set_cache_descent(0, base_size, cell.y - ascent)
	for entry: Array in meta.glyphs:
		var code := int(entry[0])
		var index := int(entry[1])
		var width := int(entry[2])
		var origin := Vector2(index % columns, index / columns) * cell
		var advance := space_advance if code == 32 else width + spacing
		font.set_glyph_advance(0, base_size, code, Vector2(advance, 0))
		font.set_glyph_offset(0, key, code, Vector2(0, -ascent))
		font.set_glyph_size(0, key, code, cell)
		font.set_glyph_uv_rect(0, key, code, Rect2(origin, cell))
		font.set_glyph_texture_idx(0, key, code, 0)
	return font


## Texto com contorno de 1 pixel, no estilo dos placares de 16 bits.
## [param font] troca a fonte normal por outra daqui.
## [param align] -1 = esquerda, 0 = centro, 1 = direita (a partir de [param pos]).
static func draw_outlined(
	ci: CanvasItem,
	pos: Vector2,
	text: String,
	font_size: int,
	color: Color,
	align := -1,
	outline := Color("101018"),
	font: FontFile = get_font()
) -> void:
	text = Lang.t(text)
	if align != -1:
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		pos.x -= w if align == 1 else floorf(w / 2.0)
	pos = pos.floor()
	for off: Vector2 in [
		Vector2(-1, -1),
		Vector2(0, -1),
		Vector2(1, -1),
		Vector2(-1, 0),
		Vector2(1, 0),
		Vector2(-1, 1),
		Vector2(0, 1),
		Vector2(1, 1),
		Vector2(1, 2),
		Vector2(0, 2)
	]:
		ci.draw_string(font, pos + off, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline)
	ci.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## O mesmo que [method draw_outlined], com a fonte miúda.
static func draw_small(
	ci: CanvasItem, pos: Vector2, text: String, color: Color, align := -1
) -> void:
	draw_outlined(ci, pos, text, SMALL_SIZE, color, align, Color("101018"), get_small_font())


## Quebra [param text] em linhas de até [param width] pixels.
static func wrap(text: String, width: float) -> Array[String]:
	var lines: Array[String] = []
	var line := ""
	for word in text.split(" ", false):
		var longer := word if line.is_empty() else line + " " + word
		if UiKit.text_width(longer, 8) > width and not line.is_empty():
			lines.append(line)
			longer = word
		line = longer
	lines.append(line)
	return lines
