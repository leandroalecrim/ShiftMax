class_name BonusPopup
extends Control
## Letreiro curto que sobe do carro quando o jogador pega um bônus da pista
## ou enche o vácuo.

const DURATION := 0.9
const FADE := 0.3
const RISE := 22.0  ## Pixels que o letreiro sobe.
## Ao lado do carro, para não tapar a pista e o próximo bônus.
const BESIDE := 50.0
const COLORS := [Color("8fd0ff"), Color("ffe14d")]

const DRAFT_COLOR := SlipstreamFx.FULL_COLOR

var text := ""
var _color := Color.WHITE
var _left := 0.0
var _count := 0  ## Bônus já mostrados ([member Racer.bonus_count]).
var _drafts := 0  ## Vácuos já mostrados ([member Slipstream.ready_count]).
var _coins := 0  ## Moedas somadas no letreiro atual.


## Acompanha [param racer] a cada tique de física. Devolve verdadeiro se ele
## acabou de pegar um bônus.
func update_from(racer: Racer, delta: float) -> bool:
	_left = maxf(0.0, _left - delta)
	var taken := racer.bonus_count - _count
	_count = racer.bonus_count
	var drafts := racer.slipstream.ready_count - _drafts
	_drafts = racer.slipstream.ready_count
	if taken > 0:
		_show(racer.last_bonus)
	elif drafts > 0:
		text = "VÁCUO!"
		_color = DRAFT_COLOR
		_coins = 0
		_left = DURATION
	elif _left <= 0.0:
		_coins = 0
	queue_redraw()
	return taken > 0


func _show(kind: RoadBonus.Kind) -> void:
	# Moedas em fila somam no mesmo letreiro em vez de piscar um novo.
	_coins = _coins + 1 if kind == RoadBonus.Kind.MONEY else 0
	match kind:
		RoadBonus.Kind.NITRO:
			text = "+1 NITRO"
		RoadBonus.Kind.MONEY:
			text = "+" + CarPicker.money(_coins * RoadBonus.COIN_VALUE)
	_color = COLORS[kind]
	_left = DURATION


func _draw() -> void:
	if _left <= 0.0:
		return
	modulate.a = clampf(_left / FADE, 0.0, 1.0)
	var t := 1.0 - _left / DURATION
	var at := Vector2(size.x / 2.0 + BESIDE, size.y * 0.92 - RISE * (1.0 - pow(1.0 - t, 2.0)))
	UiKit.bold_outlined(self, at.floor(), text, 16, _color)
