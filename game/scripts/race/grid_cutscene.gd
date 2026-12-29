class_name GridCutscene
extends RefCounted
## Cena de pré-largada, antes da contagem regressiva.
##
## A câmera começa alta, perto da primeira fila, olhando para o céu e a cidade
## (com o nome do lugar, o clima e o horário na tela). Depois recua por cima
## do grid, fila por fila, enquanto desce e baixa o olhar, e para exatamente
## na câmera de corrida, atrás do carro do jogador. Aí os faróis acendem (à
## noite), as tarjas se abrem e a contagem começa, sem corte.
##
## Tudo depende só de [member time]. Cada [PlayerView] aplica [method shot] à
## própria câmera (na tela dividida, cada metade recua até o seu jogador) e a
## [RaceScene] desenha o letreiro com [method draw].

const PULL_AT := 0.7  ## A câmera começa a recuar.
const ARRIVE_AT := 2.8  ## A câmera chega ao carro do jogador.
const LAMP_AT := 2.85  ## Os faróis acendem (à noite e na tempestade).
const LAMP_TIME := 0.2
const CARD_OUT := 2.5  ## O letreiro sai.
const BARS_OUT := 2.9  ## As tarjas se abrem.
const END := 3.3

## Distância da câmera até o pole, no começo.
const START_GAP := 21.0 * Track.SEGMENT_LENGTH
## Muitas pistas largam numa ladeira, que esconde a primeira fila. Desnível
## máximo entre a câmera e os carros à frente; acima disso a cena começa em
## filas mais atrás, até no mínimo [constant MIN_TRAVEL] do fim do recuo.
const MAX_SLOPE := 450.0
const START_STEP := 2.0 * Track.SEGMENT_LENGTH
const MIN_TRAVEL := 36.0 * Track.SEGMENT_LENGTH
const START_LIFT := 900.0  ## Altura extra da câmera no começo.
const START_TILT := 0.16  ## Quanto o horizonte desce (fração da altura da visão).
const START_PAN := 0.16  ## Deslocamento lateral do fundo no começo.

const BAR_H := 0.08  ## Tarjas de cinema (fração da altura).
const ICON := 24.0

var time := 0.0
var place := ""
var detail := ""
var condition := ""
var icon := ""
var _sounds := true
var _dark := false


## [param p_place] é a cidade; [param p_detail], a linha de cima (estado e corrida).
func _init(
	p_place: String,
	p_detail: String,
	weather_id: String,
	period_id: String,
	sounds := true,
	darkness := DayTime.NORMAL_DARKNESS
) -> void:
	place = p_place.to_upper()
	detail = p_detail.to_upper()
	condition = condition_text(weather_id, period_id, darkness).to_upper()
	icon = icon_for(weather_id, period_id)
	_dark = (
		period_id == DayTime.NIGHT or bool(Weather.get_weather(weather_id).get("headlights", false))
	)
	_sounds = sounds


## Horário e clima da largada. À noite, "Sol" e "Sol forte" viram "Céu limpo".
static func condition_text(
	weather_id: String, period_id: String, darkness := DayTime.NORMAL_DARKNESS
) -> String:
	var when := DayTime.full_name(period_id, darkness)
	if weather_id == DayTime.NIGHT:
		weather_id = Weather.CLEAR
	if weather_id in Weather.SUNNY and period_id == DayTime.NIGHT:
		return Lang.t("%s - Céu limpo") % when
	if period_id == DayTime.NIGHT:
		weather_id = Weather.without_sun(weather_id)
	return "%s - %s" % [when, Weather.display_name(weather_id)]


static func icon_for(weather_id: String, period_id: String) -> String:
	if weather_id in Weather.SUNNY and period_id == DayTime.NIGHT:
		return "w_" + DayTime.NIGHT
	if period_id == DayTime.NIGHT:
		weather_id = Weather.without_sun(weather_id)
	return "w_" + weather_id


## Onde a câmera começa (distância à linha, negativa) numa cena que termina em
## [param target]: perto do pole ou, em ladeira, na primeira fila à vista.
static func start_distance(track: Track, target: float) -> float:
	var length := track.length()
	var start := Race.GRID_FIRST - START_GAP
	while start - START_STEP > target + MIN_TRAVEL:
		var ground := track.height_at(fposmod(start, length))
		var flat := true
		for part: float in [0.35, 0.7, 1.0]:
			var ahead := track.height_at(fposmod(start + START_GAP * part, length))
			flat = flat and absf(ahead - ground) <= MAX_SLOPE
		if flat:
			break
		start -= START_STEP
	return start


func finished() -> bool:
	return time >= END


func skip() -> void:
	time = END


func tick(delta: float) -> void:
	var before := time
	time += delta
	if not _sounds:
		return
	if before < PULL_AT and time >= PULL_AT:
		Audio.play("whoosh", 0.75, -6.0)
	if _dark and before < LAMP_AT and time >= LAMP_AT:
		Audio.play("lamp", 1.0, -4.0)


## Câmera do momento: `pull` (0 na primeira fila, 1 atrás do jogador), `lift`
## (altura extra), `tilt` (fração da altura da visão), `pan` (fundo) e `lamps`
## (força dos faróis, 0 a 1).
func shot() -> Dictionary:
	var pull := smoothstep(PULL_AT, ARRIVE_AT, time)
	var look := smoothstep(PULL_AT, ARRIVE_AT - 0.5, time)
	# O fundo já desliza devagar enquanto a câmera ainda está parada.
	var pan := 1.0 - clampf(time / ARRIVE_AT, 0.0, 1.0)
	return {
		"pull": pull,
		"lift": START_LIFT * (1.0 - pull),
		"tilt": START_TILT * (1.0 - look),
		"pan": START_PAN * pan * pan,
		"lamps": clampf((time - LAMP_AT) / LAMP_TIME, 0.0, 1.0),
	}


# --- Letreiro -----------------------------------------------------------------


## Tarjas, letreiro e entrada em fade sobre a área da corrida [param area].
## Na tela dividida ([param split]) o letreiro é menor e fica no meio, sobre a
## divisão, para não cobrir o grid de nenhum jogador.
func draw(ci: CanvasItem, area: Rect2, split := false) -> void:
	var open := smoothstep(BARS_OUT, END, time)
	var bar := roundf(area.size.y * BAR_H * (1.0 - open))
	ci.draw_rect(Rect2(area.position, Vector2(area.size.x, bar)), Color.BLACK)
	ci.draw_rect(Rect2(area.position.x, area.end.y - bar, area.size.x, bar), Color.BLACK)
	_draw_card(ci, area, split)
	if time > 0.5 and time < BARS_OUT:
		var hint := Vector2(area.end.x - 8, area.end.y - 6)
		PixelFont.draw_outlined(ci, hint, "START: PULAR", 8, UiKit.DIM, 1)
	# Fade em degraus, como a troca de paleta dos consoles de 16 bits.
	var black := ceilf(clampf(1.0 - time / 0.35, 0.0, 1.0) * 5.0) / 5.0
	if black > 0.0:
		ci.draw_rect(area, Color(Color.BLACK, black))


## O letreiro entra pela esquerda e sai pela direita.
func _draw_card(ci: CanvasItem, area: Rect2, split: bool) -> void:
	var enter := 1.0 - pow(1.0 - clampf((time - 0.15) / 0.4, 0.0, 1.0), 3.0)
	var leave := pow(clampf((time - CARD_OUT) / 0.3, 0.0, 1.0), 2.0)
	if enter <= 0.0 or leave >= 1.0:
		return
	var slide := (enter - 1.0 + leave) * area.size.x
	var font_size := 16 if split else 32
	if UiKit.text_width(place, font_size) > area.size.x - 16.0:
		font_size = 16
	var c := Vector2(area.get_center().x + slide, area.position.y + area.size.y * BAR_H)
	if split:
		c.y = area.get_center().y - 28.0
	PixelFont.draw_outlined(ci, c + Vector2(0, 13), detail, 8, UiKit.ICE, 0)
	var name_y := 37.0 if font_size == 32 else 29.0
	UiKit.bold_outlined(ci, c + Vector2(0, name_y), place, font_size, UiKit.ACCENT, 0)
	# Ícone e texto do clima centrados juntos.
	var text_w := UiKit.text_width(condition, 8)
	var x := floorf(c.x - (ICON + 4.0 + text_w) / 2.0)
	UiKit.icon(ci, icon, Vector2(x, c.y + name_y + 3.0))
	var text_at := Vector2(x + ICON + 4.0, c.y + name_y + 18.0)
	PixelFont.draw_outlined(ci, text_at, condition, 8, UiKit.ICE)
