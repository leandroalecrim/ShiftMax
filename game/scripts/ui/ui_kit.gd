class_name UiKit
extends RefCounted
## Peças de interface dos menus (arte de tools/art/make_ui.py): fundo com
## padrão, molduras, botões em barra, placas de nome, ícones e logotipo.
## Tudo é desenhado direto num [CanvasItem], na resolução de 320x224.

const CONTENT_MAX_W := 400.0  ## Largura máxima dos menus em telas largas.
const LOGO_PATH := "res://assets/ui/logo.png"
const PATTERN_PATH := "res://assets/ui/pattern.png"
const ICONS_PATH := "res://assets/ui/icons.png"
const ICON_REGIONS_PATH := "res://data/ui_icons.json"

# Paleta dos menus: fundo grafite quase preto, texto branco gelo e destaques
# em vermelho-alaranjado (o mesmo tom do logotipo).
const INK := Color("040507")
const ICE := Color("e6f0f7")  ## Texto principal: branco gelo.
const ACCENT := Color("ff5a24")  ## Vermelho-alaranjado: cantos, etiquetas, seleção.
const ACCENT_DARK := Color("a8300f")
const WHITE := ICE
const DIM := Color("8794a6")
const GOOD := Color("7ee081")
const BAD := Color("ff6b6b")
const BAR_TOP := Color("262a33")
const BAR_BOTTOM := Color("14161b")
const BAR_EDGE := Color("4d5563")
const SELECT := ACCENT
const PANEL := Color(0.03, 0.035, 0.045, 0.92)
const PANEL_EDGE := Color("3a414e")

static var _textures := {}
static var _icon_regions := {}


static func texture(path: String) -> Texture2D:
	if not _textures.has(path):
		_textures[path] = load(path)
	return _textures[path]


## Fundo de ladrilhos com o padrão dos menus, rolando na diagonal.
static func background(ci: CanvasItem, size: Vector2, time: float) -> void:
	var tile := texture(PATTERN_PATH)
	var step := tile.get_size()
	var shift := Vector2(fposmod(time * 6.0, step.x), fposmod(time * 6.0, step.y))
	var y := -step.y + shift.y
	while y < size.y:
		var x := -step.x + shift.x
		while x < size.x:
			ci.draw_texture(tile, Vector2(x, y).floor())
			x += step.x
		y += step.y


## Começa o conteúdo de um menu: ele foi desenhado para 320x224 e fica
## centrado na tela, com largura de no máximo [constant CONTENT_MAX_W]
## (telas largas) e altura base (telas altas). Devolve o tamanho útil.
static func begin_content(ci: CanvasItem, screen: Vector2) -> Vector2:
	var content := Vector2(minf(screen.x, CONTENT_MAX_W), Display.BASE.y)
	ci.draw_set_transform(Display.center_offset(screen, content))
	return content


static func end_content(ci: CanvasItem) -> void:
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## Logotipo centrado em [param center_x], topo em [param top]; [param half]
## desenha na metade do tamanho.
static func logo(ci: CanvasItem, center_x: float, top: float, half := false) -> void:
	var tex := texture(LOGO_PATH)
	var s := tex.get_size() * (0.5 if half else 1.0)
	ci.draw_texture_rect(tex, Rect2(Vector2(roundf(center_x - s.x / 2.0), top), s), false)


## Moldura: fundo escuro, contorno preto, filete grafite e cantos
## vermelho-alaranjados.
static func panel(ci: CanvasItem, rect: Rect2, title := "") -> void:
	rect = Rect2(rect.position.round(), rect.size.round())
	ci.draw_rect(rect.grow(2), INK)
	ci.draw_rect(rect, PANEL)
	ci.draw_rect(rect.grow(1), PANEL_EDGE, false, 1.0)
	for corner in [
		rect.position,
		Vector2(rect.end.x - 3, rect.position.y),
		Vector2(rect.position.x, rect.end.y - 3),
		rect.end - Vector2(3, 3)
	]:
		ci.draw_rect(Rect2(corner - Vector2(1, 1), Vector2(4, 4)), ACCENT)
	if not title.is_empty():
		var w := _width(title, 8) + 10
		var tag := Rect2(rect.position.x + 8, rect.position.y - 6, w, 11)
		ci.draw_rect(tag.grow(1), INK)
		ci.draw_rect(tag, ACCENT)
		ci.draw_rect(Rect2(tag.position, Vector2(tag.size.x, 1)), ACCENT.lightened(0.4))
		ci.draw_string(
			PixelFont.get_font(),
			tag.position + Vector2(5, 9),
			title,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			8,
			INK
		)


## Botão em barra: faixa grafite em dois tons com filete claro e rebites; o
## selecionado ganha borda vermelho-alaranjada e setas que pulsam.
static func bar(
	ci: CanvasItem, rect: Rect2, text: String, selected: bool, time := 0.0, enabled := true
) -> void:
	rect = Rect2(rect.position.round(), rect.size.round())
	var edge := SELECT if selected else BAR_EDGE
	ci.draw_rect(rect.grow(2), INK)
	ci.draw_rect(rect.grow(1), edge)
	var half := floorf(rect.size.y / 2.0)
	var top := BAR_TOP if enabled else BAR_TOP.darkened(0.45)
	var bottom := BAR_BOTTOM if enabled else BAR_BOTTOM.darkened(0.45)
	if selected:
		top = top.lightened(0.12)
	ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x, half)), top)
	ci.draw_rect(
		Rect2(rect.position + Vector2(0, half), Vector2(rect.size.x, rect.size.y - half)), bottom
	)
	ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 1)), top.lightened(0.35))
	var color := ICE if enabled else DIM
	var size := 16 if rect.size.y >= 17 else 8
	# Rebites só quando sobra espaço: em barras estreitas eles colavam no texto.
	if rect.size.x - _width(text, size) >= 28:
		for x in [rect.position.x + 4, rect.end.x - 6]:
			ci.draw_rect(Rect2(x, rect.position.y + 2, 2, 1), ACCENT)
			ci.draw_rect(Rect2(x, rect.end.y - 3, 2, 1), ACCENT)
	# Maiúsculas de 9 px (destaque) ou 7 px centradas; acentos e cedilha
	# cabem nas sobras de cima e de baixo.
	var baseline := floorf(rect.get_center().y) + (5.0 if size == 16 else 4.0)
	bold(ci, Vector2(rect.get_center().x, baseline), text, size, color, 0)
	# Setas só nos botões grandes: nos pequenos (em grade) elas invadiam o
	# botão vizinho; a borda vermelha já marca a seleção.
	if selected and size == 16:
		var pulse := 1.0 if fmod(time, 0.6) < 0.3 else 0.0
		var cy := rect.get_center().y
		_arrow(ci, Vector2(rect.position.x - 8 - pulse, cy), 1)
		_arrow(ci, Vector2(rect.end.x + 8 + pulse, cy), -1)


## Placa de nome (região, cidade): fundo grafite, borda vermelho-alaranjada e
## texto branco gelo com contorno.
static func plate(ci: CanvasItem, center: Vector2, text: String, font_size := 16) -> Rect2:
	var w := _width(text, font_size) + 14
	var h := 19.0 if font_size >= 15 else 12.0
	var rect := Rect2((center - Vector2(w, h) / 2.0).round(), Vector2(w, h))
	ci.draw_rect(rect.grow(2), INK)
	ci.draw_rect(rect.grow(1), ACCENT)
	ci.draw_rect(rect, BAR_BOTTOM)
	ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x, floorf(h / 2.0))), BAR_TOP.darkened(0.2))
	if font_size >= 15:
		var base := floorf(rect.get_center().y) + 5.0
		bold(ci, Vector2(rect.get_center().x, base), text, font_size, WHITE, 0)
	else:
		var base := rect.position.y + h / 2.0 + 3.0
		PixelFont.draw_outlined(ci, Vector2(rect.get_center().x, base), text, font_size, WHITE, 0)
	return rect


## Texto "negrito" (desenhado duas vezes) com sombra, como nos títulos.
static func bold(
	ci: CanvasItem, pos: Vector2, text: String, font_size: int, color: Color, align := -1
) -> void:
	var font := font_for(font_size)
	var size := display_size(font_size)
	if align != -1:
		var w := _width(text, font_size)
		pos.x -= w if align == 1 else floorf(w / 2.0)
	pos = pos.floor()
	# Sombra de 1 pixel embaixo e à direita: não engrossa nem cola as letras.
	ci.draw_string(font, pos + Vector2.ONE, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, INK)
	ci.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## Como [method bold], mas com contorno preto em volta das letras
## ([param thickness] pixels), para texto sobre a pista (posição, PAUSE).
static func bold_outlined(
	ci: CanvasItem,
	pos: Vector2,
	text: String,
	font_size: int,
	color: Color,
	align := -1,
	thickness := 1,
	outline := INK
) -> void:
	var font := font_for(font_size)
	var size := display_size(font_size)
	if align != -1:
		var w := _width(text, font_size)
		pos.x -= w if align == 1 else floorf(w / 2.0)
	pos = pos.floor()
	for dy in range(-thickness, thickness + 2):
		for dx in range(-thickness, thickness + 1):
			if dx != 0 or dy != 0:
				ci.draw_string(
					font, pos + Vector2(dx, dy), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline
				)
	ci.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## Fonte usada por [method bold]: a de destaque de 15 em diante, a pequena
## abaixo disso.
static func font_for(font_size: int) -> FontFile:
	return PixelFont.get_display_font() if font_size >= 15 else PixelFont.get_font()


## Tamanho real passado à fonte: a de destaque fica em 1x até 31 e 2x a
## partir de 32.
static func display_size(font_size: int) -> int:
	if font_size < 15:
		return font_size
	return PixelFont.DISPLAY_SIZE * (2 if font_size >= 32 else 1)


## Ícone 24x24 do atlas (peças e clima). [param scale] inteiro.
static func icon(ci: CanvasItem, id: String, pos: Vector2, scale := 1) -> void:
	_load_icons()
	if not _icon_regions.has(id):
		return
	var src: Rect2 = _icon_regions[id]
	ci.draw_texture_rect_region(texture(ICONS_PATH), Rect2(pos.round(), src.size * scale), src)


static func has_icon(id: String) -> bool:
	_load_icons()
	return _icon_regions.has(id)


static func _load_icons() -> void:
	if not _icon_regions.is_empty():
		return
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ICON_REGIONS_PATH))
	for k: String in data:
		var r: Array = data[k]
		_icon_regions[k] = Rect2(r[0], r[1], r[2], r[3])


static func _arrow(ci: CanvasItem, tip: Vector2, dir: int) -> void:
	tip = tip.round()
	for i in 4:
		var x := tip.x - dir * i
		ci.draw_rect(Rect2(x - dir * 1, tip.y - i - 1, 1, i * 2 + 2), INK)
		ci.draw_rect(Rect2(x, tip.y - i, 1, i * 2 + 1), ACCENT)


## Largura de [param text] desenhado com [method bold] em [param font_size].
static func text_width(text: String, font_size: int) -> float:
	return _width(text, font_size)


static func _width(text: String, font_size: int) -> float:
	var size := display_size(font_size)
	return font_for(font_size).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
