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
const BAR_RED := Color("ff3b30")
const NITRO_FULL := Color("3fa9ff")
const NITRO_SHINE := Color("bfe6ff")
const NITRO_ACTIVE := Color("ff7a1f")
const NITRO_EMPTY := Color("2a2f3d")
const MARGIN := Vector2(6, 5)
const GAP := 4  ## Espaço livre entre as linhas do HUD.
const GAP_COMPACT := 3  ## O mesmo, na tela dividida.
## Barra de rotação (tools/art/make_speedometer.py): um quadro por linha, de
## nenhum a todos os segmentos acesos.
const BAR_SHEET := preload("res://assets/ui/rev_bar.png")
const BAR_SIZE := Vector2(97, 18)
const SEGMENTS := 18
## Algarismos da velocidade, de 0 a 9, inclinados como a barra.
const DIGITS_SHEET := preload("res://assets/ui/speed_digits.png")
const DIGIT_SIZE := Vector2(15, 17)
const DIGIT_ADVANCE := 12  ## Largura fixa: o número não treme ao mudar.
const SHIFT_HINT_AT := 0.9  ## Rotação em que a seta pede a troca no manual.
## Carro visto de cima (tools/art/make_damage_car.py): a linha 0 é a base e as
## seguintes são as partes, da frente para trás (bico, capô, portas, teto,
## tampa traseira e traseira), com uma coluna por estado.
const BODY_SHEET := preload("res://assets/ui/damage_car.png")
const BODY_SIZE := Vector2(46, 20)
const BODY_PARTS := 6
## Desgaste da parte a partir do qual ela fica riscada e amassada (em 1,
## destruída).
const WORN_AT := 0.15
const DENTED_AT := 0.5
const HIT_FLASH := 0.35  ## Segundos em que o carro pisca ao se danificar.
const CRITICAL_AT := 0.85  ## Dano em que o carro pulsa sem parar.
## Ordem em que as partes se desgastam: alterna frente e traseira, como
## batidas dos dois lados; o teto é o último.
const WEAR_ORDER: Array[int] = [0, 5, 1, 4, 2, 3]

var _kmh := 0
var _charges := 0
var _max_charges := 0
var _nitro_active := false
var _offroad := false
var _stuck := false  ## Preso num atoleiro.
var _gear := 1
var _gear_count := 5
var _manual := false
var _shifting := false
var _rpm := 0.0
var _damage := -1.0  ## -1: ainda não recebeu o estado do carro.
var _hit_at := -1.0  ## Hora (s) em que o dano subiu pela última vez.
var _blink := 0.0


func update_from(car: CarPhysics, max_charges: int) -> void:
	_kmh = car.speed_kmh()
	_charges = car.nitro_charges
	# As cargas pegas na pista podem passar da capacidade do carro.
	_max_charges = maxi(max_charges, _charges + (1 if car.is_nitro_active() else 0))
	_nitro_active = car.is_nitro_active()
	_offroad = car.offroad
	_stuck = car.stuck > 0.0
	_gear = car.gearbox.gear
	_gear_count = car.gearbox.gear_count()
	_manual = car.gearbox.mode == Gearbox.Mode.MANUAL
	_shifting = car.gearbox.is_shifting()
	_rpm = car.rpm()
	if _damage >= 0.0 and car.damage > _damage:
		_hit_at = Time.get_ticks_msec() / 1000.0
	_damage = car.damage
	_blink = fmod(Time.get_ticks_msec() / 1000.0, 0.5)
	queue_redraw()


func _draw() -> void:
	var gap := GAP_COMPACT if size.y < 150.0 else GAP
	var pos := MARGIN
	var bar_pos := pos - Vector2(1, 3)
	_draw_bar(bar_pos)
	# Velocidade logo abaixo da ponta direita da barra.
	var bar_end := pos.x + BAR_SIZE.x - 4
	var speed_y := bar_pos.y + BAR_SIZE.y + gap + DIGIT_SIZE.y - 2
	var unit_x := bar_end - _text_width("km/h", 8)
	_draw_speed(Vector2(unit_x - 3, speed_y))
	PixelFont.draw_outlined(self, Vector2(unit_x, speed_y), "km/h", 8, ACCENT)
	# A marcha em destaque vai de 7 pixels acima a 2 abaixo da linha de base.
	var gear_y := speed_y + 2 + gap + 7
	_draw_gearbox(Vector2(pos.x, gear_y))
	var body_y := gear_y + 2 + gap
	_draw_body(Vector2(pos.x - 1, body_y))
	_draw_nitro(Vector2(pos.x + BODY_SIZE.x + 6, body_y + 4))
	if _stuck:
		var hint := "ATOLOU! BALANCE O VOLANTE"
		# Embaixo dos avisos do meio e longe do câmbio.
		PixelFont.draw_outlined(self, Vector2(size.x / 2.0, 112), hint, 8, ACCENT, 0)
	elif _offroad and _blink < 0.3:
		PixelFont.draw_outlined(self, Vector2(size.x / 2.0, 48), "FORA DA PISTA", 8, BAR_RED, 0)


func _draw_bar(pos: Vector2) -> void:
	var lit := clampi(roundi(_rpm * SEGMENTS), 0, SEGMENTS)
	var src := Rect2(Vector2(0, lit) * BAR_SIZE, BAR_SIZE)
	draw_texture_rect_region(BAR_SHEET, Rect2(pos, BAR_SIZE), src)


## Velocidade com a base dos algarismos em [param end], alinhada à direita.
func _draw_speed(end: Vector2) -> void:
	var text := str(_kmh)
	var pos := end - Vector2(text.length() * DIGIT_ADVANCE + 3, DIGIT_SIZE.y - 2)
	pos = pos.floor()
	for c in text:
		var src := Rect2(Vector2(int(c) * DIGIT_SIZE.x, 0), DIGIT_SIZE)
		draw_texture_rect_region(DIGITS_SHEET, Rect2(pos, DIGIT_SIZE), src)
		pos.x += DIGIT_ADVANCE


## Seta de troca, modo (AUTO/MAN) e as marchas lado a lado, com a atual
## destacada. Em letra miúda: importa menos que a velocidade.
func _draw_gearbox(pos: Vector2) -> void:
	_draw_shift_arrow(pos + Vector2(0, -6))
	var font := PixelFont.get_small_font()
	var mode := "MAN" if _manual else "AUTO"
	PixelFont.draw_small(self, pos + Vector2(10, 0), mode, ACCENT)
	var x := pos.x + 10 + _small_width(mode) + 6
	for g in range(1, _gear_count + 1):
		var label := str(g)
		var w := _small_width(label)
		if g == _gear:
			draw_rect(Rect2(x - 3, pos.y - 7, w + 5, 9), OUTLINE)
			draw_rect(Rect2(x - 2, pos.y - 6, w + 3, 7), ACCENT if not _shifting else TEXT)
			draw_string(
				font,
				Vector2(x, pos.y),
				label,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				PixelFont.SMALL_SIZE,
				OUTLINE
			)
		else:
			PixelFont.draw_small(self, Vector2(x, pos.y), label, DIM)
		x += w + 6


## Seta para cima: acesa na troca automática ou pedindo a troca no manual
## (pisca perto do corte).
func _draw_shift_arrow(top_left: Vector2) -> void:
	var lit := _shifting
	if _manual and _gear < _gear_count and _rpm >= SHIFT_HINT_AT:
		lit = _blink < 0.25
	var color := BAR_GREEN if lit else BAR_OFF
	# Linhas da seta: (começo, largura), de cima para baixo.
	var rows: Array[Vector2i] = [
		Vector2i(2, 1), Vector2i(1, 3), Vector2i(0, 5), Vector2i(2, 1), Vector2i(2, 1)
	]
	for y in rows.size():
		var row := Rect2(top_left + Vector2(rows[y].x, y + 1), Vector2(rows[y].y, 1))
		draw_rect(row.grow(1), OUTLINE)
	for y in rows.size():
		draw_rect(Rect2(top_left + Vector2(rows[y].x, y + 1), Vector2(rows[y].y, 1)), color)


## Contorno do carro visto de cima (frente à direita): o traço de cada parte
## passa de verde a amarelo, laranja e vermelho, riscado, torto e quebrado.
func _draw_body(pos: Vector2) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var light := Color.WHITE
	if _hit_at >= 0.0 and now - _hit_at < HIT_FLASH:
		if fmod(now - _hit_at, 0.14) < 0.07:
			light = Color(2.2, 2.2, 2.2)
	elif _damage >= CRITICAL_AT:
		light = Color.WHITE.lerp(Color(1.35, 1.25, 1.25), 0.5 + 0.5 * sin(now * TAU * 1.5))
	_draw_body_cell(pos, 0, 0, Color.WHITE)
	for part in BODY_PARTS:
		_draw_body_cell(pos, part_state(_damage, part), part + 1, light)


func _draw_body_cell(pos: Vector2, column: int, row: int, light: Color) -> void:
	var src := Rect2(Vector2(column, row) * BODY_SIZE, BODY_SIZE)
	draw_texture_rect_region(BODY_SHEET, Rect2(pos, BODY_SIZE), src, light)


## Estado da parte [param part] (0 = frente) para o dano total: 0 inteira,
## 1 riscada, 2 amassada e 3 destruída.
static func part_state(damage: float, part: int) -> int:
	var wear := damage * BODY_PARTS - WEAR_ORDER.find(part)
	if wear >= 1.0 or is_equal_approx(wear, 1.0):
		return 3
	if wear >= DENTED_AT:
		return 2
	return 1 if wear > WORN_AT else 0


## Garrafas de nitro: cheias, em uso (laranja) e vazias.
func _draw_nitro(pos: Vector2) -> void:
	for i in _max_charges:
		var color := NITRO_EMPTY
		if i < _charges:
			color = NITRO_FULL
		elif i == _charges and _nitro_active:
			color = NITRO_ACTIVE
		var x := pos.x + (i % 6) * 9
		var y := pos.y + (i / 6) * 15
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


static func _small_width(text: String) -> float:
	var font := PixelFont.get_small_font()
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, PixelFont.SMALL_SIZE).x
