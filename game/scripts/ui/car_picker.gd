class_name CarPicker
extends RefCounted
## Escolha de carro e câmbio de um jogador, usada pelo menu principal e pelo
## campeonato, e vitrine da concessionária. Esquerda/direita troca o carro (ou
## o câmbio na segunda linha), cima/baixo troca a linha, confirmar avança e
## cancelar volta. Carros fora de [member owned] aparecem escuros, com
## cadeado e preço, e não podem ser escolhidos (só comprados na
## concessionária do campeonato).

const TEXT := UiKit.ICE
const DIM := Color(1, 1, 1, 0.55)
const ACCENT := Color("ff8052")  # vermelho-alaranjado claro, legível no escuro
const BAR_BG := Color(1, 1, 1, 0.15)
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
	_center(ci, Vector2(size.x / 2, 14), title, 8, DIM)
	# Vitrine do carro: moldura com piso e holofote.
	var stage := Rect2(40, 24, size.x - 80, 92)
	UiKit.panel(ci, stage)
	ci.draw_rect(Rect2(stage.position.x, stage.end.y - 22, stage.size.x, 22), Color("15171c"))
	# Piso em movimento (como numa esteira): as rodas giram junto.
	var unlocked := is_unlocked()
	var roll := 0.0 if not unlocked else fmod(_time * 24.0, 4.0)
	for i in 6:
		ci.draw_rect(
			Rect2(stage.position.x, stage.end.y - 22 + i * 4 + roll, stage.size.x, 1),
			Color("22262e")
		)
	var bob := roundf(sin(_time * 3.0) * 1.0) if unlocked else 0.0
	if not unlocked:
		Tint.color = Color("0b0c10")
		Tint.amount = 0.72
	CarSprite.draw(
		ci,
		size.x / 2,
		stage.end.y - 8 + bob,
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
		_draw_lock(ci, Vector2(size.x / 2, stage.end.y - 40), car)
	var plate := UiKit.plate(ci, Vector2(size.x / 2, 30), String(car.name).to_upper(), 8)
	if row == 0:
		var pulse := 1.0 if fmod(_time, 0.6) < 0.3 else 0.0
		_center(ci, Vector2(plate.position.x - 10 - pulse, 34), "<", 8, ACCENT)
		_center(ci, Vector2(plate.end.x + 10 + pulse, 34), ">", 8, ACCENT)
	_center(ci, Vector2(size.x / 2, 130), String(car.description), 8, TEXT)
	var y := 146.0
	for stat in STATS:
		var value := float(car.get(stat[1], 1.0))
		_text(ci, Vector2(64, y), String(stat[0]).to_upper(), 8, TEXT)
		var bar := Rect2(150, y - 7, 104, 7)
		ci.draw_rect(bar.grow(1), UiKit.INK)
		ci.draw_rect(bar, UiKit.BAR_BOTTOM)
		# 0,8 a 1,2 vira 0 a 100%; segmentos de 4 px como num medidor.
		var fill := clampf((value - 0.8) / 0.4, 0.05, 1.0)
		var segs := roundi(fill * 26)
		for k in segs:
			ci.draw_rect(
				Rect2(bar.position.x + k * 4, bar.position.y + 1, 3, 5),
				ACCENT.lerp(Color("ff6a1a"), k / 26.0)
			)
		y += 12
	if dealer:
		_draw_dealer_bar(ci, size)
		return
	var gear := "MANUAL" if manual else "AUTOMÁTICO"
	UiKit.bar(ci, Rect2(size.x / 2 - 70, 186, 140, 13), "CÂMBIO: %s" % gear, row == 1, _time)
	var hint := "←→ troca   ↑↓ linha   START confirma"
	if _denied > 0.0:
		hint = "Compre este carro na concessionária do campeonato"
	_center(ci, Vector2(size.x / 2, size.y - 6), hint, 8, UiKit.BAD if _denied > 0.0 else DIM)


## Ação da concessionária: comprar, usar ou "em uso", mais o saldo.
func _draw_dealer_bar(ci: CanvasItem, size: Vector2) -> void:
	var price := Cars.price_of(car_id())
	var label := "COMPRAR  " + money(price)
	if car_id() == dealer_current:
		label = "EM USO"
	elif is_unlocked():
		label = "USAR ESTE CARRO"
	UiKit.bar(ci, Rect2(size.x / 2 - 70, 186, 140, 13), label, true, _time)
	var hint := "Saldo: %s" % money(dealer_money)
	var color := DIM
	if _denied > 0.0:
		hint = "Saldo insuficiente: faltam %s" % money(price - dealer_money)
		color = UiKit.BAD
	_center(ci, Vector2(size.x / 2, size.y - 6), hint, 8, color)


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
	_center(ci, Vector2(c.x, c.y + 22), money(price), 8, ACCENT)


## Dinheiro no formato do jogo ($12.000).
static func money(value: int) -> String:
	var digits := str(absi(value))
	var out := ""
	while digits.length() > 3:
		out = "." + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return ("-$" if value < 0 else "$") + digits + out


static func _text(ci: CanvasItem, pos: Vector2, text: String, font_size: int, color: Color) -> void:
	PixelFont.draw_outlined(ci, pos, text, font_size, color)


static func _center(
	ci: CanvasItem, pos: Vector2, text: String, font_size: int, color: Color
) -> void:
	PixelFont.draw_outlined(ci, pos, text, font_size, color, 0)
