class_name GarageView
extends RefCounted
## Desenho da oficina do campeonato; a navegação fica no [GarageMenu]. À
## esquerda, a lista com tudo o que dá para fazer, com o nível e o preço de
## cada peça; à direita, o quadro de destaque com a peça da linha escolhida
## (já no próximo nível), o que ela melhora e o carro do jogador visto de
## lado; embaixo dele, o botão com o que confirmar faz. O mouse escolhe a
## linha ou a cor com um clique e compra só no botão.

const PARTS_PATH := "res://assets/ui/parts.png"  ## tools/art/make_parts.py
const PARTS_META := "res://data/part_sprites.json"
const SIDE_PATH := "res://assets/sprites/car_side.png"  ## tools/art/make_car_sides.py
const SIDE_FRAME := Vector2(300, 92)
const SIDE_ANCHOR := Vector2(215, 80)  ## Eixo traseiro no chão, dentro do quadro.

const ROYAL := Color("2f58d8")
const NAVY := Color("152b80")
const EDGE := Color("e6f0f7")
const TITLE_EDGE := Color("9cc8ff")
const RED := Color("d8322a")
const RIVET := Color("1a1c24")
const FLOOR := Color("2b2f37")
const PRICE := UiKit.ICE
const GOOD := UiKit.GOOD
const BAD := UiKit.BAD
const DIM := UiKit.DIM

const LIST := Rect2(9, 36, 144, 17)  ## Primeira linha da lista.
const ROW_STEP := 19.0
const PIPS_X := 76.0  ## Onde começam os quadradinhos de nível na linha.
const DENIED_TIME := 0.6  ## Segundos do botão em vermelho.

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
			return "%d cargas" % int(value)
		"body":
			return "-%d%%" % roundi(value * 100.0) if value > 0.0 else "0%"
	var gain := roundi((value - 1.0) * 100.0)
	return "+%d%%" % gain if gain > 0 else "0%"


# --- Desenho ---------------------------------------------------------------


func draw(ci: CanvasItem, size: Vector2) -> void:
	var left := LIST.end.x + 9
	var stage := Rect2(left, LIST.position.y - 1, size.x - 9 - left, 146)
	_draw_stage(ci, stage)
	_draw_list(ci)
	var big := Rect2(stage.position.x + 10, stage.position.y + 8, 84, 66)
	var side := Rect2(big.end.x + 9, big.position.y, stage.end.x - big.end.x - 16, big.size.y)
	_color_rects.clear()
	match menu.row_id():
		GarageMenu.REPAIR:
			_draw_repair(ci, big, side)
		GarageMenu.PAINT:
			_draw_paint(ci, big, side)
		GarageMenu.BACK:
			pass
		_:
			_draw_part(ci, big, side)
	_draw_action(ci, stage)
	_draw_title(ci)
	var money := CarPicker.money(menu.career.money)
	UiKit.bold_outlined(ci, Vector2(size.x - 10, 23), money, 16, PRICE, 1)
	var label_x := size.x - 18 - UiKit.text_width(money, 16)
	PixelFont.draw_outlined(ci, Vector2(label_x, 22), "DINHEIRO", 8, DIM, 1)
	var hint := "↑↓ escolhe   ENTER confirma   ESC volta aos boxes"
	if TouchControls.shown:
		hint = "Toque na opção e depois no botão"
	elif menu.picking:
		hint = "←→↑↓ escolhe a cor   ENTER pinta   ESC volta à lista"
	PixelFont.draw_outlined(ci, Vector2(size.x / 2, size.y - 5), hint, 8, DIM, 0)


## Faixa do título: azul em duas metades, borda clara, rebites nos cantos.
func _draw_title(ci: CanvasItem) -> void:
	var rect := Rect2(LIST.position.x, 7, 110, 22)
	_frame(ci, rect, TITLE_EDGE, 1)
	_rivets(ci, rect, 3)
	var at := Vector2(rect.get_center().x, rect.position.y + 16)
	UiKit.bold_outlined(ci, at, "OFICINA", 16, PRICE, 0)


func _draw_list(ci: CanvasItem) -> void:
	_row_rects.clear()
	for i in menu.rows.size():
		var rect := Rect2(LIST.position + Vector2(0, i * ROW_STEP), LIST.size)
		_row_rects.append(rect)
		if i != menu.row:
			_draw_row(ci, rect, menu.rows[i], false)
	# Por último, para a borda não ficar embaixo da linha vizinha.
	_draw_row(ci, _row_rects[menu.row], menu.row_id(), true)


## Linha da lista: nome, níveis (ou dano, ou cor) e preço da próxima compra.
func _draw_row(ci: CanvasItem, rect: Rect2, id: String, selected: bool) -> void:
	var edge := UiKit.BAR_EDGE
	if selected:
		# Na cartela de cores a linha continua marcada, mas sem piscar.
		var lit := menu.picking or fmod(_time, 0.6) < 0.4
		edge = UiKit.ACCENT if lit else EDGE
		_frame(ci, rect, edge, 1)
	else:
		ci.draw_rect(rect.grow(2), UiKit.INK)
		ci.draw_rect(rect.grow(1), edge)
		ci.draw_rect(rect, UiKit.BAR_BOTTOM)
	var base := rect.position.y + 12
	var name_at := Vector2(rect.position.x + 6, base)
	PixelFont.draw_outlined(ci, name_at, menu.row_name(id), 8, PRICE)
	var mark := Vector2(rect.position.x + PIPS_X, rect.position.y + 6)
	var right := Vector2(rect.end.x - 5, base)
	var career := menu.career
	if id == GarageMenu.PAINT:
		var body := Paints.color_of(menu.paint_id(), career.car_id)
		ci.draw_rect(Rect2(right.x - 17, rect.position.y + 4, 17, 9), UiKit.INK)
		ci.draw_rect(Rect2(right.x - 16, rect.position.y + 5, 15, 7), body)
		return
	if id == GarageMenu.BACK:
		return
	if menu.is_part(id):
		_draw_pips(ci, mark, id)
	else:
		var damage := "%d%%" % roundi(career.damage * 100)
		PixelFont.draw_outlined(ci, Vector2(mark.x, base), damage, 8, _damage_color())
	var price := menu.price(id)
	var label := "✓" if price < 0 else CarPicker.money(price)
	var color := GOOD if price < 0 else (PRICE if price <= career.money else BAD)
	PixelFont.draw_outlined(ci, right, label, 8, color, 1)


## Um quadradinho por nível à venda; os comprados ficam verdes.
func _draw_pips(ci: CanvasItem, at: Vector2, id: String) -> void:
	for k in menu.catalog.max_level(id):
		var pip := Rect2(at + Vector2(k * 7, 0), Vector2(5, 5))
		ci.draw_rect(pip.grow(1), UiKit.INK)
		ci.draw_rect(pip, GOOD if k < menu.career.upgrade_level(id) else UiKit.BAR_EDGE)


## Fundo: área com borda vermelha fina, piso com linhas e o carro de lado,
## com a frente atrás da lista quando a tela é estreita.
func _draw_stage(ci: CanvasItem, stage: Rect2) -> void:
	ci.draw_rect(stage, RED, false, 1.0)
	var floor_y := stage.end.y - 18
	for i in 5:
		var y := floor_y + i * 4
		if y < stage.end.y - 1:
			ci.draw_rect(Rect2(stage.position.x + 1, y, stage.size.x - 2, 1), FLOOR)
	var car_id := menu.career.car_id
	var at := Vector2(stage.end.x - SIDE_FRAME.x + 26, floor_y + 12 - SIDE_ANCHOR.y).round()
	var cut := maxf(0.0, stage.position.x + 1 - at.x)
	var over := maxf(0.0, at.x + SIDE_FRAME.x - stage.end.x + 1)
	var part := Vector2(SIDE_FRAME.x - cut - over, SIDE_FRAME.y)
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
	var width := minf(stage.size.x - 20, 180.0)
	_action_rect = Rect2(
		Vector2(stage.get_center().x - width / 2.0, stage.end.y + 6).round(), Vector2(width, 18)
	)
	UiKit.bar(ci, _action_rect, "", action[1], _time, action[1])
	var color := PRICE if action[1] else DIM
	if _denied > 0.0:
		color = BAD
	var at := Vector2(_action_rect.get_center().x, _action_rect.position.y + 14)
	UiKit.bold_outlined(ci, at, action[0], 16, color, 0)


func _draw_part(ci: CanvasItem, big: Rect2, side: Rect2) -> void:
	var id := menu.row_id()
	var level := menu.career.upgrade_level(id)
	var next := mini(level + 1, menu.catalog.max_level(id))
	_highlight(ci, big)
	_part(ci, id, next, big.get_center(), 2)
	var levels := str(level) if next == level else "%d→%d" % [level, next]
	_draw_stat(ci, side, "NÍVEL", levels, GOOD if next == level else PRICE)
	var gain := effect(menu.catalog, id, level)
	if next != level:
		gain += " → " + effect(menu.catalog, id, next)
	_draw_hint(ci, big, gain)


## Pintura: o carro visto de trás no destaque, girando com a cor escolhida, e
## a cartela de cores ao lado. O carro de lado, ao fundo, também muda.
func _draw_paint(ci: CanvasItem, big: Rect2, side: Rect2) -> void:
	_highlight(ci, big)
	var car_id := menu.career.car_id
	CarSprite.draw(
		ci,
		big.get_center().x,
		big.end.y - 16,
		0.9,
		Paints.color_of(menu.paint_id(), car_id),
		sin(_time * 0.8) * 0.9,
		false,
		-1.0,
		Cars.model_of(car_id)
	)
	var ids := Paints.ids()
	var cols := GarageMenu.PAINT_COLS
	var lines := ceilf(ids.size() / float(cols))
	var gap := 4.0
	var cell := Vector2(
		minf(floorf((side.size.x - gap * (cols - 1)) / cols), 24.0),
		floorf((side.size.y - gap * (lines - 1)) / lines)
	)
	for i in ids.size():
		var at := Vector2(i % cols, i / cols) * (cell + Vector2(gap, gap))
		var rect := Rect2(side.position + at, cell)
		_color_rects.append(rect)
		var used := ids[i] == Dealer.paint_of(menu.career)
		_swatch(ci, rect, ids[i], menu.picking and i == menu.color, used)
	_draw_hint(ci, big, Paints.name_of(menu.paint_id()), PRICE)


## Uma cor da cartela, com brilho em cima, sombra embaixo e ✓ na atual.
func _swatch(ci: CanvasItem, rect: Rect2, paint: String, selected: bool, used: bool) -> void:
	var body := Paints.color_of(paint, menu.career.car_id)
	var edge := UiKit.ACCENT if selected and fmod(_time, 0.5) < 0.35 else EDGE
	if selected:
		ci.draw_rect(rect.grow(2), edge)
	ci.draw_rect(rect, body)
	ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 3)), body.lerp(Color.WHITE, 0.3))
	ci.draw_rect(
		Rect2(rect.position.x, rect.end.y - 3, rect.size.x, 3), body * Color(0.7, 0.7, 0.7)
	)
	if used:
		var mark := Vector2(rect.get_center().x, rect.position.y + 11)
		PixelFont.draw_outlined(ci, mark, "✓", 8, GOOD, 0)


func _draw_repair(ci: CanvasItem, big: Rect2, side: Rect2) -> void:
	_highlight(ci, big)
	UiKit.icon(ci, "repair", big.get_center() - Vector2(24, 24), 2)
	var damage := menu.career.damage
	_draw_stat(ci, side, "DANO", "%d%%" % roundi(damage * 100), _damage_color())
	_draw_hint(ci, big, "")


## Dado grande ao lado do destaque.
func _draw_stat(ci: CanvasItem, side: Rect2, title: String, value: String, color: Color) -> void:
	PixelFont.draw_outlined(ci, side.position + Vector2(0, 24), title, 8, PRICE)
	UiKit.bold_outlined(ci, side.position + Vector2(0, 42), value, 16, color)


## Para que serve a linha escolhida e, embaixo, quanto ela muda.
func _draw_hint(ci: CanvasItem, big: Rect2, value: String, color := GOOD) -> void:
	var at := Vector2(big.position.x - 3, big.end.y + 14)
	PixelFont.draw_outlined(ci, at, String(HINTS.get(menu.row_id(), "")), 8, PRICE)
	PixelFont.draw_outlined(ci, at + Vector2(0, 11), value, 8, color)


func _damage_color() -> Color:
	var damage := menu.career.damage
	return GOOD if damage < 0.05 else (UiKit.ACCENT if damage < 0.5 else BAD)


## Quadro de destaque, com borda vermelha e rebites.
func _highlight(ci: CanvasItem, rect: Rect2) -> void:
	_frame(ci, rect, RED, 3)
	_rivets(ci, rect, 4)


## Quadro azul (metade de cima royal, de baixo marinho) com borda e contorno.
func _frame(ci: CanvasItem, rect: Rect2, edge: Color, thickness: int) -> void:
	ci.draw_rect(rect.grow(thickness + 1), UiKit.INK)
	ci.draw_rect(rect.grow(thickness), edge)
	ci.draw_rect(rect, NAVY)
	ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x, floorf(rect.size.y / 2.0))), ROYAL)


## Rebites escuros com ponto vermelho perto dos quatro cantos.
func _rivets(ci: CanvasItem, rect: Rect2, inset: float) -> void:
	for corner: Vector2 in [
		rect.position + Vector2(inset, inset),
		Vector2(rect.end.x - inset - 3, rect.position.y + inset),
		Vector2(rect.position.x + inset, rect.end.y - inset - 3),
		rect.end - Vector2(inset + 3, inset + 3)
	]:
		ci.draw_rect(Rect2(corner, Vector2(3, 3)), RIVET)
		ci.draw_rect(Rect2(corner + Vector2(1, 1), Vector2(1, 1)), RED)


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
