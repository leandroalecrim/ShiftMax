class_name RivalsView
extends RefCounted
## Tela dos adversários do estado: os seis pilotos da casa com carro, cidade,
## estilo e a condição em que são mais fortes. A condição acende quando a
## próxima corrida a tem.

const COLUMNS := 2
const TOP := 36.0
const CARD_H := 52.0
const GAP := Vector2(8, 8)
const SIDE := 6.0
const CAR_SCALE := 0.5  ## Metade exata: outra escala mistura as cores-marcador
const CAR_X := 28.0  ## Centro do carro no cartão.
const TEXT_X := 58.0
const DIM := Color(1, 1, 1, 0.6)


static func draw(
	ci: CanvasItem,
	size: Vector2,
	region: Dictionary,
	conditions: Array,
	player_color: Color,
	time: float
) -> void:
	var title := "ADVERSÁRIOS - %s" % String(region.name).to_upper()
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
	var foot := size.y - 4
	var legend := "+ verde: forte na próxima corrida"
	PixelFont.draw_outlined(ci, Vector2(SIDE, foot), legend, 8, UiKit.GOOD)
	var hint := UiKit.ACCENT if fmod(time, 1.0) < 0.6 else UiKit.DIM
	PixelFont.draw_outlined(ci, Vector2(size.x - SIDE, foot), "START: continuar", 8, hint, 1)


static func _card(
	ci: CanvasItem, rect: Rect2, pilot: Dictionary, color: Color, ready: bool
) -> void:
	UiKit.panel(ci, rect)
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
	PixelFont.draw_outlined(ci, Vector2(x, y + 12), pilot.name, 8, UiKit.ICE)
	PixelFont.draw_outlined(ci, Vector2(x, y + 23), pilot.city, 8, DIM)
	PixelFont.draw_outlined(ci, Vector2(x, y + 35), Rivals.style_name(pilot), 8, UiKit.ACCENT)
	var strong := "+ " + Rivals.strength_name(pilot)
	PixelFont.draw_outlined(ci, Vector2(x, y + 46), strong, 8, UiKit.GOOD if ready else DIM)
