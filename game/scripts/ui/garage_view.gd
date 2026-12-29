class_name GarageView
extends RefCounted
## Desenho da oficina do campeonato; a navegação fica no [GarageMenu]. À
## esquerda, uma pilha de placas com tudo o que dá para fazer, com o nível e
## o preço de cada peça; à direita, a placa de advertência com a peça da linha
## escolhida (já no próximo nível), a placa com o que ela melhora e o carro do
## jogador visto de lado; embaixo dele, o botão com o que confirmar faz. O mouse escolhe a
## linha ou a cor com um clique e compra só no botão.

const PARTS_PATH := "res://assets/ui/parts.png"  ## tools/art/make_parts.py
const PARTS_META := "res://data/part_sprites.json"
const SIDE_PATH := "res://assets/sprites/car_side.png"  ## tools/art/make_car_sides.py
const SIDE_FRAME := Vector2(300, 92)
const SIDE_ANCHOR := Vector2(215, 80)  ## Eixo traseiro no chão, dentro do quadro.

const DIAMOND_PATH := "res://assets/ui/diamond.png"  ## tools/art/make_signs.py
const FLOOR_Y := 158.0  ## Onde começa o piso da garagem, no fundo da tela.
const NARROW_INFO := 80.0  ## Placa de dados sem espaço para a explicação.
const WIDE_STAGE := 210.0  ## Largura a partir da qual cabe o losango grande.

const LIST := Rect2(9, 36, 144, 17)  ## Primeira linha da lista.
const ROW_STEP := 19.0
const PIPS_X := 76.0  ## Onde começam os quadradinhos de nível na linha.
const DENIED_TIME := 0.6  ## Segundos do botão em vermelho.
const STATS := {
	"engine": "FORÇA",
	"gearbox": "ARRANCADA",
	"dry_tires": "ADERÊNCIA",
	"wet_tires": "ADERÊNCIA",
	"nitro": "CARGAS",
	"body": "DANO",
}

const HINTS := {
	"engine": "Mais velocidade e arrancada",
	"gearbox": "Arrancada mais forte",
	"dry_tires": "Mais aderência no seco",
	"wet_tires": "Mais aderência na chuva",
	"nitro": "Mais cargas por corrida",
	"body": "Menos dano nas batidas",
	"paint": "Só muda a aparência",
	"repair": "Dano reduz a velocidade",
}

var menu: GarageMenu
var _denied := 0.0
var _time := 0.0
var _parts_meta := {}
var _row_rects: Array[Rect2] = []
var _color_rects: Array[Rect2] = []  ## Só enquanto a cartela está na tela.
var _action_rect := Rect2()


func _init(p_menu: GarageMenu) -> void:
	menu = p_menu


func tick(delta: float) -> void:
	_time += delta
	_denied = maxf(0.0, _denied - delta)


## Compra recusada: o botão fica vermelho por um instante.
func deny() -> void:
	_denied = DENIED_TIME


## Clique em [param at] (coordenadas do conteúdo): na lista e na cartela só
## escolhe (VOLTAR sai); no botão, confirma.
func click(at: Vector2) -> GarageMenu.Result:
	if _action_rect.grow(2).has_point(at):
		return menu.confirm()
	for i in _color_rects.size():
		if _color_rects[i].grow(1).has_point(at):
			menu.open_colors()
			menu.color = i
			return GarageMenu.Result.NONE
	for i in _row_rects.size():
		if _row_rects[i].grow(1).has_point(at):
			menu.select(i)
			if menu.row_id() == GarageMenu.BACK:
				return GarageMenu.Result.BACK
			break
	return GarageMenu.Result.NONE


## Efeito do nível [param level] da peça [param id], como o jogador lê.
static func effect(catalog: Upgrades, id: String, level: int) -> String:
	var value := catalog.value(id, level)
	match id:
		"nitro":
			return Lang.t("%d cargas") % int(value)
		"body":
			return "-%d%%" % roundi(value * 100.0) if value > 0.0 else "0%"
	var gain := roundi((value - 1.0) * 100.0)
	return "+%d%%" % gain if gain > 0 else "0%"


# --- Desenho ---------------------------------------------------------------


func draw(ci: CanvasItem, size: Vector2) -> void:
	var left := LIST.end.x + 9
	var stage := Rect2(left, 32, size.x - 9 - left, 158)
	MenuBackdrop.parking(ci, stage.position.x + 12, stage.end.x - 12, FLOOR_Y + 4, size.y)
	var wide := stage.size.x >= WIDE_STAGE
	var half := 56.0 if wide else 38.0
	var middle := Vector2(stage.position.x + half + 2, 90.0 if wide else 76.0)
	var info := Rect2(middle.x + half + 6, 36, 0, 86)
	info.size.x = stage.end.x - info.position.x
	MenuBackdrop.post(ci, middle.x - 2, middle.y, FLOOR_Y)
	_draw_diamond(ci, middle, half, wide)
	_draw_list(ci)
	_color_rects.clear()
	match menu.row_id():
		GarageMenu.REPAIR:
			_draw_info(ci, info, "DANO", "%d%%" % roundi(menu.career.damage * 100), "")
		GarageMenu.PAINT:
			_draw_paint(ci, info)
		GarageMenu.BACK:
			pass
		_:
			_draw_part(ci, info)
	_draw_car(ci, stage)
	_draw_action(ci, stage)
	MenuBackdrop.title(ci, "OFICINA")
	UiKit.money_sign(ci, size.x - 9, 7, CarPicker.money(menu.career.money))
	var hint := "↑↓ escolhe   ENTER confirma   ESC volta aos boxes"
	if TouchControls.shown:
		hint = "Toque na opção e depois no botão"
	elif menu.picking:
		hint = "←→↑↓ escolhe a cor   ENTER pinta   ESC volta à lista"
	UiKit.hint(ci, Vector2(size.x / 2, size.y - 5), hint)


func _draw_list(ci: CanvasItem) -> void:
	for x: float in [LIST.position.x + 12, LIST.end.x - 16]:
		var last := LIST.position.y + (menu.rows.size() - 1) * ROW_STEP
		MenuBackdrop.post(ci, x, LIST.position.y - 6, last + 24)
	_row_rects.clear()
	for i in menu.rows.size():
		var rect := Rect2(LIST.position + Vector2(0, i * ROW_STEP), LIST.size)
		_row_rects.append(rect)
		if i != menu.row:
			_draw_row(ci, rect, menu.rows[i], false)
	# Por último, para a borda não ficar embaixo da linha vizinha.
	_draw_row(ci, _row_rects[menu.row], menu.row_id(), true)


## Placa da lista: nome, níveis (ou dano, ou cor) e preço da próxima compra.
func _draw_row(ci: CanvasItem, rect: Rect2, id: String, selected: bool) -> void:
	var kind := UiKit.Sign.YELLOW if selected else UiKit.Sign.GREEN
	var face := rect.grow_individual(2, 0, 2, 0) if selected else rect
	UiKit.board(ci, face, kind, true)
	var ink := UiKit.ink_on(kind)
	var base := rect.position.y + 12
	UiKit.label(ci, Vector2(rect.position.x + 6, base), menu.row_name(id), 8, ink)
	var mark := Vector2(rect.position.x + PIPS_X, rect.position.y + 7)
	var right := Vector2(rect.end.x - 6, base)
	var career := menu.career
	if id == GarageMenu.PAINT:
		var body := Paints.color_of(menu.paint_id(), career.car_id)
		ci.draw_rect(Rect2(right.x - 17, rect.position.y + 4, 17, 9), UiKit.INK)
		ci.draw_rect(Rect2(right.x - 16, rect.position.y + 5, 15, 7), body)
		return
	if id == GarageMenu.BACK:
		return
	if menu.is_part(id):
		_draw_pips(ci, mark, id, selected)
	else:
		var damage := "%d%%" % roundi(career.damage * 100)
		UiKit.label(ci, Vector2(mark.x, base), damage, 8, ink if selected else UiKit.YELLOW)
	var price := menu.price(id)
	# O que o dinheiro não paga fica apagado.
	var color := ink if price <= career.money else Color(ink, 0.55)
	UiKit.label(ci, right, "✓" if price < 0 else CarPicker.money(price), 8, color, 1)


## Um traço por nível à venda, como a faixa da pista; os comprados acendem.
func _draw_pips(ci: CanvasItem, at: Vector2, id: String, selected: bool) -> void:
	var on := UiKit.INK if selected else UiKit.YELLOW
	var off := UiKit.YELLOW_DARK if selected else UiKit.GREEN_DARK
	for k in menu.catalog.max_level(id):
		var bought := k < menu.career.upgrade_level(id)
		ci.draw_rect(Rect2(at + Vector2(k * 7, 0), Vector2(5, 3)), on if bought else off)


## O carro do jogador de lado, na vaga; em telas estreitas a frente fica
## atrás da lista.
func _draw_car(ci: CanvasItem, stage: Rect2) -> void:
	var car_id := menu.career.car_id
	var right := stage.end.x + (26 if stage.size.x < WIDE_STAGE else 34)
	var at := Vector2(right - SIDE_FRAME.x, stage.end.y - 5 - SIDE_ANCHOR.y).round()
	var cut := maxf(0.0, LIST.end.x + 5 - at.x)
	var part := Vector2(SIDE_FRAME.x - cut, SIDE_FRAME.y)
	var body := Paints.color_of(menu.paint_id(), car_id)
	CarSprite.use_material(ci)
	ci.draw_texture_rect_region(
		UiKit.texture(SIDE_PATH),
		Rect2(at + Vector2(cut, 0), part),
		Rect2(Vector2(cut, Cars.model_of(car_id) * SIDE_FRAME.y), part),
		Color(body.r, body.g, body.b, CarSprite.CAR_ALPHA)
	)


## Botão com o que confirmar faz agora, ou por que não dá.
func _draw_action(ci: CanvasItem, stage: Rect2) -> void:
	var action := menu.action()
	var width := minf(stage.size.x - 6, 180.0)
	_action_rect = Rect2(
		Vector2(stage.get_center().x - width / 2.0, stage.end.y).round(), Vector2(width, 19)
	)
	if _denied > 0.0:
		UiKit.board(ci, _action_rect, UiKit.Sign.RED)
		var at := Vector2(_action_rect.get_center().x, _action_rect.position.y + 14)
		UiKit.label(ci, at, action[0], 16, UiKit.ICE, 0)
	else:
		UiKit.bar(ci, _action_rect, action[0], action[1], action[1])


## Placa de advertência com o desenho da linha escolhida.
func _draw_diamond(ci: CanvasItem, middle: Vector2, half: float, wide: bool) -> void:
	if menu.row_id() == GarageMenu.BACK:
		return
	if wide:
		var tex := UiKit.texture(DIAMOND_PATH)
		ci.draw_texture(tex, middle - tex.get_size() / 2.0)
	else:
		for ring: Array in [
			[0.0, UiKit.INK], [2.0, UiKit.YELLOW], [5.0, UiKit.INK], [6.0, UiKit.YELLOW]
		]:
			_rhombus(ci, middle, half - ring[0], ring[1])
	match menu.row_id():
		GarageMenu.REPAIR:
			UiKit.icon(ci, "repair", middle - Vector2(24, 24), 2)
		GarageMenu.PAINT:
			var car_id := menu.career.car_id
			CarSprite.draw(
				ci,
				middle.x,
				middle.y + (18 if wide else 12),
				0.85 if wide else 0.6,
				Paints.color_of(menu.paint_id(), car_id),
				sin(_time * 0.8) * 0.9,
				false,
				-1.0,
				Cars.model_of(car_id)
			)
		_:
			var id := menu.row_id()
			var next := mini(menu.career.upgrade_level(id) + 1, menu.catalog.max_level(id))
			_part(ci, id, next, middle, 2 if wide else 1)


func _rhombus(ci: CanvasItem, middle: Vector2, half: float, color: Color) -> void:
	for y in range(-int(half), int(half) + 1):
		var w := half - absf(y)
		ci.draw_rect(Rect2(middle.x - w, middle.y + y, w * 2 + 1, 1), color)


## Placa ao lado do losango: nome, valor grande e quanto a peça melhora.
func _draw_info(
	ci: CanvasItem, rect: Rect2, title: String, value: String, gain: String, stat := ""
) -> void:
	UiKit.board(ci, rect)
	var x := rect.position.x + 8
	var right := rect.end.x - 8
	var y := rect.position.y
	var name := menu.row_name(menu.row_id())
	var big := UiKit.text_width(name, 16) <= rect.size.x - 14
	var names := _wrap(name, INF if big else rect.size.x - 14)
	for i in names.size():
		# Nome comprido na placa estreita: duas linhas miúdas.
		var at := Vector2(x, y + (17 if names.size() == 1 else 11 + i * 9))
		UiKit.label(ci, at, names[i], 16 if big else 8, UiKit.ICE)
	ci.draw_rect(Rect2(x, y + 22, rect.size.x - 16, 1), UiKit.ICE)
	UiKit.label(ci, Vector2(x, y + 35), title, 8, UiKit.ICE)
	# Na tela 4:3 a placa é estreita: o valor desce e a explicação sai.
	var narrow := rect.size.x < NARROW_INFO
	UiKit.label(ci, Vector2(right, y + (50 if narrow else 36)), value, 16, UiKit.YELLOW, 1)
	var line := y + (66 if narrow else 49)
	if narrow:
		gain = gain.replace(" → ", "→")
	if not gain.is_empty():
		# Sem espaço para o rótulo na mesma linha, fica só o ganho.
		if UiKit.text_width(stat + gain, 8) + 6 <= rect.size.x - 16:
			UiKit.label(ci, Vector2(x, line), stat, 8, UiKit.ICE)
			UiKit.label(ci, Vector2(right, line), gain, 8, UiKit.YELLOW, 1)
		else:
			UiKit.label(ci, Vector2(x, line), gain, 8, UiKit.YELLOW)
		line += 13
	if narrow:
		return
	for part in _wrap(Lang.t(String(HINTS.get(menu.row_id(), ""))), rect.size.x - 14):
		UiKit.label(ci, Vector2(x, line), part, 8, UiKit.MIST)
		line += 10


## Quebra [param text] em linhas de até [param width] pixels.
func _wrap(text: String, width: float) -> Array[String]:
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


func _draw_part(ci: CanvasItem, info: Rect2) -> void:
	var id := menu.row_id()
	var level := menu.career.upgrade_level(id)
	var next := mini(level + 1, menu.catalog.max_level(id))
	var levels := str(level) if next == level else "%d→%d" % [level, next]
	var gain := effect(menu.catalog, id, level)
	if next != level:
		var unit := Lang.t("%d cargas").trim_prefix("%d")
		gain = "%s → %s" % [gain.trim_suffix(unit), effect(menu.catalog, id, next)]
		gain = gain.trim_suffix(unit)
	_draw_info(ci, info, "NÍVEL", levels, gain, Lang.t(String(STATS.get(id, ""))))


## Pintura: a cartela de cores na placa ao lado; o carro no losango e o de
## lado, na vaga, já aparecem com a cor escolhida.
func _draw_paint(ci: CanvasItem, info: Rect2) -> void:
	UiKit.board(ci, info)
	var inner := info.grow_individual(-7, -7, -7, -20)
	var ids := Paints.ids()
	var cols := GarageMenu.PAINT_COLS
	var lines := ceilf(ids.size() / float(cols))
	var gap := 3.0
	var cell := Vector2(
		floorf((inner.size.x - gap * (cols - 1)) / cols),
		floorf((inner.size.y - gap * (lines - 1)) / lines)
	)
	for i in ids.size():
		var at := Vector2(i % cols, i / cols) * (cell + Vector2(gap, gap))
		var rect := Rect2(inner.position + at, cell)
		_color_rects.append(rect)
		var used := ids[i] == Dealer.paint_of(menu.career)
		_swatch(ci, rect, ids[i], menu.picking and i == menu.color, used)
	var name_at := Vector2(info.get_center().x, info.end.y - 8)
	UiKit.label(ci, name_at, Paints.name_of(menu.paint_id()), 8, UiKit.ICE, 0)


## Uma cor da cartela, com brilho em cima, sombra embaixo e ✓ na atual.
func _swatch(ci: CanvasItem, rect: Rect2, paint: String, selected: bool, used: bool) -> void:
	var body := Paints.color_of(paint, menu.career.car_id)
	var edge := UiKit.YELLOW if fmod(_time, 0.5) < 0.35 else UiKit.ICE
	if selected:
		ci.draw_rect(rect.grow(2), edge)
	ci.draw_rect(rect, body)
	ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 3)), body.lerp(Color.WHITE, 0.3))
	ci.draw_rect(
		Rect2(rect.position.x, rect.end.y - 3, rect.size.x, 3), body * Color(0.7, 0.7, 0.7)
	)
	if used:
		var mark := Vector2(rect.get_center().x, rect.position.y + 10)
		PixelFont.draw_outlined(ci, mark, "✓", 8, UiKit.ICE, 0)


## Ilustração da peça [param id] no nível [param level], centrada.
func _part(ci: CanvasItem, id: String, level: int, center: Vector2, scale: int) -> void:
	if _parts_meta.is_empty():
		_parts_meta = JSON.parse_string(FileAccess.get_file_as_string(PARTS_META))
	var rows: Dictionary = _parts_meta.get("rows", {})
	if not rows.has(id):
		UiKit.icon(ci, id, center - Vector2(12, 12) * scale, scale)
		return
	var frame := Vector2(_parts_meta.frame[0], _parts_meta.frame[1])
	var col := mini(level, int(_parts_meta.levels) - 1)
	var src := Rect2(Vector2(col, int(rows[id])) * frame, frame)
	var dest := Rect2((center - frame * scale / 2.0).round(), frame * scale)
	ci.draw_texture_rect_region(UiKit.texture(PARTS_PATH), dest, src)
