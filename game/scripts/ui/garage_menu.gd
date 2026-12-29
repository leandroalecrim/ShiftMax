class_name GarageMenu
extends RefCounted
## Navegação e compras da oficina, sem desenho (quem desenha é a
## [GarageView]). Uma lista só, com tudo à vista: reparo, peças, pintura e
## voltar. Cima/baixo escolhe a linha e confirmar já conserta ou compra o
## próximo nível. Só a pintura tem um segundo passo, a cartela de cores:
## confirmar ou direita entra nela; cancelar, ou esquerda na primeira coluna,
## volta à lista.

## O que aconteceu num comando; a tela toca o som e salva.
enum Result { NONE, BACK, DONE, DENIED }

const REPAIR := "repair"
const PAINT := "paint"
const BACK := "back"
const PAINT_COLS := 4  ## Colunas da cartela de cores.

var catalog: Upgrades
var career: CareerState
var championship: Championship
var rows: Array[String] = []  ## Ids das linhas, de cima para baixo.
var row := 0
var picking := false  ## Escolhendo a cor na cartela.
var color := 0  ## Cor sob o cursor na cartela.


func _init(p_catalog: Upgrades, p_career: CareerState, p_championship: Championship) -> void:
	catalog = p_catalog
	career = p_career
	championship = p_championship
	rows.append(REPAIR)
	rows.append_array(catalog.ids())
	rows.append(PAINT)
	rows.append(BACK)


func row_id() -> String:
	return rows[row]


func is_part(id := row_id()) -> bool:
	return not id in [REPAIR, PAINT, BACK]


## Nome da linha [param id], como aparece na lista.
func row_name(id: String) -> String:
	match id:
		REPAIR:
			return "REPARO"
		PAINT:
			return "PINTURA"
		BACK:
			return "VOLTAR"
	return Lang.t(String(catalog.category(id).name)).replace(" de ", " ").to_upper()


## Preço da próxima compra da linha [param id]; -1 se não há o que comprar.
func price(id := row_id()) -> int:
	match id:
		REPAIR:
			var cost := career.repair_cost(championship)
			return cost if cost > 0 else -1
		PAINT:
			return Paints.price_of(paint_id()) if picking else -1
		BACK:
			return -1
	return catalog.next_price(id, career.upgrade_level(id))


## Pintura mostrada no carro: a cor sob o cursor ou, fora da cartela, a atual.
func paint_id() -> String:
	return Paints.ids()[color] if picking else Dealer.paint_of(career)


## O que confirmar faz agora: [texto, dá para fazer].
func action() -> Array:
	var id := row_id()
	if id == BACK:
		return ["VOLTAR", true]
	if id == PAINT and not picking:
		return ["ESCOLHER COR", true]
	var cost := price()
	if cost < 0 or (id == PAINT and paint_id() == Dealer.paint_of(career)):
		return [{REPAIR: "TUDO EM ORDEM", PAINT: "COR EM USO"}.get(id, "NO MÁXIMO"), false]
	# Sem dinheiro para tudo, o reparo conserta o que der.
	if id == REPAIR and career.money > 0:
		cost = mini(cost, career.money)
	if cost > career.money:
		return [Lang.t("FALTAM %s") % CarPicker.money(cost - career.money), false]
	var verb: String = {REPAIR: "REPARAR", PAINT: "PINTAR"}.get(id, "COMPRAR")
	return ["%s %s" % [Lang.t(verb), CarPicker.money(cost) if cost > 0 else Lang.t("GRÁTIS")], true]


## Trata teclado, controle e botões de toque. [param dir] é a direção de WASD.
func handle(event: InputEvent, dir := Vector2i.ZERO) -> Result:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_start"):
		return confirm()
	if event.is_action_pressed("ui_cancel"):
		return cancel()
	if event.is_action_pressed("ui_up"):
		dir = Vector2i.UP
	elif event.is_action_pressed("ui_down"):
		dir = Vector2i.DOWN
	elif event.is_action_pressed("ui_left"):
		dir = Vector2i.LEFT
	elif event.is_action_pressed("ui_right"):
		dir = Vector2i.RIGHT
	if picking:
		_move_in_colors(dir)
	elif dir.y != 0:
		row = wrapi(row + dir.y, 0, rows.size())
	elif dir == Vector2i.RIGHT and row_id() == PAINT:
		open_colors()
	return Result.NONE


func confirm() -> Result:
	if row_id() == BACK:
		return Result.BACK
	if row_id() == PAINT and not picking:
		open_colors()
		return Result.NONE
	var done := false
	match row_id():
		REPAIR:
			done = career.repair(championship) > 0
		PAINT:
			done = Dealer.paint_car(career, paint_id())
		_:
			done = career.buy_upgrade(catalog, row_id())
	return Result.DONE if done else Result.DENIED


func cancel() -> Result:
	if not picking:
		return Result.BACK
	picking = false
	return Result.NONE


## Vai direto para a linha [param index] (mouse), saindo da cartela.
func select(index: int) -> void:
	picking = false
	row = clampi(index, 0, rows.size() - 1)


## Entra na cartela, com o cursor na pintura atual.
func open_colors() -> void:
	row = rows.find(PAINT)
	picking = true
	color = maxi(0, Paints.ids().find(Dealer.paint_of(career)))


func _move_in_colors(dir: Vector2i) -> void:
	var col := color % PAINT_COLS
	if dir == Vector2i.LEFT and col == 0:
		picking = false
		return
	if dir == Vector2i.RIGHT and col == PAINT_COLS - 1:
		return
	var next := color + dir.x + dir.y * PAINT_COLS
	if next >= 0 and next < Paints.ids().size():
		color = next
