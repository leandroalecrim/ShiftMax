class_name CampaignEndCutscene
extends RefCounted
## Fim de campanha: a cena de quando o jogador não se classifica na região.
##
## Noite de chuva. O carro do jogador volta devagar pela rua, entra na garagem
## (vista em corte) e para; a porta de enrolar desce, o motor e os faróis
## desligam e a luz se apaga. Sobra o azul da janela até um relâmpago mostrar o
## carro parado, com o título. Depois de [constant END] segundos o aviso para
## continuar pisca. Confirmar antes disso pula para o fim da cena.
##
## Tudo depende só de [member time], então pular é avançar o relógio. O cenário
## é desenhado na tela toda ([method draw_backdrop]), em coordenadas do mundo: x
## cresce para a direita, com a porta da garagem em 0, e y é o do conteúdo
## 320x224. Os textos ficam no conteúdo centrado ([method draw]). A arte vem de
## tools/art/make_garage.py e make_intro.py (carros); a música "campaign_end" e
## os sons, de tools/audio (make_music.py e make_audio.py), seguem os tempos abaixo.

const GARAGE_PATH := "res://assets/sprites/garage.png"
const CITY_PATH := "res://assets/sprites/garage_city.png"
const CARS_PATH := IntroCutscene.CARS_PATH
const CAR_FRAME := IntroCutscene.CAR_FRAME
const CAR_ANCHOR := IntroCutscene.CAR_ANCHOR

## Linha do tempo (segundos).
const STOP := 3.4  ## O carro para dentro da garagem.
const DOOR_AT := 3.7  ## A porta começa a descer.
const ENGINE_OFF := 4.0  ## Motor e faróis desligam.
const DOOR_SHUT := 4.7
const LIGHT_OFF := 5.3
const LIGHTNING := 5.9
const TITLE_AT := 6.0
const LETTER_STEP := 0.03
const END := 7.0  ## A partir daqui o aviso de continuar aparece.
const LIGHTNING_EVERY := 6.5  ## Os relâmpagos se repetem enquanto espera.

## Som de cada momento: [tempo, efeito, tom, volume em dB].
const CUES := [
	[0.02, "rain_garage", 1.0, -2.0],
	[DOOR_AT, "garage_door", 1.0, -3.0],
	[ENGINE_OFF, "lamp", 0.8, -8.0],
	[LIGHT_OFF, "lamp", 1.0, 0.0],
	[LIGHTNING + 0.15, "thunder", 0.8, -5.0],
]

const TITLE := "FIM DE CAMPANHA"

# Medidas de tools/art/make_garage.py, com a porta em x = 0.
const GARAGE_SIZE := Vector2(262, 134)
const GARAGE_AT := Vector2(-250, 66)
const INNER_LEFT := -240.0
const OUTER_RIGHT := 12.0
const LINTEL_Y := 106.0
const SLAB_Y := 192.0  ## Borda da frente do piso da garagem.
const LAMP_PIVOT := Vector2(-120, 82)
const LAMP_CORD := 21.0
const CITY_FRAME := Vector2(480, 100)

const FLOOR_Y := 184.0  ## Onde as rodas tocam o chão.
const CITY_Y := 164.0
const CURB_Y := 172.0
const LAMPS_X: Array[float] = [-345.0, 92.0, 340.0, 588.0]  ## Postes da rua.
const LAMP_TOP := 74.0

# Eixo traseiro do carro: de onde vem, onde para e quanto dura a freada.
const CAR_FROM := 520.0
const CAR_TO := -72.0
const BRAKING := 1.5
const CAMERA_END := -98.0  ## Centro da tela com a garagem enquadrada.
## Bico e traseira de cada modelo, a partir do eixo traseiro.
const NOSES: Array[Vector2] = [
	Vector2(-113, -8), Vector2(-115, -7), Vector2(-123, -13), Vector2(-107, -5)
]
const TAILS: Array[Vector2] = [
	Vector2(24, -18), Vector2(23, -18), Vector2(26, -20), Vector2(22, -16)
]

const SKY_TOP := Color("05070f")
const SKY_LOW := Color("232a48")
const SKY_FLASH := Color("9fb2e6")
const SIDEWALK := Color("232738")
const CURB := Color("3b415a")
const ASPHALT := Color("141724")
const ASPHALT_LOW := Color("0b0d16")
const WET := Color("2b3350")
const RAIN := Color("9db4e0")
const POLE := Color("0c0e18")
const POLE_EDGE := Color("333a54")
const SODIUM := Color("ffc070")  ## Luz dos postes.
const WARM := Color("ffe2a0")  ## Luz da garagem.
const HEADLIGHT := Color("fff4d0")
const TAIL_LIGHT := Color("ff3b30")
const SHADE := Color(0.02, 0.03, 0.09)

var time := 0.0
var region_name := ""
var region_place := 0
var _model := 0
var _body := Color.WHITE
var _damage := 0.0
var _sounds := true
var _camera := 0.0


## Crie antes de fechar a região: voltar ao checkpoint desfaz o carro, o dano e
## a classificação.
func _init(career: CareerState, championship: Championship, sounds := true) -> void:
	_sounds = sounds
	region_name = Championship.label_of(championship.region(career.region_index))
	region_place = career.player_region_place()
	_model = Cars.model_of(career.car_id)
	_body = Dealer.car_color(career)
	_damage = career.damage


## A cena já mostrou tudo e espera o jogador.
func finished() -> bool:
	return time >= END


## Pula direto para o fim, sem os sons do caminho.
func skip() -> void:
	if time < END:
		time = END
		if _sounds:
			Audio.stop_sfx()


func tick(delta: float) -> void:
	var before := time
	time += delta
	if not _sounds:
		return
	for cue: Array in CUES:
		if before < cue[0] and time >= cue[0]:
			Audio.play(cue[1], cue[2], cue[3])


# --- Estado em função do tempo ------------------------------------------------


## Eixo traseiro do carro: velocidade constante e freada suave até parar.
func car_x() -> float:
	var speed := (CAR_FROM - CAR_TO) / (STOP - BRAKING / 2.0)
	if time < STOP - BRAKING:
		return CAR_FROM - speed * time
	var left := maxf(0.0, STOP - time)
	return CAR_TO + speed * left * left / (2.0 * BRAKING)


## A luz da garagem está acesa (com uma piscada antes de apagar).
func light_on() -> bool:
	return time < LIGHT_OFF - 0.32 or (time > LIGHT_OFF - 0.24 and time < LIGHT_OFF)


## Quanto a porta desceu, de 0 (aberta) a 1 (fechada).
func door() -> float:
	return clampf((time - DOOR_AT) / (DOOR_SHUT - DOOR_AT), 0.0, 1.0)


## Clarão do relâmpago, de 0 a 1: duas piscadas e um resto que some.
func flash() -> float:
	if time < LIGHTNING:
		return 0.0
	var t := fmod(time - LIGHTNING, LIGHTNING_EVERY)
	if t < 0.07:
		return 1.0
	if t < 0.15:
		return 0.15
	return maxf(0.0, 0.85 - (t - 0.15) / 0.55)


## Centro da tela no mundo. Começa com o carro fora da tela, à direita.
func _camera_x(width: float) -> float:
	var from := CAR_FROM - 45.0 - (width / 2.0 + 90.0)
	return roundf(lerpf(from, CAMERA_END, smoothstep(0.0, STOP + 0.1, time)))


static func _a(color: Color, alpha: float) -> Color:
	return Color(color, CarSprite.safe_alpha(clampf(alpha, 0.0, 1.0)))


static func _hash(n: int) -> int:
	return absi((n * 73856093) ^ ((n + 17) * 19349663)) % 9973


## Número fixo de 0 a 1 para o item [param n].
static func _rand(n: int) -> float:
	return _hash(n) / 9973.0


# --- Cenário ------------------------------------------------------------------


func draw_backdrop(ci: CanvasItem, full: Vector2) -> void:
	CarSprite.use_material(ci)
	_camera = _camera_x(full.x)
	var top := Display.center_offset(full, Vector2(full.x, Display.BASE.y)).y
	ci.draw_set_transform(Vector2(floorf(full.x / 2.0) - _camera, top))
	# Parte visível do mundo.
	var view := Rect2(_camera - floorf(full.x / 2.0), -top, full.x, full.y)
	_draw_sky(ci, view)
	_draw_rain(ci, view, false)
	_draw_street(ci, view)
	_draw_reflection(ci)
	_draw_garage(ci)
	_draw_lamp(ci)
	_draw_car(ci)
	_draw_door(ci)
	_draw_rain(ci, view, true)
	if time < 0.6:
		ci.draw_rect(view, _a(Color.BLACK, 1.0 - time / 0.6))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_sky(ci: CanvasItem, view: Rect2) -> void:
	var glow := flash()
	var bands := 14
	var height := CITY_Y - view.position.y
	for i in bands:
		var y0 := view.position.y + floorf(height * i / bands)
		var y1 := view.position.y + floorf(height * (i + 1) / bands)
		var color := SKY_TOP.lerp(SKY_LOW, float(i) / bands).lerp(SKY_FLASH, glow * 0.6)
		ci.draw_rect(Rect2(view.position.x, y0, view.size.x, y1 - y0), color)
	if glow > 0.6:
		_draw_bolt(ci)
	var tone := Color.WHITE.lerp(Color(1.7, 1.8, 2.1), glow)
	for row in 2:
		var shift := _camera * (0.8 if row == 0 else 0.55)  # Quanto acompanha a câmera.
		var from := shift + floorf((view.position.x - shift) / CITY_FRAME.x) * CITY_FRAME.x
		while from < view.end.x:
			ci.draw_texture_rect_region(
				UiKit.texture(CITY_PATH),
				Rect2(Vector2(roundf(from), CITY_Y - CITY_FRAME.y), CITY_FRAME),
				Rect2(Vector2(0, row * CITY_FRAME.y), CITY_FRAME),
				tone
			)
			from += CITY_FRAME.x


func _draw_bolt(ci: CanvasItem) -> void:
	var strike := int((time - LIGHTNING) / LIGHTNING_EVERY)
	var at := Vector2(CAMERA_END + (128.0 if strike % 2 == 0 else -134.0), -60.0)
	var i := strike * 20
	while at.y < CITY_Y - 60.0:
		var next := at + Vector2(_rand(i + 7) * 22.0 - 11.0, 9.0 + _rand(i + 90) * 9.0)
		ci.draw_line(at, next, _a(SKY_FLASH, 0.5), 3.0)
		ci.draw_line(at, next, Color.WHITE, 1.0)
		at = next
		i += 1


func _draw_street(ci: CanvasItem, view: Rect2) -> void:
	var x := view.position.x
	var w := view.size.x
	var glow := flash()
	ci.draw_rect(Rect2(x, CITY_Y, w, CURB_Y - CITY_Y), SIDEWALK.lerp(SKY_FLASH, glow * 0.3))
	ci.draw_rect(Rect2(x, CITY_Y, w, 1), CURB)
	ci.draw_rect(Rect2(x, CURB_Y, w, 2), CURB.lerp(SKY_FLASH, glow * 0.4))
	var y := CURB_Y + 2.0
	while y < view.end.y:
		var k := clampf((y - CURB_Y) / 60.0, 0.0, 1.0)
		var color := ASPHALT.lerp(ASPHALT_LOW, k).lerp(SKY_FLASH, glow * 0.25 * (1.0 - k))
		ci.draw_rect(Rect2(x, y, w, 4), color)
		y += 4.0
	# Poças: manchas compridas que brilham um pouco mais.
	for i in 14:
		var px := -420.0 + i * 82.0 + _rand(i) * 40.0
		var pw := 30.0 + _rand(i + 40) * 34.0
		var py := 190.0 + floorf(_rand(i + 80) * 28.0)
		ci.draw_rect(Rect2(floorf(px), py, floorf(pw), 2), _a(WET, 0.7))
		ci.draw_rect(Rect2(floorf(px) + 5, py - 1, floorf(pw) - 12, 4), _a(WET, 0.5))
	for lamp_x in LAMPS_X:
		_draw_street_lamp(ci, lamp_x)


func _draw_street_lamp(ci: CanvasItem, x: float) -> void:
	var head := Vector2(x - 14, LAMP_TOP + 2)
	# Cone de luz e o reflexo comprido no asfalto molhado.
	for k in 2:
		var spread := 40.0 - k * 16.0
		ci.draw_colored_polygon(
			PackedVector2Array(
				[
					head + Vector2(-4, 2),
					head + Vector2(4, 2),
					Vector2(head.x + spread, 186),
					Vector2(head.x - spread, 186)
				]
			),
			_a(SODIUM, 0.07)
		)
	for k in 9:
		var y := 188.0 + k * 4.0
		var wave := roundf(sin(time * 5.0 + k * 1.9) * 2.0)
		var half := 9.0 - k * 0.7
		ci.draw_rect(Rect2(head.x - half + wave, y, half * 2.0, 2), _a(SODIUM, 0.3 - k * 0.028))
	ci.draw_rect(Rect2(x - 1, LAMP_TOP, 3, CURB_Y - LAMP_TOP), POLE)
	ci.draw_rect(Rect2(x - 1, LAMP_TOP, 1, CURB_Y - LAMP_TOP), POLE_EDGE)
	ci.draw_rect(Rect2(x - 3, CURB_Y - 8, 7, 8), POLE)
	ci.draw_rect(Rect2(x - 16, LAMP_TOP - 1, 17, 2), POLE)
	ci.draw_rect(Rect2(head.x - 5, LAMP_TOP, 11, 3), POLE)
	ci.draw_circle(head + Vector2(0, 2), 9.0, _a(SODIUM, 0.16))
	ci.draw_rect(Rect2(head.x - 4, head.y + 1, 9, 2), WARM)


## Chuva: riscos em posições fixas pelo número da gota. A camada de trás passa
## atrás da garagem; a da frente só cai do lado de fora e respinga.
func _draw_rain(ci: CanvasItem, view: Rect2, front: bool) -> void:
	var density := 0.4 if front else 0.3
	var count := int(view.size.x * density)
	var length := 9.0 if front else 6.0
	var follow := 0.0 if front else 0.5  # A de trás está longe: anda menos.
	var color := _a(RAIN, 0.5 if front else 0.28)
	var seed := 1000 if front else 5000
	for i in count:
		var speed := 330.0 + _rand(seed + i) * 90.0
		var ground := 176.0 + _rand(seed + i + 700) * (view.end.y - 176.0) if front else CITY_Y
		var fall := ground - view.position.y + length
		var run := time * speed / fall + _rand(seed + i + 1400)
		var lap := floorf(run)
		var y := view.position.y - length + (run - lap) * fall
		var wide := view.size.x + 40.0
		var x := _rand(seed + i * 3 + int(lap) * 31) * wide - y * 0.18
		x = view.position.x - 20.0 + fposmod(x - _camera * (1.0 - follow), wide)
		if front and _sheltered(Vector2(x, y + length)):
			continue
		ci.draw_line(Vector2(x, y), Vector2(x - length * 0.18, y + length), color, 1.0)
		# Respingo: nasce onde a gota anterior caiu.
		if front and run - lap < 0.1:
			var sx := _rand(seed + i * 3 + int(lap - 1.0) * 31) * wide - ground * 0.18
			sx = view.position.x - 20.0 + fposmod(sx - _camera, wide)
			if not _sheltered(Vector2(sx, ground)):
				var r := 1.0 + floorf((run - lap) * 30.0)
				ci.draw_rect(Rect2(sx - r, ground, 1, 1), color)
				ci.draw_rect(Rect2(sx + r, ground, 1, 1), color)
	if front:
		# Respingos no telhado.
		for i in 26:
			var slot := int(time * 9.0 + _rand(i) * 9.0)
			var sx := GARAGE_AT.x + _rand(i * 7 + slot * 13) * GARAGE_SIZE.x
			ci.draw_rect(Rect2(floorf(sx), GARAGE_AT.y - 1 - (i + slot) % 2, 1, 1), color)


static func _sheltered(at: Vector2) -> bool:
	return Rect2(GARAGE_AT, GARAGE_SIZE).has_point(at)


# --- Garagem ------------------------------------------------------------------


func _draw_garage(ci: CanvasItem) -> void:
	var on := light_on()
	# Luz que escapa pela porta e encurta quando ela desce.
	var open := 1.0 - door()
	if on and open > 0.0:
		for k in 2:
			var reach := (78.0 - k * 26.0) * (0.25 + 0.75 * open)
			ci.draw_colored_polygon(
				PackedVector2Array(
					[
						Vector2(OUTER_RIGHT, CURB_Y),
						Vector2(OUTER_RIGHT + reach, CURB_Y),
						Vector2(OUTER_RIGHT + reach * 1.25, SLAB_Y + 8),
						Vector2(OUTER_RIGHT, SLAB_Y + 8)
					]
				),
				_a(WARM, 0.13)
			)
	var tone := Color.WHITE
	if not on:
		tone = tone.lerp(Color(3.0, 3.1, 3.4), flash())
	ci.draw_texture_rect_region(
		UiKit.texture(GARAGE_PATH),
		Rect2(GARAGE_AT, GARAGE_SIZE),
		Rect2(Vector2(0, 0.0 if on else GARAGE_SIZE.y), GARAGE_SIZE),
		tone
	)


## Luminária pendurada: balança de leve e mais forte com o baque da porta.
func _draw_lamp(ci: CanvasItem) -> void:
	var angle := 0.05 * sin(time * 2.2)
	if time > DOOR_SHUT:
		var t := time - DOOR_SHUT
		angle += 0.22 * sin(t * 6.0) * exp(-t * 0.9)
	var down := Vector2(sin(angle), cos(angle))
	var side := Vector2(down.y, -down.x)
	var bulb := LAMP_PIVOT + down * LAMP_CORD
	if light_on():
		for k in 2:
			var spread := 92.0 - k * 34.0
			var mid := bulb.x + down.x * 80.0
			ci.draw_colored_polygon(
				PackedVector2Array(
					[
						bulb - side * 7.0,
						bulb + side * 7.0,
						Vector2(mid + spread, SLAB_Y),
						Vector2(mid - spread, SLAB_Y)
					]
				),
				_a(WARM, 0.07)
			)
		ci.draw_circle(bulb + down * 2.0, 13.0, _a(WARM, 0.2))
	ci.draw_line(LAMP_PIVOT, bulb - down * 6.0, UiKit.INK, 1.0)
	ci.draw_colored_polygon(
		PackedVector2Array(
			[
				bulb - down * 7.0 - side * 3.0,
				bulb - down * 7.0 + side * 3.0,
				bulb + side * 10.0,
				bulb - side * 10.0
			]
		),
		Color("3c4a44") if light_on() else Color("0d111c")
	)
	# O filamento ainda fica em brasa por um instante.
	var ember := clampf(1.0 - (time - LIGHT_OFF) / 0.5, 0.0, 1.0)
	var hot := WARM if light_on() else Color("ff7a30")
	if light_on() or ember > 0.0:
		ci.draw_circle(bulb + down, 3.0, _a(hot, 1.0 if light_on() else ember * 0.8))


func _draw_door(ci: CanvasItem) -> void:
	var bottom := lerpf(LINTEL_Y, SLAB_Y, door())
	if door() <= 0.0:
		return
	var tone := 1.0 if light_on() else 0.4 + flash() * 0.6
	var face := Color("8a909c") * tone
	face.a = 1.0
	ci.draw_rect(Rect2(-1, LINTEL_Y, 7, bottom - LINTEL_Y), UiKit.INK)
	ci.draw_rect(Rect2(0, LINTEL_Y, 5, bottom - LINTEL_Y), face)
	var y := bottom - 5.0
	while y > LINTEL_Y:
		ci.draw_rect(Rect2(0, floorf(y), 5, 1), face.darkened(0.45))
		y -= 5.0
	ci.draw_rect(Rect2(-1, bottom - 2, 7, 2), UiKit.INK)


# --- Carro --------------------------------------------------------------------


## Quanto o carro está escuro, de 0 a 1, conforme as luzes em volta.
func _car_shade() -> float:
	var middle := car_x() - 45.0
	if middle < OUTER_RIGHT:
		var inside := clampf((OUTER_RIGHT - middle) / 60.0, 0.0, 1.0)
		var level := 0.12 if light_on() else 0.8 - flash() * 0.62
		return lerpf(0.4, level, inside)
	var near := 0.0
	for x in LAMPS_X:
		near = maxf(near, 1.0 - absf(middle - (x - 14.0)) / 90.0)
	return 0.58 - 0.34 * near


## Reflexo do carro no asfalto molhado, só do lado de fora.
func _draw_reflection(ci: CanvasItem) -> void:
	var left := car_x() - CAR_ANCHOR.x
	if left + CAR_FRAME.x < OUTER_RIGHT:
		return
	var tex := CarSprite.silhouette_texture(UiKit.texture(CARS_PATH))
	for k in 16:
		var wave := roundf(sin(time * 7.0 + k * 1.3) * (0.6 + k * 0.12))
		var from := maxf(OUTER_RIGHT, left + wave)
		var cut := from - left - wave
		var w := CAR_FRAME.x - cut
		if w <= 0.0:
			continue
		ci.draw_texture_rect_region(
			tex,
			Rect2(roundf(from), FLOOR_Y + 1 + k * 2, w, 2),
			Rect2(cut, _model * CAR_FRAME.y + CAR_ANCHOR.y - 2 - k * 2, w, 2),
			_a(_body.darkened(0.45), 0.32 - k * 0.018)
		)


func _draw_car(ci: CanvasItem) -> void:
	var x := roundf(car_x())
	var moving := time < STOP
	var lights := time < ENGINE_OFF
	var nose := Vector2(x, FLOOR_Y) + NOSES[_model]
	var tail := Vector2(x, FLOOR_Y) + TAILS[_model]
	if lights:
		_draw_beam(ci, nose)
	# Sombra e leve mergulho quando o carro assenta.
	ci.draw_rect(Rect2(nose.x + 6, FLOOR_Y - 1, tail.x - nose.x - 10, 3), _a(Color.BLACK, 0.45))
	var bob := 0.0
	if not moving and time < STOP + 0.4:
		bob = roundf(sin((time - STOP) * TAU * 2.5) * (STOP + 0.4 - time) * 3.0)
	elif moving:
		bob = -1.0 if fmod(time, 0.34) < 0.06 else 0.0
	var phase := posmod(int((CAR_FROM - car_x()) / 1.45), IntroCutscene.CAR_PHASES)
	var src := Rect2(Vector2(phase, _model) * CAR_FRAME, CAR_FRAME)
	var at := Rect2(Vector2(x, FLOOR_Y + bob) - CAR_ANCHOR, CAR_FRAME)
	var tex := UiKit.texture(CARS_PATH)
	ci.draw_texture_rect_region(tex, at, src, Color(_body, CarSprite.CAR_ALPHA))
	ci.draw_texture_rect_region(CarSprite.silhouette_texture(tex), at, src, _a(SHADE, _car_shade()))
	if lights:
		var braking := time > STOP - BRAKING
		ci.draw_circle(tail, 9.0 if braking else 6.0, _a(TAIL_LIGHT, 0.22))
		ci.draw_rect(Rect2(tail - Vector2(3, 1), Vector2(4, 3)), TAIL_LIGHT)
		ci.draw_rect(Rect2(nose - Vector2(0, 1), Vector2(5, 3)), HEADLIGHT)
		ci.draw_circle(nose, 7.0, _a(HEADLIGHT, 0.25))
		if tail.x > OUTER_RIGHT:
			for k in 5:
				var wave := roundf(sin(time * 6.0 + k * 2.0) * 1.5)
				ci.draw_rect(
					Rect2(tail.x - 6 + wave, FLOOR_Y + 8 + k * 4, 9, 2),
					_a(TAIL_LIGHT, 0.34 - k * 0.06)
				)
	_draw_spray(ci, x)
	_draw_steam(ci, nose)


## Facho do farol, que some com a distância e para na parede da garagem.
func _draw_beam(ci: CanvasItem, nose: Vector2) -> void:
	var reach := minf(110.0, nose.x - INNER_LEFT)
	var open := reach / 110.0
	var far := nose.x - reach
	for k in 2:
		var near_color := _a(HEADLIGHT, 0.2)
		var far_color := _a(HEADLIGHT, 0.2 * (1.0 - open))
		ci.draw_polygon(
			PackedVector2Array(
				[
					nose + Vector2(0, -1),
					Vector2(far, nose.y - (14.0 - k * 6.0) * open),
					Vector2(far, lerpf(nose.y, FLOOR_Y + 5.0 - k * 2.0, open)),
					nose + Vector2(0, 2)
				]
			),
			PackedColorArray([near_color, far_color, far_color, near_color])
		)


## Água que as rodas levantam na rua, mais quanto mais rápido.
func _draw_spray(ci: CanvasItem, x: float) -> void:
	var speed := clampf((STOP - time) / BRAKING, 0.0, 1.0)
	if speed <= 0.05:
		return
	for i in 26:
		var age := fposmod(time * 2.6 + _rand(i), 1.0)
		var wheel := x + (6.0 if i % 2 == 0 else -80.0)
		var at := Vector2(
			wheel + age * (16.0 + _rand(i + 50) * 26.0) * speed,
			FLOOR_Y - 1 - sin(age * PI) * (3.0 + _rand(i + 90) * 10.0) * speed
		)
		if at.x > OUTER_RIGHT:
			ci.draw_rect(Rect2(at.floor(), Vector2.ONE), _a(RAIN, 0.75 * (1.0 - age)))


## Vapor saindo do capô: só com o carro bem batido.
func _draw_steam(ci: CanvasItem, nose: Vector2) -> void:
	if _damage < 0.3:
		return
	var drift := 60.0 * clampf((STOP - time) / BRAKING, 0.0, 1.0)
	for i in 7:
		var age := fposmod(time * 0.55 + i / 7.0, 1.0)
		var at := nose + Vector2(24 + age * drift + sin(age * 5.0 + i) * 3.0, -8 - age * 34.0)
		var alpha := 0.26 * _damage * sin(age * PI) * (1.0 if light_on() else 0.4)
		ci.draw_circle(at.floor(), 2.0 + age * 6.0, _a(Color("c8d0de"), alpha))


# --- Textos -------------------------------------------------------------------


func subtitle() -> String:
	return Lang.t("%s: %s LUGAR") % [region_name.to_upper(), Lang.ordinal(region_place).to_upper()]


func draw(ci: CanvasItem, size: Vector2) -> void:
	if time >= TITLE_AT:
		_draw_title(ci, size)
	if not finished():
		if time > 0.5:
			var at := Vector2(size.x - 8, size.y - 6)
			PixelFont.draw_outlined(ci, at, "START: PULAR", 8, UiKit.DIM.darkened(0.25), 1)
	elif fmod(time - END, 1.0) < 0.65:
		var at := Vector2(size.x / 2, size.y - 6)
		PixelFont.draw_outlined(ci, at, "START / ENTER: continuar", 8, UiKit.ICE, 0)


func _draw_title(ci: CanvasItem, size: Vector2) -> void:
	var title := Lang.t(TITLE)
	var font_size := 32 if UiKit.text_width(title, 32) <= size.x - 8 else 16
	var x := floorf((size.x - UiKit.text_width(title, font_size)) / 2.0)
	var shown := mini(title.length(), int((time - TITLE_AT) / LETTER_STEP) + 1)
	UiKit.bold_outlined(ci, Vector2(x, 38), title.left(shown), font_size, UiKit.ACCENT)
	if shown == title.length():
		PixelFont.draw_outlined(ci, Vector2(size.x / 2, 54), subtitle(), 8, UiKit.ICE, 0)
