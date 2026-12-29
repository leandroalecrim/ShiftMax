class_name LocalScenery
extends RefCounted
## O que é típico do lugar e não cabe no sorteio do cenário do tema: a passagem
## do estado, por baixo da qual o carro passa, o monumento que existe uma vez só
## e o casario que só aparece nos trechos de um certo piso (a cidade em volta do
## calçamento de pedra).

## Passagens: desenhos que atravessam a pista, em rodízio, e a distância entre
## eles em segmentos (40 = uma só, no meio da reta). O carro só bate no que fica
## fora do vão (`gap` em [SceneryCatalog]).
const PASSAGES := {
	"ribbons": {"types": ["ribbon_span_a", "ribbon_span_b"], "every": 6},
	"umbrellas": {"types": ["umbrella_span_a", "umbrella_span_b"], "every": 6},
	"cliff_cut": {"types": ["cliff_cut"], "every": 3},
	"rock_arch": {"types": ["rock_arch"], "every": 40},
	"ranch_gate": {"types": ["ranch_gate"], "every": 40},
	"mango_tunnel": {"types": ["mango_tunnel"], "every": 5},
	"boi_gate": {"types": ["boi_gate"], "every": 40},
	"pantanal_gate": {"types": ["pantanal_gate"], "every": 40},
	"ipe_tunnel": {"types": ["ipe_tunnel"], "every": 5},
	"ufo_gate": {"types": ["ufo_gate"], "every": 40},
	"blue_walkway": {"types": ["blue_walkway"], "every": 40},
	"white_arches": {"types": ["white_arches"], "every": 40},
	"red_gate": {"types": ["red_gate"], "every": 24},
	"chairlift": {"types": ["chairlift"], "every": 24},
	"iron_bridge": {"types": ["iron_bridge"], "every": 40},
	"timber_gate": {"types": ["timber_gate"], "every": 40},
	"stone_gate": {"types": ["stone_gate"], "every": 40},
	"green_tunnel": {"types": ["green_tunnel"], "every": 5},
}
const FIRST := 120  ## Segmentos livres depois da largada.
const LAST := 60  ## Segmentos livres antes da chegada.
const FRONT := 1.5  ## Beira de dentro do casario, em meias larguras.
const CLEARING := 8  ## Segmentos livres depois de um monumento...
const VIEW := 18  ## ...e antes dele, para ser visto de longe.
const GAP := [7, 9]  ## Segmentos entre uma casa e a seguinte.


## [param race] pode trazer `passage` = [tipo, segmentos] e `landmarks` =
## [[tipo, fração da volta], ...] (à direita da pista) e [param theme],
## `surface_scenery` = {piso: [[tipo, peso], ...]}.
static func install(track: Track, race: Dictionary, theme: Dictionary) -> void:
	var by_surface: Dictionary = theme.get("surface_scenery", {})
	if not by_surface.is_empty():
		_line_surfaces(track, by_surface, int(race.get("seed", 1)))
	for entry: Array in race.get("landmarks", []):
		_add_landmark(track, String(entry[0]), float(entry[1]))
	var plan: Array = race.get("passage", [])
	if not plan.is_empty():
		_add_passage(track, String(plan[0]), int(plan[1]))


## Troca o cenário solto pelo casario nos trechos de cada piso.
static func _line_surfaces(track: Track, by_surface: Dictionary, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d casario" % seed_value)
	var next := {-1.0: 0, 1.0: 0}
	for i in track.segments.size():
		var seg := track.segments[i]
		var id: String = seg.get("surface", "")
		if not by_surface.has(id):
			continue
		seg.scenery = seg.scenery.filter(func(obj): return _stays(obj.type))
		for side: float in next:
			if i < next[side]:
				continue
			next[side] = i + rng.randi_range(GAP[0], GAP[1])
			var type := CityStreets.pick(rng, by_surface[id])
			var half := SceneryCatalog.width_in_road_units(type) / 2.0
			track.add_scenery(i, type, side * (FRONT + half))


## Põe o monumento sozinho, sem nada na frente nem colado nele.
static func _add_landmark(track: Track, type: String, lap: float) -> void:
	var at := int(track.segments.size() * lap)
	for i in range(maxi(0, at - VIEW), mini(at + CLEARING, track.segments.size())):
		var seg := track.segments[i]
		seg.scenery = seg.scenery.filter(func(obj): return obj.offset < 0.0 or _stays(obj.type))
	track.add_scenery(at, type, FRONT + SceneryCatalog.width_in_road_units(type) / 2.0)


static func _stays(type: String) -> bool:
	return type.begins_with("sign_") or type.begins_with("post")


## Põe a passagem no trecho mais reto da volta (de rua, se a corrida tem ruas),
## para ela ser vista de longe.
static func _add_passage(track: Track, kind: String, size: int) -> void:
	if not PASSAGES.has(kind):
		push_error("Passagem desconhecida: %s" % kind)
		return
	var from := _straightest(track, size)
	if from < 0:
		push_error("Sem lugar para a passagem %s" % kind)
		return
	var types: Array = PASSAGES[kind].types
	var every: int = PASSAGES[kind].every
	for k in range(every / 2, size, every):
		track.add_scenery(from + k, types[k / every % types.size()], 0.0)


## Começo da janela de [param size] segmentos com menos curva; -1 se não cabe.
static func _straightest(track: Track, size: int) -> int:
	var streets := track.segments.any(func(seg): return seg.has("street"))
	var best := -1
	var least := INF
	var bend := 0.0
	var fit := 0  # Segmentos seguidos que servem.
	for i in range(FIRST, track.segments.size() - LAST):
		var seg := track.segments[i]
		if (streets and not seg.has("street")) or seg.has("works"):
			fit = 0
			bend = 0.0
			continue
		fit += 1
		bend += absf(track.segments[i].curve)
		if fit > size:
			bend -= absf(track.segments[i - size].curve)
		if fit >= size and bend < least - 0.001:
			least = bend
			best = i - size + 1
	return best
