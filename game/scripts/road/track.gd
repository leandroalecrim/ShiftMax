class_name Track
extends RefCounted
## Pista em segmentos para o renderizador pseudo-3D.
##
## Cada segmento tem comprimento fixo ([constant SEGMENT_LENGTH]) e guarda a
## curvatura, a altura (y) das bordas inicial e final e os objetos de cenário.
## O formato do arquivo está documentado em `docs/07-formato-de-pista.md`.

const SEGMENT_LENGTH := 200.0
const ROAD_WIDTH := 2000.0  ## Meia largura da pista em unidades de mundo.
const RUMBLE_LENGTH := 3  ## Segmentos por faixa de zebra.
const DEFAULT_LANES := 4
const SLOPE_REACH := 3.0 * SEGMENT_LENGTH  ## Alcance da média em [method slope_at].

var track_name := ""
var state := ""  ## Sigla do estado (veja [FinishGate]); vazia no circuito de teste.
var laps := 3
var lanes := DEFAULT_LANES
## Direção da largada no minimapa (radianos; 0 = para a direita).
var map_heading := 0.0
var segments: Array[Dictionary] = []
## Lados com postes de energia (-1 e 1; vazio sem postes). Veja [PowerLine].
var pole_sides: Array[float] = []
## Postes com a luz falhando. Veja [method PowerLine.flicker].
var faulty_lamps: Array[Dictionary] = []
## Por onde a rede de energia passa ("street", "road" ou "" = sem rede).
var power_line := ""
## Obstáculos sobre a pista. Veja [RoadHazard].
var hazards: Array[Dictionary] = []
## Faixas de pedestres, com quem atravessa. Veja [RoadCrossing].
var crossings: Array[Dictionary] = []
## Bandos de pombas. Veja [Pigeons].
var flocks: Array[Dictionary] = []
## Montes de areia já desfeitos. Veja [SandDune].
var broken_dunes: Array[Dictionary] = []
## Nível da água nas ruas que alagam (0 a 1). Veja [RoadFlood].
var flood := 0.0
## Até onde a água pode subir por enquanto: cresce a cada volta de chuva.
var flood_crest := 0.0


## Comprimento total da pista em unidades de mundo.
func length() -> float:
	return segments.size() * SEGMENT_LENGTH


## Segmento que contém a posição [param z] (com volta automática).
func find_segment(z: float) -> Dictionary:
	var index := int(floor(z / SEGMENT_LENGTH)) % segments.size()
	if index < 0:
		index += segments.size()
	return segments[index]


## Altura da pista na posição [param z], interpolada dentro do segmento.
func height_at(z: float) -> float:
	var seg := find_segment(z)
	var percent := fposmod(z, SEGMENT_LENGTH) / SEGMENT_LENGTH
	return lerpf(seg.y1, seg.y2, percent)


## Inclinação em volta de [param z] (0,1 = sobe 10%; negativa = descida). É a
## média de [constant SLOPE_REACH] para cada lado, para mudar aos poucos em vez
## de saltar de um segmento para o outro.
func slope_at(z: float) -> float:
	return (height_at(z + SLOPE_REACH) - height_at(z - SLOPE_REACH)) / (2.0 * SLOPE_REACH)


## Adiciona um trecho com entrada, meio e saída suavizados.
## [param curve] é a curvatura (negativa = esquerda); [param hill] é a
## variação de altura em segmentos (positiva = subida).
func add_section(enter: int, hold: int, leave: int, curve: float, hill: float) -> void:
	var start_y := _last_y()
	var end_y := start_y + hill * SEGMENT_LENGTH
	var total := float(enter + hold + leave)
	# A altura usa o fim de cada segmento ((i + 1) / total) para o trecho
	# terminar exatamente em end_y.
	var i := 0
	for n in enter:
		i += 1
		_add_segment(
			_ease_in(0.0, curve, n / float(enter)), _ease_in_out(start_y, end_y, i / total)
		)
	for n in hold:
		i += 1
		_add_segment(curve, _ease_in_out(start_y, end_y, i / total))
	for n in leave:
		i += 1
		_add_segment(
			_ease_in_out(curve, 0.0, n / float(leave)), _ease_in_out(start_y, end_y, i / total)
		)


## Adiciona um objeto de cenário. [param offset] é a posição lateral em
## meias larguras de pista (±1 = borda; o sinal indica o lado).
func add_scenery(segment_index: int, type: String, offset: float) -> void:
	if segment_index < 0 or segment_index >= segments.size():
		push_warning("Cenário fora da pista: segmento %d" % segment_index)
		return
	segments[segment_index].scenery.append({"type": type, "offset": offset})


## Fecha o circuito: se a pista não terminou na altura 0, cria uma descida/subida
## final para que o fim encontre o começo.
func close_loop() -> void:
	var y := _last_y()
	if absf(y) > 0.001:
		add_section(10, 20, 10, 0.0, -y / SEGMENT_LENGTH)


## Cria uma pista a partir de um Dictionary (formato JSON).
static func from_dict(data: Dictionary) -> Track:
	var track := Track.new()
	track.track_name = str(data.get("name", "Sem nome"))
	track.laps = int(data.get("laps", 3))
	track.lanes = int(data.get("lanes", DEFAULT_LANES))
	for s in data.get("sections", []):
		track.add_section(
			int(s.get("enter", 0)),
			int(s.get("hold", 0)),
			int(s.get("leave", 0)),
			float(s.get("curve", 0.0)),
			float(s.get("hill", 0.0))
		)
	track.close_loop()
	for item in data.get("scenery", []):
		track._add_scenery_entry(item)
	return track


## Carrega uma pista de um arquivo JSON em `res://data/tracks/`.
static func load_json(path: String) -> Track:
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("Pista não encontrada: %s" % path)
		return null
	var data = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		push_error("JSON de pista inválido: %s" % path)
		return null
	return from_dict(data)


func _add_scenery_entry(item: Dictionary) -> void:
	var type := str(item.get("type", ""))
	var offset := float(item.get("offset", 1.5))
	if item.has("segment"):
		add_scenery(int(item.segment), type, offset)
		return
	# Repetição: {"from": a, "to": b, "every": n}
	var from := int(item.get("from", 0))
	var to := mini(int(item.get("to", segments.size() - 1)), segments.size() - 1)
	var every := maxi(int(item.get("every", 1)), 1)
	for i in range(from, to + 1, every):
		add_scenery(i, type, offset)


func _add_segment(curve: float, y: float) -> void:
	var index := segments.size()
	(
		segments
		. append(
			{
				"index": index,
				"curve": curve,
				"y1": _last_y(),
				"y2": y,
				"dark": int(floor(index / float(RUMBLE_LENGTH))) % 2 == 1,
				"scenery": [],
			}
		)
	)


func _last_y() -> float:
	return 0.0 if segments.is_empty() else segments[-1].y2


static func _ease_in(a: float, b: float, p: float) -> float:
	return a + (b - a) * p * p


static func _ease_in_out(a: float, b: float, p: float) -> float:
	return a + (b - a) * (-cos(p * PI) / 2.0 + 0.5)
