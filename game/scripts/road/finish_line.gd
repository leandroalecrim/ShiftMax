class_name FinishLine
extends RefCounted
## Faixa da chegada pintada no chão, embaixo do [FinishGate]: um desenho e duas
## cores por estado, sempre uma clara e uma escura, para ser vista de longe.

enum { CHECKS, DIAMONDS, ZIGZAG, WAVES, TRIANGLES }

const LENGTH := 2  ## Segmentos que a faixa ocupa, a partir do início da volta.
const COLUMNS := 32
const ROWS := 4  ## Fileiras por segmento, de perto.
const NEAR_BAND := 4.0  ## Altura do segmento na tela que mostra todas as fileiras.
const PLAIN := [CHECKS, "f4f4f0", "1c1e24"]
const STATES := {
	"ba": [TRIANGLES, "f4f1ea", "2f6fb8"],
	"pe": [TRIANGLES, "f6c832", "2f5aa8"],
	"ce": [DIAMONDS, "f0d890", "6a3c1c"],
	"ma": [DIAMONDS, "f2efe6", "2f6fb8"],
	"to": [ZIGZAG, "f0c040", "5a3414"],
	"pa": [ZIGZAG, "efe0c0", "a83a24"],
	"am": [ZIGZAG, "f0ece0", "2c1a16"],
	"mt": [CHECKS, "f0dc98", "1f6a3c"],
	"ms": [TRIANGLES, "f4f4f0", "7a4a28"],
	"go": [DIAMONDS, "f0c040", "2f5ab8"],
	"mg": [DIAMONDS, "f4efe2", "a83a2c"],
	"rj": [WAVES, "f4f4f0", "24262c"],
	"sp": [CHECKS, "f6c832", "1c1e24"],
	"pr": [TRIANGLES, "f4f8f6", "1f6a3c"],
	"sc": [CHECKS, "f4f4f0", "b8322c"],
	"rs": [DIAMONDS, "f4f1ea", "6a2c5a"],
	"rn": [WAVES, "f0dca8", "2f6a84"],
	"pi": [ZIGZAG, "f0dcb0", "7a1c14"],
	"pb": [TRIANGLES, "f6c832", "b8322c"],
	"df": [CHECKS, "f6f6f4", "24506c"],
	"es": [CHECKS, "f8d0dc", "2f5a98"],
	"al": [DIAMONDS, "f4f1ea", "147078"],
	"se": [WAVES, "f4f1ea", "d8482c"],
	"ac": [CHECKS, "f0dc78", "1f6a3c"],
	"ap": [TRIANGLES, "f0e6d2", "8a5434"],
	"ro": [ZIGZAG, "f4f1ea", "8a3a28"],
	"rr": [WAVES, "e8f4f8", "3a6a48"],
}


## Desenha o pedaço da faixa que cai no segmento de [param item], com a neblina
## [param fog] e a luz de poste [param light].
static func draw(
	road: RoadRenderer, item: Dictionary, state: String, fog: float, light: float
) -> void:
	var look: Array = STATES.get(state, PLAIN)
	var haze := fog * road.shade_left(light)
	var pale := Color(String(look[1])).lerp(road.fog_color, haze)
	var deep := Color(String(look[2])).lerp(road.fog_color, haze)
	road.strip(item, -1.0, 1.0, -1.0, 1.0, deep)
	var near: bool = item.p1.y - item.p2.y >= NEAR_BAND * PixelDetail.factor
	var rows := ROWS if near else 1
	var step := 2.0 / COLUMNS
	for r in rows:
		var band := {
			"p1": RoadPatches.point_at(item, float(r) / rows),
			"p2": RoadPatches.point_at(item, float(r + 1) / rows)
		}
		# De longe, uma fileira só: a do meio do segmento.
		var row: int = item.seg.index * ROWS + (r if near else ROWS / 2)
		var from := -1
		for c in COLUMNS + 1:  # Junta as casas claras seguidas numa faixa só.
			if c < COLUMNS and is_pale(look[0], row, c):
				from = c if from < 0 else from
			elif from >= 0:
				var a := from * step - 1.0
				var b := c * step - 1.0
				road.strip(band, a, b, a, b, pale)
				from = -1


## Se a casa da fileira [param row] e coluna [param column] é da cor clara.
static func is_pale(pattern: int, row: int, column: int) -> bool:
	var x := column % 8
	match pattern:
		DIAMONDS:
			return absf(x - 3.5) + absf(row - 3.5) < 4.5
		ZIGZAG:
			return posmod(row + (x if x < 4 else 7 - x), 4) < 2
		WAVES:
			return posmod(row + roundi(1.5 * sin(TAU * x / 8.0)), 4) < 2
		TRIANGLES:
			return absf(x - 3.5) < (row + 1) / 2.0
	return (row / 2 + column / 2) % 2 == 0
