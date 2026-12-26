class_name SpeedBump
extends RefCounted
## Tipos de lombada das ruas e estradas brasileiras. A altura decide o pulo: a
## toda, a mais alta joga o carro bem mais longe do que a mais baixa.
##
## As medidas partem da Resolução 600/2016 do Contran (tipo A com 3,7 m por 8 a
## 10 cm; tipo B com 1,5 m por 6 a 8 cm), com a altura exagerada para aparecer. O
## quebra-molas feito pelos moradores não segue norma nenhuma.
##
## [method shape] completa o obstáculo criado por [RoadHazard] com `variant` e
## `size`.

const STUDS := "studs"  ## Fileira de tachões amarelos.
const LOW := "low"  ## Tipo B.
const STANDARD := "standard"  ## Tipo A.
const RAISED := "raised"  ## Travessia elevada: a faixa de pedestres em cima.
const HOMEMADE := "homemade"  ## Quebra-molas alto e sem pintura.
## Segmentos, altura (unidades de mundo), pulo a toda (1 = buraco), velocidade
## que sobra e dano de quem passa rápido.
const KINDS := {
	STUDS: {"size": 1, "height": 22.0, "power": 1.0, "keep": 0.96, "damage": 0.004},
	LOW: {"size": 2, "height": 45.0, "power": 1.9, "keep": 0.92, "damage": 0.008},
	STANDARD: {"size": 5, "height": 65.0, "power": 3.0, "keep": 0.87, "damage": 0.012},
	RAISED: {"size": 8, "height": 80.0, "power": 3.8, "keep": 0.85, "damage": 0.015},
	HOMEMADE: {"size": 3, "height": 115.0, "power": 5.2, "keep": 0.8, "damage": 0.03},
}
const MAX_SIZE := 8
## Ordem em que aparecem numa pista, nas ruas de cidade e fora delas.
const STREET := [STANDARD, RAISED, STUDS, HOMEMADE, LOW]
const ROAD := [HOMEMADE, STANDARD, LOW]
const LIMIT := 0.55  ## Fração da máxima até onde a lombada não pune.
const CREEP := 0.3  ## Até aqui o carro só balança...
const SOFT := 0.4  ## ...com este pulo.
const BIG_JUMP := 2.5  ## Pulo a partir do qual o carro cai com faíscas.
const EDGE := 0.97
const STRIPES := 10
const STUD_COUNT := 16
const RAMP := 0.2  ## Fração da travessia elevada que é rampa, de cada lado.
const NEAR_BAND := 2.0  ## Altura do segmento, em pixels, a partir da qual há detalhe.


static func shape(track: Track, item: Dictionary) -> void:
	var before := 0
	for other in track.hazards:
		before += 1 if other.kind == item.kind else 0
	var order: Array = STREET if track.segments[item.index].has("street") else ROAD
	var first := absi(hash(track.track_name)) % order.size()
	set_variant(item, order[(first + before) % order.size()])


static func set_variant(item: Dictionary, variant: String) -> void:
	item["variant"] = variant
	item.size = KINDS[variant].size


## Pulo de quem passa a [param pace] da velocidade máxima.
static func power(item: Dictionary, pace: float) -> float:
	return lerpf(SOFT, KINDS[item.variant].power, smoothstep(CREEP, 1.0, pace))


static func keep(item: Dictionary, pace: float) -> float:
	return KINDS[item.variant].keep if pace > LIMIT else 1.0


static func damage(item: Dictionary, pace: float) -> float:
	return KINDS[item.variant].damage if pace > LIMIT else 0.0


## Altura, de 0 a 1, em [param t] (0 = começo, 1 = fim).
static func profile(variant: String, t: float) -> float:
	if variant == RAISED:
		return clampf(minf(t, 1.0 - t) / RAMP, 0.0, 1.0)
	return pow(maxf(sin(PI * clampf(t, 0.0, 1.0)), 0.0), 0.7)


## Quanto um carro em cima dela sobe, em unidades de mundo. [param along] é a
## posição dentro do segmento (0 a 1).
static func lift(seg: Dictionary, along: float) -> float:
	for item: Dictionary in seg.get("hazards", []):
		if item.kind == RoadHazard.BUMP and item.variant != STUDS:
			var t: float = (seg.index - item.index + along) / item.size
			return profile(item.variant, t) * KINDS[item.variant].height
	return 0.0


## Desenha em relevo o pedaço da lombada neste segmento, por cima do chão.
static func draw(road: RoadRenderer, item: Dictionary, px_per_unit: float) -> void:
	for bump: Dictionary in item.seg.hazards:
		if bump.kind != RoadHazard.BUMP or item.p1.y > item.clip + 1.0:
			continue
		var near: bool = item.p1.y - item.p2.y >= NEAR_BAND * PixelDetail.factor
		var row: int = item.seg.index - bump.index
		if bump.variant == STUDS:
			_draw_studs(road, item, px_per_unit, near)
			continue
		var slices := 3 if near and bump.size < MAX_SIZE else 2 if near else 1
		for i in range(slices - 1, -1, -1):  # Do fundo para a frente.
			_draw_slice(road, item, bump, row, Vector2(i, i + 1) / slices, px_per_unit)


static func _draw_slice(
	road: RoadRenderer, item: Dictionary, bump: Dictionary, row: int, part: Vector2, k: float
) -> void:
	var a := (row + part.x) / float(bump.size)
	var b := (row + part.y) / float(bump.size)
	var height: float = KINDS[bump.variant].height * k
	var near := RoadPatches.point_at(item, part.x)
	var far := RoadPatches.point_at(item, part.y)
	var up1 := profile(bump.variant, a)
	var up2 := profile(bump.variant, b)
	near.y -= up1 * height
	far.y -= up2 * height
	# Clara na subida, escura na descida.
	var tone := clampf((up2 - up1) * bump.size * (part.y - part.x) * 0.4, -0.22, 0.22)
	var base := _toned(road.palette[RoadHazard.BUMP], tone)
	if bump.variant == HOMEMADE:
		base = base.lerp(road.palette.road_light, 0.45)
	_band(road, near, far, Vector2(-EDGE, EDGE), Vector2(-EDGE, EDGE), base)
	var yellow := _toned(road.palette.speed_bump_mark, tone)
	match bump.variant:
		HOMEMADE:
			_draw_stains(road, near, far, bump, row, base)
		RAISED:
			_draw_raised(road, near, far, Vector2(a, b), [yellow, _toned(road.palette.lane, tone)])
		_:
			var width := 2.0 * EDGE / STRIPES
			for i in STRIPES:
				var x := -EDGE + i * width
				var from := x + width * 0.5 * a
				var to := x + width * 0.5 * b
				var half := width * 0.5
				_band(road, near, far, Vector2(from, from + half), Vector2(to, to + half), yellow)


## Triângulos amarelos nas rampas e a faixa de pedestres em cima.
static func _draw_raised(
	road: RoadRenderer, near: Dictionary, far: Dictionary, t: Vector2, colors: Array
) -> void:
	var bars := 12
	var width := 2.0 * EDGE / bars
	for i in bars:
		var x := -EDGE + (i + 0.5) * width
		if t.y <= RAMP + 0.01 or t.x >= 1.0 - RAMP - 0.01:
			var slope := RAMP + 0.05
			var one := width * 0.45 * clampf(1.0 - minf(t.x, 1.0 - t.x) / slope, 0.0, 1.0)
			var two := width * 0.45 * clampf(1.0 - minf(t.y, 1.0 - t.y) / slope, 0.0, 1.0)
			_band(road, near, far, Vector2(x - one, x + one), Vector2(x - two, x + two), colors[0])
		else:
			var half := Vector2(x - width * 0.27, x + width * 0.27)
			_band(road, near, far, half, half, colors[1])


## Quebra-molas: remendos de concreto e riscos de fundo de carro.
static func _draw_stains(
	road: RoadRenderer, near: Dictionary, far: Dictionary, bump: Dictionary, row: int, base: Color
) -> void:
	for i in 7:
		var x := RoadPaint.roll(bump.index, i, 81) * 1.7 - 0.85
		var half := 0.02 + 0.07 * RoadPaint.roll(bump.index, i, 82)
		var shift := (RoadPaint.roll(bump.index + row, i, 83) - 0.5) * 0.04
		var color := base.lightened(0.16) if i % 3 else base.darkened(0.3)
		_band(
			road,
			near,
			far,
			Vector2(x - half + shift, x + half),
			Vector2(x - half, x + half - shift),
			color
		)


static func _draw_studs(
	road: RoadRenderer, item: Dictionary, px_per_unit: float, near: bool
) -> void:
	var yellow: Color = road.palette.speed_bump_mark
	var up: float = KINDS[STUDS].height * px_per_unit
	for line in 2 if near else 1:
		var t := 0.55 - 0.4 * line
		var front := RoadPatches.point_at(item, t)
		var back := RoadPatches.point_at(item, t + 0.22)
		var top := front.duplicate()
		top.y -= up
		back.y -= up
		for i in STUD_COUNT:
			var x := -EDGE + 2.0 * EDGE * (i + 0.5) / STUD_COUNT
			var side := Vector2(x - 0.028, x + 0.028)
			_band(road, top, back, side, side, yellow.lightened(0.25))
			_band(road, front, top, side, side, yellow.darkened(0.25))


static func _toned(color: Color, tone: float) -> Color:
	return color.lightened(tone) if tone > 0.0 else color.darkened(-tone)


## Faixa entre dois pontos da pista, de x a y de cada vetor (±1 = bordas).
static func _band(
	road: RoadRenderer, near: Dictionary, far: Dictionary, a: Vector2, b: Vector2, color: Color
) -> void:
	var tint := Tint.of(color)
	(
		road
		. draw_primitive(
			PackedVector2Array(
				[
					Vector2(near.x + near.w * a.x, near.y),
					Vector2(near.x + near.w * a.y, near.y),
					Vector2(far.x + far.w * b.y, far.y),
					Vector2(far.x + far.w * b.x, far.y),
				]
			),
			PackedColorArray([tint, tint, tint, tint]),
			PackedVector2Array()
		)
	)
