class_name Dealer
extends RefCounted
## Concessionária e pintura do campeonato: só o carro inicial vem liberado;
## os outros são comprados com o dinheiro dos prêmios e ficam na garagem da
## carreira. Cada carro guarda a sua pintura, o seu dano e as suas peças.


## Passa a usar o carro [param id], comprando-o com o dinheiro da carreira
## [param career] se ainda não for dele. Devolve false se não houver dinheiro
## (ou o carro não existir). O carro novo vem de fábrica: sem dano, então sem
## nada a reparar, e sem peças da oficina; o que sai de uso fica na garagem com o
## dano e as peças que tinha.
static func take_car(career: CareerState, id: String) -> bool:
	if not id in Cars.ids():
		return false
	if not id in career.owned_cars:
		var price := Cars.price_of(id)
		if price > career.money:
			return false
		career.money -= price
		career.owned_cars.append(id)
	if id != career.car_id:
		career.parked_damage[career.car_id] = career.damage
		career.damage = float(career.parked_damage.get(id, 0.0))
		career.parked_damage.erase(id)
		career.parked_upgrades[career.car_id] = career.upgrades
		career.upgrades = career.parked_upgrades.get(id, {})
		career.parked_upgrades.erase(id)
	career.car_id = id
	return true


## Níveis de oficina já comprados para o carro [param id], somando as peças.
static func parts_of(career: CareerState, id: String) -> int:
	var levels: Dictionary = career.upgrades
	if id != career.car_id:
		levels = career.parked_upgrades.get(id, {})
	return levels.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)


## Pintura atual do carro [param id] (vazio = o carro em uso).
static func paint_of(career: CareerState, id := "") -> String:
	return String(career.paints.get(id if id != "" else career.car_id, Paints.FACTORY))


## Pinta o carro em uso com [param paint] (veja [Paints]). Devolve true se
## pintou: falta de dinheiro ou a pintura que o carro já tem não mudam nada.
static func paint_car(career: CareerState, paint: String) -> bool:
	var price := Paints.price_of(paint)
	if not paint in Paints.ids() or paint == paint_of(career) or price > career.money:
		return false
	career.money -= price
	if paint == Paints.FACTORY:
		career.paints.erase(career.car_id)
	else:
		career.paints[career.car_id] = paint
	return true


## Cor da carroceria do carro [param id] (vazio = o carro em uso), já pintado.
static func car_color(career: CareerState, id := "") -> Color:
	var car := id if id != "" else career.car_id
	return Paints.color_of(paint_of(career, car), car)
