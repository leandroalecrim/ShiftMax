class_name MiniMap
extends Control
## Mapa da pista visto de cima, com a posição dos carros.
##
## O traçado é obtido integrando a curvatura dos segmentos. Como as pistas não
## são desenhadas geometricamente fechadas, cada segmento recebe uma curva extra
## constante para a volta somar 360°, e o desvio de posição que sobra é
## distribuído ao longo da volta.

const TURN_PER_CURVE := 0.004  ## Radianos por unidade de curva por segmento.
const LINE := Color(1, 1, 1, 0.85)
const LINE_SHADOW := Color(0, 0, 0, 0.5)
const RIVAL := Color("ff3b30")
const PLAYER := Color("1e9bd7")
const START := Color("ffb000")

var map_size := Vector2(56, 56)
var _points := PackedVector2Array()  ## Um ponto por segmento, já na tela.
var _track: Track
var _dots: Array = []  ## [{z, player}]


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


## [param dots] lista {z: posição na pista, player: bool}.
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
	var players := []
	for dot in _dots:
		if dot.player:
			players.append(dot)
		else:
			draw_circle(_point_at(dot.z), 1.5, RIVAL)
	for dot in players:
		draw_circle(_point_at(dot.z), 2.5, PLAYER)


func _point_at(z: float) -> Vector2:
	var index := int(z / Track.SEGMENT_LENGTH) % _points.size()
	return _points[index]
