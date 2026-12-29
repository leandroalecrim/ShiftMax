class_name RaceOverlay
extends Control
## Informações da corrida: posição, volta, contagem regressiva e resultado.

const TEXT := Color("ffffff")
const ACCENT := Color("ffd23f")

var finish_hint := "START / ENTER: correr de novo"
## Cidade, etapa e estado da corrida, para a placa de resultado (veja
## [method RaceResultView.draw]).
var race_info := {}
## Onde centralizar volta e posição: logo abaixo do mini-mapa, no canto
## superior direito (definido pela [PlayerView]).
var info_anchor := Vector2(290, 64)
var _race: Race
var _player: Racer


func update_from(race: Race, player: Racer) -> void:
	_race = race
	_player = player
	queue_redraw()


func _draw() -> void:
	if _race == null:
		return
	if _player.finished:
		var done := _race.state == Race.State.FINISHED
		var hint := finish_hint if done else RaceResultView.WAITING
		RaceResultView.draw(self, size, _race, _player, race_info, hint)
		return
	_draw_standing(size)
	if _race.state == Race.State.COUNTDOWN:
		var n := ceili(_race.countdown)
		PixelFont.draw_outlined(self, size / 2.0 + Vector2(0, -20), str(n), 32, ACCENT, 0)
	elif _race.clock < 1.0:
		PixelFont.draw_outlined(self, size / 2.0 + Vector2(0, -20), "JÁ!", 32, ACCENT, 0)


## Volta e posição centralizadas sob o mini-mapa; tempos em letra miúda embaixo
## quando há altura (fora da tela dividida).
func _draw_standing(size: Vector2) -> void:
	var compact := size.y < 150.0
	var x := info_anchor.x
	var y := info_anchor.y + (1.0 if compact else 3.0)
	var lap := clampi(_player.lap, 1, _race.laps)
	var lap_text := Lang.t("VOLTA %d/%d") % [lap, _race.laps]
	PixelFont.draw_outlined(self, Vector2(x, y + 7), lap_text, 8, TEXT, 0)
	var place := ordinal(_race.position_of(_player))
	UiKit.bold_outlined(self, Vector2(x, y + 27), place, 16, ACCENT, 0)
	if compact:
		return
	var lap_time := format_time(_player.current_lap_time(_race.clock))
	PixelFont.draw_small(self, Vector2(x, y + 38), lap_time, TEXT, 0)
	if _player.best_lap_time > 0.0:
		var best := Lang.t("MELHOR") + " " + format_time(_player.best_lap_time)
		PixelFont.draw_small(self, Vector2(x, y + 48), best, ACCENT, 0)


## Posição como ordinal: 1º, 2º, 20º (1st, 2nd em inglês).
static func ordinal(n: int) -> String:
	return Lang.ordinal(n)


## Formata segundos como m:ss.cc.
static func format_time(seconds: float) -> String:
	var m := int(seconds) / 60
	var s := fmod(seconds, 60.0)
	return "%d:%05.2f" % [m, s]
