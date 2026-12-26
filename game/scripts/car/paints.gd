class_name Paints
extends RefCounted
## Pinturas da oficina (`data/paints.json`). A primeira é sempre a cor de
## fábrica do carro ([constant FACTORY]), que é de graça; as outras têm o
## mesmo preço e valem só para o carro pintado.

const DEFAULT_PATH := "res://data/paints.json"
const FACTORY := ""  ## Id da cor de fábrica.

static var _data := {}


static func all() -> Array:
	return _load().get("paints", [])


## Ids na ordem da oficina, com a cor de fábrica primeiro.
static func ids() -> Array[String]:
	var out: Array[String] = [FACTORY]
	for p in all():
		out.append(String(p.id))
	return out


static func price_of(id: String) -> int:
	return 0 if id == FACTORY else int(_load().get("price", 0))


static func name_of(id: String) -> String:
	return String(_find(id).get("name", "De fábrica"))


## Cor do carro [param car_id] com a pintura [param id]; pintura desconhecida
## (de um save de outra versão, por exemplo) mostra a cor de fábrica.
static func color_of(id: String, car_id: String) -> Color:
	var paint := _find(id)
	return Color(str(paint.color)) if not paint.is_empty() else Cars.color_of(car_id)


static func _find(id: String) -> Dictionary:
	for p in all():
		if p.id == id:
			return p
	return {}


static func _load() -> Dictionary:
	if _data.is_empty():
		var data = JSON.parse_string(FileAccess.get_file_as_string(DEFAULT_PATH))
		if typeof(data) == TYPE_DICTIONARY:
			_data = data
		else:
			push_error("Pinturas inválidas: %s" % DEFAULT_PATH)
	return _data
