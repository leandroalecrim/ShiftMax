class_name CarPicker
extends RefCounted
## Escolha de carro e câmbio de um jogador, usada pelo menu principal e pelo
## campeonato, e concessionária. Tudo se passa no salão de [Showroom]: o carro
## escolhido gira no palco, o anterior e o próximo esperam junto à vitrine e o
## vendedor apresenta cada um. Esquerda/direita troca o carro (ou o câmbio na
## segunda linha), cima/baixo troca a linha, confirmar avança e cancelar volta.
## Fora da concessionária, carros que não estão em [member owned] aparecem
## escuros, com cadeado, e não podem ser escolhidos (só comprados na
## concessionária do campeonato).

const ACCENT := Color("ff8052")  # vermelho-alaranjado claro, usado na entrega do carro
const TURN_TIME := 9.0  ## Segundos por volta do palco.
const START_TURN := 0.42  ## Fração da volta ao chegar: a dianteira, meio de lado.
const SPIN_TIME := 0.35  ## O palco traz o carro novo num giro rápido.
const SPIN := 0.3  ## Tamanho desse giro, em voltas.
const TALK_TIME := 2.4  ## Quanto o vendedor fala de cada carro.
const DENIED_TIME := 2.5
const STATS := [["Velocidade", "top"], ["Aceleração", "accel"], ["Aderência", "grip"]]

var player := 1
var car_index := 0
var manual := false
var row := 0  ## 0 = carro, 1 = câmbio.
var alt_color := false  ## Jogador 2 com o mesmo carro do 1 usa a cor alternativa.
## Carros liberados; vazio = todos.
var owned: Array[String] = []
## Vitrine da concessionária: sem linha de câmbio; confirmar compra ou troca.
var dealer := false
var dealer_money := 0  ## Saldo mostrado na concessionária.
var dealer_current := ""  ## Carro em uso na carreira.
var body_colors := {}  ## {id do carro: Color} dos carros pintados na oficina.
var parts := {}  ## {id do carro: texto com as peças já compradas} dos que são da carreira.
var _time := 0.0
var _shown := 0.0  ## Tempo desde que o carro atual entrou no palco.
var _spin_dir := 1  ## Lado do giro na troca de carro.
var _denied := 0.0  ## Tempo restante do aviso de carro bloqueado.


func _init(p_player := 1, car_id := Cars.DEFAULT_ID, p_manual := false) -> void:
	player = p_player
	car_index = maxi(0, Cars.ids().find(car_id))
	manual = p_manual


func car_id() -> String:
	return Cars.ids()[car_index]


func is_unlocked(id := "") -> bool:
	return owned.is_empty() or (id if id != "" else car_id()) in owned


## Devolve "done", "back" ou "" (continua escolhendo). Fora da
## concessionária, confirmar um carro bloqueado só mostra o aviso.
func handle(event: InputEvent) -> String:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_start"):
		if dealer or is_unlocked():
			return "done"
		deny()
		return ""
	if event.is_action_pressed("ui_cancel"):
		return "back"
	if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		if not dealer:
			row = 1 - row
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		var dir := -1 if event.is_action_pressed("ui_left") else 1
		if row == 0:
			show_car(car_index + dir, dir)
		else:
			manual = not manual
	return ""


## Põe outro carro no palco, que chega girando para o lado [param dir].
func show_car(index: int, dir := 1) -> void:
	car_index = wrapi(index, 0, Cars.ids().size())
	_spin_dir = dir
	_shown = 0.0
	_denied = 0.0


## Quadro da volta do carro no palco.
func car_frame() -> int:
	var frames := int(NewCarCutscene.meta().frames)
	return posmod(floori(_turn() * frames), frames)


func _turn() -> float:
	var left := 1.0 - clampf(_shown / SPIN_TIME, 0.0, 1.0)
	return START_TURN + _shown / TURN_TIME - _spin_dir * SPIN * left * left


## O que o vendedor diz: a descrição do carro ou por que não dá para levá-lo.
func pitch() -> String:
	if _denied <= 0.0:
		return Lang.t(String(Cars.get_car(car_id()).description))
	if dealer:
		var missing := Cars.price_of(car_id()) - dealer_money
		return Lang.t("Saldo insuficiente: faltam %s") % money(missing)
	return Lang.t("Compre este carro na concessionária do campeonato")


## Mostra o aviso de carro bloqueado (ex.: compra sem dinheiro).
func deny() -> void:
	_denied = DENIED_TIME


func tick(delta: float) -> void:
	_time += delta
	_shown += delta
	_denied = maxf(0.0, _denied - delta)


func draw(ci: CanvasItem, size: Vector2, title: String) -> void:
	var cx := floorf(size.x / 2.0)
	_draw_parked(ci, size)
	var center := Vector2(cx, Showroom.STAGE_Y)
	Showroom.stage(ci, center, _turn() * TAU)
	var locked := not dealer and not is_unlocked()
	var dark := 0.6 if locked else 0.0
	var color := _color(car_index)
	var deep := Showroom.STAGE.y - 2.0
	Showroom.turning_car(ci, center, car_id(), car_frame(), color, false, dark, deep)
	if locked:
		_draw_lock(ci, center - Vector2(0, 28))
	_draw_seller(ci, size)
	if dealer:
		MenuBackdrop.title(ci, title)
		UiKit.money_sign(ci, size.x - 9, 7, money(dealer_money))
	else:
		UiKit.plate(ci, Vector2(cx, 12), title, 8)
	var plate := UiKit.plate(ci, Vector2(cx, 41), String(Cars.get_car(car_id()).name).to_upper())
	if row == 0:
		var pulse := 1.0 if fmod(_time, 0.6) < 0.3 else 0.0
		var y := plate.get_center().y
		var left := Vector2(plate.position.x - 15 - pulse, y)
		UiKit.plate(ci, left, "<", 8, UiKit.Sign.YELLOW)
		UiKit.plate(ci, Vector2(plate.end.x + 16 + pulse, y), ">", 8, UiKit.Sign.YELLOW)
	_draw_sheet(ci, Rect2(cx - 150, 158, 300, 37))
	_draw_button(ci, Rect2(cx - 70, 198, 140, 13))
	var hint := "←→ troca   ENTER confirma   ESC volta"
	if not dealer:
		hint = "←→ troca   ↑↓ linha   START confirma"
	UiKit.hint(ci, Vector2(cx, size.y - 3), hint)


func _color(index: int) -> Color:
	var id: String = Cars.ids()[index]
	return body_colors.get(id, Cars.color_of(id, alt_color and index == car_index))


## O carro anterior e o próximo, junto à vitrine, com o preço no teto se
## ainda não são do jogador.
func _draw_parked(ci: CanvasItem, size: Vector2) -> void:
	var reach := minf(size.x / 2.0 - 44.0, 152.0)
	for side: int in [-1, 1]:
		var index := wrapi(car_index + side, 0, Cars.ids().size())
		var id: String = Cars.ids()[index]
		var pos := Vector2(floorf(size.x / 2.0) + side * reach, Showroom.PARKED_Y)
		var tag := "" if is_unlocked(id) else money(Cars.price_of(id))
		Showroom.parked_car(ci, pos, id, _color(index), side, tag)


func _draw_seller(ci: CanvasItem, size: Vector2) -> void:
	var feet := Vector2(floorf(size.x / 2.0) + minf(size.x / 2.0 - 20.0, 150.0), Showroom.SELLER_Y)
	var pose := 0
	if _shown < TALK_TIME or _denied > 0.0:
		pose = [2, 0, 1, 2, 1, 0][floori(_time * 7.0) % 6]
	Showroom.seller(ci, feet, pose)
	var color := UiKit.INK if _denied <= 0.0 else Color("b3261e")
	Showroom.speech(ci, Vector2(size.x / 2.0, 150), pitch(), feet.x - 6, color)


## Ficha técnica: o desempenho, em barras tracejadas como as faixas da
## pista, e a etiqueta de preço.
func _draw_sheet(ci: CanvasItem, rect: Rect2) -> void:
	UiKit.board(ci, rect)
	var car := Cars.get_car(car_id())
	for i in STATS.size():
		var y := rect.position.y + 12 + i * 10
		UiKit.label(
			ci, Vector2(rect.position.x + 9, y), Lang.t(STATS[i][0]).to_upper(), 8, UiKit.ICE
		)
		# 0,8 a 1,2 vira 0 a 100%.
		var fill := clampf((float(car.get(STATS[i][1], 1.0)) - 0.8) / 0.4, 0.05, 1.0)
		var cells := 13
		for k in cells:
			var on := k < roundi(fill * cells)
			var cell := Rect2(rect.position.x + 86 + k * 8, y - 5, 6, 3)
			ci.draw_rect(cell, UiKit.YELLOW if on else UiKit.GREEN_DARK)
	var tag := Rect2(rect.end.x - 97, rect.position.y + 6, 91, 25)
	if is_unlocked():
		UiKit.board(ci, tag, UiKit.Sign.BLUE)
		var lift := 2 if parts.has(car_id()) else -4
		UiKit.label(ci, tag.get_center() - Vector2(0, lift), "SEU CARRO", 8, UiKit.ICE, 0)
		if parts.has(car_id()):
			UiKit.label(ci, tag.get_center() + Vector2(0, 9), parts[car_id()], 8, UiKit.ICE, 0)
		return
	UiKit.board(ci, tag, UiKit.Sign.YELLOW)
	var price := money(Cars.price_of(car_id()))
	UiKit.label(ci, tag.get_center() + Vector2(0, 5), price, 16, UiKit.INK, 0)


## Concessionária: comprar, usar ou "em uso". Nas outras telas, o câmbio.
func _draw_button(ci: CanvasItem, rect: Rect2) -> void:
	if not dealer:
		var gear := "MANUAL" if manual else "AUTOMÁTICO"
		UiKit.bar(ci, rect, Lang.t("CÂMBIO: %s") % Lang.t(gear), row == 1)
		return
	var label := "COMPRAR"
	if car_id() == dealer_current:
		label = "EM USO"
	elif is_unlocked():
		label = "USAR ESTE CARRO"
	UiKit.bar(ci, rect, label, true, car_id() != dealer_current)


## Cadeado sobre o carro bloqueado.
func _draw_lock(ci: CanvasItem, c: Vector2) -> void:
	var body := Rect2(c.x - 9, c.y - 4, 18, 14)
	# Alça do cadeado.
	ci.draw_rect(Rect2(c.x - 7, c.y - 13, 14, 10), UiKit.INK)
	ci.draw_rect(Rect2(c.x - 5, c.y - 11, 10, 8), Color("8d96a6"))
	ci.draw_rect(Rect2(c.x - 3, c.y - 9, 6, 6), UiKit.INK)
	ci.draw_rect(body.grow(1), UiKit.INK)
	ci.draw_rect(body, Color("d9a633"))
	ci.draw_rect(Rect2(body.position.x, body.position.y, body.size.x, 2), Color("f5d36b"))
	ci.draw_rect(Rect2(c.x - 1, c.y + 1, 2, 5), UiKit.INK)


## Dinheiro no formato do jogo ($12.000; em inglês, $12,000).
static func money(value: int) -> String:
	var digits := str(absi(value))
	var out := ""
	while digits.length() > 3:
		out = Lang.thousands() + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return ("-$" if value < 0 else "$") + digits + out
