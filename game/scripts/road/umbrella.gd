class_name Umbrella
extends RefCounted
## Guarda-chuvas dos pedestres das faixas ([RoadCrossing]) quando chove.
##
## Cada pessoa abre o seu com um pouco de chuva e fecha quando ela passa, umas
## antes das outras. É só visual. O guarda-chuva é um desenho à parte, preso pela
## mão: [method draw] aceita qualquer lugar, inclinação e abertura.
##
## As pessoas ganham `umbrella`: 0 = guardado, 1 = aberto.

const PATH := "res://assets/sprites/umbrellas.png"  ## De tools/art/make_umbrellas.py.
const CELL := Vector2(72, 100)
const STEP := Vector2(74, 102)  ## De uma célula à outra na folha.
const PIXEL := 5.0  ## Unidades de mundo por pixel do desenho.
const GRIP := Vector2(0.70, 0.37)  ## A mão, na célula da pessoa.
const HOLD := Vector2(36, 56)  ## Onde a mão segura, na célula do guarda-chuva.
const STAGES := 3
const OPEN_TIME := 0.45  ## Segundos para abrir ou fechar.
const OPEN_AT := [0.08, 0.35]  ## Quanto de chuva faz cada pessoa abrir.
const TILT := -0.2  ## Deitado para trás, sobre a cabeça.
const SWAY := 0.05  ## Balanço com as passadas.

static var _sheet := []


## Carrega os desenhos antes da corrida, para não travar no meio dela.
static func prepare() -> void:
	_get_sheet()


## Como todos estão na largada, com [param rain] de chuva (0 a 1).
static func install(track: Track, rain: float) -> void:
	for crossing in track.crossings:
		for person: Dictionary in crossing.people:
			person["umbrella"] = 1.0 if _wants(person, rain) else 0.0


static func step(track: Track, rain: float, dt: float) -> void:
	for crossing in track.crossings:
		for person: Dictionary in crossing.people:
			var goal := 1.0 if _wants(person, rain) else 0.0
			person["umbrella"] = move_toward(person.get("umbrella", 0.0), goal, dt / OPEN_TIME)


static func is_out(person: Dictionary) -> bool:
	return person.get("umbrella", 0.0) > 0.0


static func _wants(person: Dictionary, rain: float) -> bool:
	return rain > lerpf(OPEN_AT[0], OPEN_AT[1], RoadPaint.roll(person.index, 0, 70))


## A pessoa com o braço erguido e o guarda-chuva dela, atrás.
static func draw_person(
	ci: CanvasItem, person: Dictionary, cx: float, bottom: float, k: float
) -> void:
	var size := CELL * PIXEL * k
	if size.x < 0.5:
		return
	var side := -1.0 if person.dir < 0.0 else 1.0
	var frame := 0
	var tilt := TILT
	if person.running:
		var frames := RoadHazard.GAIT_FRAMES
		frame = 1 + mini(int(person.gait * frames), frames - 1)
		tilt += SWAY * sin(TAU * 2.0 * person.gait)
	if size.x >= 3.0:
		SceneryCatalog.draw_shadow(ci, cx, bottom, size.x)
	var hand := Vector2(cx + side * (GRIP.x - 0.5) * size.x, bottom - (1.0 - GRIP.y) * size.y)
	draw(ci, person.kind, hand, k, tilt, person.umbrella, side)
	var dest := Rect2(cx - size.x / 2.0, bottom - size.y, size.x * side, size.y)
	SceneryCatalog.stamp(
		ci, _get_sheet(), dest, _cell(RoadCrossing.PEOPLE.find(person.kind), frame)
	)


## O guarda-chuva de [param kind] com o cabo em [param hand], virado para
## [param side] (1 = direita). [param tilt] em radianos, positivo = para a frente.
static func draw(
	ci: CanvasItem, kind: String, hand: Vector2, k: float, tilt: float, open: float, side: float
) -> void:
	_use_mipmaps(ci)
	var row := RoadCrossing.PEOPLE.size() + RoadCrossing.PEOPLE.find(kind)
	var src := _cell(row, mini(int(open * STAGES), STAGES - 1))
	# Giro e espelho em volta da mão; o desenho não usa outra transformação.
	ci.draw_set_transform(hand, tilt * side, Vector2(side, 1.0))
	var unit := PIXEL * k
	SceneryCatalog.stamp(ci, _get_sheet(), Rect2(-HOLD * unit, CELL * unit), src)
	ci.draw_set_transform(Vector2.ZERO)


static func _use_mipmaps(ci: CanvasItem) -> void:
	if ci.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS:
		ci.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS


static func _cell(row: int, column: int) -> Rect2:
	return Rect2(Vector2(column, row) * STEP, CELL)


static func _get_sheet() -> Array:
	if _sheet.is_empty():
		_sheet = SceneryCatalog.load_sheet(PATH)
	return _sheet
