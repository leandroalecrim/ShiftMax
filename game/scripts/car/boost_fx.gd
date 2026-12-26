class_name BoostFx
extends RefCounted
## Impulso do nitro e do turbo da pista, visto pela câmera do jogador.
##
## Na ignição o carro salta à frente, um anel de choque se abre e o fogo sai
## grande dos escapamentos. Durante o impulso a câmera abre o ângulo (o carro
## fica menor e a pista corre mais), riscos de velocidade saem do horizonte,
## o fogo fica firme e deixa dois rastros no asfalto. No fim o fogo falha e a
## câmera volta aos poucos. O nitro é azul e o turbo, laranja.
##
## [member back] fica entre a estrada e o carro; [member front], sobre o carro.

const LENS := 0.15  ## Quanto a câmera abre no impulso.
const LUNGE := 0.13  ## Quanto o carro salta à frente na ignição.
const LUNGE_TIME := 0.55
const ATTACK := 5.0  ## Por segundo: entrada do efeito.
const RELEASE := 1.6
const RING_TIME := 0.28
const BURST_TIME := 0.35  ## Fogo maior logo depois da ignição.
const SPUTTER := 0.35  ## Segundos finais em que o fogo falha.
const SHAKE_TIME := 0.4
const LINES := 34
const LINE_SPEED := 1.9
const TRAIL_WIDTH := 7.0

## Do miolo para fora: [núcleo, meio, borda, halo].
const BLUE: Array[Color] = [Color("ffffff"), Color("a8f0ff"), Color("3fa9ff"), Color("2a4fe0")]
const ORANGE: Array[Color] = [Color("ffffff"), Color("fff08a"), Color("ff9a1f"), Color("e8361c")]
const FLAME_SIZE := Vector2(8.0, 11.0)  ## Meia largura e comprimento, na escala 1.

var level := 0.0  ## Força do efeito (0 a 1).
var since := 99.0  ## Segundos desde a ignição.
var back := Node2D.new()
var front := Node2D.new()
var _car_view: CarView
var _colors := BLUE
var _left := 0.0  ## Segundos de impulso que restam.
var _boosts := 0
var _time := 0.0
## Ponto para onde a pista some e base da tela (veja [method place]).
var _vanish := Vector2(160, 112)
var _screen := Vector2(320, 224)


func _init(car_view: CarView) -> void:
	_car_view = car_view
	back.draw.connect(_draw_back)
	front.draw.connect(_draw_front)


## Acompanha o carro a cada tique de física. Devolve verdadeiro na ignição.
func update_from(car: CarPhysics, delta: float) -> bool:
	_time += delta
	since += delta
	_left = car.turbo_time if car.turbo_time > 0.0 else car.nitro_time
	var active := car.is_boosting() and not car.is_tumbling()
	level = move_toward(level, 1.0 if active else 0.0, (ATTACK if active else RELEASE) * delta)
	if not active:
		_left = 0.0
	var ignited := car.boost_count != _boosts and active
	_boosts = car.boost_count
	if ignited:
		since = 0.0
		level = maxf(level, 0.3)
	if active:
		_colors = ORANGE if car.turbo_time > 0.0 else BLUE
	back.queue_redraw()
	front.queue_redraw()
	return ignited


## Cores do impulso atual, do miolo para fora.
func colors() -> Array[Color]:
	return _colors


## Abertura da câmera: multiplica o tamanho de tudo na estrada.
func lens() -> float:
	return 1.0 - LENS * smoothstep(0.0, 1.0, level)


## Tamanho extra do carro: encolhe enquanto salta à frente na ignição.
func lunge() -> float:
	if since >= LUNGE_TIME:
		return 1.0
	var t := since / LUNGE_TIME
	return 1.0 - LUNGE * sin(PI * pow(t, 0.55))


## Tremor vertical da tela logo depois da ignição, em pixels.
func shake() -> Vector2:
	if since >= SHAKE_TIME:
		return Vector2.ZERO
	var k := 2.5 * (1.0 - since / SHAKE_TIME)
	return Vector2(0.0, roundf(sin(since * 71.0 + 1.0) * k * PixelDetail.factor))


## Informa onde a pista some ([param vanish]) numa tela de [param screen] pixels.
func place(vanish: Vector2, screen: Vector2) -> void:
	_vanish = vanish
	_screen = screen


## Meio da base do carro na tela.
func _foot() -> Vector2:
	return _car_view.position + _car_view.base_point()


func _draw_back() -> void:
	if level <= 0.0:
		return
	_draw_lines()
	if _burning():
		_draw_trails()


## Riscos de velocidade: saem de perto do horizonte e aceleram para as bordas.
func _draw_lines() -> void:
	var reach := _screen.length() * 0.62
	for i in LINES:
		var seed_a := fposmod(i * 0.618034, 1.0)
		var seed_b := fposmod(i * 0.754878 + 0.31, 1.0)
		var t := fposmod(seed_b + _time * LINE_SPEED * (0.75 + 0.5 * seed_a), 1.0)
		var dir := Vector2.from_angle(TAU * (i + seed_b * 0.8) / LINES)
		# No céu os riscos começam mais longe e são mais fracos.
		var sky := maxf(0.0, -dir.y)
		var from := reach * lerpf(0.3 + 0.15 * sky, 0.95, t * t)
		var length := reach * lerpf(0.12, 0.42, t)
		var alpha := lerpf(0.95, 0.55, sky) * level * smoothstep(0.0, 0.3, t)
		var color := Color.WHITE if i % 3 else _colors[1]
		var a := _vanish + dir * from
		# Fino e apagado perto do horizonte, forte na ponta de fora.
		back.draw_polyline_colors(
			PackedVector2Array([a, a + dir * length]),
			PackedColorArray([Color(color, alpha * 0.25), Color(color, alpha)]),
			(2.0 if t > 0.6 else 1.0) * PixelDetail.factor
		)


## Rastro de luz no asfalto, dos escapamentos até a base da tela.
func _draw_trails() -> void:
	var foot := _foot()
	var k := _car_view.car_scale
	var flicker := 0.8 + 0.2 * sin(_time * 60.0)
	for pipe in _pipes():
		var from := Vector2(foot.x + pipe.x * k, foot.y - 1.0)
		var away := (from - _vanish).normalized()
		if away.y <= 0.1:
			continue
		var to := from + away * ((_screen.y + 8.0 - from.y) / away.y)
		for ring: Array in [[1.0, _colors[3], 0.35], [0.45, _colors[1], 0.6]]:
			var w: float = TRAIL_WIDTH * k * ring[0]
			var near := Color(ring[1], ring[2] * level * flicker)
			var points := PackedVector2Array(
				[
					from + Vector2(-w * 0.5, 0),
					from + Vector2(w * 0.5, 0),
					to + Vector2(w, 0),
					to + Vector2(-w, 0),
				]
			)
			var gone := Color(near, near.a * 0.25)
			back.draw_polygon(points, PackedColorArray([near, near, gone, gone]))


func _draw_front() -> void:
	if since < RING_TIME:
		_draw_ring(since / RING_TIME)
	if not _burning():
		return
	var foot := _foot()
	var k := _car_view.car_scale
	var burst := 1.0 + 1.1 * maxf(0.0, 1.0 - since / BURST_TIME)
	for pipe in _pipes():
		draw_flame(front, foot + pipe * k, k * burst, _colors, _time + pipe.x)


## O fogo falha (pisca) no fim do impulso.
func _burning() -> bool:
	if _left <= 0.0:
		return false
	return _left > SPUTTER or fmod(_left, 0.1) > 0.045


func _pipes() -> Array[Vector2]:
	return CarSprite.points("exhausts", _car_view.model, _car_view.lean())


## Anel de choque que se abre em volta da traseira do carro.
func _draw_ring(t: float) -> void:
	var k := _car_view.car_scale
	var center := _foot() + Vector2(0, -14.0 * k)
	var radius := lerpf(14.0, 78.0, 1.0 - pow(1.0 - t, 2.0)) * k
	var px := float(PixelDetail.factor)
	var points := PackedVector2Array()
	for i in 41:
		points.append(center + Vector2.from_angle(TAU * i / 40.0) * Vector2(radius, radius * 0.5))
	front.draw_polyline(points, Color(_colors[2], 0.7 * (1.0 - t)), (4.0 * (1.0 - t) + 1.0) * px)
	front.draw_polyline(points, Color(_colors[0], 0.9 * (1.0 - t)), px)


## Jato de um escapamento em [param at]: camadas em gota, em linhas de pixels
## inteiros, que tremem com [param time].
static func draw_flame(
	ci: CanvasItem, at: Vector2, k: float, colors: Array[Color], time: float
) -> void:
	var wave := 0.85 + 0.15 * sin(time * 71.0) + 0.12 * sin(time * 113.0)
	for layer: Array in [[1.0, 3, 0.45], [0.78, 2, 0.95], [0.52, 1, 0.97], [0.28, 0, 0.97]]:
		var grow: float = layer[0]
		var half := FLAME_SIZE.x * k * grow
		var tail := FLAME_SIZE.y * k * grow * wave
		var color := Color(colors[layer[1]], layer[2])
		var top := roundi(-half * 0.8)
		for y in range(top, maxi(top + 1, roundi(tail))):
			# Redondo em cima e em ponta embaixo.
			var v := y / half / 0.8 if y < 0 else y / tail
			var w := half * (sqrt(maxf(0.0, 1.0 - v * v)) if y < 0 else pow(1.0 - v, 0.7))
			w = maxf(1.0, roundf(w))
			ci.draw_rect(Rect2(roundf(at.x) - w, roundf(at.y) + y, w * 2.0, 1.0), color)


## Fogo do nitro de outro carro, visto na estrada.
static func draw_on_car(
	ci: CanvasItem, foot: Vector2, scale: float, model: int, lean: float, turbo: bool, time: float
) -> void:
	if scale * CarSprite.BASE_WIDTH < 5.0:
		return
	for pipe in CarSprite.points("exhausts", model, lean):
		draw_flame(ci, foot + pipe * scale, scale, ORANGE if turbo else BLUE, time + pipe.x)
