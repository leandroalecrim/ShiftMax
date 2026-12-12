class_name MiniMap
extends Control
## Mapa da pista visto de cima, com a posição dos carros.
##
## O traçado é obtido integrando a curvatura dos segmentos. Como as pistas não
## são desenhadas geometricamente fechadas, cada segmento recebe uma curva extra
## constante para a volta somar 360°, e o desvio de posição que sobra é
## distribuído ao longo da volta.

enum Kind { RIVAL, LEADER, PLAYER, ME }

const TURN_PER_CURVE := 0.004  ## Radianos por unidade de curva por segmento.
const LINE := Color(1, 1, 1, 0.85)
const LINE_SHADOW := Color(0, 0, 0, 0.5)
const RIVAL := Color("ff3b30")
const PLAYER := Color("1e9bd7")
const START := Color("ffb000")
const LEADER := Color("ffd23f")
const OTHER_PLAYER := Color("39d353")

var map_size := Vector2(56, 56)
var _points := PackedVector2Array()  ## Um ponto por segmento, já na tela.
var _track: Track
var _dots: Array = []
var _placed: Array[Rect2] = []  ## Etiquetas já desenhadas neste quadro.  ## [{z, player}]


## Calcula o traçado (chamar quando a pista muda).
static func compute_path(track: Track) -> PackedVector2Array:
	var count := track.segments.size()
	var total_turn := 0.0
	for seg in track.segments:
		total_turn += seg.curve * TURN_PER_CURVE
	var extra_turn := (TAU - total_turn) / count
	var raw := PackedVector2Array()
	var pos := Vector2.ZERO
	var heading := 0.0
	for seg in track.segments:
		raw.append(pos)
		heading += seg.curve * TURN_PER_CURVE + extra_turn
		pos += Vector2(cos(heading), sin(heading))
	# Fecha o circuito distribuindo o desvio final.
	var drift := pos
	for i in count:
		raw[i] -= drift * (i / float(count))
	return raw


func set_track(track: Track) -> void:
	_track = track
	var raw := compute_path(track)
	var bounds := Rect2(raw[0], Vector2.ZERO)
	for p in raw:
		bounds = bounds.expand(p)
	var scale := minf(map_size.x / maxf(bounds.size.x, 1.0), map_size.y / maxf(bounds.size.y, 1.0))
	var offset := (map_size - bounds.size * scale) / 2.0
	_points = PackedVector2Array()
	for p in raw:
		_points.append((p - bounds.position) * scale + offset)
	queue_redraw()


## [param dots] lista {z: posição na pista, kind: [enum Kind], label: String}.
func update_cars(dots: Array) -> void:
	_dots = dots
	queue_redraw()


func _draw() -> void:
	if _points.is_empty():
		return
	var closed := _points.duplicate()
	closed.append(_points[0])
	draw_polyline(closed, LINE_SHADOW, 3.0)
	draw_polyline(closed, LINE, 1.0)
	draw_rect(Rect2(_points[0] - Vector2(2, 1), Vector2(4, 2)), START)
	# Rivais primeiro; líder e jogadores por cima, com legenda.
	_placed.clear()
	var order := _dots.duplicate()
	order.sort_custom(func(a, b): return a.kind < b.kind)
	for dot in order:
		var p := _point_at(dot.z)
		match dot.kind:
			Kind.RIVAL:
				draw_circle(p, 1.5, RIVAL)
			Kind.LEADER:
				_marker(p, LEADER, dot.label)
			Kind.PLAYER:
				_marker(p, OTHER_PLAYER, dot.label)
			Kind.ME:
				_marker(p, PLAYER, dot.label)


## Ponto com etiqueta: caixa colorida com o texto, presa ao lado do ponto e
## sempre dentro do mapa.
func _marker(p: Vector2, color: Color, label: String) -> void:
	draw_circle(p, 3.0, Color("101018"))
	draw_circle(p, 2.0, color)
	if label.is_empty():
		return
	var font := PixelFont.get_font()
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var box := Rect2(p + Vector2(4, -12), Vector2(w + 3, 10))
	if box.end.x > map_size.x + 2:
		box.position.x = p.x - 4 - box.size.x
	# Etiquetas que se sobrepõem descem uma linha.
	for i in 4:
		box.position.y = clampf(box.position.y, -2.0, map_size.y - box.size.y + 2.0)
		if not _placed.any(func(r: Rect2) -> bool: return r.grow(1).intersects(box)):
			break
		box.position.y += box.size.y + 2.0
	box.position = box.position.round()
	_placed.append(box)
	draw_rect(box.grow(1), Color("101018"))
	draw_rect(box, color.darkened(0.45))
	draw_string(
		font, box.position + Vector2(2, 8), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE
	)


func _point_at(z: float) -> Vector2:
	var index := int(z / Track.SEGMENT_LENGTH) % _points.size()
	return _points[index]
