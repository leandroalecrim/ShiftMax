class_name Championship
extends RefCounted
## Dados do campeonato: regras, temas visuais e as 16 regiões com 4 corridas.
##
## Lido de `data/championship.json`. Só guarda dados; o progresso do jogador
## fica em [CareerState].

const DEFAULT_PATH := "res://data/championship.json"

var rules := {}
var themes := {}
var regions: Array = []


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
	return c


func region_count() -> int:
	return regions.size()


func races_per_region() -> int:
	return int(rules.get("races_per_region", 4))


func region(index: int) -> Dictionary:
	return regions[index]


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
## (0,5% por corrida: de 90% na primeira a ~121% na última).
func rival_power_scale(region_index: int, race_index := 0) -> float:
	var races_done := region_index * races_per_region() + race_index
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
	if r.has("file"):
		return Track.load_json(r.file)
	return TrackGenerator.generate(r, theme_for(region_index, race_index))
