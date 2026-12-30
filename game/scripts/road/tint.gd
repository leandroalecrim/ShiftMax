class_name Tint
extends RefCounted
## Neblina e escuridão aplicadas às cores dos desenhos de cenário e carros.
##
## O [RoadRenderer] ajusta [member color] e [member amount] antes de desenhar
## cada segmento; os desenhos passam suas cores por [method of]. Luzes
## (faróis, postes) não passam por aqui e continuam acesas na noite.

## Somado ao vermelho do modulate, pede ao shader dos carros só a silhueta.
const SILHOUETTE := 2.0

static var color := Color.WHITE
static var amount := 0.0
## Quanto é noite (0 a 1): postes e lanternas acendem o brilho.
static var night := 0.0
## Brilho da luz do poste que está sendo desenhado (menos de 1 = com defeito).
static var lamp := 1.0


static func of(c: Color) -> Color:
	if amount <= 0.0:
		return c
	var out := c.lerp(color, amount)
	out.a = c.a
	return out


## Atalho: retângulo com a cor tingida.
static func rect(ci: CanvasItem, r: Rect2, c: Color) -> void:
	ci.draw_rect(r, of(c))


## Cobre com a neblina e a escuridão o carro que acabou de ser desenhado. O shader
## pinta a silhueta a partir da própria folha: uma cópia só para isso dobraria a
## memória de vídeo. [param sheet_tag] é [constant CarSprite.INDEXED] nas folhas de
## números da paleta.
static func cover(
	ci: CanvasItem, tex: Texture2D, dest: Rect2, src: Rect2, sheet_tag := 0.0
) -> void:
	if amount <= 0.0:
		return
	var fog := Color(color, CarSprite.safe_alpha(amount))
	fog.r += SILHOUETTE
	fog.g += sheet_tag
	ci.draw_texture_rect_region(tex, dest, src, fog)


static func reset() -> void:
	amount = 0.0
	night = 0.0
	lamp = 1.0
