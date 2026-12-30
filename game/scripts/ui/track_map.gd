class_name TrackMap
extends RefCounted
## Traçado de uma pista nas placas dos menus.


## Desenha [param path] (veja [method MiniMap.compute_path]) dentro de [param box], com
## a largada marcada e um carro dando a volta.
static func draw(ci: CanvasItem, box: Rect2, path: PackedVector2Array, time: float) -> void:
	if path.is_empty():
		return
	var bounds := Rect2(path[0], Vector2.ZERO)
	for p in path:
		bounds = bounds.expand(p)
	var scale := minf(box.size.x / maxf(bounds.size.x, 1.0), box.size.y / maxf(bounds.size.y, 1.0))
	var offset := box.position + (box.size - bounds.size * scale) / 2.0
	var pts := PackedVector2Array()
	for p in path:
		pts.append(((p - bounds.position) * scale + offset).round())
	pts.append(pts[0])
	ci.draw_polyline(pts, UiKit.INK, 5.0)
	ci.draw_polyline(pts, Color("55565e"), 3.0)
	ci.draw_polyline(pts, UiKit.WHITE, 1.0)
	# Largada piscando e carro dando a volta.
	ci.draw_rect(Rect2(pts[0] - Vector2(3, 2), Vector2(6, 4)), UiKit.INK)
	ci.draw_rect(Rect2(pts[0] - Vector2(2, 1), Vector2(4, 2)), UiKit.YELLOW)
	var idx := int(time * 40.0) % (pts.size() - 1)
	ci.draw_rect(Rect2(pts[idx] - Vector2(2, 2), Vector2(5, 5)), UiKit.INK)
	ci.draw_rect(Rect2(pts[idx] - Vector2(1, 1), Vector2(3, 3)), UiKit.ACCENT)
