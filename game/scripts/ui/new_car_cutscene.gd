class_name NewCarCutscene
extends RefCounted
## Entrega do carro novo, logo depois da compra na concessionária.
##
## Salão às escuras: dois canhões de luz passeiam pela cortina fechada, se
## encontram no centro e ela sobe. O carro, em silhueta, já gira no palco
## giratório; os holofotes acendem um a um e, num clarão, os faróis piscam e o
## nome aparece com as qualidades do carro. Depois de [constant END] segundos o
## aviso para continuar pisca e o carro segue girando. Confirmar antes disso
## pula para o fim da cena.
##
## O desenho tem três camadas, como em [ChampionCutscene]: fundo na tela toda
## ([method draw_backdrop]), conteúdo 320x224 centrado ([method draw]) e frente
## ([method draw_front]: cortina e clarão). A arte vem de
## tools/art/make_showroom.py; os sons, de tools/audio/make_audio.py.

const CAR_PATH := "res://assets/sprites/showroom_%s.png"
const META_PATH := "res://data/showroom.json"

## Linha do tempo (segundos).
const MEET_AT := 1.1  ## Os canhões de luz se encontram.
const CURTAIN_AT := 1.3
const CURTAIN_RISE := 1.3
const LAMPS_AT: Array[float] = [1.8, 2.0, 2.2]  ## De fora para dentro.
const REVEAL_AT := 2.4  ## Clarão, faróis e nome.
const STATS_AT := 3.2
const STATS_STEP := 0.25
const STATS_FILL := 0.6
const END := 5.6  ## A partir daqui o aviso de continuar aparece.

const TURN_TIME := 5.0  ## Segundos por volta do palco.
const START_TURN := 0.96  ## Fração da volta no início: de frente para nós no clarão.
const CENTER_Y := 142.0  ## Centro do palco giratório (conteúdo 320x224).
const STAGE := Vector2(136, 29)  ## Raios do palco.
const STAGE_H := 7.0
const WALL_Y := 118.0  ## Onde a parede encontra o piso.
const PELMET_H := 13.0  ## Bandô que continua no alto depois que a cortina sobe.
const FOLD := 14.0  ## Largura de cada dobra da cortina.
const SWAG := 40.0  ## Largura de cada gomo da barra.
const SPOT_R := 46.0

const WALL := Color("12141d")
const WALL_LINE := Color("1e2230")
const FLOOR := Color("0b0c12")
const STAGE_TOP := Color("30343f")
const STAGE_MARK := Color("454b5a")
const STAGE_SIDE := Color("181a22")
const BEAM := Color("fff2cc")
const GOLD := Color("ffd23c")
const GOLD_DARK := Color("a8741c")
## Veludo da cortina, da sombra ao brilho da dobra.
const VELVET: Array[Color] = [
	Color("3a060c"), Color("5c0a12"), Color("80101a"), Color("a41a22"), Color("c42c2c")
]

static var _meta := {}

var car_id := ""
var time := 0.0
var _sounds := true
var _full := Vector2(Display.BASE)


func _init(p_car_id: String, sounds := true) -> void:
	car_id = p_car_id
	_sounds = sounds
	if _sounds:
		Audio.stop_music()
		Audio.play("drumroll", 1.0, -3.0)


static func meta() -> Dictionary:
	if _meta.is_empty():
		_meta = JSON.parse_string(FileAccess.get_file_as_string(META_PATH))
	return _meta


## A cena já mostrou tudo e espera o jogador.
func finished() -> bool:
	return time >= END


## Pula direto para o fim (o carro continua girando).
func skip() -> void:
	if time >= END:
		return
	if _sounds:
		Audio.stop_sfx()  # O rufo não continua por cima da música.
	tick(END - time)


func tick(delta: float) -> void:
	var before := time
	time += delta
	if not _sounds:
		return
	# Num pulo só o clarão toca: os outros sons sairiam todos juntos.
	if time < REVEAL_AT:
		if _crossed(before, CURTAIN_AT):
			Audio.play("whoosh", 0.55, -4.0)
		for at in LAMPS_AT:
			if _crossed(before, at):
				Audio.play("lamp")
	if _crossed(before, REVEAL_AT):
		Audio.play("logo_hit", 1.2, -4.0)
		Audio.play_music("new_car")


func _crossed(before: float, at: float) -> bool:
	return before < at and time >= at


# --- Estado da cena -----------------------------------------------------------


## Quanto a cortina já subiu, de 0 (fechada) a 1 (aberta).
func curtain_open() -> float:
	return smoothstep(0.0, 1.0, (time - CURTAIN_AT) / CURTAIN_RISE)


## Quadro da volta em que o carro está.
func car_frame() -> int:
	var frames := int(meta().frames)
	return posmod(floori((time / TURN_TIME + START_TURN) * frames), frames)


## Luz sobre o carro, de 0 (silhueta) a 1, em degraus: um por holofote.
func light() -> float:
	if time >= REVEAL_AT:
		return 1.0
	var on := 0
	for at in LAMPS_AT:
		on += 1 if time >= at else 0
	return on * 0.2


## Os faróis dão duas piscadas no clarão e ficam acesos.
func headlights_on() -> bool:
	var t := time - REVEAL_AT
	return t >= 0.0 and not (t > 0.15 and t < 0.3) and not (t > 0.45 and t < 0.6)


## [nome, valor de 0 a 1] de cada qualidade, na escala da concessionária.
func stats() -> Array:
	var car := Cars.get_car(car_id)
	var rows := []
	for stat: Array in CarPicker.STATS:
		var value := float(car.get(stat[1], 1.0))
		rows.append([String(stat[0]).to_upper(), clampf((value - 0.8) / 0.4, 0.05, 1.0)])
	return rows


static func _a(color: Color, alpha: float) -> Color:
	return Color(color, CarSprite.safe_alpha(clampf(alpha, 0.0, 1.0)))


func _content_offset() -> Vector2:
	return Display.center_offset(_full, Vector2(minf(_full.x, UiKit.CONTENT_MAX_W), Display.BASE.y))


# --- Salão --------------------------------------------------------------------


func draw_backdrop(ci: CanvasItem, full: Vector2) -> void:
	_full = full
	CarSprite.use_material(ci)
	var top := _content_offset().y
	var cx := floorf(full.x / 2.0)
	var lit := light()
	var wall_y := top + WALL_Y
	ci.draw_rect(Rect2(Vector2.ZERO, full), FLOOR)
	ci.draw_rect(Rect2(0, 0, full.x, wall_y), WALL.lightened(lit * 0.05))
	# Painéis da parede e o friso de luz.
	var x := fposmod(cx, 40.0) - 40.0
	while x < full.x:
		ci.draw_rect(Rect2(x, 0, 1, wall_y), WALL_LINE)
		x += 40.0
	for y: float in [40.0, 76.0]:
		ci.draw_rect(Rect2(0, top + y, full.x, 1), WALL_LINE)
	ci.draw_rect(Rect2(0, wall_y - 5, full.x, 5), _a(UiKit.ACCENT, 0.12 + 0.2 * lit))
	ci.draw_rect(Rect2(0, wall_y - 3, full.x, 1), UiKit.ACCENT.darkened(0.7 * (1.0 - lit)))
	# Piso em perspectiva.
	for k in range(-16, 17):
		ci.draw_line(Vector2(cx + k * 22.0, wall_y), Vector2(cx + k * 60.0, full.y), WALL_LINE, 1.0)
	var gap := 4.0
	var row := wall_y + 4.0
	while row < full.y:
		ci.draw_rect(Rect2(0, floorf(row), full.x, 1), WALL_LINE)
		row += gap
		gap *= 1.4


func draw(ci: CanvasItem, size: Vector2) -> void:
	var cx := floorf(size.x / 2.0)
	_draw_stage(ci, Vector2(cx, CENTER_Y))
	_draw_beams(ci, cx)
	_draw_car(ci, Vector2(cx, CENTER_Y))
	_draw_name(ci, cx)
	_draw_stats(ci, size)
	if finished() and fmod(time - END, 1.0) < 0.65:
		PixelFont.draw_outlined(
			ci, Vector2(cx, size.y - 4), "START / ENTER: continuar", 8, UiKit.ICE, 0
		)


static func _ellipse(center: Vector2, radius: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 48:
		points.append(center + Vector2.from_angle(TAU * i / 48.0) * radius)
	return points


## Palco redondo: as marcas da borda giram junto com o carro.
func _draw_stage(ci: CanvasItem, c: Vector2) -> void:
	var dark := 0.75 * (1.0 - light())
	var down := Vector2(0, STAGE_H)
	ci.draw_colored_polygon(_ellipse(c + down * 1.6, STAGE + Vector2(5, 3)), _a(Color.BLACK, 0.6))
	ci.draw_colored_polygon(_ellipse(c + down, STAGE), STAGE_SIDE.darkened(dark))
	ci.draw_rect(Rect2(c.x - STAGE.x, c.y, STAGE.x * 2.0, STAGE_H), STAGE_SIDE.darkened(dark))
	# Lâmpadas na lateral do palco, correndo.
	for i in 40:
		var angle := PI * (i + 0.5) / 40.0
		var on := (i + floori(time * 8.0)) % 4 == 0
		var color := GOLD if on else GOLD_DARK.darkened(0.4)
		var at := c + Vector2.from_angle(angle) * STAGE + Vector2(-1, 3)
		ci.draw_rect(Rect2(at.floor(), Vector2(2, 2)), color.darkened(dark * 0.5))
	ci.draw_colored_polygon(_ellipse(c, STAGE), UiKit.ACCENT.darkened(dark))
	ci.draw_colored_polygon(_ellipse(c, STAGE - Vector2(2, 1)), STAGE_TOP.darkened(dark))
	var turn := time / TURN_TIME * TAU
	for i in 24:
		var dir := Vector2.from_angle(turn + TAU * i / 24.0)
		var inner := 0.8 if i % 6 == 0 else 0.9
		ci.draw_line(
			c + dir * STAGE * inner, c + dir * STAGE * 0.96, STAGE_MARK.darkened(dark), 1.0
		)
	# Poça de luz no centro.
	ci.draw_colored_polygon(_ellipse(c, STAGE * Vector2(0.8, 0.76)), _a(BEAM, 0.1 * light()))
	ci.draw_colored_polygon(_ellipse(c, STAGE * Vector2(0.62, 0.58)), _a(BEAM, 0.1 * light()))


## Três pares de holofotes no teto; cada par acende na sua vez.
func _draw_beams(ci: CanvasItem, cx: float) -> void:
	for i in LAMPS_AT.size():
		var on := time >= LAMPS_AT[i]
		# Quente no instante em que acende.
		var hot := clampf(1.0 - (time - LAMPS_AT[i]) / 0.3, 0.0, 1.0) if on else 0.0
		for side: int in [-1, 1]:
			var lamp := Vector2(cx + side * (146.0 - i * 50.0), PELMET_H + 5.0)
			var target := Vector2(cx + side * (52.0 - i * 26.0), CENTER_Y + 4.0)
			if on:
				var wide := Vector2(44, 0)
				for k: float in [1.0, 0.55]:
					ci.draw_colored_polygon(
						PackedVector2Array(
							[
								lamp - Vector2(3, 0),
								lamp + Vector2(3, 0),
								target + wide * k,
								target - wide * k
							]
						),
						_a(BEAM, 0.05 + 0.1 * hot)
					)
			ci.draw_rect(Rect2(lamp + Vector2(-5, -6), Vector2(10, 7)), UiKit.INK)
			ci.draw_rect(Rect2(lamp + Vector2(-4, -5), Vector2(8, 4)), WALL_LINE.lightened(0.15))
			ci.draw_rect(
				Rect2(lamp + Vector2(-3, -1), Vector2(6, 2)), BEAM if on else Color("2c2f3a")
			)


# --- Carro --------------------------------------------------------------------


func _draw_car(ci: CanvasItem, c: Vector2) -> void:
	var info := meta()
	var size := Vector2(info.frame[0], info.frame[1])
	var anchor := Vector2(info.anchor[0], info.anchor[1])
	var columns := int(info.columns)
	var frame := car_frame()
	var yaw := TAU * frame / float(info.frames)
	var model := String(CarSprite.meta().models[Cars.model_of(car_id)])
	var tex := UiKit.texture(CAR_PATH % model)
	# Sombra: comprida de lado, estreita de frente.
	var shadow := Vector2(lerpf(56.0, 108.0, absf(sin(yaw))), lerpf(20.0, 11.0, absf(sin(yaw))))
	ci.draw_colored_polygon(_ellipse(c, shadow), _a(Color.BLACK, 0.5))
	var src := Rect2(Vector2(frame % columns, floori(frame / float(columns))) * size, size)
	var dest := Rect2(c - anchor, size)
	var on := headlights_on()
	var tag := CarSprite.CAR_ALPHA_BRAKING if on else CarSprite.CAR_ALPHA
	ci.draw_texture_rect_region(tex, dest, src, Color(Cars.color_of(car_id), tag))
	var dark := 1.0 - light()
	if dark > 0.0:
		ci.draw_texture_rect_region(
			CarSprite.silhouette_texture(tex), dest, src, _a(Color("06070c"), dark * 0.96)
		)
	if on:
		_draw_headlights(ci, c, info.lamps[model][frame], yaw)
	if time >= REVEAL_AT:
		_draw_glints(ci, c, yaw)


## Clarão dos faróis: mais forte quanto mais de frente o carro está.
func _draw_headlights(ci: CanvasItem, c: Vector2, lamps: Array, yaw: float) -> void:
	var facing := clampf(-cos(yaw), 0.0, 1.0)
	var flash := clampf(1.0 - (time - REVEAL_AT - 0.6) / 0.5, 0.0, 1.0)
	for p: Array in lamps:
		var at := (c + Vector2(p[0], p[1])).floor()
		var r := (5.0 + 5.0 * facing) * (1.0 + 0.5 * flash)
		ci.draw_circle(at, r, _a(BEAM, 0.14 * facing + 0.06))
		ci.draw_circle(at, r * 0.55, _a(BEAM, 0.35 * facing + 0.1))
		var ray := floorf(r * 1.7 * facing)
		ci.draw_rect(Rect2(at - Vector2(ray, 0), Vector2(ray * 2.0 + 1.0, 1)), _a(BEAM, 0.7))
		ci.draw_rect(Rect2(at - Vector2(2, 1), Vector2(5, 3)), Color.WHITE)


## Estrelinhas de brilho que correm pela lataria.
func _draw_glints(ci: CanvasItem, c: Vector2, yaw: float) -> void:
	var reach := lerpf(30.0, 72.0, absf(sin(yaw)))
	for i in 3:
		var t := time * 0.9 + i / 3.0
		var k := sin(fposmod(t, 1.0) * PI)
		var h := absi((floori(t) * 73856093) ^ ((i + 5) * 19349663)) % 1000
		var at := c + Vector2((h / 500.0 - 1.0) * reach, -26.0 - (h % 7))
		at = at.floor()
		var r := roundf(k * 4.0)
		ci.draw_rect(Rect2(at - Vector2(r, 0), Vector2(r * 2 + 1, 1)), _a(Color.WHITE, k * 0.9))
		ci.draw_rect(Rect2(at - Vector2(0, r), Vector2(1, r * 2 + 1)), _a(Color.WHITE, k * 0.9))


# --- Letreiro -----------------------------------------------------------------


func _draw_name(ci: CanvasItem, cx: float) -> void:
	var t := time - REVEAL_AT
	if t < 0.0:
		return
	PixelFont.draw_outlined(ci, Vector2(cx, 33), "CARRO NOVO", 8, UiKit.ICE, 0)
	# As letras chegam dos lados e se juntam no centro.
	var title := String(Cars.get_car(car_id).name).to_upper()
	var spread := pow(1.0 - clampf(t / 0.35, 0.0, 1.0), 2.0) * 14.0
	var width := UiKit.text_width(title, 32)
	var color := Color.WHITE.lerp(GOLD, clampf(t / 0.5, 0.0, 1.0))
	for i in title.length():
		if title[i] == " ":
			continue
		var x := cx - width / 2.0 + UiKit.text_width(title.left(i), 32)
		x += (i - (title.length() - 1) / 2.0) * spread
		UiKit.bold_outlined(ci, Vector2(x, 58), title[i], 32, color)


## As três qualidades lado a lado, enchendo uma de cada vez.
func _draw_stats(ci: CanvasItem, size: Vector2) -> void:
	var rows := stats()
	var width := 92.0
	var step := 102.0
	var left := floorf((size.x - step * rows.size() + step - width) / 2.0)
	for i in rows.size():
		var t := time - STATS_AT - i * STATS_STEP
		if t < 0.0:
			break
		var x := left + i * step
		PixelFont.draw_outlined(ci, Vector2(x + width / 2.0, 193), rows[i][0], 8, UiKit.ICE, 0)
		var bar := Rect2(x, 198, width, 7)
		ci.draw_rect(bar.grow(1), UiKit.INK)
		ci.draw_rect(bar, UiKit.BAR_BOTTOM)
		var cells := floori(width / 4.0)
		var filled := roundi(cells * float(rows[i][1]) * clampf(t / STATS_FILL, 0.0, 1.0))
		for k in filled:
			ci.draw_rect(
				Rect2(x + k * 4.0, 199, 3, 5), CarPicker.ACCENT.lerp(GOLD, k / float(cells))
			)


# --- Cortina ------------------------------------------------------------------


func draw_front(ci: CanvasItem, full: Vector2) -> void:
	_full = full
	var open := curtain_open()
	var top := _content_offset().y
	var pelmet := top + PELMET_H
	var hem := lerpf(full.y + 8.0, pelmet - 4.0, open)
	if open < 1.0:
		_draw_curtain(ci, full, hem, open)
	_draw_pelmet(ci, full, pelmet)
	# Entrada: a sala surge do escuro.
	if time < 0.4:
		ci.draw_rect(Rect2(Vector2.ZERO, full), _a(Color.BLACK, 1.0 - time / 0.4))
	var flash := time - REVEAL_AT
	if flash >= 0.0 and flash < 0.4:
		ci.draw_rect(Rect2(Vector2.ZERO, full), _a(Color.WHITE, 0.8 * (1.0 - flash / 0.4)))


## Tom do veludo na coluna [param x]: índice de [constant VELVET].
func _velvet(x: float, sway: float) -> int:
	var wave := 0.5 + 0.5 * sin((x + sway) / FOLD * TAU + sin(x * 0.045) * 1.4)
	return clampi(floori(wave * VELVET.size()), 0, VELVET.size() - 1)


## Cortina em colunas de 2 px; ao subir, a barra forma gomos e as dobras
## balançam. Só o que está sob os canhões de luz aparece claro.
func _draw_curtain(ci: CanvasItem, full: Vector2, hem: float, open: float) -> void:
	var cx := floorf(full.x / 2.0)
	var sway := sin(time * 5.0) * 2.5 * sin(open * PI)
	var gather := minf(open * 4.0, 1.0) * 12.0
	var spots := _spots(full)
	var x := 0.0
	while x < full.x:
		var tone := _velvet(x - cx, sway)
		var u := absf(sin((x - cx) / SWAG * PI))
		var bottom := floorf(hem - gather * (1.0 - u))
		if bottom > 0.0:
			ci.draw_rect(Rect2(x, 0, 2, bottom), VELVET[tone].darkened(0.62))
			for spot: Vector2 in spots:
				var dx := x + 1.0 - spot.x
				if absf(dx) < SPOT_R:
					var half := sqrt(SPOT_R * SPOT_R - dx * dx)
					var y0 := floorf(maxf(0.0, spot.y - half))
					var y1 := floorf(minf(bottom, spot.y + half))
					if y1 > y0:
						ci.draw_rect(Rect2(x, y0, 2, y1 - y0), VELVET[tone].lightened(0.08))
			# Barra dourada com franja.
			ci.draw_rect(Rect2(x, bottom - 7, 2, 3), GOLD.darkened(0.25))
			ci.draw_rect(Rect2(x, bottom - 4, 2, 4), GOLD_DARK)
			ci.draw_rect(Rect2(x, bottom - 4, 1, 4), GOLD.darkened(0.4))
		x += 2.0


## Centro dos dois canhões: passeiam e se juntam no meio da cortina.
func _spots(full: Vector2) -> Array[Vector2]:
	var c := Vector2(floorf(full.x / 2.0), _content_offset().y + 108.0)
	var k := 1.0 - smoothstep(0.0, 1.0, time / MEET_AT)
	var out: Array[Vector2] = []
	for side: int in [-1, 1]:
		var away := Vector2(side * full.x * 0.42, sin(time * 5.0 + side) * 46.0)
		out.append(c + away * k)
	return out


## Bandô fixo no alto, com gomos e barra dourada.
func _draw_pelmet(ci: CanvasItem, full: Vector2, y: float) -> void:
	var cx := floorf(full.x / 2.0)
	var dark := 0.45 * (1.0 - light())
	var x := 0.0
	while x < full.x:
		var u := absf(sin((x - cx) / SWAG * PI))
		var bottom := floorf(y - 6.0 * (1.0 - u))
		ci.draw_rect(Rect2(x, 0, 2, bottom), VELVET[_velvet(x - cx, 0.0)].darkened(dark + 0.1))
		ci.draw_rect(Rect2(x, bottom, 2, 2), GOLD.darkened(dark))
		ci.draw_rect(Rect2(x, bottom + 2, 2, 1), UiKit.INK)
		x += 2.0
