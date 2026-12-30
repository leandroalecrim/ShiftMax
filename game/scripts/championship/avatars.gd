class_name Avatars
extends RefCounted
## Rostos dos pilotos (`data/avatars.json`). O jogador escolhe um e os rivais ficam
## com os outros: numa mesma corrida ninguém repete rosto.
##
## O rosto do jogador fica em `CareerState.avatar` e os dos rivais, em
## `CareerState.rival_avatars`. Cada rival mantém o seu enquanto der, também ao
## seguir para outro estado; só troca se outro do mesmo grid já o usa ou se o
## jogador o escolheu. A distribuição sai do estado salvo, sem sorteio.

const PATH := "res://data/avatars.json"
const ANY := "any"

static var _list: Array = []


static func all() -> Array:
	if _list.is_empty():
		_list = JSON.parse_string(FileAccess.get_file_as_string(PATH)).avatars
	return _list


static func default_id() -> String:
	return all()[0].id


## Linha de [param id] nas folhas; a do primeiro se ele não existe.
static func index_of(id: String) -> int:
	for i in all().size():
		if all()[i].id == id:
			return i
	return 0


## Rosto de [param pilot], o jogador ou um rival.
static func of(career: CareerState, championship: Championship, pilot: String) -> String:
	if pilot == career.player_name:
		return career.avatar
	_cast(career, championship)
	if not career.rival_avatars.has(pilot):
		# Quem já saiu do grid, como o autor de um desafio.
		_give(career, pilot, {career.avatar: true})
	return career.rival_avatars[pilot]


## O jogador passa a usar [param id]; o rival que o usava recebe outro. A troca vale
## também para o checkpoint, para não se desfazer se a campanha voltar atrás.
static func choose(career: CareerState, championship: Championship, id: String) -> void:
	_cast(career, championship)
	career.avatar = id
	for pilot: String in career.rival_avatars.keys():
		if career.rival_avatars[pilot] == id:
			career.rival_avatars.erase(pilot)
	_cast(career, championship)
	if not career.checkpoint.is_empty():
		career.checkpoint["avatar"] = career.avatar
		career.checkpoint["rival_avatars"] = career.rival_avatars.duplicate()


## Dá um rosto a cada rival do estado atual, sem repetir.
static func _cast(career: CareerState, championship: Championship) -> void:
	var state := String(championship.region(career.region_index).id)
	var names: Array = Rivals.grid(state, [], career.guests).map(
		func(e: Dictionary) -> String: return e.name
	)
	# Quem vem de outro estado tem preferência: o jogador já o conhece.
	var guests := names.filter(func(n: String) -> bool: return not Rivals.is_local(state, n))
	var homers := names.filter(func(n: String) -> bool: return Rivals.is_local(state, n))
	var used := {career.avatar: true}
	var waiting: Array[String] = []
	for pilot: String in guests + homers:
		var face := String(career.rival_avatars.get(pilot, ""))
		if face.is_empty() or used.has(face):
			waiting.append(pilot)
		else:
			used[face] = true
	for pilot in waiting:
		_give(career, pilot, used)


## Rosto livre que combina com [param pilot]; se não há, um que serve a qualquer um
## e, por último, o que sobrar.
static func _give(career: CareerState, pilot: String, used: Dictionary) -> void:
	var look := String(Rivals.find(pilot).get("look", ANY))
	for wanted: String in [look, ANY, ""]:
		var free := all().filter(
			func(a: Dictionary) -> bool:
				return not used.has(a.id) and (wanted.is_empty() or a.look == wanted)
		)
		if not free.is_empty():
			var face: String = free[absi(hash(pilot)) % free.size()].id
			career.rival_avatars[pilot] = face
			used[face] = true
			return
