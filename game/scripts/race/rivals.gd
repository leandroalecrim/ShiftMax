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
const GUEST_LEVELING := 0.7  ## Quanto a potência dos classificados se junta na média deles.
const LOOSE := ["dirt", "red_dirt", "sand"]  ## Pisos da condição "dirt".

static var _national := {}
static var _states := {}
static var _pilots := {}  ## {nome: dados} (veja [method find]).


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


## Dados de [param pilot], da casa ou do campeonato inteiro, com a sigla do estado
## dele em `state`; vazio se não existe.
static func find(pilot: String) -> Dictionary:
	if _pilots.is_empty():
		var regulars: Array = national().rivals
		var models: Array = CarSprite.meta().models
		for i in regulars.size():
			_pilots[regulars[i].name] = {"model": models[i % models.size()]}.merged(
				regulars[i], true
			)
		for state: String in states().states:
			for entry: Dictionary in locals(state):
				_pilots[entry.name] = entry.merged({"state": state})
	return _pilots.get(pilot, {})


## Sigla do estado de [param pilot]; vazio se ele não existe.
static func home_of(pilot: String) -> String:
	return String(find(pilot).get("state", ""))


## Peças que [param pilot] compra primeiro (veja [RivalGarage]).
static func shop_of(pilot: String) -> Array:
	return states().styles.get(find(pilot).get("style", ""), {}).get("shop", [])


static func style_name(entry: Dictionary) -> String:
	return Lang.t(states().styles[entry.style].name)


static func strength_name(entry: Dictionary) -> String:
	return Lang.t(states().strengths[entry.strong])


## Grid do estado, do mais forte ao mais fraco, no formato de `rivals.json`.
## Quem é forte numa das [param conditions] (veja [method conditions]) ganha
## potência. [param guests] são os nomes de quem vem de fora, do mais forte ao mais
## fraco; vazio = os primeiros de `rivals.json`. Entre eles o lugar pesa menos
## ([constant GUEST_LEVELING]): o que os separa são as peças que já compraram.
static func grid(state: String, conditions: Array = [], guests: Array = []) -> Array:
	var regulars: Array = national().rivals
	var slots: Array = states().slots
	var home := locals(state)
	var out := []
	var next := 0
	var middle := 0.0
	for i in FIELD:
		if not float(i) in slots:
			middle += float(regulars[i].power) / (FIELD - slots.size())
	for i in FIELD:
		var power := float(regulars[i].power)
		var seat := slots.find(float(i))
		if seat >= 0 and seat < home.size():
			out.append(_local_entry(home[seat], power, conditions))
			continue
		if not guests.is_empty():
			power = lerpf(power, middle, GUEST_LEVELING)
		var guest := find(guests[next] if next < guests.size() else String(regulars[next].name))
		next += 1
		if guest.has("style"):
			out.append(_local_entry(guest, power, conditions))
			continue
		guest = guest.duplicate()
		guest.power = power
		out.append(guest)
	return out


## Grid da corrida [param ref] ([região, corrida]; [-1, -1] = circuito de
## teste), com a força de cada um para o clima e o horário dela. Numa campanha
## ([param career]) valem os rivais e as peças dela ou, num desafio, só o
## desafiante.
static func grid_for(
	championship: Championship,
	ref: Array,
	weather_id: String,
	period: Dictionary,
	career: CareerState = null
) -> Array:
	if ref[0] < 0:
		return grid("")
	if Challenge.active(career):
		return [Challenge.entry(career)]
	var race := championship.race(ref[0], ref[1])
	var state := String(championship.region(ref[0]).id)
	var now := conditions(race, weather_id, period)
	return grid(state, now) if career == null else RivalGarage.grid(career, championship, now)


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
## confunde com a de um jogador ou com a de um rival anterior (dois classificados
## de estados diferentes), uma cor reserva (veja [RivalColors]).
static func colors(entries: Array, player_colors: Array) -> Array[Color]:
	var spares := spare_colors()
	var keeps: Array[bool] = []
	var used := player_colors.duplicate()
	for entry: Dictionary in entries:
		var own := Color(String(entry.color))
		keeps.append(not RivalColors.is_too_close(own, used))
		if keeps[-1]:
			used.append(own)
	var out: Array[Color] = []
	for i in entries.size():
		var color := Color(String(entries[i].color))
		if not keeps[i]:
			color = RivalColors.resolve(color, used, [], spares)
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
	var names := grid(state, [], career.guests).map(func(e: Dictionary) -> String: return e.name)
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
