class_name WindFx
extends Node2D
## Folhas secas e poeira que a ventania leva pela tela, na força das
## [WindGusts] da corrida. Em pixels do jogo, como o [WeatherOverlay].

const LEAVES := 90
const STREAKS := 34
const LEAF_COLORS: Array[Color] = [
	Color("8a6a34"), Color("a8843c"), Color("6f7a34"), Color("7c4f2a"), Color("53692f")
]
const DUST := Color(0.86, 0.77, 0.6, 0.55)
const HAZE := Color(0.8, 0.7, 0.52, 0.2)  ## Poeira no ar no auge da rajada.
const LEAF_SPEED := 210.0  ## Pixels por segundo na rajada forte.
const TOP := 0.2  ## As folhas voam daqui para baixo (fração da tela).
const SHADE := Color(0.05, 0.06, 0.12)

var gusts: WindGusts  ## Null = não venta.
var speed_factor := 0.0  ## Velocidade do carro: as folhas vêm na direção dele.
var dim := 0.0  ## Escurecimento da cena (noite).
var _leaves: Array[Vector4] = []  ## x, y, tamanho e fase do giro.
var _streaks: Array[Vector3] = []  ## x, y e velocidade.
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	visible = false
	_rng.seed = 77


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
		leaf.x += gusts.side * LEAF_SPEED * force * near * leaf.z * dt
		leaf.y += (sin(leaf.w) * 26.0 + 46.0 * speed_factor * near) * dt
		leaf.w += (4.0 + 7.0 * force) * dt
		if leaf.y > size.y:
			leaf.y = size.y * _rng.randf_range(TOP, 0.6)
			leaf.x = _rng.randf() * size.x
		leaf.y = maxf(leaf.y, size.y * TOP)
		leaf.x = fposmod(leaf.x, size.x)
		_leaves[i] = leaf
	for i in _streaks.size():
		var streak := _streaks[i]
		streak.x += gusts.side * LEAF_SPEED * 1.7 * force * streak.z * dt
		if streak.x < -60.0 or streak.x > size.x + 60.0:
			streak.x = -60.0 if gusts.side > 0.0 else size.x + 60.0
			streak.y = size.y * _rng.randf_range(0.5, 0.95)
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
	draw_rect(Rect2(Vector2.ZERO, size), Color(HAZE.lerp(SHADE, shade), HAZE.a * force * force))
	var dust := Color(DUST.lerp(SHADE, shade), DUST.a * force)
	for streak in _streaks:
		var long := roundf(lerpf(14.0, 70.0, force) * streak.y / size.y)
		var at := Vector2(streak.x, streak.y).floor()
		draw_rect(Rect2(at, Vector2(long, 1)), dust)
		# O miolo do risco é mais grosso.
		draw_rect(Rect2(at + Vector2(roundf(long * 0.3), 1), Vector2(roundf(long * 0.4), 1)), dust)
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
