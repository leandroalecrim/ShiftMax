class_name CarPicker
extends RefCounted
## Escolha de carro e câmbio de um jogador, usada pelo menu principal e pelo
## campeonato. Esquerda/direita troca o carro (ou o câmbio na segunda linha),
## cima/baixo troca a linha, confirmar avança e cancelar volta.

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
var _time := 0.0


func _init(p_player := 1, car_id := Cars.DEFAULT_ID, p_manual := false) -> void:
	player = p_player
	car_index = maxi(0, Cars.ids().find(car_id))
	manual = p_manual


func car_id() -> String:
	return Cars.ids()[car_index]


## Devolve "done", "back" ou "" (continua escolhendo).
func handle(event: InputEvent) -> String:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_start"):
		return "done"
	if event.is_action_pressed("ui_cancel"):
		return "back"
	if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		row = 1 - row
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		var dir := -1 if event.is_action_pressed("ui_left") else 1
		if row == 0:
			car_index = wrapi(car_index + dir, 0, Cars.ids().size())
		else:
			manual = not manual
	return ""


func tick(delta: float) -> void:
	_time += delta


func draw(ci: CanvasItem, size: Vector2, title: String) -> void:
	var car := Cars.get_car(car_id())
	_center(ci, Vector2(size.x / 2, 14), title, 8, DIM)
	# Vitrine do carro: moldura com piso e holofote.
	var stage := Rect2(40, 24, size.x - 80, 92)
	UiKit.panel(ci, stage)
	ci.draw_rect(Rect2(stage.position.x, stage.end.y - 22, stage.size.x, 22), Color("15171c"))
	for i in 6:
		ci.draw_rect(
			Rect2(stage.position.x, stage.end.y - 22 + i * 4, stage.size.x, 1), Color("22262e")
		)
	var bob := roundf(sin(_time * 3.0) * 1.0)
	CarSprite.draw(
		ci,
		size.x / 2,
		stage.end.y - 8 + bob,
		1.3,
		Cars.color_of(car_id(), alt_color),
		sin(_time * 0.8) * 0.9,
		false,
		-1.0,
		Cars.model_of(car_id())
	)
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
	var gear := "MANUAL" if manual else "AUTOMÁTICO"
	UiKit.bar(ci, Rect2(size.x / 2 - 70, 186, 140, 13), "CÂMBIO: %s" % gear, row == 1, _time)
	_center(ci, Vector2(size.x / 2, size.y - 6), "←→ troca   ↑↓ linha   START confirma", 8, DIM)


static func _text(ci: CanvasItem, pos: Vector2, text: String, font_size: int, color: Color) -> void:
	PixelFont.draw_outlined(ci, pos, text, font_size, color)


static func _center(
	ci: CanvasItem, pos: Vector2, text: String, font_size: int, color: Color
) -> void:
	PixelFont.draw_outlined(ci, pos, text, font_size, color, 0)
