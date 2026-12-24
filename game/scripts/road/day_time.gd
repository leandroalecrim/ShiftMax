class_name DayTime
extends RefCounted
## Períodos do dia de `data/time_of_day.json` (manhã, dia, tarde, noite) e a
## transição suave na última volta.
##
## Cada corrida tem um período de largada ([code]from[/code]) e um de chegada
## ([code]to[/code]); quando são diferentes, a luz muda devagar ao longo da
## última volta, sempre para o período seguinte da ordem
## (manhã → dia → tarde → noite → manhã).

const PATH := "res://data/time_of_day.json"
const DAY := "day"
const NIGHT := "night"
## Escuridão da noite comum (0 = noite mais clara, 1 = mais escura).
const NORMAL_DARKNESS := 0.5
## Abaixo da primeira a noite é "clara"; a partir da segunda, "escura".
const DARKNESS_STEPS := [1.0 / 3.0, 2.0 / 3.0]

static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if typeof(parsed) == TYPE_DICTIONARY:
			_data = parsed
		else:
			push_error("Períodos inválidos: %s" % PATH)
	return _data


static func ids() -> Array[String]:
	var out: Array[String] = []
	for id in data().get("order", []):
		out.append(String(id))
	return out


## Dados do período [param id] (dia, se não existir).
static func get_period(id: String) -> Dictionary:
	var periods: Dictionary = data().get("periods", {})
	var p: Dictionary = periods.get(id, periods.get(DAY, {})).duplicate(true)
	p["id"] = id if periods.has(id) else DAY
	return p


static func display_name(id: String) -> String:
	return String(get_period(id).get("name", id))


## Período que vem depois de [param id] na ordem do dia.
static func next(id: String) -> String:
	var order := ids()
	var i := order.find(id)
	return order[(i + 1) % order.size()] if i >= 0 else DAY


## Sorteia largada e chegada de uma corrida. A mesma semente dá sempre o
## mesmo resultado. [param weather_id] "night" força a largada à noite.
static func pick(seed_value: int, weather_id := "") -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed_value * 4099 + 31)
	var from := NIGHT if weather_id == NIGHT else _weighted(rng)
	var to := from
	if rng.randf() < float(data().get("transition_chance", 0.0)):
		to = next(from)
	return {"from": from, "to": to, "darkness": _pick_darkness(seed_value)}


## Período da corrida num tema: o campo `period` do tema fixa largada e
## chegada (sem transição); sem ele, sorteia como [method pick].
## A escuridão da noite (`darkness`) é sorteada nos dois casos.
static func for_theme(theme: Dictionary, seed_value: int, weather_id := "") -> Dictionary:
	if theme.has("period"):
		var id := String(theme.period)
		return {"from": id, "to": id, "darkness": _pick_darkness(seed_value)}
	return pick(seed_value, weather_id)


## Sorteio próprio, para não mudar os períodos que cada semente já dava.
static func _pick_darkness(seed_value: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed_value * 6151 + 73)
	return rng.randf()


## Se a corrida [param period] passa pela noite, na largada ou na chegada.
static func has_night(period: Dictionary) -> bool:
	return NIGHT in [period.get("from", DAY), period.get("to", DAY)]


static func darkness_of(period: Dictionary) -> float:
	return float(period.get("darkness", NORMAL_DARKNESS))


## Multiplicador [param key] do campo `darkness` da noite: 1 na noite comum,
## indo até o valor da noite mais clara ou da mais escura.
static func night_scale(key: String, darkness: float) -> float:
	var ends: Array = get_period(NIGHT).darkness[key]
	if darkness < NORMAL_DARKNESS:
		return lerpf(float(ends[0]), 1.0, darkness / NORMAL_DARKNESS)
	return lerpf(1.0, float(ends[1]), (darkness - NORMAL_DARKNESS) / (1.0 - NORMAL_DARKNESS))


## Nome do período; a noite diz também se é clara ou escura.
static func full_name(id: String, darkness := NORMAL_DARKNESS) -> String:
	var name := display_name(id)
	if id == NIGHT and darkness < DARKNESS_STEPS[0]:
		return name + " clara"
	if id == NIGHT and darkness >= DARKNESS_STEPS[1]:
		return name + " escura"
	return name


static func _weighted(rng: RandomNumberGenerator) -> String:
	var weights: Dictionary = data().get("weights", {})
	var total := 0.0
	for id in weights:
		total += float(weights[id])
	var roll := rng.randf() * total
	for id in weights:
		roll -= float(weights[id])
		if roll <= 0.0:
			return String(id)
	return DAY


## Quanto da transição já aconteceu (0 a 1) para quem percorreu
## [param distance] numa corrida de [param laps] voltas de [param track_length].
## Fica em 0 até a última volta e sobe suavemente ao longo dela.
static func blend(distance: float, laps: int, track_length: float) -> float:
	if track_length <= 0.0:
		return 0.0
	var into_last := (distance - (laps - 1) * track_length) / track_length
	return smoothstep(0.0, 1.0, clampf(into_last, 0.0, 1.0))


## Texto curto para menus: "Tarde" ou "Tarde → Noite escura".
static func label(period: Dictionary) -> String:
	var dark := darkness_of(period)
	var from := full_name(String(period.get("from", DAY)), dark)
	if period.get("to", period.get("from")) == period.get("from"):
		return from
	return "%s → %s" % [from, full_name(String(period.to), dark)]
