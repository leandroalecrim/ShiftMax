class_name RivalGarage
extends RefCounted
## Dinheiro, peças e classificação dos rivais da campanha.
##
## Cada rival recebe o mesmo prêmio que o jogador receberia e gasta tudo na
## oficina, com os preços de `data/upgrades.json`: as peças de cada um saem do
## total que já ganhou ([method levels]). No fim do estado, quem se classificou
## junto com o jogador segue para o próximo com as peças que tem, no lugar dos
## pilotos de fora mais fracos ([method promote]). Quem chega de novo já traz as
## peças que comprou correndo no próprio estado ([method allowance]).

## Ordem das compras; o estilo do piloto pode pôr outras na frente (`shop`).
const SHOP := ["engine", "gearbox", "dry_tires", "nitro", "wet_tires", "body"]

static var _catalog: Upgrades


static func catalog() -> Upgrades:
	if _catalog == null:
		_catalog = Upgrades.load_file()
	return _catalog


## Dinheiro que um piloto novo na campanha já ganhou antes, no estado em que ela
## está.
static func allowance(career: CareerState, championship: Championship) -> int:
	return int(championship.rules.get("rival_money_per_state", 0)) * championship.stage_of(career)


## Tudo o que [param pilot] já ganhou.
static func earned(career: CareerState, championship: Championship, pilot: String) -> int:
	return int(career.rival_money.get(pilot, allowance(career, championship)))


## Paga o prêmio da corrida aos rivais. [param order] = nomes do 1º ao último.
static func pay(career: CareerState, championship: Championship, order: Array) -> void:
	for i in order.size():
		var pilot: String = order[i]
		if pilot != career.player_name:
			career.rival_money[pilot] = (
				earned(career, championship, pilot) + championship.prize_for(i + 1)
			)


## Peças de quem já ganhou [param money]: compra sempre a mais atrasada, na ordem
## de preferência, e junta dinheiro enquanto não dá para ela.
static func levels(money: int, shop: Array = []) -> Dictionary:
	var parts := catalog()
	var order := shop + SHOP.filter(func(id: String) -> bool: return not id in shop)
	var out := {}
	while true:
		var next := ""
		for id: String in order:
			var level := int(out.get(id, 0))
			if level < parts.max_level(id) and (next == "" or level < int(out.get(next, 0))):
				next = id
		if next == "":
			return out
		var price := parts.next_price(next, int(out.get(next, 0)))
		if price > money:
			return out
		money -= price
		out[next] = int(out.get(next, 0)) + 1
	return out


## Peças de [param pilot] na próxima corrida.
static func levels_of(career: CareerState, championship: Championship, pilot: String) -> Dictionary:
	return levels(earned(career, championship, pilot), Rivals.shop_of(pilot))


## Grid da corrida atual da campanha (veja [method Rivals.grid]), com as peças de
## cada um em `upgrades`.
static func grid(career: CareerState, championship: Championship, conditions: Array = []) -> Array:
	var state := String(championship.region(career.region_index).id)
	var out := Rivals.grid(state, conditions, career.guests)
	for entry: Dictionary in out:
		entry.upgrades = levels_of(career, championship, entry.name)
	return out


## Leva os rivais classificados ao próximo estado: eles tomam os lugares dos
## pilotos de fora, do melhor ao pior, e os que faltam vêm dos que disputam o
## campeonato inteiro, primeiro os que não correram neste estado.
static func promote(career: CareerState, championship: Championship) -> void:
	var next: Array[String] = []
	for row: Array in career.region_standings().slice(0, championship.qualify_position()):
		if row[0] != career.player_name and not Rivals.find(row[0]).is_empty():
			next.append(String(row[0]))
	var kept := {}
	for pilot in next:
		kept[pilot] = earned(career, championship, pilot)
	var fresh: Array[String] = []
	var resting: Array[String] = []
	for entry: Dictionary in Rivals.national().rivals:
		if not entry.name in next:
			(resting if career.points.has(entry.name) else fresh).append(String(entry.name))
	next.append_array(fresh + resting)
	career.guests = next.slice(0, Rivals.FIELD - Rivals.states().slots.size())
	career.rival_money = kept
