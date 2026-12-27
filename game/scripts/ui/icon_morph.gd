class_name IconMorph
extends RefCounted
## Transformação de um ícone do atlas em outro, pixel a pixel, numa trama
## regular (Bayer) como a dos céus do jogo.

const SIZE := 24
const STEPS := 16
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

var _from: String
var _to: String
var _mask := PackedVector2Array()  ## Pixels que já são do ícone novo...
var _step := -1  ## ...neste passo.


func _init(from: String, to: String) -> void:
	_from = from
	_to = to


## Se o pixel ([param x], [param y]) já é do ícone novo em [param progress] (0 a 1).
static func is_new(x: int, y: int, progress: float) -> bool:
	return BAYER[y % 4 * 4 + x % 4] < roundi(progress * STEPS)


func draw(ci: CanvasItem, pos: Vector2, progress: float) -> void:
	var step := roundi(progress * STEPS)
	if step >= STEPS:
		UiKit.icon(ci, _to, pos)
		return
	UiKit.icon(ci, _from, pos)
	if step != _step:
		_step = step
		_mask.clear()
		for y in SIZE:
			for x in SIZE:
				if is_new(x, y, progress):
					_mask.append(Vector2(x, y))
	for pixel in _mask:
		UiKit.icon(ci, _to, pos, 1, Rect2(pixel, Vector2.ONE))
