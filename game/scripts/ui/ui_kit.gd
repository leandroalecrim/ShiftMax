class_name UiKit
extends RefCounted
## Peças de interface dos menus (arte de tools/art/make_ui.py): fundo com
## padrão, molduras, botões em barra, placas de nome, ícones e logotipo.
## Tudo é desenhado direto num [CanvasItem], na resolução de 320x224.

const LOGO_PATH := "res://assets/ui/logo.png"
const PATTERN_PATH := "res://assets/ui/pattern.png"
const ICONS_PATH := "res://assets/ui/icons.png"
const ICON_REGIONS_PATH := "res://data/ui_icons.json"

const INK := Color("0a0f1f")
const GOLD := Color("ffc21a")
const GOLD_DARK := Color("b06a00")
const WHITE := Color("f4f6fb")
const DIM := Color("8b9bc4")
const GOOD := Color("7ee081")
const BAD := Color("ff6b6b")
const BAR_TOP := Color("2f5fd0")
const BAR_BOTTOM := Color("142d7a")
const BAR_EDGE := Color("dfe8ff")
const SELECT := Color("ff3b30")
const PANEL := Color(0.04, 0.07, 0.17, 0.88)
const PANEL_EDGE := Color("4a78e0")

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


## Logotipo centrado em [param center_x], topo em [param top]; [param half]
## desenha na metade do tamanho.
static func logo(ci: CanvasItem, center_x: float, top: float, half := false) -> void:
	var tex := texture(LOGO_PATH)
	var s := tex.get_size() * (0.5 if half else 1.0)
	ci.draw_texture_rect(tex, Rect2(Vector2(roundf(center_x - s.x / 2.0), top), s), false)


## Moldura: fundo escuro, contorno preto, filete azul e cantos dourados.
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
		ci.draw_rect(Rect2(corner - Vector2(1, 1), Vector2(4, 4)), GOLD)
	if not title.is_empty():
		var w := _width(title, 8) + 10
		var tag := Rect2(rect.position.x + 8, rect.position.y - 6, w, 11)
		ci.draw_rect(tag.grow(1), INK)
		ci.draw_rect(tag, GOLD)
		ci.draw_rect(Rect2(tag.position, Vector2(tag.size.x, 1)), GOLD.lightened(0.5))
		ci.draw_string(
			PixelFont.get_font(),
			tag.position + Vector2(5, 9),
			title,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			8,
			INK
		)


## Botão em barra: faixa azul em dois tons com filete claro e rebites; o
## selecionado ganha borda vermelha e setas que pulsam.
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
	for x in [rect.position.x + 4, rect.end.x - 6]:
		ci.draw_rect(Rect2(x, rect.position.y + 2, 2, 1), GOLD)
		ci.draw_rect(Rect2(x, rect.end.y - 3, 2, 1), GOLD)
	var color := GOLD if enabled else DIM
	var size := 16 if rect.size.y >= 17 else 8
	var baseline := rect.position.y + rect.size.y / 2.0 + (7.0 if size == 16 else 3.0)
	bold(ci, Vector2(rect.get_center().x, baseline), text, size, color, 0)
	if selected:
		var pulse := 1.0 if fmod(time, 0.6) < 0.3 else 0.0
		var cy := rect.get_center().y
		_arrow(ci, Vector2(rect.position.x - 8 - pulse, cy), 1)
		_arrow(ci, Vector2(rect.end.x + 8 + pulse, cy), -1)


## Placa de nome (região, cidade): fundo azul-escuro, borda dourada e texto
## claro com contorno.
static func plate(ci: CanvasItem, center: Vector2, text: String, font_size := 16) -> Rect2:
	var w := _width(text, font_size) + 14
	var h := 19.0 if font_size >= 15 else 12.0
	var rect := Rect2((center - Vector2(w, h) / 2.0).round(), Vector2(w, h))
	ci.draw_rect(rect.grow(2), INK)
	ci.draw_rect(rect.grow(1), GOLD)
	ci.draw_rect(rect, BAR_BOTTOM)
	ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x, floorf(h / 2.0))), BAR_TOP.darkened(0.2))
	var base := rect.position.y + h / 2.0 + (7.0 if font_size >= 15 else 3.0)
	PixelFont.draw_outlined(ci, Vector2(rect.get_center().x, base), text, font_size, WHITE, 0)
	return rect


## Texto "negrito" (desenhado duas vezes) com sombra, como nos títulos.
static func bold(
	ci: CanvasItem, pos: Vector2, text: String, font_size: int, color: Color, align := -1
) -> void:
	var font := PixelFont.get_font()
	if align != -1:
		var w := _width(text, font_size) + 1
		pos.x -= w if align == 1 else floorf(w / 2.0)
	pos = pos.floor()
	var shadow := INK
	var px := 2.0 if font_size >= 15 else 1.0
	for off: Vector2 in [Vector2(px, px), Vector2(px * 2, px)]:
		ci.draw_string(font, pos + off, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, shadow)
	for off: Vector2 in [Vector2.ZERO, Vector2(px, 0)]:
		ci.draw_string(font, pos + off, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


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
		ci.draw_rect(Rect2(x, tip.y - i, 1, i * 2 + 1), GOLD)


static func _width(text: String, font_size: int) -> float:
	return PixelFont.get_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
