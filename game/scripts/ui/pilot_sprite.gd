class_name PilotSprite
extends RefCounted
## Piloto de corpo inteiro, em pé ao lado do carro: o rosto é o avatar ([Avatars]) e
## o macacão tem a cor do carro. A arte vem de tools/art/make_pilots.py.

enum Pose { HELMET, CROSSED }

const BODIES_PATH := "res://assets/sprites/pilot_bodies.png"
const HEADS_PATH := "res://assets/sprites/pilot_heads.png"
const BODY := Vector2(44, 50)
const HEAD := Vector2(28, 28)
const NECK := 24.0  ## Do topo da cabeça ao do tronco.
const CENTER := 21.0  ## Coluna do corpo em que a cabeça se apoia.
const HEIGHT := 72.0  ## Do topo da cabeça à sola das botas.

## Do meio da dupla ao centro do carro e ao do piloto, com o carro em tamanho normal.
const CAR_SHIFT := -15.0
const PILOT_SHIFT := 38.0
const STEP_AHEAD := 4.0  ## O piloto fica um passo à frente do para-choque.


## Piloto centrado em [param x], com o topo da cabeça em [param y]. [param tall] menor
## que a altura toda mostra só a parte de cima.
static func draw(
	ci: CanvasItem, x: float, y: float, face: String, color: Color, pose: Pose, tall := HEIGHT + 2.0
) -> void:
	var at := Vector2(x, y).floor()
	var extent := Vector2(BODY.x, tall - NECK)
	CarSprite.use_material(ci)
	ci.draw_texture_rect_region(
		UiKit.texture(BODIES_PATH),
		Rect2(at + Vector2(-CENTER, NECK), extent),
		Rect2(Vector2(pose * BODY.x, 0), extent),
		Color(color, CarSprite.CAR_ALPHA)
	)
	ci.draw_texture_rect_region(
		UiKit.texture(HEADS_PATH),
		Rect2(at - Vector2(HEAD.x / 2.0, 0), HEAD),
		Rect2(Vector2(Avatars.index_of(face) * HEAD.x, 0), HEAD)
	)


## O carro, com as rodas em [param y], e o piloto ao lado, os dois centrados em
## [param middle]. Devolve o centro do piloto, para os balões de fala.
static func beside_car(
	ci: CanvasItem, middle: float, y: float, scale: float, color: Color, model: int, face: String
) -> float:
	CarSprite.draw(ci, middle + CAR_SHIFT, y, scale, color, 0.0, false, -1.0, model)
	var x := floorf(middle + PILOT_SHIFT)
	var feet := y + STEP_AHEAD
	ci.draw_rect(Rect2(x - 14, feet - 2, 30, 3), Color(UiKit.INK, 0.45))
	draw(ci, x, feet - HEIGHT, face, color, Pose.HELMET)
	return x
