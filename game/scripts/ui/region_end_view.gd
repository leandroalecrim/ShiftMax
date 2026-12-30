class_name RegionEndView
extends RefCounted
## Fim de um estado: a placa com o lugar do jogador e o que vem depois, sobre o
## mapa do Brasil. [code]result[/code] traz {name, place, qualified, replayed}:
## `name` é o estado que terminou e `replayed`, o id dele se era uma repetição.

const MAP_FADE := 0.6  ## Segundos para o mapa clarear na entrada.


static func draw(ci: CanvasItem, size: Vector2, result: Dictionary) -> void:
	var qualified: bool = result.qualified
	var lines := _lines(result)
	var cx := size.x / 2
	var box := Rect2(cx - 120, 24, 240, 26 + lines.size() * 13)
	UiKit.board(ci, box, UiKit.Sign.GREEN if qualified else UiKit.Sign.ASPHALT)
	var title := "CLASSIFICADO!" if qualified else "NÃO CLASSIFICOU"
	var kind := UiKit.Sign.YELLOW if qualified else UiKit.Sign.RED
	UiKit.plate(ci, Vector2(cx, 26), title, 16, kind)
	for i in lines.size():
		var color := UiKit.ICE if i == 0 else UiKit.MIST
		if qualified and i == 1:
			color = UiKit.YELLOW
		UiKit.label(ci, Vector2(cx, 52 + i * 13), lines[i], 8, color, 0)
	UiKit.hint(ci, Vector2(cx, size.y - 6), "START / ENTER: continuar")


static func _lines(result: Dictionary) -> Array[String]:
	var c := Session.career
	var top := Session.championship.qualify_position()
	var place := Lang.ordinal(result.place)
	var lines: Array[String] = [Lang.t("%s lugar - %s") % [place, result.name]]
	if not result.replayed.is_empty():
		if not result.qualified:
			lines.append(Lang.t("Precisa ficar entre os %d primeiros.") % top)
		lines.append("Dinheiro e upgrades mantidos.")
	elif not result.qualified:
		lines.append(Lang.t("Precisa ficar entre os %d primeiros.") % top)
		lines.append("Voltando ao início do estado, com o")
		lines.append("dinheiro e os upgrades de antes.")
	elif not c.champion:
		var next := Championship.label_of(Session.championship.region(c.region_index))
		lines.append(Lang.t("Próximo estado: %s") % next)
		lines.append("Checkpoint salvo.")
	return lines


## Mapa do Brasil com a câmera no estado disputado. Ele e os anteriores ficam
## dourados se o jogador se classificou. [param time] conta desde a entrada.
static func draw_backdrop(ci: CanvasItem, full: Vector2, result: Dictionary, time: float) -> void:
	var c := Session.career
	var here := Session.championship.stage_of(c)
	if result.qualified and not c.champion:
		here -= 1
	var done := c.route.slice(0, here + (1 if result.qualified else 0))
	var id := c.route[here]
	if not result.replayed.is_empty():
		done = Replay.states(c, Session.championship)
		id = result.replayed
	BrazilMap.draw(ci, full, BrazilMap.center(id), done, id, time)
	var dark := 1.0 - clampf(time / MAP_FADE, 0.0, 1.0)
	if dark > 0.0:
		ci.draw_rect(Rect2(Vector2.ZERO, full), Color(UiKit.INK, dark))
