class_name GarageView
extends RefCounted
## Oficina do campeonato: uma página por peça (motor, câmbio, pneus...), uma
## de pintura e uma de reparo. No alto à esquerda, a faixa com o nome da peça; à esquerda,
## o quadro de destaque com a peça escolhida em tamanho grande; à direita, a
## grade 2x2 com os níveis (o de fábrica sem preço) e, ao fundo, o carro do
## jogador visto de lado. O saldo fica no canto inferior esquerdo.
##
## Na faixa do título, esquerda/direita troca a página e baixo/confirmar
## entra na grade; na grade, as setas andam entre os níveis, confirmar compra
## e cancelar (ou cima na linha de cima) volta para a faixa. Na pintura, a
## grade é a cartela de cores e o carro já aparece com a cor sob o cursor.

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
const RED_DARK := Color("7a1414")
const RIVET := Color("1a1c24")
const FLOOR := Color("2b2f37")
const PRICE := UiKit.ICE
const GOOD := UiKit.GOOD
const BAD := UiKit.BAD
const DIM := UiKit.DIM
const PAINT_COLS := 4  ## Colunas da cartela de cores.
const TITLE := -1  ## Cursor na faixa do título.

const HINTS := {
	"engine": "Mais velocidade e aceleração",
	"gearbox": "Aceleração mais forte",
	"dry_tires": "Mais aderência no seco",
	"wet_tires": "Mais aderência na chuva",
	"nitro": "Mais cargas de nitro",
	"body": "Menos dano nas batidas",
	"paint": "Só muda a aparência do carro",
	"repair": "Dano reduz a velocidade",
}

var catalog: Upgrades
var career: CareerState
var championship: Championship
var page := 0  ## Índice da categoria; depois delas, a pintura e o reparo.
var cursor := TITLE  ## TITLE, nível (0..3) na grade ou cor na cartela.
var message := ""  ## Aviso temporário (sem dinheiro, nível bloqueado...).
var _message_time := 0.0
var _time := 0.0
var _parts_meta := {}


func _init(p_catalog: Upgrades, p_career: CareerState, p_championship: Championship) -> void:
	catalog = p_catalog
	career = p_career
	championship = p_championship


func pages() -> int:
	return catalog.categories.size() + 2


func is_paint() -> bool:
	return page == catalog.categories.size()


func is_repair() -> bool:
	return page > catalog.categories.size()


func category() -> Dictionary:
	return {} if is_paint() or is_repair() else catalog.categories[page]


## Id da página, usado nas dicas ("engine", "paint", "repair"...).
func page_id() -> String:
	if is_repair():
		return "repair"
	return "paint" if is_paint() else String(category().id)


## Pintura mostrada: a cor sob o cursor ou, fora da cartela, a atual.
func paint_id() -> String:
	return Paints.ids()[cursor] if is_paint() and cursor != TITLE else Dealer.paint_of(career)


## Quantos quadros da grade são escolhíveis nesta página.
func cell_count() -> int:
	if is_paint():
		return Paints.ids().size()
	return 1 if is_repair() else catalog.max_level(String(category().id)) + 1


## Pinta o carro com a cor sob o cursor; se não der, avisa por quê.
func apply_paint() -> bool:
	if paint_id() == Dealer.paint_of(career):
		say("JÁ PINTADO")
		return false
	if not Dealer.paint_car(career, paint_id()):
		say("SEM DINHEIRO")
		return false
	return true


func tick(delta: float) -> void:
	_time += delta
	_message_time = maxf(0.0, _message_time - delta)


func say(text: String) -> void:
	message = text
	_message_time = 1.6


## Devolve "back" (sair da oficina), "buy" (comprar o nível [member cursor]),
## "paint" (pintar com [method paint_id]), "repair" ou "".
func handle(event: InputEvent) -> String:
	var accept := event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_start")
	if cursor == TITLE:
		if event.is_action_pressed("ui_cancel"):
			return "back"
		if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
			var dir := -1 if event.is_action_pressed("ui_left") else 1
			page = wrapi(page + dir, 0, pages())
			_message_time = 0.0
		elif accept or event.is_action_pressed("ui_down"):
			cursor = _default_cell()
		return ""
	if event.is_action_pressed("ui_cancel"):
		cursor = TITLE
	elif accept:
		return page_id() if is_paint() or is_repair() else "buy"
	elif is_repair():
		if event.is_action_pressed("ui_up"):
			cursor = TITLE
	elif is_paint():
		_move_in_paints(event)
	else:
		_move_in_grid(event)
	return ""


## Cartela de cores: linhas de [constant PAINT_COLS].
func _move_in_paints(event: InputEvent) -> void:
	var before := cursor
	var col := cursor % PAINT_COLS
	if event.is_action_pressed("ui_up"):
		cursor = cursor - PAINT_COLS if cursor >= PAINT_COLS else TITLE
	elif event.is_action_pressed("ui_down"):
		if cursor + PAINT_COLS < cell_count():
			cursor += PAINT_COLS
	elif event.is_action_pressed("ui_left") and col > 0:
		cursor -= 1
	elif event.is_action_pressed("ui_right") and col < PAINT_COLS - 1:
		cursor = mini(cursor + 1, cell_count() - 1)
	if cursor != before:
		_message_time = 0.0


## Grade 2x2: 0 1 / 2 3.
func _move_in_grid(event: InputEvent) -> void:
	var col := cursor % 2
	var row := cursor / 2
	if event.is_action_pressed("ui_up"):
		if row == 0:
			cursor = TITLE
			return
		row = 0
	elif event.is_action_pressed("ui_down"):
		row = 1
	elif event.is_action_pressed("ui_left"):
		col = 0
	elif event.is_action_pressed("ui_right"):
		col = 1
	var next := row * 2 + col
	if next < cell_count():
		cursor = next


## Ao entrar na grade: o próximo nível a comprar (ou o último, se completo);
## na cartela, a pintura atual.
func _default_cell() -> int:
	if is_repair():
		return 0
	if is_paint():
		return maxi(0, Paints.ids().find(Dealer.paint_of(career)))
	var level := career.upgrade_level(String(category().id))
	return mini(level + 1, cell_count() - 1)


# --- Desenho ---------------------------------------------------------------


func draw(ci: CanvasItem, size: Vector2) -> void:
	var stage := Rect2(8, 36, size.x - 16, 154)
	_draw_stage(ci, stage)
	var big := Rect2(stage.position.x + 18, stage.position.y + 24, 96, 84)
	if is_repair():
		_draw_repair(ci, stage, big)
	elif is_paint():
		_draw_paint(ci, stage, big)
	else:
		_draw_part_page(ci, stage, big)
	_draw_title(ci, 8, 7)
	var c := career
	PixelFont.draw_outlined(ci, Vector2(10, size.y - 12), "DINHEIRO", 8, PRICE)
	UiKit.bold_outlined(ci, Vector2(64, size.y - 9), CarPicker.money(c.money), 16, PRICE)
	var hint := String(HINTS.get(page_id(), ""))
	if cursor == TITLE:
		hint = "←→ troca a página  ↓ escolhe"
	PixelFont.draw_outlined(ci, Vector2(size.x - 10, 22), hint, 8, DIM, 1)


## Faixa do título: azul em duas metades, borda clara, rebites nos cantos.
func _draw_title(ci: CanvasItem, x: float, y: float) -> void:
	var name := String(category().get("name", "Reparo" if is_repair() else "Pintura")).to_upper()
	var rect := Rect2(x, y, maxf(120.0, UiKit._width(name, 16) + 40.0), 22)
	_frame(ci, rect, TITLE_EDGE, 1)
	_rivets(ci, rect, 3)
	UiKit.bold_outlined(ci, Vector2(rect.get_center().x, rect.position.y + 16), name, 16, PRICE, 0)
	if cursor == TITLE:
		var pulse := 1.0 if fmod(_time, 0.6) < 0.3 else 0.0
		var mid := rect.get_center().y
		UiKit._arrow(ci, Vector2(rect.position.x + 9 - pulse, mid), -1)
		UiKit._arrow(ci, Vector2(rect.end.x - 9 + pulse, mid), 1)


## Fundo: área com borda vermelha fina, piso com linhas e o carro de lado.
func _draw_stage(ci: CanvasItem, stage: Rect2) -> void:
	ci.draw_rect(stage, RED, false, 1.0)
	var floor_y := stage.end.y - 30
	for i in 8:
		var y := floor_y + i * 4
		if y < stage.end.y - 1:
			ci.draw_rect(Rect2(stage.position.x + 1, y, stage.size.x - 2, 1), FLOOR)
	var car_id := career.car_id
	var model := Cars.model_of(car_id)
	var src := Rect2(Vector2(0, model * SIDE_FRAME.y), SIDE_FRAME)
	var at := Vector2(stage.get_center().x - SIDE_FRAME.x / 2.0 + 6, floor_y + 12 - SIDE_ANCHOR.y)
	var body := Paints.color_of(paint_id(), car_id)
	CarSprite.use_material(ci)
	ci.draw_texture_rect_region(
		UiKit.texture(SIDE_PATH),
		Rect2(at.round(), SIDE_FRAME),
		src,
		Color(body.r, body.g, body.b, CarSprite.CAR_ALPHA)
	)


func _draw_part_page(ci: CanvasItem, stage: Rect2, big: Rect2) -> void:
	var c := career
	var cat := catalog
	var id := String(category().id)
	var level := c.upgrade_level(id)
	var shown := level if cursor == TITLE else cursor
	# Quadro de destaque.
	_frame(ci, big, RED, 3)
	_rivets(ci, big, 6)
	_part(ci, id, shown, big.get_center(), 2)
	var status := _status(id, shown, level)
	UiKit.bold_outlined(
		ci, Vector2(big.get_center().x, big.end.y + 18), status[0], 16, status[1], 0
	)
	# Grade 2x2 com os níveis.
	var cell := Vector2(56, 44)
	var gap := Vector2(10, 22)
	var origin := Vector2(stage.end.x - 14 - cell.x * 2 - gap.x, stage.position.y + 10)
	for k in 4:
		var rect := Rect2(
			origin + Vector2((k % 2) * (cell.x + gap.x), (k / 2) * (cell.y + gap.y)), cell
		)
		var exists := k <= cat.max_level(id)
		var selected := k == cursor
		var edge := EDGE
		if selected and fmod(_time, 0.5) < 0.35:
			edge = UiKit.ACCENT
		_frame(ci, rect, edge, 2 if selected else 1)
		if not exists:
			ci.draw_rect(rect, Color(0, 0, 0, 0.55))
			continue
		_part(ci, id, k, rect.get_center(), 1)
		if k > level + 1:
			ci.draw_rect(rect, Color(0, 0, 0, 0.45))
		var price := cat.next_price(id, k - 1) if k > 0 else 0
		var label := CarPicker.money(price)
		var color := PRICE
		if k == level:
			label = "EM USO"
			color = GOOD
		elif k == 0:
			continue
		elif k < level:
			label = "✓"
			color = GOOD
		if k == level + 1 and price > c.money:
			color = BAD
		PixelFont.draw_outlined(
			ci, Vector2(rect.get_center().x, rect.end.y + 11), label, 8, color, 0
		)


## Texto e cor do estado do nível [param k] mostrado no destaque.
func _status(id: String, k: int, level: int) -> Array:
	if _message_time > 0.0:
		return [message, BAD]
	if k == 0:
		return ["DE FÁBRICA", PRICE] if level > 0 else ["EM USO", GOOD]
	if k <= level:
		return ["EM USO" if k == level else "INSTALADO", GOOD]
	var price := catalog.next_price(id, k - 1)
	if k > level + 1:
		return ["NÍVEL %d" % k, DIM]
	return [CarPicker.money(price), PRICE if price <= career.money else BAD]


## Pintura: o carro visto de trás no destaque, girando com a cor escolhida, e
## a cartela de cores à direita. O carro de lado, ao fundo, também muda.
func _draw_paint(ci: CanvasItem, stage: Rect2, big: Rect2) -> void:
	var paint := paint_id()
	var current := Dealer.paint_of(career)
	_frame(ci, big, RED, 3)
	_rivets(ci, big, 6)
	CarSprite.draw(
		ci,
		big.get_center().x,
		big.end.y - 24,
		1.0,
		Paints.color_of(paint, career.car_id),
		sin(_time * 0.8) * 0.9,
		false,
		-1.0,
		Cars.model_of(career.car_id)
	)
	var warning := _message_time > 0.0
	UiKit.bold_outlined(
		ci,
		Vector2(big.get_center().x, big.end.y + 18),
		message if warning else Paints.name_of(paint).to_upper(),
		16,
		BAD if warning else PRICE,
		0
	)
	var cell := Vector2(26, 22)
	var gap := Vector2(7, 7)
	var width := cell.x * PAINT_COLS + gap.x * (PAINT_COLS - 1)
	var origin := Vector2(stage.end.x - 14 - width, stage.position.y + 10)
	var ids := Paints.ids()
	for i in ids.size():
		var at := Vector2(i % PAINT_COLS, i / PAINT_COLS) * (cell + gap)
		_swatch(ci, Rect2(origin + at, cell), ids[i], i == cursor, ids[i] == current)
	var price := Paints.price_of(paint)
	var label := "GRÁTIS" if price == 0 else CarPicker.money(price)
	var color := PRICE if price <= career.money else BAD
	if paint == current:
		label = "EM USO"
		color = GOOD
	var label_y := origin.y + ceilf(ids.size() / float(PAINT_COLS)) * (cell.y + gap.y) + 10
	UiKit.bold_outlined(ci, Vector2(origin.x + width / 2.0, label_y), label, 16, color, 0)


## Uma cor da cartela, com brilho em cima, sombra embaixo e ✓ na atual.
func _swatch(ci: CanvasItem, rect: Rect2, paint: String, selected: bool, used: bool) -> void:
	var body := Paints.color_of(paint, career.car_id)
	var edge := UiKit.ACCENT if selected and fmod(_time, 0.5) < 0.35 else EDGE
	var border := 2 if selected else 1
	ci.draw_rect(rect.grow(border + 1), UiKit.INK)
	ci.draw_rect(rect.grow(border), edge)
	ci.draw_rect(rect, body)
	ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 5)), body.lerp(Color.WHITE, 0.3))
	ci.draw_rect(
		Rect2(rect.position.x, rect.end.y - 5, rect.size.x, 5), body * Color(0.7, 0.7, 0.7)
	)
	if used:
		var mark := Vector2(rect.get_center().x, rect.position.y + 14)
		PixelFont.draw_outlined(ci, mark, "✓", 8, GOOD, 0)


func _draw_repair(ci: CanvasItem, stage: Rect2, big: Rect2) -> void:
	var c := career
	_frame(ci, big, RED, 3)
	_rivets(ci, big, 6)
	UiKit.icon(ci, "repair", big.get_center() - Vector2(36, 36), 3)
	var box := Rect2(stage.end.x - 14 - 122, stage.position.y + 10, 122, 110)
	var edge := EDGE
	if cursor == 0 and fmod(_time, 0.5) < 0.35:
		edge = UiKit.ACCENT
	_frame(ci, box, edge, 2 if cursor == 0 else 1)
	var damage_color := GOOD if c.damage < 0.05 else (UiKit.ACCENT if c.damage < 0.5 else BAD)
	PixelFont.draw_outlined(ci, box.position + Vector2(10, 18), "DANO", 8, PRICE)
	UiKit.bold_outlined(
		ci,
		Vector2(box.end.x - 10, box.position.y + 22),
		"%d%%" % roundi(c.damage * 100),
		16,
		damage_color,
		1
	)
	var bar := Rect2(box.position.x + 10, box.position.y + 34, box.size.x - 20, 10)
	ci.draw_rect(bar.grow(1), UiKit.INK)
	ci.draw_rect(bar, NAVY.darkened(0.5))
	ci.draw_rect(
		Rect2(bar.position, Vector2(ceilf(bar.size.x * c.damage), bar.size.y)), damage_color
	)
	var cost := c.repair_cost(championship)
	var label := "NADA A CONSERTAR" if cost == 0 else "CONSERTAR"
	PixelFont.draw_outlined(
		ci, Vector2(box.get_center().x, box.position.y + 70), label, 8, PRICE, 0
	)
	if cost > 0:
		UiKit.bold_outlined(
			ci,
			Vector2(box.get_center().x, box.position.y + 92),
			CarPicker.money(cost),
			16,
			PRICE if cost <= c.money else BAD,
			0
		)
	if _message_time > 0.0:
		UiKit.bold_outlined(ci, Vector2(big.get_center().x, big.end.y + 18), message, 16, BAD, 0)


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
