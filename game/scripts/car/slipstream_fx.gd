class_name SlipstreamFx
extends RefCounted
## Vento do vácuo: riscos que saem dos lados do rival da frente e passam em
## volta do carro do jogador, como um túnel. Ficam mais fortes conforme o
## vácuo enche e azuis quando está cheio.
##
## [member node] fica entre a estrada e o carro do jogador.

const STREAKS := 28
const FLOW := 2.2  ## Vezes por segundo que o vento vai do rival ao jogador.
const RESPONSE := 5.0  ## Por segundo: entrada e saída do efeito.
const BODY := Vector2(48.0, 40.0)  ## Meia largura e altura do túnel, na escala 1.
const FULL_COLOR := Color("8fe6ff")

var level := 0.0  ## Força do efeito (0 a 1).
var node := Node2D.new()
var _ready_mix := 0.0  ## 0 = branco (enchendo), 1 = azul (cheio).
var _time := 0.0
## Base do rival e do jogador na tela: x, y e escala.
var _from := Vector3.ZERO
var _to := Vector3.ZERO


func _init() -> void:
	node.draw.connect(_draw)


## Acompanha o vácuo a cada tique de física.
func update_from(slipstream: Slipstream, delta: float) -> void:
	_time += delta
	var target := lerpf(0.25, 1.0, slipstream.charge) if slipstream.leader else 0.0
	level = move_toward(level, target, RESPONSE * delta)
	_ready_mix = move_toward(_ready_mix, 1.0 if slipstream.is_ready() else 0.0, RESPONSE * delta)
	node.queue_redraw()


## Informa a base do rival ([param from]) e a do jogador ([param to]) na tela,
## com a escala do desenho em z.
func place(from: Vector3, to: Vector3) -> void:
	_from = from
	_to = to


func _draw() -> void:
	if level <= 0.0:
		return
	var color := Color.WHITE.lerp(FULL_COLOR, _ready_mix)
	for i in STREAKS:
		# Do chão de um lado, por cima do teto, ao chão do outro.
		var angle := PI * (i + 0.5) / STREAKS
		var around := Vector2(-cos(angle) * BODY.x, -sin(angle) * BODY.y)
		var t := fposmod(_time * FLOW + i * 0.618034, 1.0)
		var a := _along(around, t * t)
		var b := _along(around, pow(minf(t + 0.16, 1.15), 2.0))
		var alpha := 0.95 * level * smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(0.85, 1.0, t))
		node.draw_polyline_colors(
			PackedVector2Array([a, b]),
			PackedColorArray([Color(color, alpha * 0.2), Color(color, alpha)]),
			PixelDetail.factor * (2.0 if t > 0.5 else 1.0)
		)


## Ponto do túnel a [param t] do caminho entre o rival (0) e o jogador (1).
func _along(around: Vector2, t: float) -> Vector2:
	var at := _from.lerp(_to, t)
	return Vector2(at.x, at.y) + around * at.z
