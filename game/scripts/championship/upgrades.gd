class_name Upgrades
extends RefCounted
## Catálogo da oficina (`data/upgrades.json`). Cada categoria tem níveis com
## preço e valor; o valor vai direto para a propriedade `stat` do carro.

const DEFAULT_PATH := "res://data/upgrades.json"

var categories: Array = []


static func load_file(path := DEFAULT_PATH) -> Upgrades:
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	var u := Upgrades.new()
	if typeof(data) == TYPE_DICTIONARY:
		u.categories = data.get("categories", [])
	else:
		push_error("Upgrades inválidos: %s" % path)
	return u


func category(id: String) -> Dictionary:
	for c in categories:
		if c.id == id:
			return c
	return {}


func ids() -> Array[String]:
	var out: Array[String] = []
	for c in categories:
		out.append(String(c.id))
	return out


func max_level(id: String) -> int:
	return category(id).get("levels", []).size() - 1


## Soma dos níveis de um carro com tudo no máximo.
func full_level() -> int:
	return ids().reduce(func(sum: int, id: String) -> int: return sum + max_level(id), 0)


## Preço para subir do nível atual para o próximo; -1 se já está no máximo.
func next_price(id: String, current_level: int) -> int:
	var levels: Array = category(id).get("levels", [])
	if current_level + 1 >= levels.size():
		return -1
	return int(levels[current_level + 1].price)


func value(id: String, level: int) -> float:
	var levels: Array = category(id).get("levels", [])
	return float(levels[clampi(level, 0, levels.size() - 1)].value)


## Aplica os níveis comprados ([param levels] = {id: nível}) ao carro.
func apply_to_car(car: CarPhysics, levels: Dictionary) -> void:
	for c in categories:
		var v := value(c.id, int(levels.get(c.id, 0)))
		if c.stat == "nitro_capacity":
			car.nitro_capacity = int(v)
			car.refill_nitro()
		else:
			car.set(c.stat, v)
