class_name SkyChange
extends RefCounted
## Clima e período do dia de uma corrida, da largada à chegada.
##
## Em parte das corridas (campo `change` de `data/weather.json`) o céu muda uma
## vez no meio da prova: nubla, chove, venta, abre, entardece, anoitece ou
## amanhece. A mudança começa num ponto sorteado, dura quase uma volta e segue o
## jogador mais adiantado; é a mesma para todos os carros e para as duas metades
## da tela dividida. O [RoadRenderer] mistura os dois visuais com [method blend].

const FIRST := 0.3  ## Voltas antes de qualquer mudança.
const TAIL := 0.4  ## Voltas que sobram no fim com o tempo já mudado.
## Ponto da mudança em que ela é avisada e a música troca.
const TURN := 0.4
## Quando o tempo fecha, o céu escurece antes e a chuva vem depois...
const RAIN_IN := Vector2(0.35, 0.9)
const SOAK_IN := Vector2(0.45, 1.0)
## ...e, quando abre, ela para antes, com o chão ainda molhado.
const RAIN_OUT := Vector2(0.0, 0.55)
const DRY_OUT := Vector2(0.35, 1.0)
const WET_FROM := 0.15  ## Chão molhado a partir deste tanto de [method wetness].
const DRY_FROM := 0.6  ## A lama começa a secar abaixo deste tanto de [method wetness].
const EVEN_SHARE := 0.5  ## Peso da chuva numa pista sem climas no tema.

var kind := ""  ## Chave de `kinds` ("" = nada muda).
var from_weather := Weather.CLEAR
var to_weather := Weather.CLEAR
var from_period := DayTime.DAY
var to_period := DayTime.DAY
var darkness := DayTime.NORMAL_DARKNESS
var start := INF  ## Voltas percorridas quando a mudança começa.
var span := 1.0  ## Duração, em voltas.
var progress := 0.0  ## Quanto da mudança já passou (0 a 1).


## Chance de cada mudança numa corrida do tema [param theme] que larga com o
## clima [param weather_id] no período [param period_id]. As chances somam
## `chance`; com [param certain], somam 1.
static func odds(
	theme: Dictionary, weather_id: String, period_id: String, certain := false
) -> Dictionary:
	var rules := Weather.change_rules()
	var weather := _base_weather(weather_id)
	var out := {}
	var total := 0.0
	for id: String in rules.kinds:
		var entry: Dictionary = rules.kinds[id]
		if not (
			weather in entry.get("from", [weather]) and period_id in entry.get("at", [period_id])
		):
			continue
		var weight := float(entry.weight)
		if _rains(_target(entry, weather)) > _rains(weather):
			weight *= _rain_share(theme)
		if weight > 0.0:
			out[id] = weight
			total += weight
	for id: String in out:
		out[id] *= (1.0 if certain else float(rules.chance)) / total
	return out


## Sorteia o que acontece numa corrida de [param laps] voltas. [param forced]
## escolhe a mudança, para testes.
static func roll(
	theme: Dictionary,
	weather_id: String,
	period: Dictionary,
	laps: int,
	seed_value: int,
	forced := ""
) -> SkyChange:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var sky := SkyChange.new()
	sky.from_weather = _base_weather(weather_id)
	sky.to_weather = sky.from_weather
	sky.from_period = String(period.get("from", DayTime.DAY))
	sky.to_period = sky.from_period
	sky.darkness = DayTime.darkness_of(period)
	var chosen := forced
	if chosen == "":
		var left := rng.randf()
		var chances := odds(theme, weather_id, sky.from_period)
		for id: String in chances:
			left -= float(chances[id])
			if left < 0.0:
				chosen = id
				break
	if chosen != "":
		sky._plan(chosen, laps, rng)
	return sky


func _plan(id: String, laps: int, rng: RandomNumberGenerator) -> void:
	var rules := Weather.change_rules()
	kind = id
	to_weather = _target(rules.kinds[id], from_weather)
	to_period = String(rules.kinds[id].get("period", from_period))
	span = minf(rng.randf_range(rules.laps[0], rules.laps[1]), laps - FIRST - 0.1)
	start = rng.randf_range(FIRST, maxf(FIRST, laps - span - TAIL))


## Clima a que a mudança [param entry] leva quem larga com [param weather].
static func _target(entry: Dictionary, weather: String) -> String:
	return String(entry.get("to", {}).get(weather, entry.get("weather", weather)))


## O clima "noite" é o período da noite com céu limpo.
static func _base_weather(id: String) -> String:
	return Weather.CLEAR if id == DayTime.NIGHT else id


## Quanto chove no lugar: a parte da chuva e da tempestade nos pesos do tema.
static func _rain_share(theme: Dictionary) -> float:
	var total := 0.0
	var wet := 0.0
	for entry: Array in theme.get("weather", []):
		total += float(entry[1])
		if entry[0] in ["rain", "storm"]:
			wet += float(entry[1])
	return wet / total if total > 0.0 else EVEN_SHARE


func changes() -> bool:
	return kind != ""


## Leva a mudança até o ponto de quem percorreu [param laps_done] voltas. Nunca
## volta atrás.
func advance(laps_done: float) -> void:
	if changes():
		progress = maxf(progress, clampf((laps_done - start) / span, 0.0, 1.0))


## Mistura do visual da largada (0) com o da chegada (1).
func blend() -> float:
	return smoothstep(0.0, 1.0, progress)


func turned() -> bool:
	return changes() and progress >= TURN


## Ícones do céu da largada e do da chegada, para o aviso da mudança.
func icons() -> Array[String]:
	return [icon_for(from_weather, from_period), icon_for(to_weather, to_period)]


## Ícone do clima [param weather_id] no período [param period_id]: o céu e o sol
## ou a lua são do período, então a chuva da noite não é igual à do dia.
static func icon_for(weather_id: String, period_id: String) -> String:
	if period_id == DayTime.DAY:
		return "w_" + weather_id
	weather_id = Weather.without_sun(weather_id)
	if weather_id == Weather.CLEAR and period_id == DayTime.NIGHT:
		return "w_" + DayTime.NIGHT
	return "w_%s+%s" % [weather_id, period_id]


## Períodos da largada e da chegada, no formato de [DayTime].
func period() -> Dictionary:
	return {"from": from_period, "to": to_period, "darkness": darkness}


## Clima com chuva da corrida, seja o da largada ou o da chegada ({} = não chove).
func rainy_weather() -> Dictionary:
	for id: String in [from_weather, to_weather]:
		var weather := Weather.get_weather(id)
		if weather.has("storm"):
			return weather
	return {}


## Partículas da corrida: "rain", "storm", "snow" ou "".
func particles() -> String:
	var weather := rainy_weather()
	if weather.is_empty():
		weather = Weather.get_weather(from_weather)
	return String(weather.get("particles", ""))


## Quanto da chuva está caindo agora (0 a 1).
func rain() -> float:
	return _between(_rains(from_weather), _rains(to_weather), RAIN_IN, RAIN_OUT)


## Quanto o chão está molhado agora (0 a 1).
func wetness() -> float:
	return _between(_rains(from_weather), _rains(to_weather), SOAK_IN, DRY_OUT)


func is_wet() -> bool:
	return wetness() > WET_FROM


## A chuva começou no meio da corrida e já transforma a terra em lama.
func soaks() -> bool:
	return is_wet() and _rains(from_weather) == 0.0


## A chuva parou no meio da corrida e a lama já volta a ser terra.
func dries() -> bool:
	return _rains(from_weather) > 0.0 and wetness() < DRY_FROM


func has_wind() -> bool:
	return _winds(from_weather) > 0.0 or _winds(to_weather) > 0.0


## Venta depois da mudança.
func ends_windy() -> bool:
	return _winds(to_weather) > 0.0


## Força do vento agora (0 a 1).
func wind() -> float:
	return lerpf(_winds(from_weather), _winds(to_weather), blend())


## A aderência de agora, no formato de [method CarPhysics.set_weather]. Quando a
## chuva começa no meio da corrida ninguém pode trocar de pneu, então só uma
## parte da perda vale (`grip` nas regras). E, quando para, o pneu de chuva não
## perde aderência no chão que seca.
func weather_now() -> Dictionary:
	var from: Dictionary = Weather.get_weather(from_weather).grip
	var to: Dictionary = Weather.get_weather(to_weather).grip
	var was_dry := _rains(from_weather) == 0.0
	var t := blend()
	if was_dry != (_rains(to_weather) == 0.0):
		t = wetness() if was_dry else 1.0 - wetness()
	if was_dry and _rains(to_weather) > 0.0:
		t *= float(Weather.change_rules().grip)
	elif not was_dry and _rains(to_weather) == 0.0:
		to.rain = maxf(to.rain, from.rain)
	return {"grip": {"dry": lerpf(from.dry, to.dry, t), "rain": lerpf(from.rain, to.rain, t)}}


func _between(from: float, to: float, rise: Vector2, fall: Vector2) -> float:
	var window := rise if to > from else fall
	return lerpf(from, to, smoothstep(window.x, window.y, progress))


static func _rains(id: String) -> float:
	return 1.0 if Weather.get_weather(id).has("storm") else 0.0


static func _winds(id: String) -> float:
	return float(Weather.get_weather(id).get("wind", 0.0))
