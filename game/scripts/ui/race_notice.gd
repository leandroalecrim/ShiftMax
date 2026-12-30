class_name RaceNotice
extends Control
## Aviso rápido no centro da tela, logo acima do horizonte: volta completa
## (com o tempo dela) e posição ganha ou perdida (com o nome do rival). Mostra um
## aviso por vez, sem fundo, e some sozinho; a volta passa na frente da posição.
## A mudança do tempo aparece à parte, no topo ([SkyNotice]).

enum Kind { NONE, LAP, UP, DOWN, HIT }

const LAP_TIME := 1.8  ## Segundos na tela, com a entrada e a saída.
const POSITION_TIME := 1.2
const HIT_TIME := 2.2
const FADE_IN := 0.1
const FADE_OUT := 0.3
const RISE := 4.0  ## Pixels que o aviso sobe ao entrar.
## Tempo que a posição precisa durar para virar aviso: dois carros lado a
## lado trocando de lugar não ficam piscando na tela.
const SETTLE := 0.3
const QUIET_START := 1.0  ## Depois da largada, enquanto o "JÁ!" está na tela.
const ABOVE_CENTER := 20.0  ## Linha de base, a mesma da contagem regressiva.
const TEXT := UiKit.ICE
const ACCENT := Color("ffd23f")

var hold := false  ## Outro aviso ocupa o lugar: os novos esperam a vez.
var kind := Kind.NONE
var title := ""
var detail := ""
var _left := 0.0
var _duration := 0.0
var _hits := 0  ## Atropelamentos já avisados ([member Racer.people_hit]).
var _lap := 1  ## Maior volta já iniciada: recuar sobre a linha não repete o aviso.
var _position := 0  ## Última posição avisada; 0 = ainda no grid.
var _candidate := 0
var _candidate_time := 0.0


## Acompanha [param racer] a cada tique de física ([param delta] segundos).
func update_from(race: Race, racer: Racer, delta: float) -> void:
	_advance(delta)
	if race.state == Race.State.COUNTDOWN:
		_position = race.position_of(racer)
		_candidate = _position
	elif racer.finished:
		_clear()  # O quadro de resultado já mostra tudo.
	elif not hold:
		_check_hit(racer)
		_check_lap(race, racer)
		_check_position(race, racer, delta)
	modulate.a = opacity()
	queue_redraw()


## Opacidade do aviso: entra depressa e some aos poucos.
func opacity() -> float:
	if kind == Kind.NONE:
		return 0.0
	return minf(clampf((_duration - _left) / FADE_IN, 0.0, 1.0), clampf(_left / FADE_OUT, 0.0, 1.0))


func _advance(delta: float) -> void:
	if kind == Kind.NONE:
		return
	_left -= delta
	if _left <= 0.0:
		_clear()


func _clear() -> void:
	kind = Kind.NONE
	_left = 0.0


func _check_hit(racer: Racer) -> void:
	if racer.people_hit <= _hits:
		return
	_hits = racer.people_hit
	var text := Lang.t("Ambulância a caminho")
	if Session.in_championship():
		text = Lang.t("Multa: %s") % CarPicker.money(RoadCrossing.FINE)
	_show(Kind.HIT, "PEDESTRE ATROPELADO", text, HIT_TIME)


func _check_lap(race: Race, racer: Racer) -> void:
	if racer.lap <= _lap:
		return
	_lap = racer.lap
	var text := "ÚLTIMA VOLTA" if _lap == race.laps else Lang.t("VOLTA %d COMPLETA") % (_lap - 1)
	_show(Kind.LAP, text, RaceOverlay.format_time(racer.last_lap_time), LAP_TIME)


func _check_position(race: Race, racer: Racer, delta: float) -> void:
	var place := race.position_of(racer)
	if place != _candidate:
		_candidate = place
		_candidate_time = 0.0
	_candidate_time += delta
	if place == _position or _candidate_time < SETTLE:
		return
	if race.clock < QUIET_START or kind == Kind.LAP or kind == Kind.HIT:
		return  # Espera a vez; a mudança continua pendente.
	var change := Kind.UP if place < _position else Kind.DOWN
	_position = place
	var order := race.standings()
	# Quem ficou logo atrás (ganhou a posição dele) ou logo à frente.
	var other := place if change == Kind.UP else place - 2
	var who := order[other].name if other >= 0 and other < order.size() else ""
	_show(change, RaceOverlay.ordinal(place), who, POSITION_TIME)


func _show(p_kind: Kind, p_title: String, p_detail: String, duration: float) -> void:
	# Trocar um aviso que já está na tela não repete a entrada.
	var visible_now := opacity() >= 1.0
	kind = p_kind
	title = p_title
	detail = p_detail
	_duration = duration
	_left = duration - (FADE_IN if visible_now else 0.0)


func _draw() -> void:
	if kind == Kind.NONE:
		return
	var entering := 1.0 - clampf((_duration - _left) / FADE_IN, 0.0, 1.0)
	var pos := Vector2(size.x / 2.0, size.y / 2.0 - ABOVE_CENTER + RISE * entering).floor()
	if kind == Kind.LAP or kind == Kind.HIT:
		var tone := ACCENT if kind == Kind.LAP else UiKit.BAD
		PixelFont.draw_outlined(self, pos - Vector2(0, 11), title, 8, tone, 0)
		PixelFont.draw_outlined(self, pos, detail, 8, TEXT, 0)
		return
	var color := UiKit.GOOD if kind == Kind.UP else UiKit.BAD
	var font := PixelFont.get_display_font()
	var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	PixelFont.draw_outlined(self, pos - Vector2(0, 15), detail, 8, TEXT, 0)
	# Seta (11 pixels), espaço (4) e posição, centralizados juntos.
	var left := pos + Vector2(-floorf((width + 15.0) / 2.0), 0)
	UiKit.bold_outlined(self, left + Vector2(15, 0), title, 16, color)
	_draw_arrow(left + Vector2(5, -6), color, -1.0 if kind == Kind.UP else 1.0)


## Seta para cima ([param way] -1) ou para baixo (1), centrada em [param at].
func _draw_arrow(at: Vector2, color: Color, way: float) -> void:
	for layer: Array in [[7.0, 5.0, UiKit.INK], [5.0, 3.0, color]]:
		var half: float = layer[0]
		var tall: float = layer[1]
		var points := PackedVector2Array(
			[
				at + Vector2(0, way * tall),
				at + Vector2(-half, -way * tall),
				at + Vector2(half, -way * tall)
			]
		)
		draw_colored_polygon(points, layer[2])
