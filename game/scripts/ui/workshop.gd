class_name Workshop
extends RefCounted
## Cenário da oficina ([GarageView]): parede de blocos com a faixa zebrada,
## piso de cimento, talha com a peça escolhida, armário de ferramentas,
## elevador com o carro do jogador e a mecânica. A arte vem de
## tools/art/make_workshop.py.

## Poses da mecânica, na ordem da folha.
enum Pose { QUIET, TALKING, WORK_UP, WORK_DOWN }

const WALL_PATH := "res://assets/sprites/workshop_wall.png"
const WALL_SIZE := Vector2(36, 123)
const PROPS_PATH := "res://assets/sprites/workshop_props.png"
## Objetos no atlas, como em PROPS de make_workshop.py.
const PROPS := {
	"tools": Rect2(0, 0, 57, 33),
	"bench": Rect2(58, 0, 61, 42),
	"tires": Rect2(120, 0, 27, 37),
	"extinguisher": Rect2(148, 0, 11, 20),
	"drum": Rect2(0, 43, 22, 30),
	"hook": Rect2(24, 43, 15, 19),
	"bucket": Rect2(40, 43, 26, 30),
	"paint": Rect2(67, 43, 26, 30),
}
const CAR_PATH := "res://assets/sprites/workshop_cars.png"
const CAR_SIZE := Vector2(156, 54)
const CAR_ANCHOR := Vector2(78, 46)
const MECHANIC_PATH := "res://assets/sprites/workshop_mechanic.png"
const MECHANIC_SIZE := Vector2(34, 50)

# Alturas no conteúdo de 224 pixels.
const CEILING_Y := 27.0  ## Onde o teto encontra a parede.
const FLOOR_Y := 150.0  ## Onde a parede encontra o piso.
const STRIPE_Y := 93.0  ## Faixa zebrada, entre as duas cores da parede.
const GROUND_Y := 184.0  ## Base do elevador e pés da mecânica.
const LIFT_HEIGHT := 24.0  ## Quanto o elevador sobe.

const CEILING := Color("23262e")
const CEILING_LINE := Color("343945")
const LAMP := Color("fff6d8")
const FLOOR := Color("74787f")
const FLOOR_NEAR := Color("4b4f58")
const FLOOR_LINE := Color("3d414a")
const OIL := Color(0.08, 0.08, 0.1, 0.35)
const CABINET := Color("3b4250")
const CABINET_LIGHT := Color("66707f")
const CABINET_DARK := Color("262b35")
const CHROME := Color("c6ced6")
const LIFT := Color("ffc726")
const LIFT_DARK := Color("b97d0c")
const SPARK := [Color("fff6d8"), Color("ffc726"), Color("ff8a2a")]


## Oficina em [param full], com o conteúdo começando em [param top].
static func backdrop(ci: CanvasItem, full: Vector2, top: float) -> void:
	var cx := floorf(full.x / 2.0)
	var ceiling := top + CEILING_Y
	var floor_y := top + FLOOR_Y
	var first := cx - ceilf(cx / WALL_SIZE.x) * WALL_SIZE.x
	ci.draw_texture_rect(
		UiKit.texture(WALL_PATH), Rect2(first, ceiling, full.x - first, WALL_SIZE.y), true
	)
	var stripe := UiKit.texture(MenuBackdrop.STRIPE_PATH)
	ci.draw_texture_rect(
		stripe, Rect2(0, top + STRIPE_Y, full.x, stripe.get_height()), true, Color(0.8, 0.8, 0.8)
	)
	_draw_floor(ci, full, floor_y, cx)
	# Teto com as vigas e o trilho da talha.
	ci.draw_rect(Rect2(0, 0, full.x, ceiling), CEILING)
	var y := ceiling - 9.0
	while y > 0.0:
		ci.draw_rect(Rect2(0, y, full.x, 1), CEILING_LINE)
		y -= 9.0
	ci.draw_rect(Rect2(0, ceiling - 1, full.x, 6), UiKit.INK)
	ci.draw_rect(Rect2(0, ceiling, full.x, 1), MenuBackdrop.STEEL_LIGHT)
	ci.draw_rect(Rect2(0, ceiling + 1, full.x, 2), MenuBackdrop.STEEL_DARK)
	ci.draw_rect(Rect2(0, ceiling + 3, full.x, 1), MenuBackdrop.STEEL)


static func _draw_floor(ci: CanvasItem, full: Vector2, floor_y: float, cx: float) -> void:
	var depth := Display.BASE.y - FLOOR_Y
	for y in range(int(floor_y), int(full.y)):
		var t := minf((y - floor_y) / depth, 1.0)
		# Em degraus, como o resto da arte.
		ci.draw_rect(Rect2(0, y, full.x, 1), FLOOR.lerp(FLOOR_NEAR, floorf(t * 8.0) / 8.0))
	for k in range(-9, 10):
		var x := cx + k * 52.0
		var spread := 1.0 + (full.y - floor_y) / 95.0
		ci.draw_line(
			Vector2(x, floor_y),
			Vector2(cx + k * 52.0 * spread, full.y),
			Color(FLOOR_LINE, 0.6),
			1.0
		)
	for y: float in [8.0, 25.0, 54.0]:
		ci.draw_rect(Rect2(0, floor_y + y, full.x, 1), Color(FLOOR_LINE, 0.6))
	ci.draw_colored_polygon(Showroom.ellipse(Vector2(cx - 6, floor_y + 48), Vector2(24, 4)), OIL)
	ci.draw_colored_polygon(Showroom.ellipse(Vector2(cx + 120, floor_y + 44), Vector2(15, 3)), OIL)


static func prop(ci: CanvasItem, id: String, at: Vector2, color := Color.WHITE) -> void:
	var src: Rect2 = PROPS[id]
	ci.draw_texture_rect_region(UiKit.texture(PROPS_PATH), Rect2(at.round(), src.size), src, color)


## Objeto apoiado no piso, com sombra; [param feet] é o meio da base.
static func standing(ci: CanvasItem, id: String, feet: Vector2) -> void:
	var size: Vector2 = PROPS[id].size
	ci.draw_colored_polygon(
		Showroom.ellipse(feet - Vector2(0, 1), Vector2(size.x / 2.0 + 3, 4)), Color(0, 0, 0, 0.35)
	)
	prop(ci, id, feet - Vector2(size.x / 2.0, size.y))


## Luz que cai do teto em [param x], alargando até [param ground].
static func light(ci: CanvasItem, x: float, half: float, ground: float) -> void:
	var y := CEILING_Y + 5
	for wide: float in [1.0, 0.7]:
		ci.draw_colored_polygon(
			PackedVector2Array(
				[
					Vector2(x - 14, y),
					Vector2(x + 14, y),
					Vector2(x + half * wide, ground),
					Vector2(x - half * wide, ground)
				]
			),
			Color(LAMP, 0.08)
		)
	ci.draw_rect(Rect2(x - 17, y, 34, 4), UiKit.INK)
	ci.draw_rect(Rect2(x - 15, y + 1, 30, 2), LAMP)


## Armário de ferramentas em volta das gavetas, que ocupam [param drawers].
static func cabinet(ci: CanvasItem, drawers: Rect2) -> void:
	var body := drawers.grow_individual(5, 5, 5, 4)
	var ground := body.end.y + 7
	ci.draw_rect(Rect2(body.position.x + 2, ground - 2, body.size.x + 2, 3), Color(0, 0, 0, 0.35))
	for x: float in [body.position.x + 5, body.end.x - 14]:
		ci.draw_rect(Rect2(x, body.end.y, 9, 7), UiKit.INK)
		ci.draw_rect(Rect2(x + 3, body.end.y + 2, 3, 3), CHROME)
	ci.draw_rect(body.grow(1), UiKit.INK)
	ci.draw_rect(body, CABINET)
	ci.draw_rect(Rect2(body.position, Vector2(body.size.x, 1)), CHROME)
	ci.draw_rect(Rect2(body.position, Vector2(1, body.size.y)), CABINET_LIGHT)
	ci.draw_rect(Rect2(body.end.x - 2, body.position.y + 1, 2, body.size.y - 1), CABINET_DARK)
	ci.draw_rect(drawers.grow(2), CABINET_DARK)


## Corrente e gancho da talha em [param x], com o gancho em [param y].
static func hoist(ci: CanvasItem, x: float, y: float) -> void:
	var rail := CEILING_Y + 1
	ci.draw_rect(Rect2(x - 9, rail - 1, 18, 7), UiKit.INK)
	ci.draw_rect(Rect2(x - 8, rail, 16, 5), UiKit.YELLOW)
	ci.draw_rect(Rect2(x - 8, rail + 4, 16, 1), UiKit.YELLOW_DARK)
	var link := rail + 6
	while link < y:
		ci.draw_rect(Rect2(x - 2, link, 4, 3), UiKit.INK)
		ci.draw_rect(Rect2(x - 1, link, 2, 2), CHROME)
		link += 3
	prop(ci, "hook", Vector2(x - 7, y))


## Elevador de tesoura com a base em [param base]; [param rise] é a altura da
## plataforma. Devolve o meio da plataforma, onde fica o carro.
static func lift(ci: CanvasItem, base: Vector2, rise: float) -> Vector2:
	var deck := base - Vector2(0, rise)
	ci.draw_colored_polygon(Showroom.ellipse(base + Vector2(0, 2), Vector2(76, 5)), OIL)
	ci.draw_rect(Rect2(base.x - 50, base.y - 3, 100, 5), UiKit.INK)
	ci.draw_rect(Rect2(base.x - 49, base.y - 2, 98, 3), MenuBackdrop.STEEL_DARK)
	for side: float in [-1.0, 1.0]:
		for arm: float in [-1.0, 1.0]:
			var from := Vector2(base.x + side * 24 - arm * 19, base.y - 2)
			var to := Vector2(base.x + side * 24 + arm * 19, deck.y + 5)
			ci.draw_line(from, to, UiKit.INK, 6.0)
			ci.draw_line(from, to, LIFT if arm > 0 else LIFT_DARK, 3.0)
		var pin := Vector2(base.x + side * 24, (base.y + deck.y + 3) / 2.0).floor()
		ci.draw_rect(Rect2(pin - Vector2(2, 2), Vector2(4, 4)), UiKit.INK)
		ci.draw_rect(Rect2(pin - Vector2(1, 1), Vector2(2, 2)), CHROME)
	ci.draw_rect(Rect2(deck.x - 62, deck.y - 1, 124, 7), UiKit.INK)
	ci.draw_rect(Rect2(deck.x - 61, deck.y, 122, 5), MenuBackdrop.STEEL)
	ci.draw_rect(Rect2(deck.x - 61, deck.y, 122, 1), MenuBackdrop.STEEL_LIGHT)
	for i in 10:
		ci.draw_rect(Rect2(deck.x - 58 + i * 12, deck.y + 2, 7, 3), UiKit.INK)
		ci.draw_rect(Rect2(deck.x - 52 + i * 12, deck.y + 2, 5, 3), UiKit.YELLOW)
	return deck


## Carro do jogador de lado, com o meio das rodas no chão em [param ground].
static func car(ci: CanvasItem, ground: Vector2, id: String, color: Color) -> void:
	CarSprite.use_material(ci)
	var src := Rect2(Vector2(0, Cars.model_of(id) * CAR_SIZE.y), CAR_SIZE)
	ci.draw_texture_rect_region(
		UiKit.texture(CAR_PATH),
		Rect2((ground - CAR_ANCHOR).round(), CAR_SIZE),
		src,
		Color(color, CarSprite.CAR_ALPHA)
	)


## Onde fica cada peça no carro [param id], a partir do meio das rodas no
## chão. O V8 tem o motor na frente; os outros, atrás dos bancos.
static func spots(id: String, part: String) -> Array[Rect2]:
	var front := String(CarSprite.meta().models[Cars.model_of(id)]) == "muscle"
	match part:
		"engine":
			return [Rect2(-68, -27, 34, 16) if front else Rect2(8, -34, 32, 18)]
		"gearbox":
			return [Rect2(-26, -20, 28, 15) if front else Rect2(38, -24, 28, 16)]
		"dry_tires", "wet_tires", GarageMenu.TIRES:
			return [Rect2(-51, -20, 23, 23), Rect2(30, -20, 23, 23)]
		"nitro":
			return [Rect2(44, -30, 26, 16)]
		"body", GarageMenu.REPAIR:
			return [Rect2(-72, -37, 143, 40)]
	return []


## Cantos amarelos em volta da peça no carro.
static func brackets(ci: CanvasItem, rect: Rect2) -> void:
	for x: float in [0.0, 1.0]:
		for y: float in [0.0, 1.0]:
			var corner := rect.position + rect.size * Vector2(x, y)
			var along := Rect2(corner - Vector2(x * 6, y * 2), Vector2(6, 2))
			var down := Rect2(corner - Vector2(x * 2, y * 6), Vector2(2, 6))
			ci.draw_rect(along.grow(1), UiKit.INK)
			ci.draw_rect(down.grow(1), UiKit.INK)
			ci.draw_rect(along, UiKit.YELLOW)
			ci.draw_rect(down, UiKit.YELLOW)


## Mecânica com os pés em [param feet].
static func mechanic(ci: CanvasItem, feet: Vector2, pose: Pose) -> void:
	ci.draw_colored_polygon(Showroom.ellipse(feet - Vector2(0, 1), Vector2(13, 3)), OIL)
	ci.draw_texture_rect_region(
		UiKit.texture(MECHANIC_PATH),
		Rect2((feet - Vector2(16, 48)).round(), MECHANIC_SIZE),
		Rect2(Vector2(pose * MECHANIC_SIZE.x, 0), MECHANIC_SIZE)
	)


## Faíscas da solda em [param at]; [param t] vai de 0 a 1.
static func sparks(ci: CanvasItem, at: Vector2, t: float) -> void:
	for i in 14:
		var life := fposmod(t * 3.0 + i * 0.37, 1.0)
		var angle := -PI * (0.1 + 0.8 * fposmod(i * 0.618, 1.0))
		var fall := Vector2(0, 26.0 * life * life)
		var pos := (at + Vector2.from_angle(angle) * 24.0 * life + fall).floor()
		ci.draw_rect(Rect2(pos, Vector2(2, 2) if life < 0.5 else Vector2.ONE), SPARK[i % 3])


## Névoa da pistola de tinta passando pelo carro; [param t] vai de 0 a 1.
static func spray(ci: CanvasItem, ground: Vector2, color: Color, t: float) -> void:
	for i in 9:
		var late := i * 0.05
		var at := ground + Vector2(lerpf(-70, 70, clampf(t - late, 0, 1)), -18 + (i * 7) % 17 - 8)
		var fade := 0.4 * minf((1.0 - t) * 4.0, 1.0)
		ci.draw_circle(at.round(), 5.0 + (i * 5) % 6, Color(color, fade))


## Fumaça do carro muito batido, saindo de [param at].
static func smoke(ci: CanvasItem, at: Vector2, time: float) -> void:
	for i in 4:
		var life := fposmod(time * 0.5 + i / 4.0, 1.0)
		var pos := at + Vector2(sin(time + i * 2.0) * 3.0 + life * 5.0, -22.0 * life)
		ci.draw_circle(pos.round(), 2.0 + life * 5.0, Color(0.75, 0.77, 0.8, 0.45 * (1.0 - life)))
