class_name CarPicker
extends RefCounted
## Escolha de carro e câmbio de um jogador, usada pelo menu principal e pelo
## campeonato, e vitrine da concessionária. Esquerda/direita troca o carro (ou
## o câmbio na segunda linha), cima/baixo troca a linha, confirmar avança e
## cancelar volta. Carros fora de [member owned] aparecem escuros, com
## cadeado e preço, e não podem ser escolhidos (só comprados na
## concessionária do campeonato).

const ACCENT := Color("ff8052")  # vermelho-alaranjado claro, usado na entrega do carro
const FLOOR_Y := 88.0  ## Onde começa o piso da garagem, no fundo da tela.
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
var _time := 0.0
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
		_denied = 1.5
		return ""
	if event.is_action_pressed("ui_cancel"):
		return "back"
	if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		if not dealer:
			row = 1 - row
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		var dir := -1 if event.is_action_pressed("ui_left") else 1
		if row == 0:
			car_index = wrapi(car_index + dir, 0, Cars.ids().size())
		else:
			manual = not manual
	return ""


## Mostra o aviso de carro bloqueado (ex.: compra sem dinheiro).
func deny() -> void:
	_denied = 1.5


func tick(delta: float) -> void:
	_time += delta
	_denied = maxf(0.0, _denied - delta)


func draw(ci: CanvasItem, size: Vector2, title: String) -> void:
	var car := Cars.get_car(car_id())
	var cx := size.x / 2
	if dealer:
		MenuBackdrop.title(ci, title)
	else:
		UiKit.plate(ci, Vector2(cx, 12), title, 8)
	# O carro na vaga; as rodas giram e ele balança se está liberado.
	MenuBackdrop.parking(ci, cx - 88, cx + 88, FLOOR_Y + 3, 122)
	var unlocked := is_unlocked()
	var bob := roundf(sin(_time * 3.0) * 1.0) if unlocked else 0.0
	if not unlocked:
		Tint.color = Color("0b0c10")
		Tint.amount = 0.72
	CarSprite.draw(
		ci,
		size.x / 2,
		112 + bob,
		1.3,
		body_colors.get(car_id(), Cars.color_of(car_id(), alt_color)),
		sin(_time * 0.8) * 0.9,
		false,
		-1.0,
		Cars.model_of(car_id()),
		floori(_time * 10.0) if unlocked else 0
	)
	Tint.reset()
	if not unlocked:
		_draw_lock(ci, Vector2(size.x / 2, 78), car)
	var plate := UiKit.plate(ci, Vector2(cx, 40), String(car.name).to_upper(), 16)
	if row == 0:
		var pulse := 1.0 if fmod(_time, 0.6) < 0.3 else 0.0
		var y := plate.get_center().y + 4
		UiKit.hint(ci, Vector2(plate.position.x - 12 - pulse, y), "<", UiKit.YELLOW)
		UiKit.hint(ci, Vector2(plate.end.x + 13 + pulse, y), ">", UiKit.YELLOW)
	UiKit.hint(ci, Vector2(cx, 133), String(car.description))
	_draw_stats(ci, Rect2(cx - 112, 139, 224, 42), car)
	if dealer:
		_draw_dealer_bar(ci, size)
		return
	var gear := "MANUAL" if manual else "AUTOMÁTICO"
	UiKit.bar(
		ci, Rect2(size.x / 2 - 70, 186, 140, 13), Lang.t("CÂMBIO: %s") % Lang.t(gear), row == 1
	)
	var hint := "←→ troca   ↑↓ linha   START confirma"
	if _denied > 0.0:
		hint = "Compre este carro na concessionária do campeonato"
	UiKit.hint(ci, Vector2(cx, size.y - 6), hint, UiKit.BAD if _denied > 0.0 else UiKit.ICE)


## Placa com o desempenho; as barras são tracejadas como as faixas da pista.
func _draw_stats(ci: CanvasItem, rect: Rect2, car: Dictionary) -> void:
	UiKit.board(ci, rect)
	for i in STATS.size():
		var y := rect.position.y + 13 + i * 12
		UiKit.label(
			ci, Vector2(rect.position.x + 12, y), Lang.t(STATS[i][0]).to_upper(), 8, UiKit.ICE
		)
		# 0,8 a 1,2 vira 0 a 100%.
		var fill := clampf((float(car.get(STATS[i][1], 1.0)) - 0.8) / 0.4, 0.05, 1.0)
		var cells := 13
		for k in cells:
			var on := k < roundi(fill * cells)
			var cell := Rect2(rect.end.x - 116 + k * 8, y - 5, 6, 3)
			ci.draw_rect(cell, UiKit.YELLOW if on else UiKit.GREEN_DARK)


## Ação da concessionária: comprar, usar ou "em uso", mais o saldo.
func _draw_dealer_bar(ci: CanvasItem, size: Vector2) -> void:
	var price := Cars.price_of(car_id())
	var label := Lang.t("COMPRAR") + "  " + money(price)
	if car_id() == dealer_current:
		label = "EM USO"
	elif is_unlocked():
		label = "USAR ESTE CARRO"
	UiKit.bar(ci, Rect2(size.x / 2 - 70, 186, 140, 13), label, true, car_id() != dealer_current)
	UiKit.money_sign(ci, size.x - 9, 7, money(dealer_money))
	if _denied > 0.0:
		var hint := Lang.t("Saldo insuficiente: faltam %s") % money(price - dealer_money)
		UiKit.hint(ci, Vector2(size.x / 2, size.y - 6), hint, UiKit.BAD)
	else:
		UiKit.hint(ci, Vector2(size.x / 2, size.y - 6), "←→ troca   ENTER confirma   ESC volta")


## Cadeado e preço sobre o carro bloqueado.
func _draw_lock(ci: CanvasItem, c: Vector2, car: Dictionary) -> void:
	var body := Rect2(c.x - 9, c.y - 4, 18, 14)
	# Alça do cadeado.
	ci.draw_rect(Rect2(c.x - 7, c.y - 13, 14, 10), UiKit.INK)
	ci.draw_rect(Rect2(c.x - 5, c.y - 11, 10, 8), Color("8d96a6"))
	ci.draw_rect(Rect2(c.x - 3, c.y - 9, 6, 6), UiKit.INK)
	ci.draw_rect(body.grow(1), UiKit.INK)
	ci.draw_rect(body, Color("d9a633"))
	ci.draw_rect(Rect2(body.position.x, body.position.y, body.size.x, 2), Color("f5d36b"))
	ci.draw_rect(Rect2(c.x - 1, c.y + 1, 2, 5), UiKit.INK)
	var price := int(car.get("price", 0))
	UiKit.plate(ci, Vector2(c.x, c.y + 20), money(price), 8, UiKit.Sign.YELLOW)


## Dinheiro no formato do jogo ($12.000; em inglês, $12,000).
static func money(value: int) -> String:
	var digits := str(absi(value))
	var out := ""
	while digits.length() > 3:
		out = Lang.thousands() + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return ("-$" if value < 0 else "$") + digits + out
