class_name StandingsView
extends RefCounted
## Classificação do estado depois de cada corrida: os dez primeiros e o
## jogador, numa placa de estrada. Cada piloto leva a sigla do seu
## estado, em amarelo nos da casa.

const ROWS := 10
const BOARD := Vector2(280, 192)


static func draw(
	ci: CanvasItem, size: Vector2, career: CareerState, championship: Championship
) -> void:
	var region := championship.region(career.region_index)
	var box := Rect2(Vector2(size.x / 2 - BOARD.x / 2, 8), BOARD)
	UiKit.board(ci, box)
	HighwayShield.draw(ci, box.position + Vector2(27, 25), String(region.id))
	UiKit.label(ci, box.position + Vector2(54, 21), "CLASSIFICAÇÃO", 16, UiKit.ICE)
	var races := championship.races_per_region()
	var done := [Championship.label_of(region), career.race_index, races]
	var after := Lang.t("%s, corrida %d de %d") % done
	UiKit.label(ci, box.position + Vector2(54, 36), after, 8, UiKit.MIST)
	ci.draw_rect(Rect2(box.position + Vector2(9, 49), Vector2(box.size.x - 18, 1)), UiKit.ICE)
	var rows := career.region_standings()
	var top := championship.qualify_position()
	var place := career.player_region_place()
	var y := 69.0
	for i in mini(ROWS, rows.size()):
		_row(ci, box, y, i + 1, rows[i], top, career, region.id)
		y += 12
	if place > ROWS:
		_row(ci, box, y, place, rows[place - 1], top, career, region.id)
	UiKit.hint(ci, Vector2(size.x / 2, size.y - 6), "START / ENTER: continuar")


## Uma linha: a do jogador numa faixa amarela, e um tracejado embaixo do
## último que se classifica.
static func _row(
	ci: CanvasItem,
	box: Rect2,
	y: float,
	place: int,
	row: Array,
	top: int,
	career: CareerState,
	state: String
) -> void:
	var left := box.position.x
	var color := UiKit.ICE if place <= top else UiKit.MIST
	if row[0] == career.player_name:
		color = UiKit.INK
		UiKit.row_band(ci, Rect2(left + 16, y - 9, box.size.x - 32, 11))
	if place == top:
		for i in int((box.size.x - 40) / 12.0):
			ci.draw_rect(Rect2(left + 20 + i * 12, y + 2, 7, 1), UiKit.YELLOW)
	UiKit.label(ci, Vector2(left + 42, y), Lang.ordinal(place), 8, color, 1)
	UiKit.label(ci, Vector2(left + 54, y), PlayerName.of(career, row[0]), 8, color)
	var local := Rivals.is_local(state, row[0])
	var tag := state if local else Rivals.home_of(row[0])
	var tag_color := UiKit.YELLOW if local else UiKit.MIST
	UiKit.label(ci, Vector2(left + 190, y), tag.to_upper(), 8, tag_color, 0)
	UiKit.label(ci, Vector2(box.end.x - 26, y), "%d pts" % int(row[1]), 8, color, 1)
