class_name Dealer
extends RefCounted
## Concessionária do campeonato: só o carro inicial vem liberado; os outros
## são comprados com o dinheiro dos prêmios e ficam na garagem da carreira.


## Passa a usar o carro [param id], comprando-o com o dinheiro da carreira
## [param career] se ainda não for dele. Devolve false se não houver dinheiro
## (ou o carro não existir).
static func take_car(career: CareerState, id: String) -> bool:
	if not id in Cars.ids():
		return false
	if not id in career.owned_cars:
		var price := Cars.price_of(id)
		if price > career.money:
			return false
		career.money -= price
		career.owned_cars.append(id)
	career.car_id = id
	return true
