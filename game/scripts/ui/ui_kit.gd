class_name UiKit
extends RefCounted
## Peças de interface dos menus, no estilo das placas de rodovia brasileiras
## (arte de tools/art/make_signs.py): placas, botões, escudos de BR, logotipo
## e ícones. Verde informa, amarelo é o que está escolhido, azul mostra o
## dinheiro e vermelho avisa. Tudo é desenhado direto num [CanvasItem], na
## resolução de 320x224; os fundos ficam em [MenuBackdrop].

## Placas de signs.png, na ordem do atlas.
enum Sign { GREEN, YELLOW, BLUE, RED, GRAY, ASPHALT }

const CONTENT_MAX_W := 400.0  ## Largura máxima dos menus em telas largas.
const LOGO_PATH := "res://assets/ui/logo.png"
const LOGO_SMALL_PATH := "res://assets/ui/logo_small.png"
const SIGNS_PATH := "res://assets/ui/signs.png"
const SIGN_TILE := 30.0  ## Lado de cada placa no atlas.
const ICONS_PATH := "res://assets/ui/icons.png"
const ICON_REGIONS_PATH := "res://data/ui_icons.json"

const INK := Color("0a0b0e")
const ICE := Color("e6f0f7")  ## Texto principal: branco gelo.
const YELLOW := Color("ffc726")  ## Placa de advertência: seleção e destaques.
const YELLOW_DARK := Color("d99a12")
const GREEN := Color("0a6b3f")  ## Fundo das placas de indicação.
const GREEN_DARK := Color("07502f")
const MIST := Color("a5d8bb")  ## Texto secundário sobre o verde.
const ACCENT := Color("ff5a24")  ## Vermelho-alaranjado das cenas e do HUD.
const WHITE := ICE
const DIM := Color("8794a6")
const GOOD := Color("7ee081")
const BAD := Color("ff6b6b")
const BAR_BOTTOM := Color("14161b")
const BAR_EDGE := Color("4d5563")

static var _textures := {}
static var _icon_regions := {}
static var _sign_boxes := {}


static func texture(path: String) -> Texture2D:
	if not _textures.has(path):
		_textures[path] = load(path)
	return _textures[path]


## Começa o conteúdo de um menu: ele foi desenhado para 320x224 e fica
## centrado na tela, com largura de no máximo [constant CONTENT_MAX_W]
## (telas largas) e altura base (telas altas). Devolve o tamanho útil.
static func begin_content(ci: CanvasItem, screen: Vector2) -> Vector2:
	var content := Vector2(minf(screen.x, CONTENT_MAX_W), Display.BASE.y)
	ci.draw_set_transform(Display.center_offset(screen, content))
	return content


static func end_content(ci: CanvasItem) -> void:
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## Placa do logotipo centrada em [param center_x], topo em [param top];
## [param small] usa a versão do alto dos menus.
static func logo(ci: CanvasItem, center_x: float, top: float, small := false) -> void:
	var tex := texture(LOGO_SMALL_PATH if small else LOGO_PATH)
	ci.draw_texture(tex, Vector2(roundf(center_x - tex.get_width() / 2.0) + 1, top))


## Placa de rodovia ocupando [param rect]; contorno e sombra passam um pouco
## para fora. [param thin] deixa o filete rente à borda, para placas baixas.
static func board(ci: CanvasItem, rect: Rect2, kind := Sign.GREEN, thin := false) -> void:
	var key := int(kind) * 2 + int(thin)
	if not _sign_boxes.has(key):
		var box := StyleBoxTexture.new()
		box.texture = texture(SIGNS_PATH)
		box.region_rect = Rect2(
			int(kind) * SIGN_TILE, SIGN_TILE if thin else 0.0, SIGN_TILE, SIGN_TILE
		)
		# A placa vai de 2 a 22 no ladrilho; o resto é contorno e sombra.
		for side: Side in [SIDE_LEFT, SIDE_TOP]:
			box.set_texture_margin(side, 8)
			box.set_expand_margin(side, 2)
		for side: Side in [SIDE_RIGHT, SIDE_BOTTOM]:
			box.set_texture_margin(side, 14)
			box.set_expand_margin(side, 8)
		_sign_boxes[key] = box
	ci.draw_style_box(_sign_boxes[key], Rect2(rect.position.round(), rect.size.round()))


## Cor do texto sobre cada placa.
static func ink_on(kind: Sign) -> Color:
	if kind == Sign.YELLOW:
		return INK
	return Color("b9c1ca") if kind == Sign.GRAY else ICE


## Os textos fixos chegam aqui em português e saem no idioma do jogador (veja
## [Lang]); os montados com valores já vêm traduzidos de quem os montou.
##
## Texto liso, sem contorno, como o pintado nas placas. [param align] -1 =
## esquerda, 0 = centro, 1 = direita.
static func label(
	ci: CanvasItem, pos: Vector2, text: String, font_size: int, color: Color, align := -1
) -> void:
	text = Lang.t(text)
	if align != -1:
		var w := _width(text, font_size)
		pos.x -= w if align == 1 else floorf(w / 2.0)
	ci.draw_string(
		font_for(font_size),
		pos.floor(),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		display_size(font_size),
		color
	)


## Placa verde grande, com o título numa plaquinha amarela em cima.
static func panel(ci: CanvasItem, rect: Rect2, title := "", kind := Sign.GREEN) -> void:
	board(ci, rect, kind)
	if not title.is_empty():
		var tag := Rect2(rect.position.x + 8, rect.position.y - 7, _width(title, 8) + 14, 13)
		board(ci, tag, Sign.YELLOW, true)
		label(ci, tag.position + Vector2(7, 10), title, 8, INK)


## Faixa amarela da linha escolhida dentro de uma placa.
static func row_band(ci: CanvasItem, rect: Rect2) -> void:
	ci.draw_rect(rect.grow_individual(-1, 0, -1, 0), YELLOW)
	ci.draw_rect(rect.grow_individual(0, -1, 0, -1), YELLOW)


## Botão: placa verde; amarela se está escolhido e cinza se não dá para usar.
## [param arrow] desenha a seta de direção à direita e alinha o texto à
## esquerda, como nas placas de destino.
static func bar(
	ci: CanvasItem, rect: Rect2, text: String, selected: bool, enabled := true, arrow := ""
) -> void:
	rect = Rect2(rect.position.round(), rect.size.round())
	var kind := Sign.GREEN
	if not enabled:
		kind = Sign.GRAY
	elif selected:
		kind = Sign.YELLOW
	if selected:
		rect = rect.grow_side(SIDE_LEFT, 2).grow_side(SIDE_RIGHT, 2)
	board(ci, rect, kind, rect.size.y < 17)
	var size := 16 if rect.size.y >= 17 else 8
	var room := rect.size.x - (12.0 if arrow.is_empty() else 38.0)
	if _width(text, size) > room:
		size = 8  # Tradução comprida demais para a letra grande.
	# Maiúsculas de 9 px (destaque) ou 7 px centradas; acentos e cedilha
	# cabem nas sobras de cima e de baixo.
	var base := floorf(rect.get_center().y) + (5.0 if size == 16 else 4.0)
	var color := ink_on(kind)
	if arrow.is_empty():
		label(ci, Vector2(rect.get_center().x, base), text, size, color, 0)
		return
	label(ci, Vector2(rect.position.x + (13 if selected else 11), base), text, size, color)
	_arrow(ci, Vector2(rect.end.x - (17 if selected else 15), rect.get_center().y), arrow, color)


## Placa de nome (região, cidade, carro), centrada em [param center].
static func plate(
	ci: CanvasItem, center: Vector2, text: String, font_size := 16, kind := Sign.GREEN
) -> Rect2:
	var big := font_size >= 15
	var extent := Vector2(_width(text, font_size) + (22 if big else 16), 21 if big else 13)
	var rect := Rect2((center - extent / 2.0).round(), extent)
	board(ci, rect, kind, not big)
	var base := floorf(rect.get_center().y) + (5.0 if big else 4.0)
	label(ci, Vector2(rect.get_center().x, base), text, font_size, ink_on(kind), 0)
	return rect


## Placa azul com o dinheiro, encostada em [param right].
static func money_sign(ci: CanvasItem, right: float, top: float, money: String) -> void:
	var w := _width(money, 16) + _width("SALDO", 8) + 30
	var rect := Rect2(right - w, top, w, 21)
	board(ci, rect, Sign.BLUE)
	label(ci, rect.position + Vector2(10, 14), "SALDO", 8, ICE)
	label(ci, Vector2(rect.end.x - 10, rect.position.y + 15), money, 16, ICE, 1)


## Instruções do rodapé, com contorno para ler sobre qualquer fundo.
static func hint(ci: CanvasItem, pos: Vector2, text: String, color := ICE) -> void:
	PixelFont.draw_outlined(ci, pos, text, 8, color, 0)


## Texto "negrito" (desenhado duas vezes) com sombra, como nos títulos.
static func bold(
	ci: CanvasItem, pos: Vector2, text: String, font_size: int, color: Color, align := -1
) -> void:
	text = Lang.t(text)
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
	thickness := 1
) -> void:
	text = Lang.t(text)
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
					font, pos + Vector2(dx, dy), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, INK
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


## Ícone 24x24 do atlas (peças e clima). [param scale] inteiro; [param part]
## desenha só um pedaço, em pixels do ícone.
static func icon(
	ci: CanvasItem, id: String, pos: Vector2, scale := 1, part := Rect2(0, 0, 24, 24)
) -> void:
	_load_icons()
	if not _icon_regions.has(id):
		return
	var src := Rect2(_icon_regions[id].position + part.position, part.size)
	var at := pos.round() + part.position * scale
	ci.draw_texture_rect_region(texture(ICONS_PATH), Rect2(at, part.size * scale), src)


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


## Símbolo da direita das placas de destino, centrado em [param c]: "up",
## "right", "exit" (retorno), "swap" (alterna) ou "tune" (ajustes).
static func _arrow(ci: CanvasItem, c: Vector2, kind: String, color: Color) -> void:
	var rects: Array[Rect2] = []
	match kind:
		"up":
			rects.append(Rect2(-1, -2, 3, 8))
			for i in 5:
				rects.append(Rect2(-i, -6 + i, i * 2 + 1, 1))
		"right":
			rects.append(Rect2(-6, -1, 8, 3))
			for i in 5:
				rects.append(Rect2(5 - i, -i, 1, i * 2 + 1))
		"exit":
			rects.append(Rect2(-6, 1, 4, 3))
			for i in 7:
				rects.append(Rect2(-4 + i, 1 - i, 3, 3))
			rects.append(Rect2(-1, -6, 6, 2))
			rects.append(Rect2(3, -6, 2, 6))
		"swap":
			for side: float in [-1.0, 1.0]:
				for i in 4:
					var x := side * (6 - i)
					rects.append(Rect2(x, -i, 1, i * 2 + 1))
		"tune":
			for i in 3:
				rects.append(Rect2(-6, -5 + i * 5, 13, 1))
				rects.append(Rect2([-4, 2, -2][i], -6 + i * 5, 3, 3))
	for rect in rects:
		ci.draw_rect(Rect2(c.floor() + rect.position, rect.size), color)


## Largura de [param text] desenhado com [method bold] em [param font_size].
static func text_width(text: String, font_size: int) -> float:
	return _width(text, font_size)


static func _width(text: String, font_size: int) -> float:
	text = Lang.t(text)
	var size := display_size(font_size)
	return font_for(font_size).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
