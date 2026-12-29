class_name Showroom
extends RefCounted
## Salão da concessionária, cenário da escolha de carro ([CarPicker]): a
## vitrine para a rua ao entardecer, com bandeirinhas, os outros carros
## estacionados junto ao vidro, o palco giratório com o carro escolhido e o
## vendedor, que o apresenta num balão. Os carros e o vendedor vêm de
## tools/art/make_dealer.py; o carro do palco, de tools/art/make_showroom.py.

const PARKED_PATH := "res://assets/sprites/dealer_cars.png"
const PARKED_SIZE := Vector2(100, 44)
const PARKED_ANCHOR := Vector2(50, 31)
const SELLER_PATH := "res://assets/sprites/dealer_seller.png"
const SELLER_SIZE := Vector2(34, 50)

# Alturas no conteúdo de 224 pixels.
const CEILING_Y := 27.0  ## Onde o teto encontra o vidro.
const STREET_Y := 76.0  ## Calçada do lado de fora.
const FLOOR_Y := 88.0  ## Onde a vitrine encontra o piso.
const PARKED_Y := 98.0  ## Chão dos carros junto à vitrine.
const STAGE_Y := 120.0  ## Centro do palco giratório.
const STAGE := Vector2(112, 15)  ## Raios do palco.
const STAGE_H := 6.0
const SELLER_Y := 141.0  ## Chão do vendedor.
const PANE := 64.0  ## Largura de cada vidro da vitrine.

const CEILING := Color("262a35")
const CEILING_LINE := Color("333846")
const LAMP := Color("fff2cc")
const FRAME := Color("20242d")
const FRAME_LIGHT := Color("5b6472")
const CITY := Color("2e2142")
const WINDOW_LIT := Color("ffce5c")
const STREET := Color("34363f")
const CURB := Color("8f7f86")
const TILE := Color("8d95a1")
const TILE_DARK := Color("59616e")
const TILE_LINE := Color("a3abb6")
const GLOW := Color("ff9c48")  ## Pôr do sol refletido no piso.
const STAGE_TOP := Color("e4e9ee")
const STAGE_MARK := Color("b4bcc6")
const STAGE_SIDE := Color("6d7683")
const FLAGS: Array[Color] = [
	Color("ffc726"), Color("0f8a52"), Color("e6f0f7"), Color("2f6fd0"), Color("e0413a")
]


## Salão em [param full], com o conteúdo começando em [param top].
static func backdrop(ci: CanvasItem, full: Vector2, top: float, time: float) -> void:
	var cx := floorf(full.x / 2.0)
	_draw_outside(ci, full, top, time)
	_draw_window(ci, full, top, cx)
	_draw_floor(ci, full, top + FLOOR_Y, cx)
	# Teto com o friso de luz e os trilhos dos spots.
	var ceiling := top + CEILING_Y
	ci.draw_rect(Rect2(0, 0, full.x, ceiling), CEILING)
	var y := ceiling - 9.0
	while y > 0.0:
		ci.draw_rect(Rect2(0, y, full.x, 1), CEILING_LINE)
		y -= 9.0
	ci.draw_rect(Rect2(0, ceiling - 1, full.x, 3), UiKit.INK)
	ci.draw_rect(Rect2(0, ceiling, full.x, 1), LAMP)
	for side: float in [-1.0, 1.0]:
		var lamp := Vector2(cx + side * 104.0, ceiling + 3)
		var target := Vector2(cx + side * 30.0, top + STAGE_Y)
		for wide: float in [66.0, 40.0]:
			ci.draw_colored_polygon(
				PackedVector2Array(
					[
						lamp + Vector2(-3, 2),
						lamp + Vector2(3, 2),
						target + Vector2(wide, 0),
						target - Vector2(wide, 0)
					]
				),
				Color(LAMP, 0.07)
			)
		ci.draw_rect(Rect2(lamp + Vector2(-5, -2), Vector2(10, 5)), UiKit.INK)
		ci.draw_rect(Rect2(lamp + Vector2(-3, 2), Vector2(6, 2)), LAMP)


## A rua do outro lado do vidro: céu, prédios, bandeirinhas e um carro que
## passa de vez em quando.
static func _draw_outside(ci: CanvasItem, full: Vector2, top: float, time: float) -> void:
	var sky := UiKit.texture(MenuBackdrop.SKY_PATH)
	var street := top + STREET_Y
	var x := floorf((full.x - sky.get_width()) / 2.0)
	ci.draw_texture(sky, Vector2(x, street - sky.get_height()))
	var i := 0
	x = 0.0
	while x < full.x:
		var h := absi(((i + 3) * 73856093) ^ (i * 19349663)) % 997
		var building := Rect2(x, street - 9 - h % 17, 13 + h % 11, 9 + h % 17)
		ci.draw_rect(building, CITY)
		for k in 6:
			if (h >> k) % 3 == 0:
				var at := building.position + Vector2(3 + (k % 2) * 6, 3 + floorf(k / 2.0) * 5)
				if at.y < street - 2:
					ci.draw_rect(Rect2(at, Vector2(2, 2)), WINDOW_LIT)
		x += building.size.x + 2 + h % 9
		i += 1
	ci.draw_rect(Rect2(0, street, full.x, FLOOR_Y - STREET_Y), STREET)
	ci.draw_rect(Rect2(0, street, full.x, 2), CURB)
	# Faróis e lanternas do carro que passa na rua.
	var pass_x := fposmod(time * 46.0, full.x + 260.0) - 30.0
	ci.draw_rect(Rect2(pass_x, street, 22, 5), UiKit.INK)
	ci.draw_rect(Rect2(pass_x + 5, street - 4, 11, 4), UiKit.INK)
	ci.draw_rect(Rect2(pass_x + 20, street + 1, 3, 2), LAMP)
	ci.draw_rect(Rect2(pass_x + 23, street + 2, 14, 1), Color(LAMP, 0.4))
	ci.draw_rect(Rect2(pass_x, street + 1, 2, 2), Color("ff3b30"))
	# Varal de bandeirinhas, uma barriga por vidro.
	var cx := floorf(full.x / 2.0)
	var from := -ceili(cx / PANE)
	for pane in range(from, -from):
		for k in 8:
			var t := (k + 0.5) / 8.0
			var sag := 4.0 * t * (1.0 - t) * 7.0
			var sway := roundf(sin(time * 2.2 + pane * 1.7 + k * 0.6) * 0.8)
			var at := Vector2(cx + (pane + t) * PANE, top + CEILING_Y + 5 + sag).floor()
			ci.draw_rect(Rect2(at.x - 4, at.y - 1, 8, 1), UiKit.INK)
			var color := FLAGS[posmod(k + pane * 3, FLAGS.size())]
			for row in 5:
				var half := 2 - floori(row / 2.0)
				var shift := sway if row > 2 else 0.0
				ci.draw_rect(Rect2(at.x - half + shift, at.y + row, half * 2 + 1, 1), color)


## Reflexos no vidro e os montantes, alinhados ao meio da tela.
static func _draw_window(ci: CanvasItem, full: Vector2, top: float, cx: float) -> void:
	var y0 := top + CEILING_Y
	var y1 := top + FLOOR_Y
	var from := -ceili(cx / PANE)
	for pane in range(from, -from + 1):
		var x := cx + pane * PANE
		for glare: Vector2 in [Vector2(34, 9), Vector2(48, 3)]:
			var a := x + glare.x
			ci.draw_colored_polygon(
				PackedVector2Array(
					[
						Vector2(a, y0),
						Vector2(a + glare.y, y0),
						Vector2(a + glare.y - 26, y1),
						Vector2(a - 26, y1)
					]
				),
				Color(1, 1, 1, 0.1)
			)
		ci.draw_rect(Rect2(x - 2, y0, 4, y1 - y0), FRAME)
		ci.draw_rect(Rect2(x - 1, y0, 1, y1 - y0), FRAME_LIGHT)
	ci.draw_rect(Rect2(0, y1 - 4, full.x, 4), FRAME)
	ci.draw_rect(Rect2(0, y1 - 4, full.x, 1), FRAME_LIGHT)


## Piso claro e encerado, que escurece para perto e reflete o entardecer.
static func _draw_floor(ci: CanvasItem, full: Vector2, floor_y: float, cx: float) -> void:
	var depth := Display.BASE.y - FLOOR_Y
	for y in range(int(floor_y), int(full.y)):
		var t := minf((y - floor_y) / depth, 1.0)
		ci.draw_rect(Rect2(0, y, full.x, 1), TILE.lerp(TILE_DARK, t))
	for k in range(-20, 21):
		ci.draw_line(
			Vector2(cx + k * 26.0, floor_y),
			Vector2(cx + k * 26.0 * (1.0 + (full.y - floor_y) / 50.0), full.y),
			Color(TILE_LINE, 0.45),
			1.0
		)
	var gap := 4.0
	var row := floor_y + 4.0
	while row < full.y:
		ci.draw_rect(Rect2(0, floorf(row), full.x, 1), Color(TILE_LINE, 0.45))
		row += gap
		gap *= 1.45
	for i in 7:
		ci.draw_rect(Rect2(0, floor_y + i * 3, full.x, 3), Color(GLOW, 0.28 - i * 0.04))
	var from := -ceili(cx / PANE)
	for pane in range(from, -from + 1):
		ci.draw_rect(Rect2(cx + pane * PANE - 2, floor_y, 4, 14), Color(FRAME, 0.25))


## Carro estacionado junto à vitrine, de frente para o meio do salão.
## [param side] -1 = à esquerda do palco, 1 = à direita.
static func parked_car(
	ci: CanvasItem, pos: Vector2, id: String, color: Color, side: int, tag: String
) -> void:
	CarSprite.use_material(ci)
	ci.draw_colored_polygon(ellipse(pos + Vector2(0, 2), Vector2(42, 7)), Color(0, 0, 0, 0.35))
	var column := 0 if side < 0 else 1
	var src := Rect2(
		Vector2(column, CarSprite.model_row(Cars.model_of(id))) * PARKED_SIZE, PARKED_SIZE
	)
	var dest := Rect2((pos - PARKED_ANCHOR).round(), PARKED_SIZE)
	ci.draw_texture_rect_region(
		UiKit.texture(PARKED_PATH), dest, src, Color(color, CarSprite.CAR_ALPHA)
	)
	# Preço no teto do carro, como nos pátios de revenda.
	if not tag.is_empty():
		UiKit.plate(ci, pos - Vector2(0, 32), tag, 8, UiKit.Sign.YELLOW)


## Palco redondo; as marcas da borda acompanham a volta do carro
## ([param turn], em radianos).
static func stage(ci: CanvasItem, c: Vector2, turn: float) -> void:
	var down := Vector2(0, STAGE_H)
	ci.draw_colored_polygon(ellipse(c + down * 1.5, STAGE + Vector2(5, 3)), Color(0, 0, 0, 0.35))
	ci.draw_colored_polygon(ellipse(c + down, STAGE), STAGE_SIDE)
	ci.draw_rect(Rect2(c.x - STAGE.x, c.y, STAGE.x * 2.0, STAGE_H), STAGE_SIDE)
	ci.draw_colored_polygon(ellipse(c + Vector2(0, 2), STAGE), UiKit.YELLOW)
	ci.draw_colored_polygon(ellipse(c, STAGE), STAGE_TOP)
	for i in 24:
		var dir := Vector2.from_angle(turn + TAU * i / 24.0)
		ci.draw_line(c + dir * STAGE * 0.9, c + dir * STAGE * 0.97, STAGE_MARK, 1.0)


## Carro da folha giratória, em [param frame] da volta, com o centro do chão
## em [param c]. [param dark] escurece até a silhueta (1);
## [param deep] limita a altura da sombra ao palco.
static func turning_car(
	ci: CanvasItem,
	c: Vector2,
	id: String,
	frame: int,
	color: Color,
	lights := false,
	dark := 0.0,
	deep := 20.0
) -> void:
	var info := NewCarCutscene.meta()
	var size := Vector2(info.frame[0], info.frame[1])
	var columns := int(info.columns)
	var side := absf(sin(TAU * frame / float(info.frames)))
	# Sombra: comprida de lado, estreita de frente.
	var shadow := Vector2(lerpf(56.0, 108.0, side), minf(lerpf(20.0, 11.0, side), deep))
	ci.draw_colored_polygon(ellipse(c, shadow), Color(0, 0, 0, 0.5))
	var model := String(CarSprite.meta().models[Cars.model_of(id)])
	var tex := UiKit.texture(NewCarCutscene.CAR_PATH % model)
	var src := Rect2(Vector2(frame % columns, floori(frame / float(columns))) * size, size)
	var dest := Rect2(c - Vector2(info.anchor[0], info.anchor[1]), size)
	var tag := CarSprite.CAR_ALPHA_BRAKING if lights else CarSprite.CAR_ALPHA
	CarSprite.use_material(ci)
	ci.draw_texture_rect_region(tex, dest, src, Color(color, tag))
	if dark > 0.0:
		var shade := Color(Color("06070c"), CarSprite.safe_alpha(dark * 0.96))
		ci.draw_texture_rect_region(CarSprite.silhouette_texture(tex), dest, src, shade)


## Vendedor com os pés em [param feet]; [param pose] 0 = calado, 1 = falando,
## 2 = falando e apontando para o carro.
static func seller(ci: CanvasItem, feet: Vector2, pose: int) -> void:
	ci.draw_colored_polygon(ellipse(feet - Vector2(0, 1), Vector2(13, 3)), Color(0, 0, 0, 0.35))
	var dest := Rect2((feet - Vector2(19, 48)).round(), SELLER_SIZE)
	var src := Rect2(Vector2(pose * SELLER_SIZE.x, 0), SELLER_SIZE)
	ci.draw_texture_rect_region(UiKit.texture(SELLER_PATH), dest, src)


## Balão de fala centrado em [param center], com a ponta em [param tail_x],
## para cima ou, com [param down], para baixo.
static func speech(
	ci: CanvasItem, center: Vector2, text: String, tail_x: float, color := UiKit.INK, down := false
) -> Rect2:
	var extent := Vector2(UiKit.text_width(text, 8) + 14, 13)
	var rect := Rect2((center - extent / 2.0).round(), extent)
	tail_x = clampf(tail_x, rect.position.x + 6, rect.end.x - 10)
	var tail := Rect2(roundf(tail_x), rect.position.y - 4, 5, 5)
	# Contorno e fundo, com os cantos cortados.
	for grow: int in [1, 0]:
		var paint := UiKit.INK if grow == 1 else UiKit.ICE
		ci.draw_rect(rect.grow_individual(grow - 1, grow, grow - 1, grow), paint)
		ci.draw_rect(rect.grow_individual(grow, grow - 1, grow, grow - 1), paint)
		for i in 5:
			var line := Rect2(tail.end.x - 1 - i, tail.position.y + i, i + 1, 1)
			if down:
				line = Rect2(tail.position.x, rect.end.y + 3 - i, i + 1, 1)
				ci.draw_rect(line.grow_individual(grow, 0, grow, grow), paint)
			else:
				ci.draw_rect(line.grow_individual(grow, grow, grow, 0), paint)
	UiKit.label(ci, Vector2(rect.get_center().x, rect.position.y + 10), text, 8, color, 0)
	return rect


static func ellipse(center: Vector2, radius: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 48:
		points.append(center + Vector2.from_angle(TAU * i / 48.0) * radius)
	return points
