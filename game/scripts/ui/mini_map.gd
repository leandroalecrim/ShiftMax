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
const INK := Color("101018")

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


## Ponto com etiqueta em balão: pílula colorida com bisel, contorno escuro
## e um bico apontando para o ponto. Fica acima do ponto quando cabe; se não
## couber ou bater em outra etiqueta, vai para baixo ou para o lado.
func _marker(p: Vector2, color: Color, label: String) -> void:
	p = p.round()
	if not label.is_empty():
		_label(p, color, label)
	draw_rect(Rect2(p - Vector2(2, 2), Vector2(5, 5)), INK)
	draw_rect(Rect2(p - Vector2(1, 1), Vector2(3, 3)), color)
	draw_rect(Rect2(p - Vector2(1, 1), Vector2(1, 1)), color.lightened(0.5))


func _label(p: Vector2, color: Color, label: String) -> void:
	var font := PixelFont.get_font()
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var size := Vector2(w + 4, 9)
	var candidates := [
		Vector2(p.x - floorf(size.x / 2.0), p.y - 5 - size.y),  # acima
		Vector2(p.x - floorf(size.x / 2.0), p.y + 5),  # abaixo
		Vector2(p.x + 5, p.y - floorf(size.y / 2.0)),  # direita
		Vector2(p.x - 5 - size.x, p.y - floorf(size.y / 2.0)),  # esquerda
	]
	var box := Rect2(candidates[0], size)
	for c: Vector2 in candidates:
		var r := Rect2(c, size)
		var inside := r.position.y >= -3.0 and r.end.y <= map_size.y + 3.0
		inside = inside and r.position.x >= -3.0 and r.end.x <= map_size.x + 3.0
		if inside and not _placed.any(func(o: Rect2) -> bool: return o.grow(1).intersects(r)):
			box = r
			break
	_placed.append(box)
	_tail(p, box)
	# Pílula: contorno sem os cantos, corpo, brilho em cima e sombra embaixo.
	draw_rect(Rect2(box.position.x, box.position.y - 1, box.size.x, box.size.y + 2), INK)
	draw_rect(Rect2(box.position.x - 1, box.position.y, box.size.x + 2, box.size.y), INK)
	draw_rect(box, color)
	draw_rect(Rect2(box.position, Vector2(box.size.x, 1)), color.lightened(0.45))
	draw_rect(Rect2(box.position.x, box.end.y - 1, box.size.x, 1), color.darkened(0.35))
	var text_color := INK if color.get_luminance() > 0.5 else Color.WHITE
	draw_string(
		font, box.position + Vector2(2, 8), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, text_color
	)


## Bico de 1 pixel ligando a etiqueta ao ponto.
func _tail(p: Vector2, box: Rect2) -> void:
	var anchor := Vector2(clampf(p.x, box.position.x + 1, box.end.x - 2), 0)
	if box.end.y <= p.y:
		anchor.y = box.end.y
	elif box.position.y >= p.y:
		anchor.y = box.position.y - 1
	else:
		anchor = Vector2(box.position.x - 1 if box.position.x > p.x else box.end.x, p.y)
	draw_line(anchor, p, INK, 3.0)
	draw_line(anchor, p, Color.WHITE, 1.0)


func _point_at(z: float) -> Vector2:
	var index := int(z / Track.SEGMENT_LENGTH) % _points.size()
	return _points[index]
