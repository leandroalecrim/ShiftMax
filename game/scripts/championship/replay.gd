class_name Replay
extends RefCounted
## Repetição de um estado já vencido, com a campanha guardada em
## `CareerState.campaign`. Dinheiro, carros e upgrades são os mesmos nas duas; os
## rivais são os de sempre do estado, e os da campanha esperam com as suas peças.


static func active(career: CareerState) -> bool:
	return not career.campaign.is_empty()


## Ids dos estados já vencidos na campanha, na ordem dela.
static func states(career: CareerState, championship: Championship) -> Array[String]:
	if career.champion or bool(career.campaign.get("champion", false)):
		return career.route.duplicate()
	var current := int(career.campaign.get("region_index", career.region_index))
	var id := String(championship.region(current).id)
	return career.route.slice(0, maxi(0, career.route.find(id)))


## Começa a repetir o estado [param id]. Devolve false se ele não foi vencido.
static func start(career: CareerState, championship: Championship, id: String) -> bool:
	if not id in states(career, championship):
		return false
	if not active(career):
		career.campaign = {
			"region_index": career.region_index,
			"race_index": career.race_index,
			"points": career.points.duplicate(),
			"last_results": career.last_results.duplicate(),
			"champion": career.champion,
			"guests": career.guests.duplicate(),
			"rival_money": career.rival_money.duplicate(),
		}
	career.champion = false
	career.guests = []
	career.rival_money = {}
	career.region_index = championship.index_of(id)
	career.start_region()
	return true


## Volta à campanha no ponto em que ela parou. O checkpoint do estado passa a
## ter o dinheiro e as compras de agora, para não perdê-los se o jogador não se
## classificar.
static func stop(career: CareerState) -> void:
	if not active(career):
		return
	var saved := career.campaign
	career.campaign = {}
	career.region_index = int(saved.region_index)
	career.guests = []
	for name in saved.get("guests", []):
		career.guests.append(String(name))
	career.rival_money = {}
	for name: String in saved.get("rival_money", {}):
		career.rival_money[name] = int(saved.rival_money[name])
	career.start_region()
	career.race_index = int(saved.race_index)
	for name: String in saved.points:
		career.points[name] = int(saved.points[name])
	career.last_results = Array(saved.last_results).duplicate()
	career.champion = bool(saved.champion)
