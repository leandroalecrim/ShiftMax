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
const PLAYER := Color("e8231a")
const START := Color("ffb000")
const LEADER := Color("ffffff")
const OTHER_PLAYER := Color("1e7fe0")
const INK := Color("101018")

const DOT := 1.5  ## Raio do ponto de um rival.
const DOT_SIDES := 12

var map_size := Vector2(56, 56)
var _line := Node2D.new()  ## O traçado: só é desenhado quando a pista muda.
var _points := PackedVector2Array()  ## Um ponto por segmento, já na tela.
var _track: Track
var _dots: Array = []
var _placed: Array[Rect2] = []  ## Etiquetas já desenhadas neste quadro.  ## [{z, player}]


func _init() -> void:
	_line.show_behind_parent = true
	_line.draw.connect(_draw_line)
	add_child(_line)


## Calcula o traçado (chamar quando a pista muda).
static func compute_path(track: Track) -> PackedVector2Array:
	var count := track.segments.size()
	var total_turn := 0.0
	for seg in track.segments:
		total_turn += _turn(seg)
	# Traçados desenhados podem se cruzar (oito): a volta soma 0° ou 360°.
	var target := TAU
	if track.segments[0].has("turn"):
		target = TAU * roundf(total_turn / TAU)
	var extra_turn := (target - total_turn) / count
	var raw := PackedVector2Array()
	var pos := Vector2.ZERO
	var heading := track.map_heading
	for seg in track.segments:
		raw.append(pos)
		heading += _turn(seg) + extra_turn
		pos += Vector2(cos(heading), sin(heading))
	# Fecha o circuito distribuindo o desvio final.
	var drift := pos
	for i in count:
		raw[i] -= drift * (i / float(count))
	return raw


## Quanto o segmento vira no mapa: a volta do desenho (`turn`), quando a pista
## vem de um traçado desenhado, ou a curva na escala do mapa.
static func _turn(seg: Dictionary) -> float:
	return float(seg.get("turn", seg.curve * TURN_PER_CURVE))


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
	_line.queue_redraw()
	queue_redraw()


## [param dots] lista {z: posição na pista, kind: [enum Kind], label: String}.
func update_cars(dots: Array) -> void:
	_dots = dots
	queue_redraw()


func _draw_line() -> void:
	if _points.is_empty():
		return
	var closed := _points.duplicate()
	closed.append(_points[0])
	_line.draw_polyline(closed, LINE_SHADOW, 3.0)
	_line.draw_polyline(closed, LINE, 1.0)
	_line.draw_rect(Rect2(_points[0] - Vector2(2, 1), Vector2(4, 2)), START)


func _draw() -> void:
	if _points.is_empty():
		return
	_draw_rivals()
	# Rivais primeiro; líder e jogadores por cima, com legenda.
	_placed.clear()
	var order := _dots.filter(func(dot: Dictionary) -> bool: return dot.kind != Kind.RIVAL)
	order.sort_custom(func(a, b): return a.kind < b.kind)
	for dot in order:
		var p := _point_at(dot.z)
		match dot.kind:
			Kind.LEADER:
				_marker(p, LEADER, dot.label)
			Kind.PLAYER:
				_marker(p, OTHER_PLAYER, dot.label)
			Kind.ME:
				_marker(p, PLAYER, dot.label)


## Os pontos dos rivais, todos numa chamada só.
func _draw_rivals() -> void:
	var corners := PackedVector2Array()
	for k in DOT_SIDES:
		corners.append(Vector2.from_angle(TAU * k / DOT_SIDES) * DOT)
	var points := PackedVector2Array()
	var indices := PackedInt32Array()
	for dot: Dictionary in _dots:
		if dot.kind != Kind.RIVAL:
			continue
		var p := _point_at(dot.z)
		var first := points.size()
		for corner in corners:
			points.append(p + corner)
		for k in range(1, DOT_SIDES - 1):
			indices.append_array([first, first + k, first + k + 1])
	if not points.is_empty():
		RenderingServer.canvas_item_add_triangle_array(
			get_canvas_item(), indices, points, PackedColorArray([RIVAL])
		)


## Ponto preto com contorno claro e o rótulo em texto contornado logo
## abaixo (ou acima/ao lado, se não couber ou bater em outro rótulo).
func _marker(p: Vector2, color: Color, label: String) -> void:
	p = p.round()
	draw_rect(Rect2(p - Vector2(2, 2), Vector2(5, 5)), Color(1, 1, 1, 0.9))
	draw_rect(Rect2(p - Vector2(1, 1), Vector2(3, 3)), INK)
	if not label.is_empty():
		_label(p, color, label)


func _label(p: Vector2, color: Color, label: String) -> void:
	var font := PixelFont.get_font()
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var size := Vector2(w + 2, 9)
	var candidates := [
		Vector2(p.x - floorf(size.x / 2.0), p.y + 3),  # abaixo
		Vector2(p.x - floorf(size.x / 2.0), p.y - 3 - size.y),  # acima
		Vector2(p.x + 4, p.y - floorf(size.y / 2.0)),  # direita
		Vector2(p.x - 4 - size.x, p.y - floorf(size.y / 2.0)),  # esquerda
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
	# Contorno de 1 pixel em volta das letras: claro para texto escuro/colorido,
	# preto para texto branco.
	var outline := INK if color.get_luminance() > 0.8 else Color("fff1ec")
	var origin := box.position + Vector2(1, 8)
	for d: Vector2 in [
		Vector2(-1, 0),
		Vector2(1, 0),
		Vector2(0, -1),
		Vector2(0, 1),
		Vector2(-1, -1),
		Vector2(1, -1),
		Vector2(-1, 1),
		Vector2(1, 1)
	]:
		draw_string(font, origin + d, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, outline)
	draw_string(font, origin, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, color)


func _point_at(z: float) -> Vector2:
	var index := int(z / Track.SEGMENT_LENGTH) % _points.size()
	return _points[index]
