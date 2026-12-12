class_name Cars
extends RefCounted
## Carros que o jogador pode escolher (`data/cars.json`).

const DEFAULT_PATH := "res://data/cars.json"
const DEFAULT_ID := "vento"

static var _list: Array = []


static func all(path := DEFAULT_PATH) -> Array:
	if _list.is_empty():
		var data = JSON.parse_string(FileAccess.get_file_as_string(path))
		if typeof(data) == TYPE_DICTIONARY:
			_list = data.get("cars", [])
		else:
			push_error("Carros inválidos: %s" % path)
	return _list


static func ids() -> Array[String]:
	var out: Array[String] = []
	for c in all():
		out.append(String(c.id))
	return out


static func get_car(id: String) -> Dictionary:
	for c in all():
		if c.id == id:
			return c
	return all()[0]


static func color_of(id: String, alt := false) -> Color:
	var c := get_car(id)
	return Color(str(c.alt_color if alt else c.color))


## Linha da folha de sprites do modelo do carro [param id].
static func model_of(id: String) -> int:
	return CarSprite.model_index(String(get_car(id).get("model", "")))


## Multiplica a física do carro pelos atributos do modelo. Chame depois dos
## upgrades, que definem os valores base.
static func apply(car: CarPhysics, id: String) -> void:
	var c := get_car(id)
	car.power *= float(c.get("top", 1.0))
	car.accel_mult *= float(c.get("accel", 1.0))
	car.grip *= float(c.get("grip", 1.0))
	car.wet_grip *= float(c.get("grip", 1.0))
