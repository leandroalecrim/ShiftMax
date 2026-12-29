class_name Weather
extends RefCounted
## Climas de `data/weather.json`: aderência, neblina, cores e partículas.

const DEFAULT_PATH := "res://data/weather.json"
const CLEAR := "clear"
const CLOUDY := "cloudy"
const HOT_SUN := "hot_sun"
const WINDY := "windy"
## Climas de sol: à noite são só céu limpo.
const SUNNY := [CLEAR, HOT_SUN]
## Pneu recomendado por clima: chuva, tempestade e neve pedem pneu de chuva.
const WET := ["rain", "storm", "snow"]
## O que um clima combinado (campo `mix`) junta dos outros, se o principal não tem.
const MIXED := ["wind", "heat", "storm", "particles", "headlights"]

static var _cache := {}
static var _change := {}  ## Campo `change` (veja [SkyChange]).
static var _mix_chance := {}  ## Campo `mix_chance` (veja [method mix_in]).


static func all(path := DEFAULT_PATH) -> Dictionary:
	if _cache.is_empty():
		var data = JSON.parse_string(FileAccess.get_file_as_string(path))
		if typeof(data) == TYPE_DICTIONARY:
			_cache = data.get("weathers", {})
			_change = data.get("change", {})
			_mix_chance = data.get("mix_chance", {})
			for id: String in _cache:
				if _cache[id].has("mix"):
					_cache[id] = _mix(_cache[id])
		else:
			push_error("Climas inválidos: %s" % path)
	return _cache


## Soma os climas de `mix`: a aderência do principal, a neblina mais densa e o que cada um
## tem de seu. Os campos de [param entry] valem no lugar da soma.
static func _mix(entry: Dictionary) -> Dictionary:
	var out: Dictionary = _cache[entry.mix[0]].duplicate(true)
	for id: String in entry.mix.slice(1):
		var other: Dictionary = _cache[id]
		if float(other.fog.density) > float(out.fog.density):
			out.fog.merge(other.fog, true)
		for key: String in MIXED:
			if other.has(key) and not out.has(key):
				out[key] = other[key]
	out.merge(entry, true)
	return out


## Climas que formam o clima [param id], o principal primeiro.
static func parts(id: String) -> Array:
	return all().get(id, {}).get("mix", [id])


## O clima [param id] sem o sol forte, para quando não é mais dia.
static func without_sun(id: String) -> String:
	if id == HOT_SUN:
		return CLEAR
	return WINDY if parts(id) == [HOT_SUN, WINDY] else id


## Às vezes o clima [param id] vem combinado com outro (campo `mix_chance`). A
## mesma semente dá sempre o mesmo resultado.
static func mix_in(id: String, seed_value: int) -> String:
	all()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed_value * 6271 + 29)
	var left := rng.randf()
	var chances: Dictionary = _mix_chance.get(id, {})
	for mixed: String in chances:
		left -= float(chances[mixed])
		if left < 0.0:
			return mixed
	return id


## Regras da mudança de céu durante a corrida (veja [SkyChange]).
static func change_rules() -> Dictionary:
	all()
	return _change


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
	return Lang.t(String(get_weather(id).get("name", id)))


static func is_wet(id: String) -> bool:
	return parts(id)[0] in WET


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
