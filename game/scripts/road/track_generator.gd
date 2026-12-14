class_name TrackGenerator
extends RefCounted
## Gera pistas originais a partir de uma semente e de parâmetros simples.
##
## A mesma semente sempre gera a mesma pista, então o campeonato guarda só os
## parâmetros (`data/championship.json`). Uma pista desenhada à mão em JSON
## pode substituir a gerada usando o campo `file`.

const START_STRAIGHT := 40
const SIGN_MIN_CURVE := 3.5
const POST_EVERY := 10
const POST_OFFSET := 1.25


## [param race]: `seed`, `length` (segmentos), `curviness` e `hilliness`
## (0 a 1), `laps`, `name`. [param theme]: `scenery` = [[tipo, peso], ...];
## opcionais `scenery_gap` (segmentos entre objetos, [mín, máx]) e
## `scenery_offset` (distância da pista em meias larguras, [mín, máx]),
## `scenery_sides` (lados com decoração: -1 esquerda, 1 direita) e
## `post_type` (balizador da beira da pista; "none" = sem balizadores).
static func generate(race: Dictionary, theme: Dictionary) -> Track:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(race.get("seed", 1))
	var target := int(race.get("length", 1000))
	var curviness := float(race.get("curviness", 0.5))
	var hilliness := float(race.get("hilliness", 0.3))

	var sections := [{"enter": 0, "hold": START_STRAIGHT, "leave": 0, "curve": 0, "hill": 0}]
	var curve_starts := []  # [segmento, curva]
	var total := START_STRAIGHT
	var height := 0.0
	while total < target - 60:
		var enter := rng.randi_range(10, 30)
		var hold := rng.randi_range(10, 50)
		var leave := rng.randi_range(10, 30)
		var curve := 0.0
		if rng.randf() < 0.35 + 0.55 * curviness:
			curve = (
				rng.randf_range(1.5, 2.0 + 4.5 * curviness) * (1.0 if rng.randf() < 0.5 else -1.0)
			)
			curve_starts.append([total, curve])
		var hill := 0.0
		if rng.randf() < hilliness:
			hill = (
				rng.randf_range(10.0, 15.0 + 30.0 * hilliness)
				* (1.0 if rng.randf() < 0.5 else -1.0)
			)
			# Evita acumular altura demais numa direção.
			if absf(height + hill) > 60.0:
				hill = -hill
		height += hill
		sections.append(
			{"enter": enter, "hold": hold, "leave": leave, "curve": curve, "hill": hill}
		)
		total += enter + hold + leave
	sections.append({"enter": 0, "hold": 30, "leave": 0, "curve": 0, "hill": 0})
	total += 30

	var post := str(theme.get("post_type", "post"))
	var scenery := []
	if post != "none":
		scenery = [
			{"from": 0, "to": total, "every": POST_EVERY, "type": post, "offset": -POST_OFFSET},
			{"from": 5, "to": total, "every": POST_EVERY, "type": post, "offset": POST_OFFSET},
		]
	_add_theme_scenery(scenery, theme, rng, total)
	for cs in curve_starts:
		if absf(cs[1]) >= SIGN_MIN_CURVE:
			# Placa do lado de fora da curva, apontando para dentro.
			var outside: float = -1.6 if cs[1] > 0 else 1.6
			var sign_type := "sign_right" if cs[1] > 0 else "sign_left"
			for back in [16, 8]:
				if cs[0] - back > START_STRAIGHT:
					scenery.append({"segment": cs[0] - back, "type": sign_type, "offset": outside})

	var data := {
		"name": str(race.get("name", "Pista")),
		"laps": int(race.get("laps", 3)),
		"lanes": Track.DEFAULT_LANES,
		"sections": sections,
		"scenery": scenery,
	}
	return Track.from_dict(data)


static func _add_theme_scenery(
	scenery: Array, theme: Dictionary, rng: RandomNumberGenerator, total: int
) -> void:
	var pool: Array = theme.get("scenery", [["tree", 1]])
	var weight_sum := 0.0
	for entry in pool:
		weight_sum += float(entry[1])
	var gap: Array = theme.get("scenery_gap", [4, 9])
	var spread: Array = theme.get("scenery_offset", [1.8, 3.2])
	for side in theme.get("scenery_sides", [-1.0, 1.0]):
		var i := rng.randi_range(0, int(gap[0]))
		while i < total:
			var pick := rng.randf() * weight_sum
			var type := str(pool[0][0])
			for entry in pool:
				pick -= float(entry[1])
				if pick <= 0.0:
					type = str(entry[0])
					break
			var offset: float = float(side) * rng.randf_range(float(spread[0]), float(spread[1]))
			scenery.append({"segment": i, "type": type, "offset": offset})
			i += rng.randi_range(int(gap[0]), int(gap[1]))
