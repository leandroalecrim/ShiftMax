class_name Tint
extends RefCounted
## Neblina e escuridão aplicadas às cores dos desenhos de cenário e carros.
##
## O [RoadRenderer] ajusta [member color] e [member amount] antes de desenhar
## cada segmento; os desenhos passam suas cores por [method of]. Luzes
## (faróis, postes) não passam por aqui e continuam acesas na noite.

static var color := Color.WHITE
static var amount := 0.0


static func of(c: Color) -> Color:
	if amount <= 0.0:
		return c
	var out := c.lerp(color, amount)
	out.a = c.a
	return out


## Atalho: retângulo com a cor tingida.
static func rect(ci: CanvasItem, r: Rect2, c: Color) -> void:
	ci.draw_rect(r, of(c))


static func reset() -> void:
	amount = 0.0
