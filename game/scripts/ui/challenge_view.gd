class_name ChallengeView
extends RefCounted
## Telas do desafio de um rival ([Challenge]): o convite, com o carro dele, a
## corrida e o que está em jogo, e o resultado.

const OPTIONS: Array[String] = ["ACEITAR", "OFICINA", "RECUSAR"]
const ACCEPT := 0
const GARAGE := 1
const DECLINE := 2

const BOARD := Vector2(156, 100)
const TOP := 34.0
const MAP_H := 42.0
const BUTTON_H := 20.0
const BUTTONS_Y := 188.0
const CAR_Y := 142.0
const SIGN := Vector2(252, 76)  ## Placa do resultado.


## O convite. [param path] é o traçado da pista. Devolve as áreas clicáveis, na
## ordem de [constant OPTIONS].
static func draw(
	ci: CanvasItem, size: Vector2, path: PackedVector2Array, time: float, selected: int
) -> Array[Rect2]:
	var career := Session.career
	var region := Session.current_region()
	var race := Session.current_race()
	UiKit.plate(ci, Vector2(size.x / 2, 16), "DESAFIO DO RIVAL", 16, UiKit.Sign.RED)
	var box := Rect2(Vector2(size.x - BOARD.x - 9, TOP), BOARD)
	_draw_rival(ci, career, (box.position.x - 4) / 2.0)
	UiKit.board(ci, box)
	HighwayShield.draw(ci, box.position + Vector2(27, 25), String(region.id))
	var x := box.position.x + 53
	var state := Championship.label_of(region)
	# O nome comprido perde a sigla ou dá lugar a ela.
	for short: String in [region.name, String(region.id).to_upper()]:
		if UiKit.text_width(state, 8) > box.end.x - x - 6:
			state = short
	UiKit.label(ci, Vector2(x, TOP + 20), String(race.name), 8, UiKit.YELLOW)
	UiKit.label(ci, Vector2(x, TOP + 32), state, 8, UiKit.MIST)
	ci.draw_rect(Rect2(box.position + Vector2(9, 48), Vector2(BOARD.x - 18, 1)), UiKit.ICE)
	var km := int(race.length) * Track.SEGMENT_LENGTH / 100000.0
	var prize := Challenge.stake(Session.championship)
	var cost := Challenge.loss(career, Session.championship)
	var weather := Session.current_weather()
	var rows := [
		["VOLTAS", "%d × %s km" % [int(race.laps), Lang.decimal(km)], UiKit.ICE],
		# O nome de um clima combinado não cabe ao lado do rótulo.
		[
			"CLIMA" if Weather.parts(weather).size() == 1 else "",
			Weather.display_name(weather),
			UiKit.ICE
		],
		["SE VENCER", "+" + CarPicker.money(prize), UiKit.YELLOW],
		["SE PERDER", CarPicker.money(-cost), UiKit.ICE],
	]
	for i in rows.size():
		var y := TOP + 61 + i * 11
		UiKit.label(ci, Vector2(box.position.x + 10, y), rows[i][0], 8, UiKit.MIST)
		UiKit.label(ci, Vector2(box.end.x - 10, y), rows[i][1], 8, rows[i][2], 1)
	var map := Rect2(box.position.x, box.end.y + 7, BOARD.x, MAP_H)
	UiKit.board(ci, map, UiKit.Sign.ASPHALT)
	TrackMap.draw(ci, map.grow(-6), path, time)
	var rects: Array[Rect2] = []
	var step := (size.x - 18.0 + 8.0) / OPTIONS.size()
	for i in OPTIONS.size():
		var rect := Rect2(9 + i * step, BUTTONS_Y, step - 8, BUTTON_H)
		rects.append(rect)
		UiKit.bar(ci, rect, OPTIONS[i], i == selected)
	var hint := Lang.t("Saldo: %s") % CarPicker.money(career.money)
	hint += "   " + Lang.t("DANO %d%%") % roundi(career.damage * 100)
	UiKit.hint(ci, Vector2(size.x / 2, size.y - 5), hint)
	return rects


## O desafiante na coluna da esquerda, centrado em [param middle].
static func _draw_rival(ci: CanvasItem, career: CareerState, middle: float) -> void:
	var rival := String(career.challenge.rival)
	var pilot := Rivals.find(rival)
	var pilot_x := _draw_pair(ci, middle, CAR_Y, rival)
	var text := Challenge.line(career.challenge, "offer")
	Showroom.speech(ci, Vector2(middle, 56), text, pilot_x - 2.0, UiKit.INK, true)
	UiKit.plate(ci, Vector2(middle, CAR_Y + 14), rival, 8)
	var home := "%s (%s)" % [pilot.city, String(pilot.state).to_upper()]
	UiKit.hint(ci, Vector2(middle, CAR_Y + 32), home)


## O desafiante ao lado do carro dele. Devolve o centro do piloto.
static func _draw_pair(ci: CanvasItem, x: float, y: float, rival: String) -> float:
	var pilot := Rivals.find(rival)
	var face := Avatars.of(Session.career, Session.championship, rival)
	# A mesma cor da pista, que nunca se confunde com a do jogador.
	var color := Rivals.colors([pilot], [Dealer.car_color(Session.career)])[0]
	var model := CarSprite.model_index(String(pilot.model))
	return PilotSprite.beside_car(ci, x, y, 1.0, color, model, face)


## [param r] é o resultado de [method Challenge.settle].
static func draw_result(ci: CanvasItem, size: Vector2, r: Dictionary) -> void:
	var rival := String(r.challenge.rival)
	var won := int(r.place) == 1
	var book := Challenge.book()
	var index := book.index_of(String(r.challenge.state))
	var region := book.region(index)
	var cx := size.x / 2
	var top := Rect2(Vector2(cx - SIGN.x / 2.0, 14), SIGN)
	UiKit.board(ci, top)
	HighwayShield.draw(ci, top.position + Vector2(28, 25), String(region.id))
	var city := String(book.race(index, 0).name).to_upper()
	UiKit.label(ci, top.position + Vector2(56, 20), city, 16, UiKit.ICE)
	UiKit.label(ci, top.position + Vector2(56, 34), Championship.label_of(region), 8, UiKit.MIST)
	ci.draw_rect(Rect2(top.position + Vector2(9, 48), Vector2(SIGN.x - 18, 1)), UiKit.ICE)
	var line := top.position.y + 65
	UiKit.label(ci, Vector2(top.position.x + 13, line), "PRÊMIO" if won else "PERDA", 16, UiKit.ICE)
	var prize := ("+" if won else "") + CarPicker.money(int(r.prize))
	UiKit.label(ci, Vector2(top.end.x - 13, line), prize, 16, UiKit.YELLOW, 1)
	var title := "VOCÊ VENCEU O DESAFIO" if won else "VOCÊ PERDEU O DESAFIO"
	var kind := UiKit.Sign.YELLOW if won else UiKit.Sign.RED
	UiKit.plate(ci, Vector2(cx, 105), title, 16, kind)
	var balance := Lang.t("Saldo: %s") % CarPicker.money(Session.career.money)
	if int(r.bonus) > 0:
		var values := [CarPicker.money(int(r.bonus)), balance]
		balance = Lang.t("Moedas da pista: +%s   %s") % values
	UiKit.plate(ci, Vector2(cx, 126), balance, 8, UiKit.Sign.BLUE)
	var car_x := roundf(size.x * 0.24)
	if int(r.fine) > 0:
		# À direita do piloto, que chega a esta altura; sem lugar, vai o texto curto.
		var left := car_x + PilotSprite.PILOT_SHIFT + 16
		var paid := CarPicker.money(-int(r.fine))
		var fine := Lang.t("Multa por atropelamento: %s") % paid
		if left + UiKit.text_width(fine, 8) + 16 > size.x - 4:
			fine = Lang.t("Multa: %s") % paid
		var fine_x := maxf(cx, left + UiKit.text_width(fine, 8) / 2.0 + 8)
		UiKit.plate(ci, Vector2(fine_x, 143), fine, 8, UiKit.Sign.RED)
	_draw_pair(ci, car_x, 204, rival)
	var text := Challenge.line(r.challenge, "lost" if won else "won")
	var half := UiKit.text_width(text, 8) / 2.0 + 8
	var speech := Vector2(size.x * 0.66, 166)
	speech.x = minf(speech.x, size.x - half - 4)
	Showroom.speech(ci, speech, text, car_x + 50, UiKit.INK, true)
	UiKit.plate(ci, Vector2(speech.x, 188), rival, 8)
	UiKit.hint(ci, Vector2(cx, size.y - 5), "START / ENTER: continuar")
