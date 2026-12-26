class_name StandingsView
extends RefCounted
## Classificação do estado depois de cada corrida: os dez primeiros e o
## jogador. Os pilotos da casa levam a sigla do estado.

const TEXT := UiKit.ICE
const DIM := Color(1, 1, 1, 0.55)
const ACCENT := Color("ff8052")
const ROWS := 10


static func draw(
	ci: CanvasItem, size: Vector2, career: CareerState, championship: Championship
) -> void:
	UiKit.panel(ci, Rect2(22, 12, size.x - 44, size.y - 36))
	var region := championship.region(career.region_index)
	var title := "CLASSIFICAÇÃO - %s" % String(region.name).to_upper()
	_text(ci, Vector2(size.x / 2, 20), title, 10, ACCENT, 0)
	var after := "Após a corrida %d de %d" % [career.race_index, championship.races_per_region()]
	_text(ci, Vector2(size.x / 2, 32), after, 8, DIM, 0)
	var rows := career.region_standings()
	var top := championship.qualify_position()
	var place := career.player_region_place()
	var y := 50.0
	for i in mini(ROWS, rows.size()):
		_row(ci, size, y, i + 1, rows[i], top, career, region.id)
		y += 12
	if place > ROWS:
		_row(ci, size, y, place, rows[place - 1], top, career, region.id)
	_text(ci, Vector2(size.x / 2, size.y - 10), "START / ENTER: continuar", 8, ACCENT, 0)


static func _row(
	ci: CanvasItem,
	size: Vector2,
	y: float,
	place: int,
	row: Array,
	top: int,
	career: CareerState,
	state: String
) -> void:
	var color := DIM
	if row[0] == career.player_name:
		color = ACCENT
	elif place <= top:
		color = TEXT
	if place == top:
		ci.draw_line(Vector2(60, y + 3), Vector2(size.x - 60, y + 3), Color(1, 1, 1, 0.25))
	_text(ci, Vector2(70, y), "%2d. %s" % [place, row[0]], 9, color)
	if Rivals.is_local(state, row[0]):
		_text(ci, Vector2(size.x - 104, y), state.to_upper(), 9, UiKit.GOOD, 0)
	_text(ci, Vector2(size.x - 90, y), "%d pts" % int(row[1]), 9, color)


static func _text(
	ci: CanvasItem, pos: Vector2, text: String, font_size: int, color: Color, align := -1
) -> void:
	PixelFont.draw_outlined(ci, pos, text, font_size, color, align)
