class_name RaceResultView
extends RefCounted
## Resultado mostrado sobre a pista quando o jogador termina: os dez
## primeiros e o jogador, numa placa de estrada. Na tela dividida a placa é
## baixa, só com o título e as linhas que couberem.

const ROWS := 10
const BOARD := Vector2(280, 194)  ## Com dez linhas.
const SUBTITLE_W := 206.0  ## Espaço para a cidade e o estado, ao lado do escudo.
const LOW_BOARD_W := 264.0
const LOW_VIEW := 200.0  ## Altura da visão abaixo da qual a placa é baixa.
const ROW := 12
const LOW_ROW := 10
const WAITING := "Aguardando o outro jogador..."


## Desenha na visão de [param size] pixels. [param info] descreve a corrida:
## `place` (cidade), `region` (estado) e `state` (id do estado); os dois
## últimos ficam vazios no circuito de teste. [param hint] é a instrução do rodapé.
static func draw(
	ci: CanvasItem, size: Vector2, race: Race, player: Racer, info: Dictionary, hint: String
) -> void:
	if size.y < LOW_VIEW:
		_draw_low(ci, size, race, player, hint)
		return
	var state := String(info.get("state", ""))
	var own := race.position_of(player)
	# Fora dos dez primeiros, o jogador ganha uma linha a mais.
	var rows := ROWS + int(own > ROWS)
	var extent := BOARD + Vector2(0, (rows - ROWS) * ROW)
	var box := Rect2(((size - extent) / 2.0).floor(), extent)
	UiKit.board(ci, box)
	var left := 20.0
	if not state.is_empty():
		HighwayShield.draw(ci, box.position + Vector2(27, 25), state)
		left = 54.0
	UiKit.label(ci, box.position + Vector2(left, 21), "RESULTADO", 16, UiKit.ICE)
	UiKit.label(ci, box.position + Vector2(left, 36), subtitle(info), 8, UiKit.MIST)
	if player.best_lap_time > 0.0:
		var best := RaceOverlay.format_time(player.best_lap_time)
		var right := Vector2(box.end.x - 20, box.position.y)
		UiKit.label(ci, right + Vector2(0, 13), "MELHOR VOLTA", 8, UiKit.MIST, 1)
		UiKit.label(ci, right + Vector2(0, 24), best, 8, UiKit.ICE, 1)
	ci.draw_rect(Rect2(box.position + Vector2(9, 48), Vector2(box.size.x - 18, 1)), UiKit.ICE)
	var y := box.position.y + 63
	for place in places(own, race.racers.size(), rows):
		_row(ci, box, y, place, race, player, state)
		y += ROW
	UiKit.label(ci, Vector2(box.get_center().x, box.end.y - 9), hint, 8, UiKit.YELLOW, 0)


## Cidade e estado da corrida.
static func subtitle(info: Dictionary) -> String:
	var place := String(info.get("place", ""))
	var region := String(info.get("region", ""))
	return place if region.is_empty() else "%s, %s" % [place, region]


static func _draw_low(
	ci: CanvasItem, size: Vector2, race: Race, player: Racer, hint: String
) -> void:
	var rows := clampi(int((size.y - 42.0) / LOW_ROW), 1, ROWS)
	var extent := Vector2(LOW_BOARD_W, 34.0 + rows * LOW_ROW)
	var box := Rect2(((size - extent) / 2.0).floor(), extent)
	UiKit.board(ci, box)
	var left := box.position + Vector2(16, 12)
	UiKit.label(ci, left, "RESULTADO", 8, UiKit.ICE)
	if player.best_lap_time > 0.0:
		var best := Lang.t("MELHOR VOLTA") + " " + RaceOverlay.format_time(player.best_lap_time)
		UiKit.label(ci, Vector2(box.end.x - 20, left.y), best, 8, UiKit.MIST, 1)
	ci.draw_rect(Rect2(box.position + Vector2(9, 16), Vector2(box.size.x - 18, 1)), UiKit.ICE)
	var y := box.position.y + 27
	for place in places(race.position_of(player), race.racers.size(), rows):
		_row(ci, box, y, place, race, player, "")
		y += LOW_ROW
	UiKit.label(ci, Vector2(box.get_center().x, box.end.y - 6), hint, 8, UiKit.YELLOW, 0)


## Posições mostradas em até [param rows] linhas: as primeiras e, se o jogador
## ([param own]) ficou para trás delas, a dele na última.
static func places(own: int, total: int, rows: int) -> Array[int]:
	var result: Array[int] = []
	for i in mini(rows, total):
		result.append(i + 1)
	if own > result.size():
		result[-1] = own
	return result


## Uma linha: posição, nome, sigla do estado do piloto e tempo. A do jogador
## fica numa faixa amarela; a do outro jogador, em letras amarelas.
static func _row(
	ci: CanvasItem, box: Rect2, y: float, place: int, race: Race, player: Racer, state: String
) -> void:
	var racer := race.standings()[place - 1]
	var left := box.position.x
	var color := UiKit.ICE
	if racer == player:
		color = UiKit.INK
		UiKit.row_band(ci, Rect2(left + 12, y - 9, box.size.x - 24, 11))
	elif racer.is_player:
		color = UiKit.YELLOW
	UiKit.label(ci, Vector2(left + 38, y), RaceOverlay.ordinal(place), 8, color, 1)
	var name := racer.name if racer.title.is_empty() else racer.title
	UiKit.label(ci, Vector2(left + 50, y), name, 8, color)
	var local := not state.is_empty() and Rivals.is_local(state, racer.name)
	var tag := state if local else Rivals.home_of(racer.name)
	var tag_color := UiKit.YELLOW if local else UiKit.MIST
	UiKit.label(ci, Vector2(left + 178, y), tag.to_upper(), 8, tag_color, 0)
	if racer.finished:
		var time := RaceOverlay.format_time(racer.finish_time)
		UiKit.label(ci, Vector2(box.end.x - 20, y), time, 8, color, 1)
	else:
		UiKit.label(ci, Vector2(box.end.x - 20, y), "na pista", 8, UiKit.MIST, 1)
