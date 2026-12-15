class_name FinishGate
extends RefCounted
## Pórtico da linha de chegada: dois pilares estreitos cinza-escuro junto às
## margens da pista e, por cima da estrada, uma travessa retangular
## vermelho-escura lisa, com contorno e base um pouco mais escuros.

const PILLAR := Color("4a4d53")
const PILLAR_LIGHT := Color("62666d")
const PILLAR_DARK := Color("33353a")
const BAR := Color("8e1b1b")
const BAR_EDGE := Color("5e1010")
## Medidas em unidades de mundo (meia largura da pista = Track.ROAD_WIDTH).
const PILLAR_OFFSET := 1.22  ## Centro do pilar, em meias larguras da pista.
const PILLAR_W := 130.0
const BAR_BOTTOM := 1500.0
const BAR_H := 420.0


## Desenha o pórtico com a base dos pilares em [param bottom]; [param cx] é o
## centro da pista na tela, [param half_w] a meia largura da pista em pixels e
## [param k] converte unidades de mundo em pixels nessa distância.
static func draw(ci: CanvasItem, cx: float, half_w: float, bottom: float, k: float) -> void:
	var pw := maxf(1.0, PILLAR_W * k)
	var top := bottom - (BAR_BOTTOM + BAR_H) * k
	if bottom - top < 2.0:
		return
	var left := cx - half_w * PILLAR_OFFSET
	var right := cx + half_w * PILLAR_OFFSET
	for px in [left, right]:
		var x: float = px - pw / 2.0
		ci.draw_rect(Rect2(x, top, pw, bottom - top), Tint.of(PILLAR))
		if pw >= 3.0:
			ci.draw_rect(Rect2(x, top, pw * 0.3, bottom - top), Tint.of(PILLAR_LIGHT))
			ci.draw_rect(Rect2(x + pw * 0.75, top, pw * 0.25, bottom - top), Tint.of(PILLAR_DARK))
	var bar := Rect2(left - pw / 2.0, top, right - left + pw, BAR_H * k)
	ci.draw_rect(bar, Tint.of(BAR_EDGE))
	var edge := maxf(1.0, BAR_H * k * 0.1)
	if bar.size.y > edge * 3.0:
		ci.draw_rect(
			Rect2(
				bar.position.x + edge, top + edge, bar.size.x - edge * 2.0, bar.size.y - edge * 2.5
			),
			Tint.of(BAR)
		)
