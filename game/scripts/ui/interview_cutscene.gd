class_name InterviewCutscene
extends RefCounted
## Entrevistas dos rivais no fim de um estado: dois pilotos falam à imprensa, um
## de cada vez, depois do pódio ou do fim de campanha.
##
## Cada piloto é amigável ou hostil conforme o estilo de corrida
## ([method temper_of]), e a fala muda com o resultado: se venceu o estadual, se
## ficou à frente ou atrás do jogador, se o jogador foi campeão ou não se
## classificou ([method pick]). Perguntas e falas estão em `data/interviews.json`.
##
## Na tela, a pergunta aparece numa placa, o piloto responde num balão, letra por
## letra, e a legenda de TV mostra o nome, a cidade e o lugar dele. O fundo é a
## praça do pódio ([PodiumCutscene]). Confirmar pula para a entrevista seguinte e,
## na última, para o fim dela. A arte vem de tools/art/make_interview.py.

const PATH := "res://data/interviews.json"
const HEADS_PATH := "res://assets/sprites/interview_heads.png"
const BODIES_PATH := "res://assets/sprites/interview_bodies.png"
const MIC_PATH := "res://assets/sprites/interview_mic.png"
const HEAD := Vector2(52, 56)
const BODY := Vector2(116, 88)
const SKINS := 4
const MOODS := ["friendly_won", "friendly_lost", "hostile_won", "hostile_lost"]
const FRIENDLY := "friendly"
const HOSTILE := "hostile"
const WINNING := ["title", "ahead", "out"]  ## Situações em que o rival levou a melhor.
const NEAR := 5  ## Lugares em que se procura um rival de gênio diferente.

## Linha do tempo de cada entrevista (segundos).
const WIPE := 0.4  ## Entrada, com as cores do estado.
const ASK_AT := 0.5
const ANSWER_AT := 2.0
const LETTERS := 32.0  ## Letras por segundo da resposta.
const READ := 3.0  ## Resposta completa na tela antes de passar à seguinte.
const FLASHES: Array[float] = [0.7, 1.15, 2.3, 3.9, 4.2, 6.0]  ## Fotógrafos.

const WALL := Rect2(8, 30, 136, 160)  ## Painel atrás do piloto.
const WALL_INK := Color("5b6675")
const PILOT_X := 76.0
const HEAD_Y := 50.0
const BODY_Y := 98.0
const TEXT_X := 150.0
const LINE := 11.0
const CAPTION_Y := 183.0
const CAR_Y := 164.0

static var _data := {}

## Uma por piloto: {name, city, state, place, situation, temper, question, answer,
## color, model}.
var interviews: Array[Dictionary] = []
var index := 0
var time := 0.0  ## Desde o começo da entrevista atual.
var _plaza: PodiumCutscene
var _flag: Array[Color] = []
var _state := ""
var _sounds := true


## Crie antes de fechar a região: a classificação zera quando ela fecha.
func _init(career: CareerState, championship: Championship, sounds := true) -> void:
	_sounds = sounds
	_plaza = PodiumCutscene.new(career, championship, false)
	_plaza.time = PodiumCutscene.END
	_state = String(championship.region(career.region_index).id)
	for hex: String in PodiumCutscene.landmarks().flags[_state]:
		_flag.append(Color(hex))
	var looks := PodiumCutscene.racer_looks(career, championship)
	var stage := championship.stage_of(career)
	for choice: Dictionary in pick(career, championship):
		var pilot := Rivals.find(choice.name)
		var temper := temper_of(choice.name)
		var questions: Array = data().questions[choice.situation]
		var answers: Array = data()[temper][choice.situation]
		var entry := {
			"city": String(pilot.get("city", "")),
			"state": Rivals.home_of(choice.name).to_upper(),
			"temper": temper,
			"question": String(questions[(stage + interviews.size()) % questions.size()]),
			# Em estados seguidos, a mesma situação traz outra pergunta e outra fala.
			"answer": String(answers[stage % answers.size()]),
		}
		entry.merge(looks.get(choice.name, {"color": Color.WHITE, "model": 0}))
		entry.merge(choice)
		interviews.append(entry)


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


## Gênio de [param pilot], sempre o mesmo: pelo estilo ou, em quem não tem um, pela
## agressividade na pista.
static func temper_of(pilot: String) -> String:
	var entry := Rivals.find(pilot)
	if entry.has("style"):
		return data().tempers[entry.style]
	var hot := float(entry.get("aggression", 0.0)) >= float(data().hostile_aggression)
	return HOSTILE if hot else FRIENDLY


## Quem dá entrevista: [{name, place, situation}]. O primeiro é o campeão do estado
## ou, se foi o jogador, o segundo colocado. O outro é alguém de perto do jogador,
## de preferência com o gênio contrário: à frente dele se não se classificou; senão
## atrás ou à frente, alternando de um estado para o outro.
static func pick(career: CareerState, championship: Championship) -> Array[Dictionary]:
	var rows := career.region_standings()
	var me := career.player_region_place()
	var top := championship.qualify_position()
	var out: Array[Dictionary] = []
	if rows.size() < 2:
		return out
	var lead := 2 if me == 1 else 1
	out.append(_choice(rows, lead, "champion" if me == 1 else "title"))
	# Lugares do mais perto do jogador ao mais longe, sem o que já falou.
	var behind := range(maxi(me, lead) + 1, rows.size() + 1)
	var ahead := range(mini(me - 1, top), lead, -1)
	var places := behind
	var situation := "champion" if me == 1 else "behind"
	var alternate := championship.stage_of(career) % 2 == 1
	if me > top or behind.is_empty() or (alternate and not ahead.is_empty()):
		places = ahead
		situation = "out" if me > top else "ahead"
	if places.is_empty():
		return out
	var chosen: int = places[0]
	for place: int in places.slice(0, NEAR):
		if temper_of(rows[place - 1][0]) != temper_of(out[0].name):
			chosen = place
			break
	out.append(_choice(rows, chosen, situation))
	return out


static func _choice(rows: Array, place: int, situation: String) -> Dictionary:
	return {"name": String(rows[place - 1][0]), "place": place, "situation": situation}


# --- Tempo --------------------------------------------------------------------


func current() -> Dictionary:
	return interviews[index]


func on_last() -> bool:
	return index >= interviews.size() - 1


## O piloto atual já disse tudo.
func answered() -> bool:
	return time >= _answered_at()


## Todos falaram e a cena espera o jogador.
func finished() -> bool:
	return interviews.is_empty() or (on_last() and answered())


## Passa à entrevista seguinte; na última, completa a resposta.
func skip() -> void:
	if finished():
		return
	if on_last():
		time = _answered_at()
	else:
		_next()


func tick(delta: float) -> void:
	if interviews.is_empty():
		return
	var before := time
	time += delta
	_plaza.time += delta
	if _sounds:
		if before <= 0.0:
			Audio.play("whoosh", 0.9, -6.0)
		for at in FLASHES:
			if before < at and time >= at:
				Audio.play("lamp", 1.8, -14.0)
	if not on_last() and time >= _answered_at() + READ:
		_next()


func _next() -> void:
	index += 1
	time = 0.0


func _answered_at() -> float:
	return ANSWER_AT + Lang.t(current().answer).length() / LETTERS


func _talking() -> bool:
	return time >= ANSWER_AT and not answered()


## Letras da resposta já ditas.
func _spoken() -> int:
	return maxi(0, int((time - ANSWER_AT) * LETTERS)) if not answered() else 9999


# --- Desenho ------------------------------------------------------------------


func draw_backdrop(ci: CanvasItem, full: Vector2) -> void:
	_plaza.draw_backdrop(ci, full)


func draw(ci: CanvasItem, size: Vector2) -> void:
	if interviews.is_empty():
		return
	# Em telas largas, o painel e o texto se afastam por igual das bordas.
	var left := floorf((size.x - Display.BASE.x) / 2.0)
	var shift := Vector2(left, 0)
	_draw_car(ci, Vector2(left + 234, CAR_Y))
	_draw_wall(ci, Rect2(WALL.position + shift, WALL.size))
	_draw_pilot(ci, left + PILOT_X)
	_draw_live(ci, left)
	if time >= ASK_AT:
		_draw_question(ci, left + TEXT_X)
	if time >= ANSWER_AT:
		_draw_answer(ci, left + TEXT_X)
	_draw_caption(ci, left)
	if answered() and fmod(time, 1.0) < 0.65:
		UiKit.hint(ci, Vector2(size.x / 2, size.y - 3), "START / ENTER: continuar")


## Painel de imprensa: quadros nas cores do estado e brancos, com a sigla.
func _draw_wall(ci: CanvasItem, rect: Rect2) -> void:
	for x: float in [rect.position.x + 6, rect.end.x - 10]:
		ci.draw_rect(Rect2(x, rect.end.y, 4, 12), UiKit.INK)
	ci.draw_rect(rect.grow(2), UiKit.INK)
	ci.draw_rect(rect, Color("dfe5ec"))
	var cell := Vector2(rect.size.x / 4.0, 32)
	for row in 5:
		for col in 4:
			var at := rect.position + Vector2(col, row) * cell
			if (row + col) % 2 == 0:
				var color := _flag[(row + floori(col / 2.0)) % 3]
				ci.draw_rect(Rect2(at, cell), color.lerp(Color("dfe5ec"), 0.25))
			else:
				var base := at + Vector2(cell.x / 2.0, 21)
				UiKit.label(ci, base, _state.to_upper(), 16, WALL_INK, 0)
	ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 2)), Color.WHITE)
	# Sombra do piloto no painel.
	var shade := Color(UiKit.INK, 0.22)
	ci.draw_colored_polygon(
		Showroom.ellipse(rect.position + Vector2(78, 54), Vector2(27, 30)), shade
	)
	ci.draw_rect(Rect2(rect.position + Vector2(38, 84), Vector2(84, 76)), shade)


func _draw_car(ci: CanvasItem, at: Vector2) -> void:
	var meta: Dictionary = PodiumCutscene.podium_meta().car
	var extent := Vector2(meta.frame[0], meta.frame[1])
	var anchor := Vector2(meta.anchor[0], meta.anchor[1])
	var src := Rect2(Vector2(PodiumCutscene.CAR_YAW[1], current().model) * extent, extent)
	ci.draw_rect(Rect2(at.x - 42, at.y - 2, 84, 6), Color(0, 0, 0, 0.35))
	ci.draw_texture_rect_region(
		UiKit.texture(PodiumCutscene.CARS_PATH), Rect2((at - anchor).floor(), extent), src, _tag()
	)


func _tag() -> Color:
	return Color(current().color, CarSprite.CAR_ALPHA)


func _draw_pilot(ci: CanvasItem, x: float) -> void:
	var who := current()
	var friendly: bool = who.temper == FRIENDLY
	# O gesto vem no meio da resposta.
	var gesture := time >= ANSWER_AT + 0.7
	var pose := (1 if gesture else 0) if friendly else (3 if gesture else 2)
	var breath := 1.0 if fmod(time, 2.4) < 1.2 else 0.0
	var body_at := Vector2(x - BODY.x / 2.0, BODY_Y + breath).floor()
	var body := Rect2(Vector2(pose * BODY.x, 0), BODY)
	ci.draw_texture_rect_region(UiKit.texture(BODIES_PATH), Rect2(body_at, BODY), body, _tag())
	if int(who.place) <= 3:
		_draw_medal(ci, body_at + Vector2(BODY.x / 2.0, 10), int(who.place) - 1)
	var frame := 1 if fmod(time, 2.9) > 2.75 else 0
	var nod := 0.0
	if _talking():
		var beat := int(time * 9.0)
		frame = [2, 3, 2, 0, 3][beat % 5]
		nod = 1.0 if beat % 4 == 0 else 0.0
	var mood := MOODS.find("%s_%s" % [who.temper, "won" if who.situation in WINNING else "lost"])
	var skin := absi(hash(who.name)) % SKINS
	var head := Rect2(Vector2(mood * 4 + frame, skin) * HEAD, HEAD)
	var head_at := Vector2(x - HEAD.x / 2.0, HEAD_Y + breath + nod).floor()
	ci.draw_texture_rect_region(UiKit.texture(HEADS_PATH), Rect2(head_at, HEAD), head, _tag())
	# O microfone entra pela esquerda: o braço do gesto é o outro.
	var mic := UiKit.texture(MIC_PATH)
	var reach := clampf((time - 0.2) / 0.3, 0.0, 1.0)
	var mic_at := Vector2(x - 57, 108 + roundf((1.0 - reach) * 70.0) + breath)
	var extent := mic.get_size()
	ci.draw_texture_rect(mic, Rect2(mic_at, Vector2(-extent.x, extent.y)), false)


## Medalha de quem ficou entre os três primeiros, no peito.
func _draw_medal(ci: CanvasItem, at: Vector2, place: int) -> void:
	for k in 14:
		var reach := 11.0 - k * 0.7
		for side: float in [-1.0, 1.0]:
			ci.draw_rect(
				Rect2((at + Vector2(side * reach - 1, k)).floor(), Vector2(3, 1)), _flag[0]
			)
	var center := (at + Vector2(0, 19)).floor()
	ci.draw_circle(center, 7.0, UiKit.INK)
	ci.draw_circle(center, 6.0, PodiumCutscene.MEDALS[place].darkened(0.25))
	ci.draw_circle(center, 4.0, PodiumCutscene.MEDALS[place])
	ci.draw_rect(Rect2(center - Vector2(2, 3), Vector2(2, 2)), Color.WHITE)


func _draw_live(ci: CanvasItem, left: float) -> void:
	var w := UiKit.text_width("AO VIVO", 8) + 24.0
	var rect := Rect2(left + 8, 8, w, 14)
	UiKit.board(ci, rect, UiKit.Sign.RED, true)
	if fmod(_plaza.time, 1.2) < 0.8:
		ci.draw_circle(rect.position + Vector2(9, 7), 2.5, UiKit.ICE)
	UiKit.label(ci, rect.position + Vector2(16, 11), "AO VIVO", 8, UiKit.ICE)


## Largura do texto da pergunta e da resposta.
static func text_room() -> float:
	return Display.BASE.x - TEXT_X - 8.0 - 16.0


func _draw_question(ci: CanvasItem, x: float) -> void:
	var lines := PixelFont.wrap(Lang.t(current().question), text_room())
	var rect := Rect2(x, 13, text_room() + 16, lines.size() * LINE + 11)
	UiKit.panel(ci, rect, "PERGUNTA", UiKit.Sign.BLUE)
	for i in lines.size():
		UiKit.label(ci, Vector2(x + 8, 30 + i * LINE), lines[i], 8, UiKit.ICE)


## Balão com a ponta para o piloto; as letras aparecem conforme ele fala.
func _draw_answer(ci: CanvasItem, x: float) -> void:
	var lines := PixelFont.wrap(Lang.t(current().answer), text_room())
	var rect := Rect2(x, 62, text_room() + 16, lines.size() * LINE + 8)
	for grow: float in [1.0, 0.0]:
		var paint := UiKit.INK if grow > 0.0 else UiKit.ICE
		ci.draw_rect(rect.grow_individual(grow - 1, grow, grow - 1, grow), paint)
		ci.draw_rect(rect.grow_individual(grow, grow - 1, grow, grow - 1), paint)
		for i in 9:
			var line := Rect2(x - 9 + i, 80 - i * 0.5, 1, 1 + i)
			ci.draw_rect(line.grow_individual(grow, grow, 0, grow), paint)
	var left := _spoken()
	for i in lines.size():
		UiKit.label(ci, Vector2(x + 8, 74 + i * LINE), lines[i].left(left), 8, UiKit.INK)
		left = maxi(0, left - lines[i].length() - 1)


## Legenda de TV: nome, cidade e lugar no estadual.
func _draw_caption(ci: CanvasItem, left: float) -> void:
	var who := current()
	var rect := Rect2(left + 8, CAPTION_Y, 304, 29)
	UiKit.board(ci, rect)
	UiKit.label(ci, rect.position + Vector2(12, 14), who.name, 16, UiKit.ICE)
	UiKit.label(
		ci, rect.position + Vector2(12, 25), "%s (%s)" % [who.city, who.state], 8, UiKit.MIST
	)
	var place := Lang.t("%s, %s lugar") % [_state.to_upper(), Lang.ordinal(who.place)]
	UiKit.label(ci, Vector2(rect.end.x - 10, rect.position.y + 25), place, 8, UiKit.YELLOW, 1)


func draw_front(ci: CanvasItem, full: Vector2) -> void:
	for at in FLASHES:
		var age := time - at
		if age >= 0.0 and age < 0.12:
			ci.draw_rect(Rect2(Vector2.ZERO, full), Color(1, 1, 1, 0.3 * (1.0 - age / 0.12)))
	# Metade final da faixa: a tela abre a partir das cores do estado.
	PodiumCutscene.draw_wipe(ci, full, _flag, 0.5 + time / WIPE * 0.5)
