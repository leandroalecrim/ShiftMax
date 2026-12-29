class_name Umbrella
extends RefCounted
## Guarda-chuvas dos pedestres das faixas ([RoadCrossing]) quando chove.
##
## Cada pessoa abre o seu com um pouco de chuva e fecha quando ela passa, umas
## antes das outras. É só visual. O guarda-chuva é um desenho à parte, preso pela
## mão: [method draw] aceita qualquer lugar, inclinação e abertura.
##
## Na chuva com vento ([method blow]) as rajadas o entortam e, em cada uma, ele
## vira do avesso ou, perto de um jogador, escapa da mão e sai voando. Quem o
## perdeu só tem outro depois que os jogadores vão embora.
##
## As pessoas ganham `umbrella` (0 = guardado, 1 = aberto) e, com vento, `lean`
## (inclinação no mapa da tela, + = direita), `flip` (1 = do avesso) e, se ele
## voou, `lost` e `flight`.

const PATH := "res://assets/sprites/umbrellas.png"  ## De tools/art/make_umbrellas.py.
const CELL := Vector2(72, 100)
const STEP := Vector2(74, 102)  ## De uma célula à outra na folha.
const PIXEL := 5.0  ## Unidades de mundo por pixel do desenho.
const GRIP := Vector2(0.70, 0.37)  ## A mão, na célula da pessoa.
const HOLD := Vector2(36, 56)  ## Onde a mão segura, na célula do guarda-chuva.
const STAGES := 3
const TWISTED := 3
const INVERTED := 4
const OPEN_TIME := 0.45  ## Segundos para abrir ou fechar.
const OPEN_AT := [0.08, 0.35]  ## Quanto de chuva faz cada pessoa abrir.
const TILT := -0.2  ## Deitado para trás, sobre a cabeça.
const SWAY := 0.05  ## Balanço com as passadas.
const LEAN := 0.55  ## Quanto o vento de lado o inclina.
const SHAKE := 0.07  ## Tremor nas rajadas.
const GIVE := [0.3, 0.75]  ## Rajada que cada guarda-chuva não aguenta.
const FLY_CHANCE := 0.45  ## Os outros só viram do avesso.
const FLIP_TIME := 0.25
const FLIP_HOLD := 1.6  ## Segundos do avesso depois da rajada.
const NEAR := 70.0 * Track.SEGMENT_LENGTH  ## Só voa com um jogador a essa distância.
const FLIGHT_TIME := 5.0
const FLIGHT_SPEED := 1100.0  ## Unidades por segundo para o lado.
const FLIGHT_RISE := 520.0
const FLIGHT_SPIN := 5.0  ## Radianos por segundo.

static var _sheet := []


## Carrega os desenhos antes da corrida, para não travar no meio dela.
static func prepare() -> void:
	_get_sheet()


## Como todos estão na largada, com [param rain] de chuva (0 a 1).
static func install(track: Track, rain: float) -> void:
	for crossing in track.crossings:
		for person: Dictionary in crossing.people:
			for key: String in ["lean", "flip", "flip_left", "lost", "flight", "blows", "shake"]:
				person.erase(key)
			person["umbrella"] = 1.0 if _wants(person, rain) else 0.0


## O vento da corrida nos guarda-chuvas. [param cars] = onde está cada jogador na
## volta, em unidades de mundo.
static func blow(
	track: Track, wind: WindGusts, rain: float, cars: PackedFloat32Array, dt: float
) -> void:
	for crossing in track.crossings:
		var near := _is_near(track, crossing.index, cars)
		for person: Dictionary in crossing.people:
			_blow_person(person, wind, near, dt)
			if person.has("lost") and not person.has("flight") and not near:
				person.erase("lost")
				person["umbrella"] = 1.0 if _wants(person, rain) else 0.0


static func _is_near(track: Track, index: int, cars: PackedFloat32Array) -> bool:
	for z in cars:
		if fposmod(index * Track.SEGMENT_LENGTH - z, track.length()) < NEAR:
			return true
	return false


static func _blow_person(person: Dictionary, wind: WindGusts, near: bool, dt: float) -> void:
	if person.has("flight"):
		person.flight.time += dt
		if person.flight.time >= FLIGHT_TIME:
			person.erase("flight")
	if not is_out(person):
		person["flip"] = 0.0
		return
	var across := wind.local(person.index).x
	var gust := wind.gust()
	person["shake"] = fposmod(person.get("shake", 0.0) + dt * 4.0, 1.0)
	var tremor := sin(TAU * (person.shake + RoadPaint.roll(person.index, 0, 71)))
	person["lean"] = across * wind.strength() * LEAN + tremor * gust * SHAKE
	var blows: int = person.get("blows", 0)
	var left: float = person.get("flip_left", 0.0)
	if gust > lerpf(GIVE[0], GIVE[1], RoadPaint.roll(person.index, blows, 72)):
		if near and person.umbrella >= 1.0:
			if RoadPaint.roll(person.index, blows, 73) < FLY_CHANCE:
				_let_go(person, across)
				return
		left = FLIP_HOLD
	elif left > 0.0:
		left -= dt
		if left <= 0.0:
			person["blows"] = blows + 1
	person["flip_left"] = left
	var goal := 1.0 if left > 0.0 else 0.0
	person["flip"] = move_toward(person.get("flip", 0.0), goal, dt / FLIP_TIME)


static func _let_go(person: Dictionary, across: float) -> void:
	# Com o vento ao longo da pista, ainda vai um pouco para o lado.
	var way := (-1.0 if across < 0.0 else 1.0) * maxf(absf(across), 0.4)
	var side := -1.0 if person.dir < 0.0 else 1.0
	person["flight"] = {
		"time": 0.0, "way": way, "x": person.x, "side": side, "flip": person.get("flip", 0.0)
	}
	person["lost"] = true
	person["blows"] = person.get("blows", 0) + 1
	person["umbrella"] = 0.0
	person["flip"] = 0.0
	person["flip_left"] = 0.0


## Onde ele está [param time] segundos depois de escapar: deslocamento da mão, em
## unidades de mundo (y para cima), sem contar a altura dela.
static func flight_offset(flight: Dictionary) -> Vector2:
	var t: float = flight.time
	# Arranca devagar e sobe aos solavancos.
	var run := t * t / (t + 0.35)
	return Vector2(flight.way * FLIGHT_SPEED, FLIGHT_RISE + 60.0 * sin(t * 6.0)) * run


static func step(track: Track, rain: float, dt: float) -> void:
	for crossing in track.crossings:
		for person: Dictionary in crossing.people:
			var goal := 1.0 if _wants(person, rain) else 0.0
			person["umbrella"] = move_toward(person.get("umbrella", 0.0), goal, dt / OPEN_TIME)


static func is_out(person: Dictionary) -> bool:
	return person.get("umbrella", 0.0) > 0.0


static func _wants(person: Dictionary, rain: float) -> bool:
	return (
		not person.has("lost")
		and rain > lerpf(OPEN_AT[0], OPEN_AT[1], RoadPaint.roll(person.index, 0, 70))
	)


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
	tilt += person.get("lean", 0.0) * side
	draw(ci, person.kind, hand, k, tilt, person.umbrella, side, person.get("flip", 0.0))
	var dest := Rect2(cx - size.x / 2.0, bottom - size.y, size.x * side, size.y)
	SceneryCatalog.stamp(
		ci, _get_sheet(), dest, _cell(RoadCrossing.PEOPLE.find(person.kind), frame)
	)


## O guarda-chuva que escapou de [param person]. [param cx] é onde ele escapou.
static func draw_flight(
	ci: CanvasItem, person: Dictionary, cx: float, bottom: float, k: float
) -> void:
	var flight: Dictionary = person.flight
	var size := CELL * PIXEL * k
	if size.x < 0.5:
		return
	var way := signf(flight.way)
	var offset := flight_offset(flight) * k
	var hand := Vector2(
		cx + flight.side * (GRIP.x - 0.5) * size.x + offset.x,
		bottom - (1.0 - GRIP.y) * size.y - offset.y
	)
	# Gira em volta do meio dele, não da mão.
	var turn: float = way * FLIGHT_SPIN * maxf(flight.time - 0.15, 0.0)
	var middle := Vector2(0.0, -HOLD.y * 0.5) * PIXEL * k
	hand += middle - middle.rotated(turn)
	draw(ci, person.kind, hand, k, turn * flight.side, 1.0, flight.side, flight.flip)


## O guarda-chuva de [param kind] com o cabo em [param hand], virado para
## [param side] (1 = direita). [param tilt] em radianos, positivo = para a frente;
## [param flip] é quanto virou do avesso.
static func draw(
	ci: CanvasItem,
	kind: String,
	hand: Vector2,
	k: float,
	tilt: float,
	open: float,
	side: float,
	flip := 0.0
) -> void:
	_use_mipmaps(ci)
	var row := RoadCrossing.PEOPLE.size() + RoadCrossing.PEOPLE.find(kind)
	var stage := mini(int(open * STAGES), STAGES - 1)
	if flip > 0.0 and open >= 1.0:
		stage = INVERTED if flip >= 1.0 else TWISTED
	var src := _cell(row, stage)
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
