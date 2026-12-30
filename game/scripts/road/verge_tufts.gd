class_name VergeTufts
extends RefCounted
## O que cresce ou fica solto nos lados da pista: tufos de grama, manchas de terra
## e pedrinhas.

const COUNT := 16  ## Por segmento, metade de cada lado.

static var _places := {}


## Tufos de grama e manchas claras ou de terra espalhados pelo gramado do segmento, em
## posições fixas por segmento (não piscam com o movimento).
static func draw(road: RoadRenderer, item: Dictionary, size: Vector2, fog: float) -> void:
	var p1: Dictionary = item.p1
	var p2: Dictionary = item.p2
	var band: float = p1.y - p2.y
	var px := float(PixelDetail.factor)
	var tuft: float = minf(p1.w * 0.06, 4.0 * px)
	if band < px or tuft < 0.8 * px:
		return
	var base: Color = road.palette.grass_dark if item.seg.dark else road.palette.grass_light
	var blade := road._fogged(base.darkened(0.28), fog)
	var tip := road._fogged(base.lightened(0.22), fog)
	var patch := road._fogged(base.lightened(0.1), fog)
	var earth := road._fogged(base.lerp(Color("8a6a3f"), 0.55), fog)
	var x1: float = p1.x
	var y1: float = p1.y
	var w1: float = p1.w
	var x2: float = p2.x
	var y2: float = p2.y
	var w2: float = p2.w
	var left := -tuft * 3.0
	var right := size.x + tuft * 3.0
	var spots := _spots(item.seg.index)
	for k in COUNT:
		var spot := spots[k]
		var t := spot.y
		var x := lerpf(x1, x2, t) + lerpf(w1, w2, t) * spot.x
		if x < left or x > right:
			continue
		var y := lerpf(y1, y2, t)
		if k % 4 == 3:
			var ph := maxf(1.0, band * 0.3)
			road._rect(x - tuft * 2.0, y - ph, tuft * 4.0, ph, earth if k % 8 == 7 else patch)
			continue
		if road.dirt_detail:
			var stone := road._fogged(base.darkened(0.35 if k % 3 else 0.55), fog)
			var sw := maxf(1.0, tuft * 0.8)
			if PixelDetail.is_high() and sw > 3.0:
				# Pedra com a luz em cima e a sombra no chão.
				var tall := roundf(sw * 0.5)
				road._rect(
					x - sw / 2.0 + 1.0, y - 1.0, sw, 1.0, road._fogged(base.darkened(0.65), fog)
				)
				road._rect(x - sw / 2.0, y - tall, sw, tall - 1.0, stone)
				road._rect(
					x - sw / 2.0 + 1.0, y - tall - 1.0, sw - 2.0, 1.0, road._fogged(base, fog)
				)
				continue
			road._rect(x - sw / 2.0, y - maxf(1.0, sw * 0.5), sw, maxf(1.0, sw * 0.5), stone)
			continue
		var th := clampf(tuft * 1.3, 1.0, band * 0.8)
		if PixelDetail.is_high() and th > 3.0:
			_draw_blades(road, Vector2(x, y), tuft, th, [blade, tip])
			continue
		var bw := maxf(1.0, tuft * 0.35)
		road._rect(x - tuft * 0.6, y - th * 0.7, bw, th * 0.7, blade)
		road._rect(x - bw * 0.5, y - th, bw, th, blade)
		road._rect(x + tuft * 0.4, y - th * 0.8, bw, th * 0.8, blade)
		if tuft > 1.6 * px:
			road._rect(x - bw * 0.5, y - th, bw, maxf(1.0, th * 0.25), tip)


## Lugares fixos do segmento [param index]: x em meias larguras da pista e fração
## do comprimento. Sorteados uma vez só.
static func _spots(index: int) -> PackedVector2Array:
	if _places.has(index):
		return _places[index]
	var out := PackedVector2Array()
	var h := index * 2654435 + 977
	for k in COUNT:
		h = (h * 1103515245 + 12345) & 0x7fffffff
		var r1 := float(h % 4096) / 4096.0
		h = (h * 1103515245 + 12345) & 0x7fffffff
		var r2 := float(h % 4096) / 4096.0
		out.append(Vector2((-1.0 if k % 2 == 0 else 1.0) * (1.3 + r1 * r1 * 7.0), 0.15 + r2 * 0.3))
	_places[index] = out
	return out


## Tufo da definição alta: folhas de um ponto de largura, abertas em leque.
## [param tones]: folha e ponta.
static func _draw_blades(
	road: RoadRenderer, foot: Vector2, wide: float, tall: float, tones: Array
) -> void:
	for k in 4:
		var t := (k - 1.5) / 1.5
		var h := roundf(tall * (1.0 - 0.4 * t * t) * (1.0 if k % 2 else 0.8))
		var x := roundf(foot.x + t * wide * 0.6)
		road._rect(x, foot.y - h + 1.0, 1.0, h - 1.0, tones[0])
		road._rect(x + signf(t), foot.y - h, 1.0, 1.0, tones[1])
