extends Node
## Autoload `Session`: o que passa de uma tela para outra.
##
## Guarda o campeonato carregado, o catálogo da oficina e a carreira em
## andamento. Sem carreira ativa, a cena de corrida roda a corrida rápida.

var championship: Championship
var catalog: Upgrades
var career: CareerState  ## null na corrida rápida.
var last_result := {}  ## {place, points, prize} da última corrida do campeonato.
var rain_tires := false  ## Pneu escolhido para a próxima corrida.


func _ready() -> void:
	championship = Championship.load_file()
	catalog = Upgrades.load_file()


func in_championship() -> bool:
	return career != null


func start_career(slot: int) -> void:
	career = CareerState.new_career(championship, slot)
	career.save()


func continue_career(slot: int) -> bool:
	career = CareerState.load_slot(slot)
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


func current_palette() -> Dictionary:
	return championship.theme_for(career.region_index).get("palette", {})


func rival_power_scale() -> float:
	return championship.rival_power_scale(career.region_index)


## Registra a corrida e salva (checkpoint de corrida).
func record_race(finish_order: Array, car_damage: float) -> void:
	last_result = career.apply_race_result(championship, finish_order, car_damage)
	career.save()


## Fecha a região: avança (e salva o novo checkpoint) ou volta ao anterior.
func close_region() -> bool:
	var advanced := career.finish_region(championship)
	career.save()
	return advanced
