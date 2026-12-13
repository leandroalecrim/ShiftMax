class_name RaceOverlay
extends Control
## Informações da corrida: posição, volta, contagem regressiva e resultado.

const TEXT := Color("ffffff")
const TEXT_SHADOW := Color(0, 0, 0, 0.7)
const ACCENT := Color("ffd23f")
const PANEL := Color(0, 0, 0, 0.65)
const RESULT_ROWS := 10

var finish_hint := "START / ENTER: correr de novo"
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
	var font := ThemeDB.fallback_font
	var size := get_viewport_rect().size
	_draw_standing(size)
	if _race.state == Race.State.COUNTDOWN:
		var n := ceili(_race.countdown)
		PixelFont.draw_outlined(self, size / 2.0 + Vector2(0, -20), str(n), 32, ACCENT, 0)
	elif _race.clock < 1.0:
		PixelFont.draw_outlined(self, size / 2.0 + Vector2(0, -20), "JÁ!", 32, ACCENT, 0)

	if _player.finished:
		_draw_results(font, size)


## Volta e posição centralizadas sob o mini-mapa; tempos menores embaixo
## quando há altura (fora da tela dividida).
func _draw_standing(size: Vector2) -> void:
	var x := info_anchor.x
	var y := info_anchor.y
	var lap := clampi(_player.lap, 1, _race.laps)
	var lap_text := "LAP %d/%d" % [lap, _race.laps]
	PixelFont.draw_outlined(self, Vector2(x, y + 7), lap_text, 8, TEXT, 0)
	var place := ordinal(_race.position_of(_player))
	UiKit.bold_outlined(self, Vector2(x, y + 25), place, 16, ACCENT, 0)
	if size.y < 150.0:
		return
	var lap_time := format_time(_player.current_lap_time(_race.clock))
	PixelFont.draw_outlined(self, Vector2(x, y + 36), lap_time, 8, TEXT, 0)
	if _player.best_lap_time > 0.0:
		var best := "MELHOR " + format_time(_player.best_lap_time)
		PixelFont.draw_outlined(self, Vector2(x, y + 46), best, 8, ACCENT, 0)


## Posição no estilo dos placares: 1ST, 2ND, 3RD, 4TH... 11TH, 21ST.
static func ordinal(n: int) -> String:
	var suffix := "TH"
	if n % 100 < 11 or n % 100 > 13:
		match n % 10:
			1:
				suffix = "ST"
			2:
				suffix = "ND"
			3:
				suffix = "RD"
	return str(n) + suffix


func _draw_results(font: Font, size: Vector2) -> void:
	var top := 30.0 if size.y > 150.0 else 6.0
	var rect := Rect2(50, top, size.x - 100, minf(160.0, size.y - top * 2.0))
	var rows := mini(RESULT_ROWS, int((rect.size.y - 40.0) / 11.0))
	draw_rect(rect, PANEL)
	_text_centered(font, Vector2(size.x / 2.0, rect.position.y + 14), "RESULTADO", 10, ACCENT)
	var standings := _race.standings()
	var y := rect.position.y + 28
	var shown_player := false
	for i in mini(rows, standings.size()):
		var r: Racer = standings[i]
		_result_row(font, rect, y, i + 1, r)
		shown_player = shown_player or r == _player
		y += 11
	if not shown_player:
		_result_row(font, rect, y, standings.find(_player) + 1, _player)
		y += 11
	var hint_pos := Vector2(size.x / 2.0, rect.end.y - 6)
	if _race.state == Race.State.FINISHED:
		_text_centered(font, hint_pos, finish_hint, 8, ACCENT)
	else:
		_text_centered(font, hint_pos, "Aguardando os outros jogadores...", 7, TEXT)


func _result_row(font: Font, rect: Rect2, y: float, pos: int, r: Racer) -> void:
	var color := ACCENT if r.is_player else TEXT
	_text(font, Vector2(rect.position.x + 8, y), "%2d. %s" % [pos, r.name], 8, color)
	if r.finished:
		_text(font, Vector2(rect.end.x - 50, y), format_time(r.finish_time), 8, color)


## Formata segundos como m:ss.cc.
static func format_time(seconds: float) -> String:
	var m := int(seconds) / 60
	var s := fmod(seconds, 60.0)
	return "%d:%05.2f" % [m, s]


func _text(font: Font, pos: Vector2, text: String, font_size: int, color: Color) -> void:
	draw_string(
		font, pos + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, TEXT_SHADOW
	)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _text_centered(font: Font, pos: Vector2, text: String, font_size: int, color: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_text(font, pos - Vector2(w / 2.0, 0), text, font_size, color)
