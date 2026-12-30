class_name Challenge
extends RefCounted
## Desafio de um rival no fim de um estado: às vezes um piloto que terminou atrás
## do jogador o chama para uma corrida só dos dois, na terra dele, num estado que
## não está na campanha. Vale metade do prêmio de uma vitória, ganha ou perdida, e
## aceitar é opcional.
##
## Enquanto o desafio espera resposta ele fica em `CareerState.challenge` e é a
## próxima corrida do jogador ([method active]). As pistas e as regras estão em
## `data/challenges.json`, no formato do campeonato.

const PATH := "res://data/challenges.json"
## O que é do jogador, e não do estado em disputa (veja [method _keep_belongings]).
const BELONGINGS := [
	"car_id",
	"owned_cars",
	"paints",
	"money",
	"damage",
	"parked_damage",
	"upgrades",
	"parked_upgrades",
	"challenged",
]

static var _book: Championship
static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


## As corridas dos desafios, uma por estado.
static func book() -> Championship:
	if _book == null:
		_book = Championship.from_dict(data())
	return _book


static func active(career: CareerState) -> bool:
	return career != null and not career.challenge.is_empty()


## De onde sai a próxima corrida: dos desafios ou da campanha.
static func venue(career: CareerState, championship: Championship) -> Championship:
	return book() if active(career) else championship


## [região, corrida] da próxima corrida em [method venue].
static func place(career: CareerState) -> Array[int]:
	if active(career):
		return [book().index_of(String(career.challenge.state)), 0]
	return [career.region_index, career.race_index]


## O que se ganha ou se perde.
static func stake(championship: Championship) -> int:
	return roundi(championship.prize_for(1) * float(book().rules.prize_share))


## O que o jogador perde de fato: o saldo não fica negativo.
static func loss(career: CareerState, championship: Championship) -> int:
	return mini(stake(championship), maxi(career.money, 0))


## Desafios possíveis com o estado de [param career] encerrado, um por piloto de um
## estado com pista que ficou atrás do jogador na classificação. Só valem os estados
## em que ele ainda não foi desafiado, até correr em todos. Chamar antes de fechar o
## estado, que zera os pontos.
static func options(career: CareerState, championship: Championship) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var raced := career.challenged
	if raced.size() >= book().region_count():
		raced = []
	var parts := parts_value(career)
	for row: Array in career.region_standings().slice(career.player_region_place()):
		var home := Rivals.home_of(row[0])
		if book().index_of(home) < 0 or home in raced:
			continue
		var option := {
			"rival": String(row[0]),
			"state": home,
			"money": maxi(RivalGarage.earned(career, championship, row[0]), parts),
			"from": String(championship.region(career.region_index).id),
			"replay": Replay.active(career),
		}
		out.append(option)
	return out


## Quanto custaram as peças do carro em uso. O desafiante se prepara para o duelo:
## gasta pelo menos isso, e o que o jogador comprar depois do convite é vantagem.
static func parts_value(career: CareerState) -> int:
	var total := 0
	for id: String in career.upgrades:
		for level in career.upgrade_level(id):
			total += RivalGarage.catalog().next_price(id, level)
	return total


## Sorteia se há desafio e qual das [param choices] é.
static func roll(
	career: CareerState, choices: Array[Dictionary], rng: RandomNumberGenerator
) -> void:
	if not choices.is_empty() and rng.randf() < float(book().rules.chance):
		career.challenge = choices[rng.randi() % choices.size()]


## O desafiante no formato de [method Rivals.grid], com as peças que comprou
## (veja [method parts_value]).
static func entry(career: CareerState) -> Dictionary:
	var rival := String(career.challenge.rival)
	var out := Rivals.find(rival).duplicate()
	out.power = float(book().rules.rival_power)
	out.skill = float(book().rules.rival_skill)
	out.upgrades = RivalGarage.levels(int(career.challenge.money), Rivals.shop_of(rival))
	return out


## Recusa: nada muda, e o rival pode voltar a desafiar em outro estado.
static func decline(career: CareerState) -> void:
	career.challenge = {}
	_keep_belongings(career)


## Fecha o desafio com a ordem de chegada [param order]: paga ou cobra o valor
## ([method stake]), soma as moedas da pista e desconta a multa. Devolve o resultado
## como [method CareerState.apply_race_result], com o desafio em `challenge`.
static func settle(
	career: CareerState,
	championship: Championship,
	order: Array,
	car_damage := 0.0,
	bonus := 0,
	fine := 0
) -> Dictionary:
	var challenge := career.challenge
	var won := order.find(career.player_name) < order.find(challenge.rival)
	career.money += bonus
	var prize := stake(championship) if won else -loss(career, championship)
	career.money += prize
	var paid := mini(fine, maxi(career.money, 0))
	career.money -= paid
	career.damage = clampf(car_damage, 0.0, 1.0)
	if career.challenged.size() >= book().region_count():
		career.challenged.clear()
	career.challenged.append(String(challenge.state))
	career.challenge = {}
	_keep_belongings(career)
	return {
		"place": 1 if won else 2,
		"points": 0,
		"prize": prize,
		"bonus": bonus,
		"fine": paid,
		"challenge": challenge,
	}


## Fala do desafiante: "offer", "won" (ele venceu) ou "lost". Sempre a mesma num
## mesmo desafio.
static func line(challenge: Dictionary, event: String) -> String:
	var lines: Array = data().lines[event]
	return lines[hash("%s %s" % [challenge.rival, challenge.from]) % lines.size()]


## Põe no checkpoint o dinheiro, os carros e as peças de agora: o que se ganha,
## perde ou compra num desafio não se desfaz quando a campanha volta atrás.
static func _keep_belongings(career: CareerState) -> void:
	if career.checkpoint.is_empty():
		return
	var now := career.to_dict()
	for key: String in BELONGINGS:
		career.checkpoint[key] = now[key]
