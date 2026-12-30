class_name CareerState
extends RefCounted
## Progresso do jogador no campeonato, com checkpoints no lugar de senhas.
##
## O jogo salva sozinho no início de cada região (o checkpoint) e depois de
## cada corrida. Se o jogador não se classificar no fim da região, o estado
## volta ao checkpoint: mesmo dinheiro e upgrades de quando a região começou.

const SAVE_VERSION := 1
const SLOT_COUNT := 3

var slot := 0
var player_name := "VOCÊ"  ## Chave do jogador nas tabelas; na tela vale [method PlayerName.of].
var nickname := ""  ## Nome informado pelo jogador; vazio = "VOCÊ".
var avatar := Avatars.default_id()  ## Rosto do jogador.
var rival_avatars := {}  ## {nome do rival: rosto} (veja [Avatars]).
var car_id := Cars.DEFAULT_ID
var owned_cars: Array[String] = [Cars.DEFAULT_ID]  ## Carros comprados (e o inicial).
var paints := {}  ## {id do carro: id da pintura}; sem entrada = cor de fábrica.
var route: Array[String] = []  ## Ids dos estados na ordem desta campanha.
var region_index := 0  ## Estado atual, como índice de `Championship.regions`.
var race_index := 0
var money := 0
var damage := 0.0  ## Do carro em uso.
var parked_damage := {}  ## {id do carro: dano} dos que ficaram na garagem.
var upgrades := {}  ## {id da categoria: nível} do carro em uso.
var parked_upgrades := {}  ## {id do carro: {categoria: nível}} dos que ficaram na garagem.
var points := {}  ## {nome do piloto: pontos na região atual}
var guests: Array[String] = []  ## Rivais de fora do estado atual; vazio = os de sempre.
var rival_money := {}  ## {nome do rival: total de prêmios} (veja [RivalGarage]).
var last_results: Array = []  ## Nomes na ordem de chegada da última corrida.
var champion := false
## Lugar da campanha guardado enquanto o jogador repete um estado já vencido
## ([Replay]). Vazio fora da repetição.
var campaign := {}
var challenge := {}  ## Desafio de um rival à espera de resposta (veja [Challenge]).
var challenged: Array[String] = []  ## Estados em que já correu um desafio.
var checkpoint := {}  ## Cópia do estado no início da região.


static func new_career(
	championship: Championship, save_slot := 0, car := Cars.DEFAULT_ID, face := "", nick := ""
) -> CareerState:
	var s := CareerState.new()
	s.slot = save_slot
	s.car_id = car
	if not face.is_empty():
		s.avatar = face
	s.nickname = nick
	s.owned_cars = [car]
	s.money = int(championship.rules.get("starting_money", 0))
	s.route = championship.route.duplicate()
	s.region_index = championship.index_of(s.route[0])
	s.start_region()
	return s


static func save_path(save_slot: int) -> String:
	return "user://save_%d.json" % save_slot


static func has_save(save_slot: int) -> bool:
	return FileAccess.file_exists(save_path(save_slot))


static func load_slot(save_slot: int) -> CareerState:
	if not has_save(save_slot):
		return null
	var data = JSON.parse_string(FileAccess.get_file_as_string(save_path(save_slot)))
	if typeof(data) != TYPE_DICTIONARY:
		return null
	return from_dict(data)


static func from_dict(data: Dictionary) -> CareerState:
	var s := CareerState.new()
	s._read(data)
	s.checkpoint = data.get("checkpoint", {})
	return s


func to_dict() -> Dictionary:
	var d := _snapshot()
	d["checkpoint"] = checkpoint.duplicate(true)
	return d


func save() -> bool:
	var f := FileAccess.open(save_path(slot), FileAccess.WRITE)
	if f == null:
		push_error("Não foi possível salvar em %s" % save_path(slot))
		return false
	f.store_string(JSON.stringify(to_dict(), "\t"))
	return true


## Começa a região atual do zero e grava o checkpoint.
func start_region() -> void:
	race_index = 0
	points = {}
	last_results = []
	checkpoint = _snapshot()


func is_region_complete(championship: Championship) -> bool:
	return race_index >= championship.races_per_region()


## Registra a chegada ([param finish_order] = nomes do 1º ao último).
## Soma pontos de todos, paga os rivais, o prêmio do jogador e o dinheiro das moedas da
## pista ([param bonus]), desconta a multa ([param fine]; o saldo não fica
## negativo) e avança uma corrida.
## Devolve {place, points, prize, bonus, fine}.
func apply_race_result(
	championship: Championship, finish_order: Array, car_damage := 0.0, bonus := 0, fine := 0
) -> Dictionary:
	for i in finish_order.size():
		var name: String = finish_order[i]
		points[name] = int(points.get(name, 0)) + championship.points_for(i + 1)
	RivalGarage.pay(self, championship, finish_order)
	var place := finish_order.find(player_name) + 1
	var prize := championship.prize_for(place) if place > 0 else 0
	money += prize + bonus
	var paid := mini(fine, maxi(money, 0))
	money -= paid
	damage = clampf(car_damage, 0.0, 1.0)
	last_results = finish_order.duplicate()
	race_index += 1
	return {
		"place": place,
		"points": championship.points_for(place),
		"prize": prize,
		"bonus": bonus,
		"fine": paid,
	}


## Classificação da região: [[nome, pontos], ...] do maior para o menor.
## Empate: quem chegou na frente na última corrida fica à frente.
func region_standings() -> Array:
	var rows := []
	for name in points:
		rows.append([name, int(points[name])])
	var order := last_results
	rows.sort_custom(
		func(a, b):
			if a[1] != b[1]:
				return a[1] > b[1]
			return _order_index(order, a[0]) < _order_index(order, b[0])
	)
	return rows


func player_region_place() -> int:
	var rows := region_standings()
	for i in rows.size():
		if rows[i][0] == player_name:
			return i + 1
	return rows.size() + 1


func is_qualified(championship: Championship) -> bool:
	return player_region_place() <= championship.qualify_position()


## Fim da região: avança se classificou, senão volta ao checkpoint.
## Devolve true se avançou.
func finish_region(championship: Championship) -> bool:
	if Replay.active(self):
		var passed := is_qualified(championship)
		Replay.stop(self)
		return passed
	if not is_qualified(championship):
		restore_checkpoint()
		return false
	var next := championship.stage_of(self) + 1
	if next >= route.size():
		champion = true
		race_index = championship.races_per_region()
	else:
		RivalGarage.promote(self, championship)
		region_index = championship.index_of(route[next])
		start_region()
	return true


func restore_checkpoint() -> void:
	if checkpoint.is_empty():
		return
	var cp := checkpoint
	_read(cp)
	checkpoint = cp


func repair_cost(championship: Championship) -> int:
	return int(ceil(damage * float(championship.rules.get("repair_cost_full", 0))))


## Conserta o que o dinheiro pagar. Devolve o valor gasto.
func repair(championship: Championship) -> int:
	var full := float(championship.rules.get("repair_cost_full", 0))
	if full <= 0.0 or damage <= 0.0:
		damage = 0.0
		return 0
	var cost := mini(repair_cost(championship), money)
	damage = maxf(0.0, damage - float(cost) / full)
	if damage < 0.0001:
		damage = 0.0
	money -= cost
	return cost


func upgrade_level(id: String) -> int:
	return int(upgrades.get(id, 0))


## Compra o próximo nível de [param id]. Devolve true se comprou.
func buy_upgrade(catalog: Upgrades, id: String) -> bool:
	var price := catalog.next_price(id, upgrade_level(id))
	if price < 0 or price > money:
		return false
	money -= price
	upgrades[id] = upgrade_level(id) + 1
	return true


## Prepara um carro com modelo, upgrades e dano atuais.
func apply_to_car(catalog: Upgrades, car: CarPhysics) -> void:
	catalog.apply_to_car(car, upgrades)
	Cars.apply(car, car_id)
	car.damage = damage


func _snapshot() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"slot": slot,
		"player_name": player_name,
		"nickname": nickname,
		"avatar": avatar,
		"rival_avatars": rival_avatars.duplicate(),
		"car_id": car_id,
		"owned_cars": owned_cars.duplicate(),
		"paints": paints.duplicate(),
		"route": route.duplicate(),
		"region_index": region_index,
		"race_index": race_index,
		"money": money,
		"damage": damage,
		"parked_damage": parked_damage.duplicate(),
		"upgrades": upgrades.duplicate(),
		"parked_upgrades": parked_upgrades.duplicate(true),
		"points": points.duplicate(),
		"guests": guests.duplicate(),
		"rival_money": rival_money.duplicate(),
		"last_results": last_results.duplicate(),
		"champion": champion,
		"campaign": campaign.duplicate(true),
		"challenge": challenge.duplicate(),
		"challenged": challenged.duplicate(),
	}


func _read(d: Dictionary) -> void:
	slot = int(d.get("slot", slot))
	player_name = String(d.get("player_name", player_name))
	nickname = String(d.get("nickname", nickname))
	avatar = String(d.get("avatar", avatar))
	rival_avatars = Dictionary(d.get("rival_avatars", {})).duplicate()
	car_id = String(d.get("car_id", car_id))
	# Saves antigos (antes da concessionária) só têm o carro escolhido.
	owned_cars = []
	for id in d.get("owned_cars", [car_id]):
		owned_cars.append(String(id))
	if not car_id in owned_cars:
		owned_cars.append(car_id)
	paints = {}
	for id in d.get("paints", {}):
		paints[id] = String(d.paints[id])
	route = []
	for id in d.get("route", []):
		route.append(String(id))
	region_index = int(d.get("region_index", 0))
	race_index = int(d.get("race_index", 0))
	money = int(d.get("money", 0))
	damage = float(d.get("damage", 0.0))
	parked_damage = {}
	for id in d.get("parked_damage", {}):
		parked_damage[id] = float(d.parked_damage[id])
	upgrades = _integers(d.get("upgrades", {}))
	parked_upgrades = {}
	if d.has("parked_upgrades"):
		for id in d.parked_upgrades:
			parked_upgrades[id] = _integers(d.parked_upgrades[id])
	else:
		# Saves antigos: as peças valiam para todos os carros, então cada um
		# já comprado fica com as suas.
		for id in owned_cars:
			if id != car_id and not upgrades.is_empty():
				parked_upgrades[id] = upgrades.duplicate()
	points = {}
	for k in d.get("points", {}):
		points[k] = int(d.points[k])
	guests = []
	for name in d.get("guests", []):
		guests.append(String(name))
	rival_money = _integers(d.get("rival_money", {}))
	last_results = Array(d.get("last_results", [])).duplicate()
	champion = bool(d.get("champion", false))
	campaign = Dictionary(d.get("campaign", {})).duplicate(true)
	challenge = Dictionary(d.get("challenge", {})).duplicate()
	challenged = []
	for id in d.get("challenged", []):
		challenged.append(String(id))


## Inteiros por nome lidos de um save, em que todo número é fracionário.
static func _integers(saved: Dictionary) -> Dictionary:
	var out := {}
	for id in saved:
		out[id] = int(saved[id])
	return out


static func _order_index(order: Array, name: String) -> int:
	var i := order.find(name)
	return i if i >= 0 else 999
