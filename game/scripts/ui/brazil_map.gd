class_name BrazilMap
extends RefCounted
## Mapa do Brasil da tela de fim de região e da viagem ([TravelCutscene]).
##
## Cada região do país tem uma cor e um contorno grosso; os estados já vencidos
## ficam dourados e um deles pode piscar. Todos levam a sigla, mais viva nos do
## campeonato. Arte e pontos de tools/art/make_brazil_map.py.

const MAP_PATH := "res://assets/ui/brazil_map.png"
const REGIONS_PATH := "res://assets/ui/brazil_regions.png"
const STATES_PATH := "res://assets/ui/brazil_states.png"
const META_PATH := "res://data/brazil_map.json"
const LABELS_PATH := "res://data/brazil_labels.json"
const DONE := Color("ffd75a")
const OTHER := Color("b9c0c8")  ## Sigla dos estados fora do campeonato.
const FOCUS := 0.6  ## Altura da tela em que fica o ponto seguido pela câmera.

static var _meta := {}
static var _labels := {}


static func meta() -> Dictionary:
	if _meta.is_empty():
		_meta = JSON.parse_string(FileAccess.get_file_as_string(META_PATH))
	return _meta


## Sigla de cada estado: `at` (centro do texto no mapa) e, quando ela fica fora
## do estado, `line` (ponta do traço que leva até ele).
static func labels() -> Dictionary:
	if _labels.is_empty():
		_labels = JSON.parse_string(FileAccess.get_file_as_string(LABELS_PATH))
	return _labels


## Ponto da rota (a capital) do estado [param id], em pixels do mapa.
static func center(id: String) -> Vector2:
	var p: Array = meta()[id].center
	return Vector2(p[0], p[1])


## Canto do mapa numa tela de tamanho [param full] com a câmera em [param at],
## sem mostrar além das bordas.
static func origin(full: Vector2, at: Vector2) -> Vector2:
	var size := UiKit.texture(MAP_PATH).get_size()
	var corner := Vector2(full.x / 2.0, full.y * FOCUS) - at
	return corner.clamp((full - size).min(Vector2.ZERO), Vector2.ZERO).round()


## Desenha o mapa com a câmera em [param at] e devolve o canto dele na tela.
## [param done]: estados vencidos; [param blink]: estado que pisca.
static func draw(
	ci: CanvasItem, full: Vector2, at: Vector2, done: Array[String], blink: String, time: float
) -> Vector2:
	var corner := origin(full, at)
	ci.draw_texture(UiKit.texture(MAP_PATH), corner)
	for id in done:
		_tint(ci, corner, id, Color(DONE, 0.62))
	if blink != "":
		_tint(ci, corner, blink, Color(UiKit.WHITE, 0.3 + 0.3 * sin(time * 7.0)))
	# Por cima das cores, para o dourado não esconder a divisa das regiões.
	ci.draw_texture(UiKit.texture(REGIONS_PATH), corner)
	_draw_labels(ci, corner)
	return corner


## Por cima das cores, para a sigla continuar legível nos estados dourados.
static func _draw_labels(ci: CanvasItem, corner: Vector2) -> void:
	for id: String in labels():
		var label: Dictionary = labels()[id]
		var at := corner + Vector2(label.at[0], label.at[1])
		var color := UiKit.WHITE if meta().has(id) else OTHER
		if label.has("line"):
			var tip := corner + Vector2(label.line[0], label.line[1])
			ci.draw_line(at, tip, UiKit.INK, 3.0)
			ci.draw_line(at, tip, color, 1.0)
		PixelFont.draw_outlined(ci, at + Vector2(0, 3), id.to_upper(), 8, color, 0)


static func _tint(ci: CanvasItem, corner: Vector2, id: String, color: Color) -> void:
	var state: Dictionary = meta()[id]
	var src := Rect2(state.src[0], state.src[1], state.src[2], state.src[3])
	var at := corner + Vector2(state.at[0], state.at[1])
	ci.draw_texture_rect_region(UiKit.texture(STATES_PATH), Rect2(at, src.size), src, color)
