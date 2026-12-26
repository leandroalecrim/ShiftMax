class_name Weather
extends RefCounted
## Climas de `data/weather.json`: aderência, neblina, cores e partículas.

const DEFAULT_PATH := "res://data/weather.json"
const CLEAR := "clear"
const CLOUDY := "cloudy"
const HOT_SUN := "hot_sun"
## Climas de sol: à noite são só céu limpo.
const SUNNY := [CLEAR, HOT_SUN]
## Pneu recomendado por clima: chuva, tempestade e neve pedem pneu de chuva.
const WET := ["rain", "storm", "snow"]

static var _cache := {}


static func all(path := DEFAULT_PATH) -> Dictionary:
	if _cache.is_empty():
		var data = JSON.parse_string(FileAccess.get_file_as_string(path))
		if typeof(data) == TYPE_DICTIONARY:
			_cache = data.get("weathers", {})
		else:
			push_error("Climas inválidos: %s" % path)
	return _cache


static func ids() -> Array[String]:
	var out: Array[String] = []
	for id in all():
		out.append(String(id))
	return out


## Dados do clima [param id], com o próprio id em `id`.
static func get_weather(id: String) -> Dictionary:
	var w: Dictionary = all().get(id, all().get(CLEAR, {})).duplicate(true)
	w["id"] = id if all().has(id) else CLEAR
	return w


static func display_name(id: String) -> String:
	return String(get_weather(id).get("name", id))


static func is_wet(id: String) -> bool:
	return id in WET


## Sorteia o clima de uma corrida pelos pesos do tema ([[id, peso], ...]).
## A mesma semente dá sempre o mesmo clima.
static func pick(weights: Array, seed_value: int) -> String:
	if weights.is_empty():
		return CLEAR
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed_value * 7919 + 17)
	var total := 0.0
	for entry in weights:
		total += float(entry[1])
	var roll := rng.randf() * total
	for entry in weights:
		roll -= float(entry[1])
		if roll <= 0.0:
			return String(entry[0])
	return String(weights[-1][0])
