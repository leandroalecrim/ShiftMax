class_name RivalTalk
extends Control
## Balões de fala dos rivais: quem ultrapassa o jogador provoca e quem é
## ultrapassado reclama (ou elogia), conforme o estilo do piloto
## (`data/rival_lines.json`).
##
## O balão acompanha o carro na pista; quando ele fica para trás, o balão espera na
## beira da tela por onde ele sumiu. Aparece um por vez, com intervalo entre um e
## outro, para não tapar a corrida.

const PATH := "res://data/rival_lines.json"
const NO_STYLE := "veteran"  ## Falas de quem não tem estilo.
const DURATION := 2.2  ## Segundos na tela.
const POP := 0.12  ## Entrada e saída.
const PAUSE := 4.0  ## Entre um balão e o seguinte.
const SAME_RIVAL := 25.0  ## Até o mesmo piloto falar de novo.
const QUIET_START := 4.0  ## Depois da largada, com todos os carros juntos.
const REACH := 6.0 * Track.SEGMENT_LENGTH  ## Distância em que uma troca de lado conta.
const HEIGHT := 0.62  ## Altura do carro, em larguras dele.
const TAIL := 5.0
const MARGIN := 4.0
const HUD_COLUMN := 62.0  ## Volta e posição, à direita.
const HUD_BOTTOM := 82.0

static var _lines := {}

var text := ""
var speaker: Racer
var _left := 0.0
var _wait := 0.0
var _gaps := {}  ## {rival: distância até ele no tique anterior}.
var _spoke := {}  ## {rival: hora da prova em que falou}.
var _tip := Vector2.ZERO  ## Ponta do balão, em pixels do painel.
var _rng := RandomNumberGenerator.new()


static func lines() -> Dictionary:
	if _lines.is_empty():
		_lines = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _lines


## Falas de [param pilot] ao passar ([param event] "pass") ou ser passado ("passed").
static func lines_of(pilot: String, event: String) -> Array:
	return lines()[String(Rivals.find(pilot).get("style", NO_STYLE))][event]


func is_active() -> bool:
	return _left > 0.0


## Acompanha [param racer] a cada tique de física.
func update_from(race: Race, racer: Racer, delta: float) -> void:
	_left = maxf(_left - delta, 0.0)
	_wait = maxf(_wait - delta, 0.0)
	var length := race.track.length()
	var passer: Racer = null
	var event := ""
	for rival in race.racers:
		if rival.is_player:
			continue
		var gap := racer.gap_to(rival, length)
		var before: float = _gaps.get(rival, gap)
		if is_zero_approx(gap):
			continue  # Lado a lado: ainda não trocaram de posição.
		_gaps[rival] = gap
		if signf(gap) == signf(before) or absf(gap) > REACH or absf(before) > REACH:
			continue
		if not rival.car.is_tumbling() and _may_speak(rival, race.clock):
			passer = rival
			event = "pass" if gap > 0.0 else "passed"
	if passer and race.state == Race.State.RUNNING and race.clock > QUIET_START:
		if not racer.finished and not racer.car.is_tumbling():
			say(passer, event, race.clock)
	visible = is_active() and not racer.finished
	queue_redraw()


func _may_speak(rival: Racer, clock: float) -> bool:
	return _wait <= 0.0 and clock - float(_spoke.get(rival, -INF)) >= SAME_RIVAL


func say(rival: Racer, event: String, clock := 0.0) -> void:
	var options := lines_of(rival.name, event).filter(func(t: String) -> bool: return t != text)
	text = options[_rng.randi() % options.size()]
	speaker = rival
	_left = DURATION
	_wait = DURATION + PAUSE
	_spoke[rival] = clock
	# Até o carro aparecer na câmera, o balão fica do lado dele.
	_tip = Vector2(size.x * (0.5 + 0.3 * signf(rival.car.x)), size.y * 0.7)


## Prende a ponta do balão em cima do carro, na posição do quadro em desenho.
func follow(road: RoadRenderer, track: Track, alpha: float) -> void:
	if not is_active() or road.projected.is_empty():
		return
	var z := speaker.render_z(alpha, track.length())
	var ahead: int = track.find_segment(z).index - int(road.projected[0].seg.index)
	ahead = posmod(ahead, track.segments.size())
	if ahead >= road.projected.size():
		return  # Já ficou para trás.
	var item := road.projected[ahead]
	if item.p1.depth <= road.camera_depth:
		return
	var at := RoadPatches.point_at(item, fposmod(z, Track.SEGMENT_LENGTH) / Track.SEGMENT_LENGTH)
	var width: float = CarPhysics.CAR_WIDTH * at.w
	var top := Vector2(at.x + at.w * speaker.render_x(alpha), at.y - width * HEIGHT)
	_tip = (top + road.position) / PixelDetail.factor


func _draw() -> void:
	if not is_active():
		return
	var shown := minf((DURATION - _left) / POP, _left / POP)
	modulate.a = clampf(shown, 0.0, 1.0)
	var half := Vector2(UiKit.text_width(text, 8) + 14, 13) / 2.0
	# Fica abaixo dos avisos do centro e dentro da tela.
	var low := size.y / 2.0 - RaceNotice.ABOVE_CENTER + half.y + 3.0
	var y := clampf(_tip.y - TAIL - half.y, low, size.y - half.y - TAIL - MARGIN)
	# Na tela dividida, a volta e a posição descem até a altura dos carros.
	var right := size.x - (HUD_COLUMN if y - half.y < HUD_BOTTOM else MARGIN)
	var x := maxf(minf(_tip.x, right - half.x), half.x + MARGIN)
	var center := Vector2(x, y)
	Showroom.speech(self, center.floor(), text, _tip.x - 2.0, UiKit.INK, true)
