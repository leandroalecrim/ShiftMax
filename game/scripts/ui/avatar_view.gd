class_name AvatarView
extends RefCounted
## Desenho dos avatares ([Avatars]) e a tela em que o jogador escolhe o seu, com os
## rostos à esquerda e o escolhido em tamanho grande à direita. A arte vem de
## tools/art/make_avatars.py.

const SHEET_PATH := "res://assets/sprites/avatars.png"
const SMALL_PATH := "res://assets/sprites/avatars_small.png"
const HEAD := Vector2(52, 56)
const SMALL := Vector2(28, 28)
const MOODS := ["friendly_won", "friendly_lost", "hostile_won", "hostile_lost"]
const FRAMES := 4  ## Calado, piscando, fala 1 e fala 2.
const NECK := 48.0  ## Do topo da cabeça ao do tronco.

const COLUMNS := 7
const TOP := 35.0
const CELL_H := 36.0
const STEP_Y := 42.0
const CARD := Vector2(92, 162)
const BUST := Vector2(80, 88)
const NOTE := "Os outros rostos ficam com os rivais."


## Retrato pequeno, centrado em [param x] e com o topo em [param y]. [param tall] corta
## os ombros onde falta altura.
static func portrait(ci: CanvasItem, x: float, y: float, id: String, tall := SMALL.y) -> void:
	var extent := Vector2(SMALL.x, tall)
	var src := Rect2(Vector2(Avatars.index_of(id) * SMALL.x, 0), extent)
	var at := Vector2(x - SMALL.x / 2.0, y).floor()
	ci.draw_texture_rect_region(UiKit.texture(SMALL_PATH), Rect2(at, extent), src)


## Rosto grande, com o canto em [param at].
static func head(ci: CanvasItem, at: Vector2, id: String, mood := 0, frame := 0) -> void:
	var cell := Vector2(mood * FRAMES + frame, Avatars.index_of(id))
	ci.draw_texture_rect_region(
		UiKit.texture(SHEET_PATH), Rect2(at, HEAD), Rect2(cell * HEAD, HEAD)
	)


## Seleção depois de andar em [param dir], dando a volta nas bordas.
static func step(selected: int, dir: Vector2i) -> int:
	var count := Avatars.all().size()
	var row := selected / COLUMNS
	if dir.x != 0:
		return row * COLUMNS + posmod(selected % COLUMNS + dir.x, COLUMNS)
	return posmod(selected + dir.y * COLUMNS, count)


## Desenha a tela e devolve as áreas clicáveis, na ordem dos avatares.
## [param color] é a cor do carro, que o macacão acompanha.
static func draw(
	ci: CanvasItem, size: Vector2, selected: int, color: Color, time: float
) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	MenuBackdrop.title(ci, "ESCOLHA O PILOTO")
	var card := Rect2(Vector2(size.x - CARD.x - 9, TOP), CARD)
	var pitch := (card.position.x - 9 - 7) / COLUMNS
	for i in Avatars.all().size():
		var at := Vector2(9 + i % COLUMNS * pitch, TOP + i / COLUMNS * STEP_Y).round()
		var rect := Rect2(at, Vector2(floorf(pitch) - 2, CELL_H))
		rects.append(rect)
		UiKit.board(ci, rect, UiKit.Sign.YELLOW if i == selected else UiKit.Sign.GREEN, true)
		portrait(ci, rect.get_center().x, at.y + 5, Avatars.all()[i].id)
	UiKit.board(ci, card)
	var bust := Rect2(card.position + Vector2((CARD.x - BUST.x) / 2.0, 7), BUST)
	_draw_bust(ci, bust, Avatars.all()[selected].id, color, time)
	var lines := PixelFont.wrap(Lang.t(NOTE), CARD.x - 14)
	for i in lines.size():
		var at := Vector2(card.get_center().x, bust.end.y + 15 + i * 11)
		UiKit.label(ci, at, lines[i], 8, UiKit.ICE, 0)
	UiKit.hint(ci, Vector2(size.x / 2, size.y - 6), "↑↓ escolhe   ENTER confirma")
	return rects


static func _draw_bust(ci: CanvasItem, rect: Rect2, id: String, color: Color, time: float) -> void:
	ci.draw_rect(rect.grow(1), UiKit.INK)
	ci.draw_rect(rect, UiKit.MIST)
	var top := rect.position + Vector2((rect.size.x - HEAD.x) / 2.0, 5)
	var body := InterviewCutscene.BODY
	var crop := Rect2((body.x - rect.size.x) / 2.0, 0, rect.size.x, rect.end.y - top.y - NECK)
	var dest := Rect2(Vector2(rect.position.x, top.y + NECK), crop.size)
	CarSprite.use_material(ci)
	var tex := UiKit.texture(InterviewCutscene.BODIES_PATH)
	ci.draw_texture_rect_region(tex, dest, crop, Color(color, CarSprite.CAR_ALPHA))
	head(ci, top, id, 0, 1 if fmod(time, 2.9) > 2.75 else 0)
