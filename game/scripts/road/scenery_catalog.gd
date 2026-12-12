class_name SceneryCatalog
extends RefCounted
## Objetos de cenário provisórios, desenhados com formas simples.
##
## Serão trocados por sprites originais no M5 (E7-02). Os tamanhos estão em
## unidades de mundo e também servem para a colisão.

const TYPES := {
	"tree": {"w": 900.0, "h": 1800.0, "solid": true},
	"pine": {"w": 700.0, "h": 2000.0, "solid": true},
	"bush": {"w": 700.0, "h": 350.0, "solid": false},
	"post": {"w": 80.0, "h": 500.0, "solid": true},
	"sign_left": {"w": 700.0, "h": 800.0, "solid": true},
	"sign_right": {"w": 700.0, "h": 800.0, "solid": true},
	"rock": {"w": 600.0, "h": 400.0, "solid": true},
	"building": {"w": 1800.0, "h": 2800.0, "solid": true},
	"palm": {"w": 900.0, "h": 2200.0, "solid": true},
	"cactus": {"w": 400.0, "h": 900.0, "solid": true},
	"snow_pine": {"w": 700.0, "h": 2000.0, "solid": true},
	"lamp": {"w": 100.0, "h": 1400.0, "solid": true},
}

const TRUNK := Color("6b4a2b")
const LEAVES := Color("2f7d3a")
const LEAVES_DARK := Color("245f2d")
const POST := Color("f4f4f4")
const POST_TOP := Color("d0402f")
const SIGN := Color("f5c518")
const SIGN_MARK := Color("1b1b1b")
const ROCK := Color("8a8478")
const BUILDING := Color("b9a58c")
const WINDOW := Color("43546b")
const PALM_TRUNK := Color("8a6a3d")
const PALM_LEAF := Color("2f9e44")
const CACTUS := Color("3c8d40")
const SNOW := Color("f4f8fb")
const LAMP_POLE := Color("3d3d46")
const LAMP_LIGHT := Color("ffe9a0")


## Largura do objeto em meias larguras de pista (mesma unidade de x do carro).
static func width_in_road_units(type: String) -> float:
	return TYPES.get(type, {"w": 0.0}).w / Track.ROAD_WIDTH


static func is_solid(type: String) -> bool:
	return TYPES.get(type, {"solid": false}).solid


## Desenha o objeto [param type] com a base centrada em ([param cx], [param bottom]).
## [param k] converte unidades de mundo em pixels nessa distância.
static func draw(ci: CanvasItem, type: String, cx: float, bottom: float, k: float) -> void:
	if not TYPES.has(type):
		return
	var w: float = TYPES[type].w * k
	var h: float = TYPES[type].h * k
	if w < 0.5 or h < 0.5:
		return
	var left := cx - w / 2.0
	var top := bottom - h
	match type:
		"tree":
			ci.draw_rect(
				Rect2(cx - w * 0.08, bottom - h * 0.35, w * 0.16, h * 0.35), Tint.of(TRUNK)
			)
			ci.draw_circle(Vector2(cx, top + h * 0.38), w * 0.48, Tint.of(LEAVES_DARK))
			ci.draw_circle(Vector2(cx - w * 0.1, top + h * 0.32), w * 0.36, Tint.of(LEAVES))
		"pine":
			ci.draw_rect(
				Rect2(cx - w * 0.07, bottom - h * 0.18, w * 0.14, h * 0.18), Tint.of(TRUNK)
			)
			_triangle(ci, cx, top, w, h * 0.55, Tint.of(LEAVES_DARK), h * 0.27)
			_triangle(ci, cx, top, w * 0.75, h * 0.4, Tint.of(LEAVES), 0.0)
		"bush":
			ci.draw_circle(Vector2(cx - w * 0.2, bottom - h * 0.4), h * 0.5, Tint.of(LEAVES_DARK))
			ci.draw_circle(Vector2(cx + w * 0.15, bottom - h * 0.45), h * 0.55, Tint.of(LEAVES))
		"post":
			ci.draw_rect(Rect2(left, top, w, h), Tint.of(POST))
			ci.draw_rect(Rect2(left, top, w, h * 0.15), Tint.of(POST_TOP))
		"sign_left", "sign_right":
			ci.draw_rect(Rect2(cx - w * 0.04, top + h * 0.5, w * 0.08, h * 0.5), Tint.of(POST))
			ci.draw_rect(Rect2(left, top, w, h * 0.55), Tint.of(SIGN))
			_chevron(ci, cx, top + h * 0.275, w * 0.3, h * 0.2, type == "sign_left")
		"rock":
			(
				ci
				. draw_colored_polygon(
					PackedVector2Array(
						[
							Vector2(left, bottom),
							Vector2(left + w * 0.15, top + h * 0.3),
							Vector2(cx, top),
							Vector2(left + w * 0.85, top + h * 0.25),
							Vector2(left + w, bottom),
						]
					),
					Tint.of(ROCK)
				)
			)
		"palm":
			ci.draw_rect(Rect2(cx - w * 0.05, top + h * 0.2, w * 0.1, h * 0.8), Tint.of(PALM_TRUNK))
			for i in 5:
				var angle := -PI + PI * i / 4.0
				var tip := Vector2(
					cx + cos(angle) * w * 0.5, top + h * 0.22 - sin(angle) * h * 0.08
				)
				ci.draw_line(
					Vector2(cx, top + h * 0.2), tip, Tint.of(PALM_LEAF), maxf(w * 0.1, 1.0)
				)
		"cactus":
			ci.draw_rect(Rect2(cx - w * 0.15, top, w * 0.3, h), Tint.of(CACTUS))
			ci.draw_rect(Rect2(left, top + h * 0.35, w * 0.2, h * 0.3), Tint.of(CACTUS))
			ci.draw_rect(Rect2(left + w * 0.8, top + h * 0.2, w * 0.2, h * 0.3), Tint.of(CACTUS))
		"snow_pine":
			ci.draw_rect(
				Rect2(cx - w * 0.07, bottom - h * 0.18, w * 0.14, h * 0.18), Tint.of(TRUNK)
			)
			_triangle(ci, cx, top, w, h * 0.55, Tint.of(LEAVES_DARK), h * 0.27)
			_triangle(ci, cx, top, w * 0.75, h * 0.4, Tint.of(LEAVES), 0.0)
			_triangle(ci, cx, top, w * 0.4, h * 0.18, Tint.of(SNOW), 0.0)
		"lamp":
			ci.draw_rect(Rect2(left, top, w, h), Tint.of(LAMP_POLE))
			ci.draw_rect(Rect2(cx - w * 2.0, top, w * 4.0, h * 0.04), Tint.of(LAMP_POLE))
			ci.draw_rect(Rect2(cx - w * 2.0, top + h * 0.04, w * 1.5, h * 0.03), LAMP_LIGHT)
		"building":
			ci.draw_rect(Rect2(left, top, w, h), Tint.of(BUILDING))
			if w > 8.0:
				for row in 5:
					for col in 3:
						ci.draw_rect(
							Rect2(
								left + w * (0.12 + col * 0.29),
								top + h * (0.08 + row * 0.18),
								w * 0.18,
								h * 0.1
							),
							Tint.of(WINDOW)
						)


static func _triangle(
	ci: CanvasItem, cx: float, top: float, w: float, h: float, color: Color, y_off: float
) -> void:
	(
		ci
		. draw_colored_polygon(
			PackedVector2Array(
				[
					Vector2(cx, top + y_off),
					Vector2(cx + w / 2.0, top + y_off + h),
					Vector2(cx - w / 2.0, top + y_off + h),
				]
			),
			color
		)
	)


static func _chevron(ci: CanvasItem, cx: float, cy: float, w: float, h: float, left: bool) -> void:
	var d := -1.0 if left else 1.0
	(
		ci
		. draw_colored_polygon(
			PackedVector2Array(
				[
					Vector2(cx - d * w / 2.0, cy - h / 2.0),
					Vector2(cx + d * w / 2.0, cy),
					Vector2(cx - d * w / 2.0, cy + h / 2.0),
					Vector2(cx - d * w / 6.0, cy),
				]
			),
			Tint.of(SIGN_MARK)
		)
	)
