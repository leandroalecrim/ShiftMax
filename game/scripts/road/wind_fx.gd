class_name WindFx
extends Node2D
## Folhas secas e poeira que a ventania leva pela tela, na força das
## [WindGusts] da corrida e na direção em que o vento sopra para este jogador:
## de um lado, de frente (saem do horizonte e crescem) ou pelas costas (vão
## para ele). Em pixels do jogo, como o [WeatherOverlay].

const LEAVES := 90
const STREAKS := 34
const LEAF_COLORS: Array[Color] = [
	Color("8a6a34"), Color("a8843c"), Color("6f7a34"), Color("7c4f2a"), Color("53692f")
]
const DUST := Color(0.86, 0.77, 0.6, 0.55)
const SPRAY := Color(0.8, 0.87, 0.95, 0.5)  ## No lugar da poeira, com chuva ou neve.
const HAZE := Color(0.8, 0.7, 0.52, 0.2)  ## Poeira no ar no auge da rajada.
const LEAF_SPEED := 210.0  ## Pixels por segundo na rajada forte.
const DEPTH_SPEED := 2.2  ## De frente ou por trás: afastamentos do horizonte por segundo.
const TURN := 1.6  ## Por segundo: o vento muda de lado aos poucos nas curvas.
const TOP := 0.2  ## As folhas voam daqui para baixo (fração da tela).
const SHADE := Color(0.05, 0.06, 0.12)

var gusts: WindGusts  ## Null = não venta.
var from := Vector2.ZERO  ## Direção agora (veja [method WindGusts.local]).
var center := Vector2.ZERO  ## Ponto de fuga da estrada, em pixels do jogo.
var speed_factor := 0.0  ## Velocidade do carro: as folhas vêm na direção dele.
var wet := 0.0  ## Chão molhado ou com neve (0 a 1): sem poeira.
var dim := 0.0  ## Escurecimento da cena (noite).
var _leaves: Array[Vector4] = []  ## x, y, tamanho e fase do giro.
var _streaks: Array[Vector3] = []  ## x, y e velocidade.
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	visible = false
	_rng.seed = 77


## Acompanha a direção do vento no segmento [param index].
func turn_to(index: int, dt: float) -> void:
	if gusts == null:
		return
	var target := gusts.local(index)
	from = target if from == Vector2.ZERO else from.lerp(target, minf(TURN * dt, 1.0))


## Vento de lado agora (-1 a 1), para a chuva e a neve.
func side() -> float:
	return from.x * gusts.strength() if gusts else 0.0


## Velocidade do que o vento leva em [param at], em pixels por segundo.
func _flow(at: Vector2, side_speed: float) -> Vector2:
	return Vector2(from.x * side_speed, 0.0) - (at - center) * from.y * DEPTH_SPEED


## Onde reaparece o que saiu da tela ou sumiu no horizonte: de frente para o
## vento, perto do ponto de fuga; pelas costas, nas beiras de baixo.
func _enter(size: Vector2) -> Vector2:
	if absf(from.x) > absf(from.y):
		var x := -8.0 if from.x > 0.0 else size.x + 8.0
		return Vector2(x, size.y * _rng.randf_range(TOP, 0.95))
	if from.y < 0.0:
		var away := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.04, 0.3)
		return center + away * Vector2(size.x, size.y * 0.7)
	return Vector2(_rng.randf() * size.x, size.y * _rng.randf_range(0.8, 1.0))


func _gone(at: Vector2, size: Vector2) -> bool:
	if not Rect2(Vector2.ZERO, size).grow(60.0).has_point(at):
		return true
	return from.y > 0.3 and at.distance_to(center) < size.y * 0.08


func step(dt: float) -> void:
	visible = gusts != null and gusts.level > 0.0
	if not visible:
		return
	scale = Vector2.ONE * PixelDetail.factor
	var size := get_viewport_rect().size / PixelDetail.factor
	if _leaves.is_empty():
		_scatter(size)
	var force := gusts.strength()
	for i in _leaves.size():
		var leaf := _leaves[i]
		# As de baixo estão mais perto da câmera: maiores e mais rápidas.
		var near := lerpf(0.5, 1.5, leaf.y / size.y)
		var flow := _flow(Vector2(leaf.x, leaf.y), LEAF_SPEED * near) * force * leaf.z
		# Com o vento pelas costas a folha acompanha o carro.
		var passing := 46.0 * speed_factor * near * (1.0 - clampf(from.y, 0.0, 1.0))
		leaf.x += flow.x * dt
		leaf.y += (flow.y + sin(leaf.w) * 26.0 + passing) * dt
		leaf.w += (4.0 + 7.0 * force) * dt
		if _gone(Vector2(leaf.x, leaf.y), size):
			var at := _enter(size)
			leaf.x = at.x
			leaf.y = at.y
		_leaves[i] = leaf
	for i in _streaks.size():
		var streak := _streaks[i]
		var at := Vector2(streak.x, streak.y)
		at += _flow(at, LEAF_SPEED * 1.7) * force * streak.z * dt
		if _gone(at, size):
			at = _enter(size)
			at.y = maxf(at.y, size.y * 0.45)
		streak.x = at.x
		streak.y = at.y
		_streaks[i] = streak
	queue_redraw()


func _scatter(size: Vector2) -> void:
	for i in LEAVES:
		var at := Vector2(_rng.randf() * size.x, size.y * _rng.randf_range(TOP, 1.0))
		_leaves.append(Vector4(at.x, at.y, _rng.randf_range(0.6, 1.2), _rng.randf() * TAU))
	for i in STREAKS:
		var at := Vector2(_rng.randf() * size.x, size.y * _rng.randf_range(0.5, 0.95))
		_streaks.append(Vector3(at.x, at.y, _rng.randf_range(0.7, 1.3)))


## Quantas folhas voam com o vento na força [param force].
static func leaf_count(force: float) -> int:
	return int(LEAVES * sqrt(clampf(force, 0.0, 1.0)))


func _draw() -> void:
	var size := get_viewport_rect().size / PixelDetail.factor
	var force := gusts.strength()
	var shade := clampf(dim, 0.0, 1.0) * 0.8
	draw_rect(
		Rect2(Vector2.ZERO, size),
		Color(HAZE.lerp(SHADE, shade), HAZE.a * force * force * (1.0 - wet))
	)
	var dust := DUST.lerp(SPRAY, wet)
	dust = Color(dust.lerp(SHADE, shade), dust.a * force)
	for streak in _streaks:
		var at := Vector2(streak.x, streak.y).floor()
		var flow := _flow(at, LEAF_SPEED * 1.7)
		# Curto perto do horizonte e comprido perto da câmera.
		var near := clampf(flow.length() / (LEAF_SPEED * 1.7), 0.1, 1.0)
		var long := lerpf(14.0, 70.0, force) * streak.y / size.y * near
		var way := flow.normalized() * long
		draw_line(at, (at + way).round(), dust, 1.0)
		# O miolo do risco é mais grosso.
		var down := Vector2(0, 1) if absf(way.x) > absf(way.y) else Vector2(1, 0)
		draw_line(at + (way * 0.3).round() + down, at + (way * 0.7).round() + down, dust, 1.0)
	for i in leaf_count(force):
		var leaf := _leaves[i]
		var big := roundf(lerpf(2.0, 5.0, clampf(leaf.y / size.y * 1.5 - 0.5, 0.0, 1.0)))
		# Girando, a folha aparece de frente, de lado e de quina.
		var turn := absf(cos(leaf.w))
		var shape := Vector2(big, maxf(1.0, roundf(big * turn)))
		if i % 2 == 0:
			shape = Vector2(shape.y, shape.x)
		var color := LEAF_COLORS[i % LEAF_COLORS.size()].lerp(SHADE, shade)
		var at := Vector2(leaf.x, leaf.y).floor()
		draw_rect(Rect2(at, shape), color)
		if shape.x > 2.0 and shape.y > 2.0:
			# Quinas aparadas e nervura, nas folhas grandes.
			draw_rect(Rect2(at + Vector2(-1, 1), Vector2(shape.x + 2.0, 1)), color)
			draw_rect(Rect2(at + Vector2(1, 1), Vector2(shape.x - 1.0, 1)), color.lightened(0.25))
