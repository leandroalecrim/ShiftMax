class_name MenuBackdrop
extends RefCounted
## Fundos dos menus: a rodovia ao entardecer, com o asfalto passando (título,
## opções, resultado), e a garagem de concreto (boxes; a concessionária e a
## oficina têm os seus, [Showroom] e [Workshop]). Arte de tools/art/make_signs.py.

const SKY_PATH := "res://assets/ui/menu_sky.png"
const WALL_PATH := "res://assets/ui/lot_wall.png"
const STRIPE_PATH := "res://assets/ui/lot_stripe.png"
const FLOOR_PATH := "res://assets/ui/lot_floor.png"

const SKY_TOP := Color("1b1f4a")
const ROAD := [Color("34363f"), Color("383a44")]
const GRASS := [Color("27503a"), Color("224735")]
const SHOULDER := Color("6b4a3e")
const HORIZON := 133.0  ## Altura do horizonte no conteúdo de 224 pixels.
const SPEED := 9.0  ## Faixas de chão por segundo.

const STEEL := Color("9aa3ad")
const STEEL_LIGHT := Color("d5dbe0")
const STEEL_DARK := Color("4b525c")


## Rodovia em [param full], sumindo em [param vanish_x]. No pé da tela o meio
## da pista fica em [param near_x].
static func road(
	ci: CanvasItem, full: Vector2, time: float, vanish_x: float, near_x: float
) -> void:
	var horizon := floorf((full.y - Display.BASE.y) / 2.0) + HORIZON
	var sky := UiKit.texture(SKY_PATH)
	var sky_y := horizon - sky.get_height()
	if sky_y > 0.0:
		ci.draw_rect(Rect2(0, 0, full.x, sky_y), SKY_TOP)
	ci.draw_texture(sky, Vector2(roundf(vanish_x) - sky.get_width() / 2.0, sky_y))
	# A perspectiva termina na altura base: com a tela em pé o chão continua.
	var depth := minf(full.y - horizon, 130.0)
	for y in range(int(horizon), int(full.y)):
		var t := minf((y - horizon + 1.0) / depth, 1.0)
		var band := posmod(floori(5.0 / t + 0.3 - time * SPEED), 2)
		var middle := lerpf(vanish_x, near_x, t)
		var half := 6.0 + 168.0 * t
		ci.draw_rect(Rect2(0, y, full.x, 1), GRASS[band])
		_span(ci, y, middle, -1.08 * half, 1.08 * half, SHOULDER)
		_span(ci, y, middle, -half, half, ROAD[band])
		for side: float in [-1.0, 1.0]:
			_span(ci, y, middle + side * 0.93 * half, -0.022 * half, 0.022 * half, UiKit.ICE)
			_span(ci, y, middle + side * 0.02 * half, -0.011 * half, 0.011 * half, UiKit.YELLOW)


static func _span(
	ci: CanvasItem, y: float, middle: float, from: float, to: float, color: Color
) -> void:
	var x := roundf(middle + from)
	ci.draw_rect(Rect2(x, y, maxf(1.0, roundf(middle + to) - x), 1), color)


## Garagem: parede de concreto, faixa zebrada e piso de asfalto a partir de
## [param floor_y].
static func lot(ci: CanvasItem, full: Vector2, floor_y: float) -> void:
	var stripe := UiKit.texture(STRIPE_PATH)
	var top := floor_y - stripe.get_height()
	ci.draw_texture_rect(UiKit.texture(WALL_PATH), Rect2(0, 0, full.x, top), true)
	ci.draw_texture_rect(
		UiKit.texture(FLOOR_PATH), Rect2(0, floor_y, full.x, full.y - floor_y), true
	)
	ci.draw_texture_rect(stripe, Rect2(0, top, full.x, stripe.get_height()), true)


## Linhas brancas de vaga no piso, de [param left] a [param right].
static func parking(ci: CanvasItem, left: float, right: float, top: float, bottom: float) -> void:
	for y in range(int(top), int(bottom)):
		var spread := roundf((y - top) * 0.4)
		ci.draw_rect(Rect2(left - spread, y, 4, 1), UiKit.ICE)
		ci.draw_rect(Rect2(right + spread - 4, y, 4, 1), UiKit.ICE)


## Placa com o nome da tela, no canto esquerdo do conteúdo.
static func title(ci: CanvasItem, text: String) -> void:
	UiKit.plate(ci, Vector2(20 + UiKit.text_width(text, 16) / 2.0, 17), text, 16)


## Caixa com título, ícone 24x24 e legenda.
static func info_box(
	ci: CanvasItem, rect: Rect2, title: String, icon_id: String, caption: String
) -> void:
	UiKit.board(ci, rect)
	UiKit.icon(ci, icon_id, rect.position + Vector2(5, 3))
	UiKit.label(ci, rect.position + Vector2(32, 13), title, 8, UiKit.MIST)
	UiKit.label(ci, rect.position + Vector2(32, 24), caption, 8, UiKit.ICE)


## Poste de placa, de [param top] a [param bottom].
static func post(ci: CanvasItem, x: float, top: float, bottom: float, width := 4.0) -> void:
	ci.draw_rect(Rect2(x - 1, top - 1, width + 2, bottom - top + 2), UiKit.INK)
	ci.draw_rect(Rect2(x, top, width, bottom - top), STEEL)
	ci.draw_rect(Rect2(x, top, 1, bottom - top), STEEL_LIGHT)
	ci.draw_rect(Rect2(x + width - 1, top, 1, bottom - top), STEEL_DARK)


## Pórtico da placa do título: dois postes e a treliça que atravessa a tela.
static func gantry(ci: CanvasItem, full: Vector2, top: float, ground: float) -> void:
	for x: float in [14.0, full.x - 22.0]:
		post(ci, x, top, ground, 8.0)
	for y: float in [top + 2, top + 22]:
		ci.draw_rect(Rect2(6, y - 1, full.x - 12, 6), UiKit.INK)
		ci.draw_rect(Rect2(7, y, full.x - 14, 4), STEEL)
		ci.draw_rect(Rect2(7, y, full.x - 14, 1), STEEL_LIGHT)
		ci.draw_rect(Rect2(7, y + 3, full.x - 14, 1), STEEL_DARK)
	var x := 10.0
	while x < full.x - 24.0:
		for i in 16:
			var step := floorf(i * 10.0 / 16.0)
			ci.draw_rect(Rect2(x + step, top + 6 + i, 2, 1), STEEL)
			ci.draw_rect(Rect2(x + 20 - step, top + 6 + i, 2, 1), STEEL)
		x += 20.0
