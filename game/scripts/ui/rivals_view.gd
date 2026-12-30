class_name RivalsView
extends RefCounted
## Tela dos adversários do estado, em duas páginas. Na primeira, os seis pilotos
## da casa com carro, cidade, estilo e a condição em que são mais fortes, que ganha
## uma faixa amarela quando a próxima corrida a tem. Na segunda, os que vêm de
## fora. Nas duas, um tracinho por peça que o piloto já comprou ([RivalGarage]).

enum Page { HOME, GUESTS }

const COLUMNS := 2
const TOP := 36.0
const CARD_H := 52.0
const GAP := Vector2(8, 8)
const SIDE := 6.0
const CAR_SCALE := 0.5  ## Metade exata: outra escala mistura as cores-marcador
const CAR_X := 28.0  ## Centro do carro no cartão.
const TEXT_X := 58.0
const TABLE_W := 300.0
const TABLE_ROW := 12.0


static func draw(
	ci: CanvasItem,
	size: Vector2,
	career: CareerState,
	championship: Championship,
	conditions: Array,
	page := Page.HOME
) -> void:
	var region := championship.region(career.region_index)
	var state := Championship.label_of(region).to_upper()
	var title := Lang.t("ADVERSÁRIOS") + " - " + state
	if page == Page.GUESTS:
		title = Lang.t("RIVAIS DE FORA")
	elif UiKit.text_width(title, 16) > size.x - 32:
		title = Lang.t("RIVAIS") + " - " + state
	UiKit.plate(ci, Vector2(size.x / 2, 16), title, 16)
	var grid := RivalGarage.grid(career, championship)
	# A mesma cor da pista, onde ninguém se confunde com o jogador.
	var colors := Rivals.colors(grid, [Dealer.car_color(career)])
	if page == Page.GUESTS:
		_draw_guests(ci, size, grid, colors, region.id)
		return
	var home := Rivals.locals(region.id)
	var slots: Array = Rivals.states().slots
	var card_w := floorf((size.x - SIDE * 2 - GAP.x) / COLUMNS)
	for i in home.size():
		var cell := Vector2(i % COLUMNS, i / COLUMNS)
		var at := Vector2(SIDE, TOP) + cell * (Vector2(card_w, CARD_H) + GAP)
		var rect := Rect2(at, Vector2(card_w, CARD_H))
		var seat := int(slots[i])
		_card(ci, rect, home[i], colors[seat], home[i].strong in conditions)
		_parts(ci, at + Vector2(6, CARD_H - 8), grid[seat].upgrades, 2)
	var hint := "Em amarelo: forte na próxima corrida   START: continuar"
	UiKit.hint(ci, Vector2(size.x / 2, size.y - 6), hint)


## Quem vem de fora, do mais forte ao mais fraco: cor do carro, nome, sigla do estado e
## peças.
static func _draw_guests(
	ci: CanvasItem, size: Vector2, grid: Array, colors: Array[Color], state: String
) -> void:
	var box := Rect2(roundf((size.x - TABLE_W) / 2.0), 31, TABLE_W, 176)
	UiKit.board(ci, box)
	var y := box.position.y + 12
	var x := box.position.x
	UiKit.label(ci, Vector2(x + 32, y), "PILOTO", 8, UiKit.MIST)
	UiKit.label(ci, Vector2(x + 182, y), "PEÇAS", 8, UiKit.MIST)
	for i in grid.size():
		if Rivals.is_local(state, grid[i].name):
			continue
		y += TABLE_ROW
		ci.draw_rect(Rect2(x + 14, y - 7, 11, 7), UiKit.INK)
		ci.draw_rect(Rect2(x + 15, y - 6, 9, 5), colors[i])
		UiKit.label(ci, Vector2(x + 32, y), grid[i].name, 8, UiKit.ICE)
		var home := Rivals.home_of(grid[i].name).to_upper()
		UiKit.label(ci, Vector2(x + 164, y), home, 8, UiKit.MIST, 0)
		_parts(ci, Vector2(x + 182, y - 5), grid[i].upgrades, 5)
	UiKit.hint(ci, Vector2(size.x / 2, size.y - 6), "START: continuar")


## Um traço de [param width] pixels por peça da oficina, aceso nas compradas.
static func _parts(ci: CanvasItem, at: Vector2, levels: Dictionary, width: int) -> void:
	var owned: int = levels.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	for i in RivalGarage.catalog().full_level():
		var color := UiKit.YELLOW if i < owned else UiKit.GREEN_DARK
		ci.draw_rect(Rect2(at + Vector2(i * (width + 1), 0), Vector2(width, 3)), color)


static func _card(
	ci: CanvasItem, rect: Rect2, pilot: Dictionary, color: Color, ready: bool
) -> void:
	UiKit.board(ci, rect)
	CarSprite.draw(
		ci,
		rect.position.x + CAR_X,
		rect.position.y + 38,
		CAR_SCALE,
		color,
		0.0,
		false,
		-1.0,
		CarSprite.model_index(pilot.model)
	)
	var x := rect.position.x + TEXT_X
	var y := rect.position.y
	UiKit.label(ci, Vector2(x, y + 13), pilot.name, 8, UiKit.ICE)
	UiKit.label(ci, Vector2(x, y + 24), pilot.city, 8, UiKit.MIST)
	UiKit.label(ci, Vector2(x, y + 35), Rivals.style_name(pilot), 8, UiKit.ICE)
	var strong := "+ " + Rivals.strength_name(pilot)
	if ready:
		var band := Rect2(x - 3, y + 37, UiKit.text_width(strong, 8) + 6, 10)
		UiKit.row_band(ci, band)
	UiKit.label(ci, Vector2(x, y + 46), strong, 8, UiKit.INK if ready else UiKit.MIST)
