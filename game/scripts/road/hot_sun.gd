class_name HotSun
extends Node2D
## Sol forte (campo `heat` do clima em `data/weather.json`): o disco do sol, o
## brilho que cresce quando a pista aponta para ele e as miragens no asfalto.
##
## O nó desenha só o brilho, por cima da cena; o sol e as miragens são
## desenhados pelo [RoadRenderer], atrás do fundo e no chão. O ar tremendo
## fica em [HeatShimmer]. Tudo some à noite (veja [method RoadRenderer.heat_level]).

const SUN_CORE := Color("fffbe6")
const SUN_RIM := Color("ffe27a")
const HALO := Color(1.0, 0.93, 0.66, 0.09)
const SUN_RADIUS := 0.13  ## Raio do disco, em fração da altura do céu.
const SUN_HEIGHT := 0.4  ## Centro do disco, a partir do alto do céu.
const SUN_START := 0.2  ## Na largada, à direita do centro (fração da tela).
const SUN_LOOP := 2.4  ## Telas até o sol dar a volta e reaparecer.
const SUN_PARALLAX := 0.5  ## Anda junto com a camada distante do fundo.
## Distância do centro (fração da tela) em que o sol já não ofusca.
const GLARE_REACH := 0.6
const WASH := Color(1.0, 0.93, 0.7, 0.13)  ## Clareia a tela de frente para o sol.
## Reflexos na lente, do sol até o lado oposto: posição na linha que passa
## pelo centro (1 = o sol), raio em fração da altura e cor.
const FLARES := [
	[0.45, 0.035, Color(1.0, 0.86, 0.5, 0.13)],
	[0.15, 0.018, Color(0.7, 1.0, 0.8, 0.13)],
	[-0.35, 0.05, Color(1.0, 0.75, 0.45, 0.09)],
	[-0.7, 0.026, Color(0.7, 0.85, 1.0, 0.12)],
]
const MIRAGE_NEAR := 2600.0  ## Mais perto que isto a miragem já sumiu...
const MIRAGE_FULL := 6000.0  ## ...e daqui em diante aparece inteira.
const MIRAGE_ALPHA := 0.8
const MIRAGE_SPAN := 14  ## Segmentos entre uma poça possível e a seguinte.

var level := 0.0  ## Força do sol agora (0 a 1).
var sun := Vector2.ZERO  ## Onde o sol está na tela.


## Lado da tela em que o sol está, com o fundo deslocado [param shift] pixels.
static func sun_x(shift: float, width: float) -> float:
	var span := width * SUN_LOOP
	var x := width * SUN_START - shift * SUN_PARALLAX
	return width / 2.0 + fposmod(x + span / 2.0, span) - span / 2.0


## Quanto o sol em [param x] ofusca (0 a 1): máximo no centro da tela.
static func glare_at(x: float, width: float) -> float:
	return 1.0 - smoothstep(0.0, GLARE_REACH, absf(x / width - 0.5))


static func draw_sun(ci: CanvasItem, at: Vector2, radius: float, strength: float) -> void:
	for ring: float in [3.4, 2.9, 2.4, 1.9, 1.4]:
		ci.draw_circle(at, roundf(radius * ring), Color(HALO, HALO.a * strength))
	# Abaixo de 0,9 para não cair na faixa de alfa que marca os carros.
	var alpha := 1.0 if strength >= 1.0 else strength * 0.9
	ci.draw_circle(at, roundf(radius), Color(SUN_RIM, alpha))
	ci.draw_circle(at, roundf(radius * 0.82), Color(SUN_CORE, alpha))


## Poça de miragem no segmento [param index], a [param depth] unidades da
## câmera: x e y são as bordas na pista (±1) e z a opacidade (0 = sem poça).
static func mirage(index: int, depth: float) -> Vector3:
	var seen := smoothstep(MIRAGE_NEAR, MIRAGE_FULL, depth)
	if seen <= 0.0:
		return Vector3.ZERO
	var h := absi(hash(index / MIRAGE_SPAN))
	if h % 5 > 2:
		return Vector3.ZERO
	# Meia elipse de cada lado do meio da poça.
	var length := 6 + h / 5 % 7
	var t := (index % MIRAGE_SPAN + 0.5) / length
	if t >= 1.0:
		return Vector3.ZERO
	var half := (0.3 + (h / 50 % 10) * 0.035) * sqrt(1.0 - pow(2.0 * t - 1.0, 2.0))
	var middle := (h / 500 % 10 - 4.5) * 0.09
	return Vector3(
		clampf(middle - half, -0.94, 0.94), clampf(middle + half, -0.94, 0.94), seen * MIRAGE_ALPHA
	)


func update_from(road: RoadRenderer) -> void:
	level = road.heat_level()
	visible = level > 0.0
	if visible:
		sun = road.sun_point() + road.position
		queue_redraw()


func _draw() -> void:
	var size := get_viewport_rect().size
	var glare := glare_at(sun.x, size.x) * level
	if glare <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(WASH, WASH.a * glare))
	var center := size / 2.0
	for flare: Array in FLARES:
		var at := (center + (sun - center) * float(flare[0])).round()
		var color: Color = flare[2]
		draw_circle(at, roundf(size.y * float(flare[1])), Color(color, color.a * glare))


## Poça de miragem: o céu refletido no asfalto quente, só ao longe.
static func draw_mirage(road: RoadRenderer, item: Dictionary) -> void:
	var pool := mirage(item.seg.index, item.p1.depth)
	var alpha := pool.z * road.heat_level()
	if alpha <= 0.0:
		return
	var sky: Color = road.palette.sky_top.lerp(road.palette.sky_horizon, 0.75)
	road.strip(item, pool.x, pool.y, pool.x, pool.y, Color(sky, alpha))
