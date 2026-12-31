class_name RivalsView
extends RefCounted
## Tela dos adversários do estado, em duas páginas. Na primeira, os seis pilotos
## da casa com rosto ([Avatars]), carro, cidade, estilo e a condição em que são mais
## fortes, que ganha uma faixa amarela quando a próxima corrida a tem. Na segunda, os
## que vêm de fora, em duas colunas. Nas duas, um tracinho por peça que o piloto já
## comprou ([RivalGarage]).

enum Page { HOME, GUESTS }

const COLUMNS := 2
const TOP := 36.0
const CARD_H := 52.0
const GAP := Vector2(8, 8)
const SIDE := 6.0
const CAR_SCALE := 0.5  ## Metade exata: outra escala mistura as cores-marcador
const CAR_X := 32.0  ## Centro do carro no cartão.
const PILOT_X := 19.0
const PILOT_TALL := 41.0  ## Até a cintura.
const TEXT_X := 58.0
const TABLE_W := 304.0
const TABLE_TOP := 30.0
const TABLE_ROW := 24.0

static var _field := {}  ## Grid e cores já montados (veja [method _field_of]).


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
	var field := _field_of(career, championship)
	var grid: Array = field.grid
	var colors: Array[Color] = field.colors
	if page == Page.GUESTS:
		_draw_guests(ci, size, field)
		return
	var home := Rivals.locals(region.id)
	var slots: Array = Rivals.states().slots
	var card_w := floorf((size.x - SIDE * 2 - GAP.x) / COLUMNS)
	for i in home.size():
		var cell := Vector2(i % COLUMNS, i / COLUMNS)
		var at := Vector2(SIDE, TOP) + cell * (Vector2(card_w, CARD_H) + GAP)
		var rect := Rect2(at, Vector2(card_w, CARD_H))
		var seat := int(slots[i])
		_card(ci, rect, home[i], field.faces[seat], colors[seat], home[i].strong in conditions)
		_parts(ci, at + Vector2(6, CARD_H - 8), grid[seat].upgrades, 2)
	var hint := "Em amarelo: forte na próxima corrida   START: continuar"
	UiKit.hint(ci, Vector2(size.x / 2, size.y - 6), hint)


## Os adversários com as peças (`grid`), a cor na pista (`colors`), o rosto
## (`faces`) e os lugares de quem vem de fora (`guests`). A tela se redesenha a cada
## quadro, e montar isto é caro: só refaz quando a campanha muda.
static func _field_of(career: CareerState, championship: Championship) -> Dictionary:
	var state := String(championship.region(career.region_index).id)
	var body := Dealer.car_color(career)
	var stage := championship.stage_of(career)
	var key := [state, stage, body, career.avatar, career.guests, career.rival_money]
	key.append(career.rival_avatars)
	if _field.get("key") == key:
		return _field
	var grid := RivalGarage.grid(career, championship)
	var seats := range(grid.size())
	_field = {
		# Cópia: a campanha muda os próprios dicionários.
		"key": key.duplicate(true),
		"grid": grid,
		# A mesma cor da pista, onde ninguém se confunde com o jogador.
		"colors": Rivals.colors(grid, [body]),
		"faces":
		seats.map(func(i: int) -> String: return Avatars.of(career, championship, grid[i].name)),
		"guests":
		seats.filter(func(i: int) -> bool: return not Rivals.is_local(state, grid[i].name)),
	}
	return _field


## Quem vem de fora, do mais forte ao mais fraco, coluna por coluna: rosto, cor do
## carro, nome, sigla do estado e peças.
static func _draw_guests(ci: CanvasItem, size: Vector2, field: Dictionary) -> void:
	var grid: Array = field.grid
	var seats: Array = field.guests
	var rows := ceili(seats.size() / float(COLUMNS))
	var left := roundf((size.x - TABLE_W) / 2.0)
	UiKit.board(ci, Rect2(left, TABLE_TOP, TABLE_W, rows * TABLE_ROW + 7))
	for n in seats.size():
		var seat: int = seats[n]
		var pilot: String = grid[seat].name
		var x := left + 8 + n / rows * (TABLE_W / 2.0 - 2)
		var y := TABLE_TOP + 4 + n % rows * TABLE_ROW
		AvatarView.portrait(ci, x + 14, y - 1, field.faces[seat], TABLE_ROW)
		UiKit.label(ci, Vector2(x + 32, y + 12), pilot, 8, UiKit.ICE)
		ci.draw_rect(Rect2(x + 32, y + 15, 11, 7), UiKit.INK)
		ci.draw_rect(Rect2(x + 33, y + 16, 9, 5), field.colors[seat])
		var home := Rivals.home_of(pilot).to_upper()
		UiKit.label(ci, Vector2(x + 47, y + 22), home, 8, UiKit.MIST)
		_parts(ci, Vector2(x + 64, y + 17), grid[seat].upgrades, 2)
	UiKit.hint(ci, Vector2(size.x / 2, size.y - 6), "START: continuar")


## Um traço de [param width] pixels por peça da oficina, aceso nas compradas.
static func _parts(ci: CanvasItem, at: Vector2, levels: Dictionary, width: int) -> void:
	var owned: int = levels.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	for i in RivalGarage.catalog().full_level():
		var color := UiKit.YELLOW if i < owned else UiKit.GREEN_DARK
		ci.draw_rect(Rect2(at + Vector2(i * (width + 1), 0), Vector2(width, 3)), color)


static func _card(
	ci: CanvasItem, rect: Rect2, pilot: Dictionary, face: String, color: Color, ready: bool
) -> void:
	UiKit.board(ci, rect)
	CarSprite.draw(
		ci,
		rect.position.x + CAR_X,
		rect.position.y + 42,
		CAR_SCALE,
		color,
		0.0,
		false,
		-1.0,
		CarSprite.model_index(pilot.model)
	)
	# O piloto à frente do carro, da cintura para cima.
	var at := rect.position + Vector2(PILOT_X, 2)
	PilotSprite.draw(ci, at.x, at.y, face, color, PilotSprite.Pose.CROSSED, PILOT_TALL)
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
