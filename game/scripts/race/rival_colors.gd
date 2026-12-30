class_name RivalColors
extends RefCounted
## Garante que nenhum rival corra com uma cor parecida com a de um jogador ou
## com a de outro rival.
## A distância é medida no espaço Oklab, que segue a percepção humana: duas
## cores abaixo de [constant MIN_DISTANCE] são confundidas na pista.

const MIN_DISTANCE := 0.12

static var _known := {}  ## Cores já convertidas: são poucas e a conta é cara.


## Distância perceptual (Oklab) entre duas cores.
static func distance(a: Color, b: Color) -> float:
	return _oklab(a).distance_to(_oklab(b))


## [code]true[/code] se [param color] fica perto demais de alguma cor de [param others].
static func is_too_close(color: Color, others: Array) -> bool:
	for other in others:
		if distance(color, other) < MIN_DISTANCE:
			return true
	return false


## Cor do rival: a própria [param color] se ela se distingue de todos os
## [param players]; senão, a cor reserva ([param spares]) mais distante das
## dos jogadores e das já usadas ([param used]).
static func resolve(color: Color, players: Array, used: Array, spares: Array) -> Color:
	if not is_too_close(color, players):
		return color
	var taken := players + used
	var best := color
	var best_gap := -1.0
	for spare: Color in spares:
		var gap := _min_distance(spare, taken)
		if gap > best_gap:
			best_gap = gap
			best = spare
	return best


static func _min_distance(color: Color, others: Array) -> float:
	var out := INF
	for other in others:
		out = minf(out, distance(color, other))
	return out


static func _oklab(c: Color) -> Vector3:
	if not _known.has(c):
		_known[c] = _convert(c)
	return _known[c]


static func _convert(c: Color) -> Vector3:
	var r := _linear(c.r)
	var g := _linear(c.g)
	var b := _linear(c.b)
	var l := pow(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b, 1.0 / 3.0)
	var m := pow(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b, 1.0 / 3.0)
	var s := pow(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b, 1.0 / 3.0)
	return Vector3(
		0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
		1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
		0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
	)


static func _linear(v: float) -> float:
	return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)
