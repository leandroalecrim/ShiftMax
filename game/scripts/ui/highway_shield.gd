class_name HighwayShield
extends RefCounted
## Escudo de rodovia federal das placas, com a BR que passa em cada estado.

const PATH := "res://assets/ui/shield.png"  ## tools/art/make_signs.py
## Rodovia federal que passa em cada estado, pelo id da região.
const HIGHWAYS := {
	"ba": 324,
	"pe": 232,
	"ce": 222,
	"ma": 135,
	"to": 153,
	"pa": 316,
	"am": 174,
	"mt": 163,
	"ms": 262,
	"go": 60,
	"mg": 40,
	"rj": 101,
	"sp": 116,
	"pr": 277,
	"sc": 282,
	"rs": 290,
	# Só nos desafios dos rivais.
	"ac": 364,
	"al": 104,
	"ap": 156,
	"df": 20,
	"es": 259,
	"pb": 230,
	"pi": 343,
	"rn": 304,
	"ro": 425,
	"rr": 401,
	"se": 235,
}


## Escudo da BR do estado [param region_id], centrado em [param center].
static func draw(ci: CanvasItem, center: Vector2, region_id: String) -> void:
	var tex := UiKit.texture(PATH)
	var at := (center - tex.get_size() / 2.0).round()
	ci.draw_texture(tex, at)
	UiKit.label(ci, at + Vector2(24, 18), "BR", 8, UiKit.INK, 0)
	UiKit.label(ci, at + Vector2(24, 30), "%03d" % int(HIGHWAYS[region_id]), 8, UiKit.INK, 0)
