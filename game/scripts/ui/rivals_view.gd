class_name RivalsView
extends RefCounted
## Tela dos adversários do estado: os seis pilotos da casa com carro, cidade,
## estilo e a condição em que são mais fortes. A condição ganha uma
## faixa amarela quando a próxima corrida a tem.

const COLUMNS := 2
const TOP := 36.0
const CARD_H := 52.0
const GAP := Vector2(8, 8)
const SIDE := 6.0
const CAR_SCALE := 0.5  ## Metade exata: outra escala mistura as cores-marcador
const CAR_X := 28.0  ## Centro do carro no cartão.
const TEXT_X := 58.0


static func draw(
	ci: CanvasItem, size: Vector2, region: Dictionary, conditions: Array, player_color: Color
) -> void:
	var state := Championship.label_of(region).to_upper()
	var title := Lang.t("ADVERSÁRIOS") + " - " + state
	if UiKit.text_width(title, 16) > size.x - 32:
		title = Lang.t("RIVAIS") + " - " + state
	UiKit.plate(ci, Vector2(size.x / 2, 16), title, 16)
	var home := Rivals.locals(region.id)
	var slots: Array = Rivals.states().slots
	# A mesma cor da pista, onde ninguém se confunde com o jogador.
	var colors := Rivals.colors(Rivals.grid(region.id), [player_color])
	var card_w := floorf((size.x - SIDE * 2 - GAP.x) / COLUMNS)
	for i in home.size():
		var cell := Vector2(i % COLUMNS, i / COLUMNS)
		var at := Vector2(SIDE, TOP) + cell * (Vector2(card_w, CARD_H) + GAP)
		var rect := Rect2(at, Vector2(card_w, CARD_H))
		_card(ci, rect, home[i], colors[int(slots[i])], home[i].strong in conditions)
	UiKit.hint(
		ci,
		Vector2(size.x / 2, size.y - 6),
		"Em amarelo: forte na próxima corrida   START: continuar"
	)


static func _card(
	ci: CanvasItem, rect: Rect2, pilot: Dictionary, color: Color, ready: bool
) -> void:
	UiKit.board(ci, rect)
	CarSprite.draw(
		ci,
		rect.position.x + CAR_X,
		rect.position.y + 40,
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
