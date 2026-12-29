extends Node
## Autoload `Session`: o que passa de uma tela para outra.
##
## Guarda o campeonato carregado, o catálogo da oficina e a carreira em
## andamento. Sem carreira ativa, a cena de corrida roda a corrida rápida.

var championship: Championship
var catalog: Upgrades
var career: CareerState  ## null na corrida rápida.
var last_result := {}  ## {place, points, prize, bonus, fine} da última corrida do campeonato.
var tires_swapped := false  ## O jogador trocou o pneu automático da próxima corrida.

## Corrida rápida: jogadores, pista (0 = circuito de teste; depois as 64 do
## campeonato), clima ("random" sorteia) e carro de cada jogador.
var quick_players := 1
var quick_track := 0
var quick_weather := "random"
var quick_cars: Array[String] = [Cars.DEFAULT_ID, Cars.DEFAULT_ID]


func _ready() -> void:
	championship = Championship.load_file()
	catalog = Upgrades.load_file()


func in_championship() -> bool:
	return career != null


func start_career(slot: int, car_id := Cars.DEFAULT_ID) -> void:
	career = CareerState.new_career(championship, slot, car_id)
	tires_swapped = false
	career.save()


func continue_career(slot: int) -> bool:
	career = CareerState.load_slot(slot)
	tires_swapped = false
	if career != null:
		championship.adopt_route(career)
		Rivals.adopt_standings(career, String(current_region().id))
	return career != null


func quit_career() -> void:
	career = null
	last_result = {}


func current_region() -> Dictionary:
	return championship.region(career.region_index)


func current_race() -> Dictionary:
	return championship.race(career.region_index, career.race_index)


func current_track() -> Track:
	return championship.build_track(career.region_index, career.race_index)


func current_weather() -> String:
	return championship.weather_for(career.region_index, career.race_index)


## Pneu da próxima corrida (true = chuva): o que combina com o clima, a não
## ser que o jogador troque. A troca vale só para essa corrida.
func uses_rain_tires() -> bool:
	return Weather.is_wet(current_weather()) != tires_swapped


## Período do dia da corrida atual (largada e chegada), fixo pela semente.
func current_period() -> Dictionary:
	return DayTime.for_theme(current_theme(), int(current_race().get("seed", 0)), current_weather())


func current_theme() -> Dictionary:
	return championship.theme_for(career.region_index, career.race_index)


func rival_power_scale() -> float:
	return championship.rival_power_scale(championship.stage_of(career), career.race_index)


## Registra a corrida e salva (checkpoint de corrida). [param bonus] é o
## dinheiro das moedas da pista e [param fine], a multa por atropelamento.
func record_race(finish_order: Array, car_damage: float, bonus := 0, fine := 0) -> void:
	last_result = career.apply_race_result(championship, finish_order, car_damage, bonus, fine)
	tires_swapped = false
	career.save()


## Fecha a região: avança (e salva o novo checkpoint) ou volta ao anterior.
func close_region() -> bool:
	var advanced := career.finish_region(championship)
	career.save()
	return advanced


# --- Corrida rápida ---------------------------------------------------------


func quick_track_count() -> int:
	return 1 + championship.region_count() * championship.races_per_region()


## [região, corrida] da pista [param index] da corrida rápida; [-1, -1] = teste.
func quick_track_ref(index: int) -> Array[int]:
	if index <= 0:
		return [-1, -1]
	var per := championship.races_per_region()
	return [(index - 1) / per, (index - 1) % per]


func quick_track_label(index: int) -> String:
	var ref := quick_track_ref(index)
	if ref[0] < 0:
		return "Circuito de Teste"
	var region := Championship.label_of(championship.region(ref[0]))
	return "%s - %s" % [region, championship.race(ref[0], ref[1]).name]


func quick_build_track() -> Track:
	var ref := quick_track_ref(quick_track)
	if ref[0] < 0:
		return Track.load_json("res://data/tracks/teste.json")
	return championship.build_track(ref[0], ref[1])


func quick_theme() -> Dictionary:
	var ref := quick_track_ref(quick_track)
	return {} if ref[0] < 0 else championship.theme_for(ref[0], ref[1])


## Clima da corrida rápida; "random" sorteia pelos pesos do tema (ou entre
## todos, no circuito de teste).
func quick_resolve_weather() -> String:
	if quick_weather != "random":
		return quick_weather
	var ref := quick_track_ref(quick_track)
	if ref[0] >= 0:
		var weights: Array = championship.theme_for(ref[0], ref[1]).get("weather", [])
		return Weather.mix_in(Weather.pick(weights, randi()), randi())
	var ids := Weather.ids()
	return ids[randi() % ids.size()]
