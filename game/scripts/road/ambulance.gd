class_name Ambulance
extends RefCounted
## Socorro de quem foi atropelado numa faixa de pedestres ([RoadCrossing]).
##
## A ambulância chega à calçada depois da faixa quando ninguém está olhando. Na
## volta seguinte, quando quem atropelou se aproxima, o socorrista leva a maca
## até ela, com a pessoa acordada e acenando, e as portas se fecham. Depois ela
## vai embora e a pessoa não atravessa mais nesta corrida.
##
## O socorro fica em `rescue` da faixa e, enquanto a ambulância está lá, do
## segmento `index` dela.

const PATH := "res://assets/sprites/rescue.png"  ## De tools/art/make_rescue.py.
const PIXEL := 5.0  ## Unidades de mundo por pixel das pessoas e da maca...
const VAN_PIXEL := 6.4  ## ...e da ambulância.
const VAN := Vector2(132, 146)
const MEDIC := Vector2(72, 100)
const BED := Vector2(100, 76)
const OPEN := Rect2(Vector2.ZERO, VAN)
const CLOSED := Rect2(Vector2(134, 0), VAN)
const MEDIC_ROW := 148.0
const BED_ROW := 250.0
## Barra de luzes, em frações do desenho a partir do canto de cima à esquerda.
const LIGHTS := [Rect2(0.27, 0.0, 0.17, 0.055), Rect2(0.56, 0.0, 0.17, 0.055)]
const LIGHT_COLORS := [Color("ff3b30"), Color("4aa3ff")]
const BLINKS := 3.2  ## Piscadas por segundo.

const TYPE := "ambulance"  ## No cenário do segmento, só para o carro bater nela.
const X := 1.24  ## Onde estaciona, junto ao meio-fio, em meias larguras.
const WIDTH := 0.3
const CONE_BEFORE := 4  ## Segmentos entre o cone e ela.
const CONE_AT := 1.86
const CONE_WIDTH := 0.95  ## Largura que o carro não passa, para não cruzar o socorro.
const REACH := 26  ## Até quantos segmentos depois (ou antes) da faixa.
const CLEAR := [1.05, 1.85]  ## A calçada precisa estar livre nesta largura.
const VIEW := 230  ## A que distância à frente um jogador pode ver o lugar...
const BEHIND := 12  ## ...e quanto depois de passar.
const BED_FROM := 1.62
const BED_TO := 1.27
const START := 1.6  ## A maca sai quando o jogador está a tantos segundos.
const WAIT_SPEED := CarPhysics.MAX_SPEED * 0.3  ## Quem vem mais devagar conta como nesta.
const ROLL_TIME := 1.2
const DONE := 1.3  ## Quando as portas se fecham.
const GAIT := 2.4
const STAR := Color("ffe14d")

static var _sheet := []


## Carrega os desenhos antes da corrida, para não travar no meio dela.
static func prepare() -> void:
	_get_sheet()


## Chama o socorro para [param person], atropelada por [param racer].
static func request(track: Track, crossing: Dictionary, person: Dictionary, racer: Racer) -> void:
	person["hurt"] = true
	var spot := find_spot(track, crossing.index, signf(person.dir))
	crossing["rescue"] = {
		"person": person,
		"kind": person.kind,
		"by": racer,
		"index": spot.x,
		"side": float(spot.y),
		"there": false,
		"time": 0.0,
	}


## [segmento, lado] com a calçada livre perto da faixa, de preferência depois
## dela e do lado [param side]; segmento -1 se não houver.
static func find_spot(track: Track, crossing: int, side: float) -> Vector2i:
	for way: int in [1, -1]:
		var from := crossing + (RoadCrossing.SIZE + CONE_BEFORE + 1 if way > 0 else -4)
		for k in REACH:
			for s: float in [side, -side]:
				if _is_clear(track, from + way * k, s):
					return Vector2i(from + way * k, int(s))
	return Vector2i(-1, int(side))


static func _is_clear(track: Track, at: int, side: float) -> bool:
	if at < CONE_BEFORE or at + 2 >= track.segments.size():
		return false
	for k in range(at - CONE_BEFORE, at + 2):
		var seg := track.segments[k]
		if not seg.has("street") or seg.has("hazards") or seg.has("crossing"):
			return false
		for obj in seg.scenery:
			var half := SceneryCatalog.width_in_road_units(obj.type) / 2.0
			var x: float = obj.offset * side
			if x + half > CLEAR[0] and x - half < CLEAR[1]:
				return false
	return true


## Tudo como antes da corrida.
static func reset(track: Track) -> void:
	for crossing in track.crossings:
		if crossing.has("rescue"):
			_leave(track, crossing)
		for person: Dictionary in crossing.people:
			person.erase("hurt")
			person.erase("away")


static func step(track: Track, racers: Array[Racer], dt: float) -> void:
	for crossing in track.crossings:
		if not crossing.has("rescue"):
			continue
		var rescue: Dictionary = crossing.rescue
		if not rescue.there:
			if not _is_watched(track, crossing, racers):
				_arrive(track, rescue)
				if rescue.index < 0:
					crossing.erase("rescue")
			continue
		if rescue.time > 0.0 or _arrival(track, rescue) < START:
			rescue.time += dt
		if rescue.time > DONE and not _is_watched(track, crossing, racers):
			_leave(track, crossing)


static func _arrive(track: Track, rescue: Dictionary) -> void:
	rescue.there = true
	rescue.person["away"] = true
	if rescue.index < 0:
		return
	var seg := track.segments[rescue.index]
	seg["rescue"] = rescue
	seg.scenery.append({"type": TYPE, "offset": rescue.side * X, "hit": WIDTH, "rescue": true})
	var before := track.segments[rescue.index - CONE_BEFORE]
	before.scenery.append(
		{
			"type": "traffic_cone",
			"offset": rescue.side * CONE_AT,
			"hit": CONE_WIDTH,
			"rescue": true
		}
	)


static func _leave(track: Track, crossing: Dictionary) -> void:
	var at: int = crossing.rescue.index
	crossing.erase("rescue")
	if at < 0:
		return
	for k: int in [at, at - CONE_BEFORE]:
		var seg := track.segments[k]
		seg.erase("rescue")
		for i in range(seg.scenery.size() - 1, -1, -1):
			if seg.scenery[i].has("rescue"):
				seg.scenery.remove_at(i)


## Se algum jogador pode ver a faixa ou a ambulância agora.
static func _is_watched(track: Track, crossing: Dictionary, racers: Array[Racer]) -> bool:
	var count := track.segments.size()
	for racer in racers:
		if not racer.is_player:
			continue
		var now := floori(racer.z(track.length()) / Track.SEGMENT_LENGTH)
		for at: int in [crossing.index, crossing.rescue.index]:
			if at >= 0 and posmod(at - now + BEHIND, count) < VIEW + BEHIND:
				return true
	return false


## Segundos até quem atropelou chegar à ambulância.
static func _arrival(track: Track, rescue: Dictionary) -> float:
	var length := track.length()
	var gap := fposmod(rescue.index * Track.SEGMENT_LENGTH - rescue.by.z(length), length)
	return gap / maxf(rescue.by.car.speed, WAIT_SPEED)


## Se a sirene toca para [param racer]: a maca começou a andar há menos de um tique.
static func calls(track: Track, racer: Racer, dt: float) -> bool:
	for crossing in track.crossings:
		if crossing.has("rescue"):
			var rescue: Dictionary = crossing.rescue
			if rescue.by == racer and rescue.time > 0.0 and rescue.time <= dt * 1.01:
				return true
	return false


static func draw(road: RoadRenderer, item: Dictionary, k: float) -> void:
	var rescue: Dictionary = item.seg.rescue
	var side: float = rescue.side
	var ground: float = item.p1.y - CityCurb.lift(item.seg, side * X, k)
	if ground > item.clip + 1.0 or VAN.x * PIXEL * k < 2.0:
		return
	if road.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS:
		road.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	var unit := PIXEL * k
	var center: float = item.p1.x + item.p1.w * side * X
	var size := VAN * VAN_PIXEL * k
	var van := Rect2(center - size.x / 2.0, ground - size.y, size.x, size.y)
	var closed: bool = rescue.time >= DONE
	SceneryCatalog.draw_shadow(road, center, ground, van.size.x * 0.8)
	SceneryCatalog.stamp(road, _get_sheet(), van, CLOSED if closed else OPEN)
	_draw_lights(road, van)
	if closed:
		return
	var t := clampf(rescue.time / ROLL_TIME, 0.0, 1.0)
	var x: float = item.p1.x + item.p1.w * side * lerpf(BED_FROM, BED_TO, t)
	var near := ground + 10.0 * unit * (1.0 - 0.6 * t)  # Um pouco à frente da ambulância.
	var moving: bool = rescue.time > 0.0 and t < 1.0
	# O socorrista empurra por trás; quando a maca entra, fica à porta.
	var frame := 0
	if moving:
		var gait := fposmod(rescue.time * GAIT, 1.0)
		frame = 1 + mini(int(gait * RoadHazard.GAIT_FRAMES), RoadHazard.GAIT_FRAMES - 1)
	var medic_src := Rect2(Vector2(frame * (MEDIC.x + 2.0), MEDIC_ROW), MEDIC)
	_stamp(road, medic_src, x + side * 58.0 * unit, near, unit, -side)
	if rescue.time < ROLL_TIME:
		var wave := int(road.anim_time * 4.0) % 2
		var kind := RoadCrossing.PEOPLE.find(rescue.kind)
		var src := Rect2(Vector2((kind * 2 + wave) * (BED.x + 2.0), BED_ROW), BED)
		_stamp(road, src, x, near, unit, -side)


static func _stamp(
	road: RoadRenderer, src: Rect2, cx: float, bottom: float, unit: float, side: float
) -> void:
	var size := src.size * unit
	SceneryCatalog.draw_shadow(road, cx, bottom, size.x * 0.7)
	# Largura negativa espelha sem mudar o lugar.
	var dest := Rect2(cx - size.x / 2.0, bottom - size.y, size.x * side, size.y)
	SceneryCatalog.stamp(road, _get_sheet(), dest, src)


## Vermelho e azul se revezam, acesos mesmo na neblina e na noite.
static func _draw_lights(road: RoadRenderer, van: Rect2) -> void:
	var on := int(road.anim_time * BLINKS * 2.0) % 2
	var light: Rect2 = LIGHTS[on]
	var at := Rect2(van.position + light.position * van.size, light.size * van.size)
	at.size = at.size.max(Vector2.ONE)
	var color: Color = LIGHT_COLORS[on]
	var glow := 0.16 + 0.2 * Tint.night
	for i in 3:
		road.draw_rect(at.grow(van.size.x * 0.05 * (i + 1)), Color(color, glow * (1.0 - i * 0.28)))
	road.draw_rect(at, color.lightened(0.35))


## Estrelinhas de tontura sobre quem espera o socorro.
static func draw_stars(road: RoadRenderer, x: float, ground: float, k: float) -> void:
	var size := maxf(1.0, 34.0 * k)
	for i in 3:
		var a := road.anim_time * 5.0 + TAU * i / 3.0
		var at := Vector2(x + cos(a) * 150.0 * k, ground - (540.0 + 40.0 * sin(a)) * k)
		road.draw_rect(Rect2(at - Vector2(size, size / 3.0), Vector2(size * 2, size / 1.5)), STAR)
		road.draw_rect(Rect2(at - Vector2(size / 3.0, size), Vector2(size / 1.5, size * 2)), STAR)


static func _get_sheet() -> Array:
	if _sheet.is_empty():
		_sheet = SceneryCatalog.load_sheet(PATH)
	return _sheet
