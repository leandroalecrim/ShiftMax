class_name FinishGate
extends RefCounted
## Pórtico da linha de chegada. Cada estado tem o seu, com algo típico do lugar,
## a faixa quadriculada e a placa com a sigla (arte em
## `tools/art/finish_gates.py`). O circuito de teste, que não é de estado
## nenhum, usa o simples: dois pilares cinza e uma travessa vermelho-escura.

## Desenho do estado: a base dos pilares fica no chão e o vão, sobre a pista.
const PATH := "res://assets/sprites/gates/%s.png"
const SIZE := Vector2(5760.0, 2880.0)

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

static var _state := ""
static var _sheet := []  ## Desenho e silhueta do pórtico de [member _state].


## Carrega o pórtico de [param state], para não travar no meio da corrida.
static func prepare(state: String) -> void:
	if state == _state:
		return
	_state = state
	_sheet = SceneryCatalog.load_sheet(PATH % state) if state != "" else []


## Desenha o pórtico de [param state] com a base dos pilares em [param bottom]; [param cx] é o
## centro da pista na tela, [param half_w] a meia largura da pista em pixels e
## [param k] converte unidades de mundo em pixels nessa distância.
static func draw(
	ci: CanvasItem, state: String, cx: float, half_w: float, bottom: float, k: float
) -> void:
	prepare(state)
	if state == "":
		_draw_plain(ci, cx, half_w, bottom, k)
		return
	var size := SIZE * k
	if size.y < 2.0:
		return
	SceneryCatalog.stamp(
		ci,
		_sheet,
		Rect2(cx - size.x / 2.0, bottom - size.y, size.x, size.y),
		Rect2(Vector2.ZERO, _sheet[0].get_size())
	)


static func _draw_plain(ci: CanvasItem, cx: float, half_w: float, bottom: float, k: float) -> void:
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
