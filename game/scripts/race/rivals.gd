class_name Rivals
extends RefCounted
## Quem corre contra o jogador em cada estado.
##
## O grid soma os pilotos da casa (`data/state_rivals.json`, seis por estado)
## aos que disputam o campeonato inteiro (`data/rivals.json`). Cada piloto da
## casa tem cidade, carro, cor, estilo de corrida e uma condição em que é mais
## forte. A potência vem do lugar no grid, então trocar os pilotos não muda a
## dificuldade do estado.

const NATIONAL_PATH := "res://data/rivals.json"
const STATES_PATH := "res://data/state_rivals.json"
const FIELD := 19  ## Rivais numa corrida com um jogador.
const LOOSE := ["dirt", "red_dirt", "sand"]  ## Pisos da condição "dirt".

static var _national := {}
static var _states := {}


static func national() -> Dictionary:
	if _national.is_empty():
		_national = JSON.parse_string(FileAccess.get_file_as_string(NATIONAL_PATH))
	return _national


static func states() -> Dictionary:
	if _states.is_empty():
		_states = JSON.parse_string(FileAccess.get_file_as_string(STATES_PATH))
	return _states


static func spare_colors() -> Array:
	return national().get("spare_colors", []).map(func(hex: String) -> Color: return Color(hex))


## Os seis pilotos da casa do estado [param state] (id da região); vazio fora
## do campeonato (circuito de teste).
static func locals(state: String) -> Array:
	return states().states.get(state, [])


static func is_local(state: String, pilot: String) -> bool:
	return locals(state).any(func(e: Dictionary) -> bool: return e.name == pilot)


## Sigla do estado de quem disputa o campeonato inteiro; vazio para os outros.
static func home_of(pilot: String) -> String:
	for entry: Dictionary in national().rivals:
		if entry.name == pilot:
			return String(entry.state)
	return ""


static func style_name(entry: Dictionary) -> String:
	return Lang.t(states().styles[entry.style].name)


static func strength_name(entry: Dictionary) -> String:
	return Lang.t(states().strengths[entry.strong])


## Grid do estado, do mais forte ao mais fraco, no formato de `rivals.json`.
## Quem é forte numa das [param conditions] (veja [method conditions]) ganha
## potência.
static func grid(state: String, conditions: Array = []) -> Array:
	var regulars: Array = national().rivals
	var slots: Array = states().slots
	var home := locals(state)
	var out := []
	var next := 0
	for i in FIELD:
		var power := float(regulars[i].power)
		var seat := slots.find(float(i))
		if seat >= 0 and seat < home.size():
			out.append(_local_entry(home[seat], power, conditions))
			continue
		var entry: Dictionary = regulars[next].duplicate()
		entry.power = power
		if not entry.has("model"):
			var models: Array = CarSprite.meta().models
			entry.model = models[next % models.size()]
		out.append(entry)
		next += 1
	return out


## Grid da corrida [param ref] ([região, corrida]; [-1, -1] = circuito de
## teste), com a força de cada um para o clima e o horário dela.
static func grid_for(
	championship: Championship, ref: Array, weather_id: String, period: Dictionary
) -> Array:
	if ref[0] < 0:
		return grid("")
	var race := championship.race(ref[0], ref[1])
	var state := String(championship.region(ref[0]).id)
	return grid(state, conditions(race, weather_id, period))


static func _local_entry(local: Dictionary, power: float, conditions: Array) -> Dictionary:
	var entry: Dictionary = local.duplicate()
	var style: Dictionary = states().styles[local.style]
	entry.power = power * float(style.power)
	if local.strong in conditions:
		entry.power *= 1.0 + float(states().strong_bonus)
	entry.skill = style.skill
	entry.aggression = style.nitro
	entry.block = style.block
	entry.weave = style.weave
	return entry


## Cor de cada piloto de [param entries] na pista: a própria ou, se ela se
## confunde com a de um jogador, uma cor reserva (veja [RivalColors]).
static func colors(entries: Array, player_colors: Array) -> Array[Color]:
	var spares := spare_colors()
	var used: Array = []
	for entry: Dictionary in entries:
		var own := Color(String(entry.color))
		if not RivalColors.is_too_close(own, player_colors):
			used.append(own)
	var out: Array[Color] = []
	for entry: Dictionary in entries:
		var color := RivalColors.resolve(Color(String(entry.color)), player_colors, used, spares)
		if not color in used:
			used.append(color)
		out.append(color)
	return out


## Condições de uma corrida: clima, noite, piso e ruas de cidade.
static func conditions(race: Dictionary, weather_id: String, period: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if Weather.is_wet(weather_id):
		out.append("rain")
	for id: String in [Weather.HOT_SUN, "fog"]:
		if id in Weather.parts(weather_id):
			out.append(id)
	if weather_id == DayTime.NIGHT or DayTime.has_night(period):
		out.append("night")
	for plan: Array in race.get("surfaces", []):
		var id := "dirt" if plan[0] in LOOSE else String(plan[0])
		if not id in out:
			out.append(id)
	if race.has("streets"):
		out.append("city")
	return out


## Jogo salvo no meio de um estado, de antes de ele ter estes pilotos: os
## pontos de quem não corre mais aqui passam para quem entrou no lugar.
static func adopt_standings(career: CareerState, state: String) -> void:
	if career.points.is_empty():
		return
	var names := grid(state).map(func(e: Dictionary) -> String: return e.name)
	var free := names.filter(func(n: String) -> bool: return not career.points.has(n))
	for row: Array in career.region_standings():
		var old: String = row[0]
		if old == career.player_name or old in names or free.is_empty():
			continue
		var heir: String = free.pop_front()
		career.points[heir] = career.points[old]
		career.points.erase(old)
		career.last_results = career.last_results.map(
			func(n: String) -> String: return heir if n == old else n
		)
