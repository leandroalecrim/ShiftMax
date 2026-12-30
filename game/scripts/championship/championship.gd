class_name Championship
extends RefCounted
## Dados do campeonato: regras, temas visuais e as 16 regiões com 4 corridas.
##
## Lido de `data/championship.json` (e, no mesmo formato, os desafios dos rivais,
## em [Challenge]). Só guarda dados; o progresso do jogador
## fica em [CareerState].

const DEFAULT_PATH := "res://data/championship.json"

var rules := {}
var themes := {}
var regions: Array = []
var route: Array[String] = []  ## Ids dos estados na ordem da campanha.


static func load_file(path := DEFAULT_PATH) -> Championship:
	var text := FileAccess.get_file_as_string(path)
	var data = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		push_error("Campeonato inválido: %s" % path)
		return null
	return from_dict(data)


static func from_dict(data: Dictionary) -> Championship:
	var c := Championship.new()
	c.rules = data.get("rules", {})
	c.themes = data.get("themes", {})
	c.regions = data.get("regions", [])
	for id in data.get("route", c.region_ids()):
		c.route.append(String(id))
	return c


func region_count() -> int:
	return regions.size()


func races_per_region() -> int:
	return int(rules.get("races_per_region", 4))


func region(index: int) -> Dictionary:
	return regions[index]


## Nome do estado com a sigla: "Bahia (BA)".
static func label_of(state: Dictionary) -> String:
	return "%s (%s)" % [state.name, String(state.id).to_upper()]


## Ids dos estados na ordem dos dados (a da corrida rápida).
func region_ids() -> Array[String]:
	var ids: Array[String] = []
	for r: Dictionary in regions:
		ids.append(String(r.id))
	return ids


## Índice em `regions` do estado [param id]; -1 se não existe.
func index_of(id: String) -> int:
	return region_ids().find(id)


## Posição do estado atual de [param career] na campanha (0 = primeiro).
func stage_of(career: CareerState) -> int:
	return maxi(0, career.route.find(String(region(career.region_index).id)))


## Dá uma ordem a um save de antes das regiões alternadas, que não tem `route`:
## os estados já vencidos (e o atual, se já teve corrida) ficam como estão e o
## resto segue a ordem nova.
func adopt_route(career: CareerState) -> void:
	if not career.route.is_empty():
		return
	var kept := career.region_index + (1 if career.race_index > 0 or career.champion else 0)
	var order := region_ids().slice(0, kept)
	for id in route:
		if not id in order:
			order.append(id)
	career.route = order
	career.region_index = index_of(order[career.region_index])
	if not career.checkpoint.is_empty():
		career.checkpoint["route"] = order.duplicate()
		career.checkpoint["region_index"] = career.region_index


func race(region_index: int, race_index: int) -> Dictionary:
	return regions[region_index].races[race_index]


## Tema da região; uma corrida pode ter um tema próprio no campo `theme`.
func theme_for(region_index: int, race_index := -1) -> Dictionary:
	var id: String = regions[region_index].get("theme", "")
	if race_index >= 0:
		id = race(region_index, race_index).get("theme", id)
	return themes.get(id, {})


## Pontos pela colocação (1 = primeiro). Fora da tabela vale 0.
func points_for(place: int) -> int:
	var table: Array = rules.get("points", [])
	return int(table[place - 1]) if place >= 1 and place <= table.size() else 0


## Prêmio em dinheiro pela colocação (1 = primeiro).
func prize_for(place: int) -> int:
	var table: Array = rules.get("prizes", [])
	return int(table[place - 1]) if place >= 1 and place <= table.size() else 0


func qualify_position() -> int:
	return int(rules.get("qualify_position", 5))


## Os rivais começam mais lentos e ficam um pouco mais fortes a cada corrida
## (de 90% na primeira a ~98% na última), além das peças que compram com os
## prêmios ([RivalGarage]). [param stage] é a posição do estado na campanha (0 =
## primeiro).
func rival_power_scale(stage: int, race_index := 0) -> float:
	var races_done := stage * races_per_region() + race_index
	return (
		float(rules.get("rival_power_start", 1.0))
		+ float(rules.get("rival_power_per_race", 0.0)) * races_done
	)


## Clima da corrida: o campo `weather` da corrida ou o sorteio pelo tema.
func weather_for(region_index: int, race_index: int) -> String:
	var r := race(region_index, race_index)
	if r.has("weather"):
		return String(r.weather)
	return Weather.pick(
		theme_for(region_index, race_index).get("weather", []), int(r.get("seed", 0))
	)


## Pista da corrida: arquivo desenhado à mão (`file`) ou gerada pela semente.
func build_track(region_index: int, race_index: int) -> Track:
	var r := race(region_index, race_index)
	var track: Track
	if r.has("file"):
		track = Track.load_json(r.file)
	else:
		track = TrackGenerator.generate(r, theme_for(region_index, race_index))
	track.state = String(region(region_index).id)
	track.segments[0].scenery.clear()  # O lugar é dos pilares da chegada.
	return track
