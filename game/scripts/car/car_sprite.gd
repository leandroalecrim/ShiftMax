class_name CarSprite
extends RefCounted
## Desenho do carro visto de trás, em qualquer escala e cor.
##
## A escala 1 tem 72 px de largura (carro do jogador). Os rivais usam o mesmo
## desenho reduzido pela distância. Arte provisória até o M5.

const BASE_WIDTH := 72.0
const GLASS := Color("1d2a3a")
const GLASS_SHINE := Color("3c5674")
const TIRE := Color("1a1a1a")
const LIGHT_OFF := Color("8a1c1c")
const LIGHT_ON := Color("ff3b30")
const SHADOW := Color(0, 0, 0, 0.35)
const FLAME_OUTER := Color("ff8a00")
const FLAME_INNER := Color("ffe14d")


## Desenha o carro com a base centrada em ([param cx], [param by]).
## [param lean] inclina a cabine (-1 a 1); [param flame] é a fase da chama do
## nitro (negativo = sem nitro).
static func draw(
	ci: CanvasItem,
	cx: float,
	by: float,
	scale: float,
	body: Color,
	lean: float = 0.0,
	braking: bool = false,
	flame: float = -1.0
) -> void:
	if scale * BASE_WIDTH < 2.0:
		return
	var s := scale
	body = Tint.of(body)
	var shade := body.darkened(0.25)
	var l := lean * 3.0
	ci.draw_rect(Rect2(cx - 38 * s, by - 2 * s, 76 * s, 6 * s), Tint.of(SHADOW))
	if flame >= 0.0:
		_flames(ci, cx, by, s, flame)
	ci.draw_rect(Rect2(cx - 36 * s, by - 14 * s, 12 * s, 14 * s), Tint.of(TIRE))
	ci.draw_rect(Rect2(cx + 24 * s, by - 14 * s, 12 * s, 14 * s), Tint.of(TIRE))
	_poly(ci, cx, by, s, [[-34, -6], [34, -6], [33 + l * 0.3, -22], [-33 + l * 0.3, -22]], body)
	ci.draw_rect(Rect2(cx - 34 * s, by - 9 * s, 68 * s, 3 * s), shade)
	_poly(
		ci,
		cx,
		by,
		s,
		[[-25 + l * 0.5, -22], [25 + l * 0.5, -22], [16 + l, -34], [-16 + l, -34]],
		shade
	)
	_poly(
		ci,
		cx,
		by,
		s,
		[[-21 + l * 0.5, -23], [21 + l * 0.5, -23], [14 + l, -32], [-14 + l, -32]],
		Tint.of(GLASS)
	)
	if s >= 0.5:
		ci.draw_line(
			Vector2(cx + (-10 + l) * s, by - 31 * s),
			Vector2(cx + (-16 + l * 0.5) * s, by - 24 * s),
			Tint.of(GLASS_SHINE),
			2.0 * s
		)
	var light := LIGHT_ON if braking else Tint.of(LIGHT_OFF)
	ci.draw_rect(Rect2(cx - 31 * s, by - 19 * s, 11 * s, 4 * s), light)
	ci.draw_rect(Rect2(cx + 20 * s, by - 19 * s, 11 * s, 4 * s), light)
	ci.draw_rect(Rect2(cx + (-35 + l * 0.3) * s, by - 27 * s, 70 * s, 3 * s), shade)


static func _flames(ci: CanvasItem, cx: float, by: float, s: float, phase: float) -> void:
	var flicker := 3.0 + sin(phase * 60.0) * 2.0
	for side in [-12.0, 12.0]:
		_poly(ci, cx, by, s, [[side - 4, -7], [side + 4, -7], [side, 4 + flicker]], FLAME_OUTER)
		_poly(ci, cx, by, s, [[side - 2, -7], [side + 2, -7], [side, flicker]], FLAME_INNER)


## Polígono com pontos relativos à base do carro, em pixels da escala 1.
static func _poly(ci: CanvasItem, cx: float, by: float, s: float, pts: Array, color: Color) -> void:
	var out := PackedVector2Array()
	for p in pts:
		out.append(Vector2(cx + p[0] * s, by + p[1] * s))
	ci.draw_colored_polygon(out, color)
