class_name GarageMenu
extends RefCounted
## Navegação e compras da oficina, sem desenho (quem desenha é a
## [GarageView]). Uma lista só, com tudo à vista: reparo, pneu da próxima
## corrida, peças, pintura e voltar. Cima/baixo escolhe a linha e confirmar já
## conserta ou compra o próximo nível; no pneu, troca entre seco e chuva, de
## graça (esquerda/direita também). Só a pintura tem um segundo passo, a
## cartela de cores: confirmar ou direita entra nela; cancelar, ou esquerda na
## primeira coluna, volta à lista.

## O que aconteceu num comando; a tela toca o som e salva.
enum Result { NONE, BACK, DONE, DENIED, SWAPPED }

const REPAIR := "repair"
const TIRES := "tires"  ## Pneu montado para a próxima corrida.
const PAINT := "paint"
const BACK := "back"
const PAINT_COLS := 4  ## Colunas da cartela de cores.

var catalog: Upgrades
var career: CareerState
var championship: Championship
var rows: Array[String] = []  ## Ids das linhas, de cima para baixo.
var row := 0
var tires_swapped := false  ## Como em Session: o jogador trocou o pneu automático.
var picking := false  ## Escolhendo a cor na cartela.
var color := 0  ## Cor sob o cursor na cartela.


func _init(p_catalog: Upgrades, p_career: CareerState, p_championship: Championship) -> void:
	catalog = p_catalog
	career = p_career
	championship = p_championship
	rows.append(REPAIR)
	rows.append(TIRES)
	rows.append_array(catalog.ids())
	rows.append(PAINT)
	rows.append(BACK)


func row_id() -> String:
	return rows[row]


func is_part(id := row_id()) -> bool:
	return not id in [REPAIR, TIRES, PAINT, BACK]


## Nome da linha [param id], como aparece na lista.
func row_name(id: String) -> String:
	match id:
		REPAIR:
			return "REPARO"
		TIRES:
			return "PNEUS"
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
		TIRES, BACK:
			return -1
	return catalog.next_price(id, career.upgrade_level(id))


## Clima previsto para a próxima corrida, da campanha ou do desafio de um rival.
func weather() -> String:
	return _venue().weather_for.callv(Challenge.place(career))


## Pneu montado para a próxima corrida (true = chuva).
func rain_tires() -> bool:
	return Weather.is_wet(weather()) != tires_swapped


## Previsão que importa para o pneu, de 0 a 1: a chance de a chuva parar, se a
## largada é no molhado, ou a de chover no meio da corrida.
func change_odds() -> float:
	var theme: Dictionary = _venue().theme_for.callv(Challenge.place(career))
	var race: Dictionary = _venue().race.callv(Challenge.place(career))
	var period := DayTime.for_theme(theme, int(race.get("seed", 0)), weather())
	var odds := SkyChange.odds(theme, weather(), String(period.from))
	if Weather.is_wet(weather()):
		return float(odds.get("open", 0.0)) + float(odds.get("ease", 0.0))
	return float(odds.get("rain", 0.0)) + float(odds.get("squall", 0.0))


## Pintura mostrada no carro: a cor sob o cursor ou, fora da cartela, a atual.
func paint_id() -> String:
	return Paints.ids()[color] if picking else Dealer.paint_of(career)


## O que confirmar faz agora: [texto, dá para fazer].
func action() -> Array:
	var id := row_id()
	if id == BACK:
		return ["VOLTAR", true]
	if id == TIRES:
		return ["MONTAR SECO" if rain_tires() else "MONTAR CHUVA", true]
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
	elif dir.x != 0 and row_id() == TIRES:
		return confirm()
	return Result.NONE


func confirm() -> Result:
	if row_id() == BACK:
		return Result.BACK
	if row_id() == TIRES:
		tires_swapped = not tires_swapped
		return Result.SWAPPED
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


func _venue() -> Championship:
	return Challenge.venue(career, championship)
