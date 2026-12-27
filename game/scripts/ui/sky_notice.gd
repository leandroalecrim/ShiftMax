class_name SkyNotice
extends Control
## Aviso da mudança do tempo, no topo da tela, ao centro e sem texto: o ícone do
## céu de antes vira o do novo ([IconMorph]) e some sozinho.

const TIME := 3.2  ## Segundos na tela, com a entrada e a saída.
const HOLD := 0.7  ## Segundos com o ícone de antes parado...
const MORPH := 1.0  ## ...e até ele virar o novo.
const FADE_IN := 0.15
const FADE_OUT := 0.4
const TOP := 6.0  ## Distância do alto da tela.

var hold := false  ## Outro aviso ocupa o lugar: espera para entrar.
var _morph: IconMorph
var _age := TIME


## Mostra a mudança: [param icons] são o de antes e o novo (veja
## [method SkyChange.icons]).
func announce(icons: Array[String]) -> void:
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


func _draw() -> void:
	if is_active():
		_morph.draw(self, Vector2(floorf((size.x - IconMorph.SIZE) / 2.0), TOP), progress())
