class_name SkyNotice
extends Control
## Aviso da mudança do tempo, no topo da tela, ao centro e sem texto: o ícone do
## céu de antes vira o do novo ([IconMorph]) e some sozinho. Quando começa a
## ventar, uma seta pequena no canto do ícone aponta para onde o vento sopra,
## vista de quem dirige.

const TIME := 6.4  ## Segundos na tela, com a entrada e a saída.
const HOLD := 1.2  ## Segundos com o ícone de antes parado...
const MORPH := 1.0  ## ...e até ele virar o novo.
const FADE_IN := 0.15
const FADE_OUT := 0.4
const TOP := 6.0  ## Distância do alto da tela.
const ARROW_AT := Vector2(18, 18)  ## Centro da seta no ícone.
## Pixels da seta para a direita e na diagonal (direita e para baixo), a partir
## do centro; as outras direções são giros destas.
const ARROW_SIDE: Array[Vector2] = [
	Vector2(-3, 0),
	Vector2(-2, 0),
	Vector2(-1, 0),
	Vector2(0, 0),
	Vector2(1, 0),
	Vector2(2, 0),
	Vector2(3, 0),
	Vector2(1, -2),
	Vector2(2, -1),
	Vector2(1, 2),
	Vector2(2, 1)
]
const ARROW_DIAGONAL: Array[Vector2] = [
	Vector2(-2, -2),
	Vector2(-1, -1),
	Vector2(0, 0),
	Vector2(1, 1),
	Vector2(2, 2),
	Vector2(2, 1),
	Vector2(2, 0),
	Vector2(2, -1),
	Vector2(1, 2),
	Vector2(0, 2),
	Vector2(-1, 2)
]

var hold := false  ## Outro aviso ocupa o lugar: espera para entrar.
## Direção do vento para este jogador (veja [method WindGusts.local]).
var wind := Vector2.RIGHT
var _windy := false  ## O tempo novo é de vento: mostra a seta.
var _morph: IconMorph
var _age := TIME


## Mostra a mudança: [param icons] são o de antes e o novo (veja
## [method SkyChange.icons]). [param windy] liga a seta do vento.
func announce(icons: Array[String], windy := false) -> void:
	_windy = windy
	_morph = IconMorph.new(icons[0], icons[1])
	_age = 0.0
	modulate.a = 0.0


func step(delta: float) -> void:
	if not is_active() or (hold and _age == 0.0):
		return
	_age += delta
	modulate.a = opacity()
	queue_redraw()


## Está na tela ou à espera da vez.
func is_active() -> bool:
	return _age < TIME


func opacity() -> float:
	return minf(clampf(_age / FADE_IN, 0.0, 1.0), clampf((TIME - _age) / FADE_OUT, 0.0, 1.0))


## Quanto o ícone já virou o novo (0 a 1).
func progress() -> float:
	return clampf((_age - HOLD) / MORPH, 0.0, 1.0)


## A seta aparece quando o ícone termina de virar o da ventania.
func shows_arrow() -> bool:
	return _windy and is_active() and progress() >= 1.0


## Pixels da seta que aponta para [param toward] (x para a direita, y para
## frente), na mais próxima das oito direções. Para cima = pelas costas.
static func arrow_pixels(toward: Vector2) -> PackedVector2Array:
	var eighth := posmod(roundi(Vector2(toward.x, -toward.y).angle() / (PI / 4.0)), 8)
	var out := PackedVector2Array()
	for pixel in ARROW_SIDE if eighth % 2 == 0 else ARROW_DIAGONAL:
		for i in eighth / 2:
			pixel = Vector2(-pixel.y, pixel.x)
		out.append(pixel)
	return out


func _draw() -> void:
	if not is_active():
		return
	var at := Vector2(floorf((size.x - IconMorph.SIZE) / 2.0), TOP)
	_morph.draw(self, at, progress())
	if not shows_arrow():
		return
	var pixels := arrow_pixels(wind)
	for pixel in pixels:
		draw_rect(Rect2(at + ARROW_AT + pixel - Vector2.ONE, Vector2(3, 3)), UiKit.INK)
	for pixel in pixels:
		draw_rect(Rect2(at + ARROW_AT + pixel, Vector2.ONE), UiKit.ICE)
