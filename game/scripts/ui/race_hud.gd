class_name RaceHud
extends Control
## HUD do carro, no canto superior esquerdo: barra de rotação inclinada,
## velocidade, câmbio (seta de troca, modo e marchas), diagrama do carro
## visto de cima com o estado da lataria e garrafas de nitro. Volta, posição
## e mini-mapa ficam no canto superior direito ([RaceOverlay] e [MiniMap]).

const TEXT := UiKit.ICE
const ACCENT := Color("ffd23f")
const DIM := Color("8a93a8")
const OUTLINE := Color("101018")
const BAR_OFF := Color("2a2f3d")
const BAR_GREEN := Color("39d353")
const BAR_YELLOW := Color("ffd23f")
const BAR_RED := Color("ff3b30")
const NITRO_FULL := Color("3fa9ff")
const NITRO_SHINE := Color("bfe6ff")
const NITRO_ACTIVE := Color("ff7a1f")
const NITRO_EMPTY := Color("2a2f3d")
const BODY_OK := Color("39d353")
const BODY_WORN := Color("ffd23f")
const BODY_BAD := Color("ff3b30")
const MARGIN := Vector2(6, 5)
const SEGMENTS := 18
const SEG_W := 4  ## Largura de cada segmento da barra.
const SEG_GAP := 1
const SEG_SKEW := 2  ## Inclinação (pixels) de cada segmento.
const BAR_MIN_H := 4
const BAR_MAX_H := 13
const SHIFT_HINT_AT := 0.9  ## Rotação em que a seta pede a troca no manual.
## Partes do diagrama do carro, da frente para trás. A ordem em que se
## desgastam alterna frente e traseira, como batidas dos dois lados.
const BODY_PARTS := 6
const WEAR_ORDER: Array[int] = [0, 5, 1, 4, 2, 3]

var _kmh := 0
var _charges := 0
var _max_charges := 0
var _nitro_active := false
var _offroad := false
var _gear := 1
var _gear_count := 5
var _manual := false
var _shifting := false
var _rpm := 0.0
var _damage := 0.0
var _blink := 0.0


func update_from(car: CarPhysics, max_charges: int) -> void:
	_kmh = car.speed_kmh()
	_charges = car.nitro_charges
	_max_charges = max_charges
	_nitro_active = car.is_nitro_active()
	_offroad = car.offroad
	_gear = car.gearbox.gear
	_gear_count = car.gearbox.gear_count()
	_manual = car.gearbox.mode == Gearbox.Mode.MANUAL
	_shifting = car.gearbox.is_shifting()
	_rpm = car.rpm()
	_damage = car.damage
	_blink = fmod(Time.get_ticks_msec() / 1000.0, 0.5)
	queue_redraw()


func _draw() -> void:
	var size := get_viewport_rect().size
	var compact := size.y < 150.0  # Tela dividida: menos espaço entre linhas.
	var pos := MARGIN
	var bar_end := _draw_bar(pos + Vector2(0, BAR_MAX_H))
	# Velocidade logo abaixo da ponta direita da barra.
	var speed_y := pos.y + BAR_MAX_H + (15 if compact else 17)
	var unit_w := _text_width("km/h", 8)
	PixelFont.draw_outlined(self, Vector2(bar_end - unit_w - 3, speed_y), str(_kmh), 20, TEXT, 1)
	PixelFont.draw_outlined(self, Vector2(bar_end - unit_w, speed_y), "km/h", 8, ACCENT)
	var gear_y := speed_y + (9 if compact else 11)
	_draw_gearbox(Vector2(pos.x, gear_y))
	_draw_body(Rect2(pos.x, gear_y + (4 if compact else 6), 38, 14))
	_draw_nitro(Vector2(pos.x + 44, gear_y + (4 if compact else 6)))
	if _offroad and _blink < 0.3:
		PixelFont.draw_outlined(self, Vector2(size.x / 2.0, 48), "FORA DA PISTA", 8, BAR_RED, 0)


## Barra de rotação: segmentos inclinados que crescem da esquerda para a
## direita, como uma rampa. Devolve o x da ponta direita.
func _draw_bar(base: Vector2) -> float:
	var lit := roundi(_rpm * SEGMENTS)
	var x := base.x
	for i in SEGMENTS:
		var t := i / float(SEGMENTS - 1)
		# Curva suave: cresce devagar no começo e mais rápido no fim.
		var h := roundf(lerpf(BAR_MIN_H, BAR_MAX_H, t * t * 0.6 + t * 0.4))
		var color := BAR_OFF
		if i < lit:
			color = BAR_GREEN
			if i >= SEGMENTS - 3:
				color = BAR_RED
			elif i >= SEGMENTS - 7:
				color = BAR_YELLOW
		var quad := _slanted(Vector2(x, base.y), SEG_W, h)
		draw_colored_polygon(_slanted(Vector2(x - 1, base.y + 1), SEG_W + 2, h + 2), OUTLINE)
		draw_colored_polygon(quad, color)
		if color != BAR_OFF:
			# Brilho no topo dá volume ao segmento aceso.
			var top := Vector2(x + SEG_SKEW, base.y - h)
			draw_line(top, top + Vector2(SEG_W - 1, 0), color.lightened(0.5))
		x += SEG_W + SEG_GAP
	return x + SEG_SKEW


## Paralelogramo com base em [param bottom_left], inclinado para a direita.
func _slanted(bottom_left: Vector2, w: float, h: float) -> PackedVector2Array:
	var top_left := bottom_left + Vector2(SEG_SKEW, -h)
	return PackedVector2Array(
		[bottom_left, top_left, top_left + Vector2(w, 0), bottom_left + Vector2(w, 0)]
	)


## Seta de troca, modo (AUTO/MAN) e as marchas lado a lado, com a atual
## destacada.
func _draw_gearbox(pos: Vector2) -> void:
	_draw_shift_arrow(pos + Vector2(0, -7))
	var mode := "MAN" if _manual else "AUTO"
	PixelFont.draw_outlined(self, pos + Vector2(10, 0), mode, 8, ACCENT)
	var x := pos.x + 12 + _text_width(mode, 8) + 3
	for g in range(1, _gear_count + 1):
		var label := str(g)
		var w := _text_width(label, 8)
		if g == _gear:
			draw_rect(Rect2(x - 2, pos.y - 10, w + 4, 13), OUTLINE)
			draw_rect(Rect2(x - 1, pos.y - 9, w + 2, 11), ACCENT if not _shifting else TEXT)
			draw_string(
				PixelFont.get_font(),
				Vector2(x, pos.y),
				label,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				8,
				OUTLINE
			)
		else:
			PixelFont.draw_outlined(self, Vector2(x, pos.y), label, 8, DIM)
		x += w + 4


## Seta para cima: acesa na troca automática ou pedindo a troca no manual
## (pisca perto do corte).
func _draw_shift_arrow(top_left: Vector2) -> void:
	var lit := _shifting
	if _manual and _gear < _gear_count and _rpm >= SHIFT_HINT_AT:
		lit = _blink < 0.25
	var color := BAR_GREEN if lit else BAR_OFF
	var tip := top_left + Vector2(3.5, 0)
	var head := PackedVector2Array([tip, tip + Vector2(4, 4), tip + Vector2(-4, 4)])
	var outline := PackedVector2Array(
		[tip + Vector2(0, -1), tip + Vector2(5.5, 4.5), tip + Vector2(-5.5, 4.5)]
	)
	draw_colored_polygon(outline, OUTLINE)
	draw_rect(Rect2(top_left + Vector2(1, 3), Vector2(5, 6)), OUTLINE)
	draw_colored_polygon(head, color)
	draw_rect(Rect2(top_left + Vector2(2, 4), Vector2(3, 4)), color)


## Carro visto de cima, de lado (frente à direita), em partes que passam de
## verde a amarelo e vermelho conforme o dano.
func _draw_body(rect: Rect2) -> void:
	var r := rect
	# Silhueta: capô afinando à frente, cabine no meio, traseira reta.
	var outline := PackedVector2Array(
		[
			r.position + Vector2(1, 1),
			r.position + Vector2(r.size.x - 5, 1),
			r.position + Vector2(r.size.x, 4),
			r.position + Vector2(r.size.x, r.size.y - 4),
			r.position + Vector2(r.size.x - 5, r.size.y - 1),
			r.position + Vector2(1, r.size.y - 1),
		]
	)
	draw_colored_polygon(_grown(outline, r.get_center(), 1.5), OUTLINE)
	# Rodas.
	for wx: float in [6.0, r.size.x - 10]:
		draw_rect(Rect2(r.position + Vector2(wx, -1), Vector2(6, 2)), OUTLINE)
		draw_rect(Rect2(r.position + Vector2(wx, r.size.y - 1), Vector2(6, 2)), OUTLINE)
	var part_w := r.size.x / BODY_PARTS
	for i in BODY_PARTS:
		var front := BODY_PARTS - 1 - i  # 0 = frente (direita).
		var wear := clampf(_damage * BODY_PARTS - WEAR_ORDER.find(front), 0.0, 1.0)
		var color := BODY_OK
		if wear > 0.15:
			color = BODY_WORN if wear < 1.0 else BODY_BAD
		var x0 := r.position.x + i * part_w
		var part := Rect2(x0 + 1, r.position.y, part_w - 1, r.size.y)
		draw_colored_polygon(_clip(outline, part), color)
	# Cabine e vidros em cima das partes.
	var cabin := Rect2(
		r.position + Vector2(r.size.x * 0.38, 3), Vector2(r.size.x * 0.3, r.size.y - 6)
	)
	draw_rect(cabin, OUTLINE)
	draw_rect(cabin.grow(-1), Color("3c5a78"))
	draw_rect(
		Rect2(cabin.position + Vector2(cabin.size.x - 3, 1), Vector2(1, cabin.size.y - 2)),
		Color("8fc4ff")
	)


func _grown(poly: PackedVector2Array, center: Vector2, amount: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in poly:
		var d := p - center
		out.append(p + Vector2(signf(d.x), signf(d.y)) * amount)
	return out


## Parte da silhueta dentro de uma faixa vertical.
func _clip(poly: PackedVector2Array, band: Rect2) -> PackedVector2Array:
	var box := PackedVector2Array(
		[
			band.position,
			Vector2(band.end.x, band.position.y),
			band.end,
			Vector2(band.position.x, band.end.y)
		]
	)
	var parts := Geometry2D.intersect_polygons(poly, box)
	return parts[0] if not parts.is_empty() else PackedVector2Array()


## Garrafas de nitro: cheias, em uso (laranja) e vazias.
func _draw_nitro(pos: Vector2) -> void:
	for i in _max_charges:
		var color := NITRO_EMPTY
		if i < _charges:
			color = NITRO_FULL
		elif i == _charges and _nitro_active:
			color = NITRO_ACTIVE
		var x := pos.x + (i % 6) * 7
		var y := pos.y + (i / 6) * 12
		draw_rect(Rect2(x - 1, y - 1, 7, 13), OUTLINE)
		draw_rect(Rect2(x + 1, y, 3, 1), color.lightened(0.2))
		draw_rect(Rect2(x, y + 1, 5, 10), color)
		if color != NITRO_EMPTY:
			draw_rect(
				Rect2(x + 1, y + 2, 1, 7), NITRO_SHINE if color == NITRO_FULL else Color.WHITE
			)
			draw_rect(Rect2(x + 3, y + 2, 1, 8), color.darkened(0.3))


static func _text_width(text: String, font_size: int) -> float:
	return PixelFont.get_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
