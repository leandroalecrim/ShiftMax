class_name StageResultView
extends RefCounted
## Resultado de uma corrida do campeonato: lugar, pontos, prêmio, moedas, multa e
## se a posição no estado classifica.

const SIGN := Vector2(252, 76)


## [param r] é o resultado de [method CareerState.apply_race_result].
static func draw(
	ci: CanvasItem, size: Vector2, r: Dictionary, c: CareerState, champ: Championship
) -> void:
	var race := champ.race(c.region_index, c.race_index - 1)
	var place := int(r.get("place", 0))
	var points := int(r.get("points", 0))
	var cx := size.x / 2
	var region := champ.region(c.region_index)
	var top := Rect2(Vector2(cx - SIGN.x / 2.0, 36), SIGN)
	for x: float in [top.position.x + 24, top.end.x - 32]:
		MenuBackdrop.post(ci, x, top.end.y - 6, 190, 8)
	UiKit.board(ci, top)
	HighwayShield.draw(ci, top.position + Vector2(28, 25), String(region.id))
	UiKit.label(ci, top.position + Vector2(56, 20), String(race.name).to_upper(), 16, UiKit.ICE)
	UiKit.label(ci, top.position + Vector2(56, 34), Championship.label_of(region), 8, UiKit.MIST)
	ci.draw_rect(Rect2(top.position + Vector2(9, 48), Vector2(top.size.x - 18, 1)), UiKit.ICE)
	var line := top.position.y + 65
	var pos_text := RaceOverlay.ordinal(place) if place > 0 else "-"
	var pts := Lang.t("%d PONTO") % points if points == 1 else Lang.t("%d PONTOS") % points
	UiKit.label(ci, Vector2(top.position.x + 13, line), pos_text, 16, UiKit.YELLOW)
	UiKit.label(ci, Vector2(cx, line), pts, 16, UiKit.ICE, 0)
	var prize := CarPicker.money(int(r.get("prize", 0)))
	UiKit.label(ci, Vector2(top.end.x - 13, line), prize, 16, UiKit.ICE, 1)

	var qualified := c.is_qualified(champ)
	var kind := UiKit.Sign.YELLOW if qualified else UiKit.Sign.RED
	UiKit.plate(ci, Vector2(cx, 132), status(c, champ), 16, kind)
	var bonus := int(r.get("bonus", 0))
	var balance := Lang.t("Saldo: %s") % CarPicker.money(c.money)
	if bonus > 0:
		balance = Lang.t("Moedas da pista: +%s   %s") % [CarPicker.money(bonus), balance]
	UiKit.plate(ci, Vector2(cx, 157), balance, 8, UiKit.Sign.BLUE)
	var fine := int(r.get("fine", 0))
	if fine > 0:
		var text := Lang.t("Multa por atropelamento: %s") % CarPicker.money(-fine)
		UiKit.plate(ci, Vector2(cx, 179), text, 8, UiKit.Sign.RED)
	UiKit.hint(ci, Vector2(cx, size.y - 6), "START / ENTER: continuar")


## Frase da faixa de baixo: na última corrida da região diz se classificou;
## antes disso, se a posição atual na região já classificaria.
static func status(c: CareerState, champ: Championship) -> String:
	var qualified := c.is_qualified(champ)
	if c.is_region_complete(champ):
		return "VOCÊ SE CLASSIFICOU" if qualified else "NÃO SE CLASSIFICOU"
	return "VOCÊ ESTÁ CLASSIFICADO" if qualified else "FORA DA CLASSIFICAÇÃO"
