extends Node
## Autoload `Display`: escolhe a resolução interna conforme a janela.
##
## O jogo é desenhado em pixels grandes (escala inteira). A altura base é
## 224 px; a largura acompanha a proporção da tela, de 4:3 até ultrawide
## 21:9, e a altura cresce um pouco em telas mais altas (ex.: 1080p = 480x270).
## O app de Android fica sempre deitado (ver `window/handheld/orientation`). Na
## versão web, com o celular em pé, a altura cresce mais: os menus ficam no meio
## e, na corrida, a estrada fica em cima e os controles de toque embaixo. Fora
## desses limites sobram faixas pretas, mas o jogo nunca estica nem corta.
## Modos fixos: 4:3 clássico (320x224) e 16:9 (400x224).

## A resolução interna ou a ampliação dela mudou.
signal size_changed(size: Vector2i)

enum Mode { AUTO, CLASSIC, WIDE }

const NAMES: Array[String] = ["AUTOMÁTICO", "4:3 CLÁSSICO", "16:9"]
const BASE := Vector2i(320, 224)  ## Tamanho mínimo; telas e menus partem dele.
const MAX_SIZE := Vector2i(640, 272)  ## 21:9 e 1080p cabem inteiros.
const MAX_PORTRAIT := 2.2  ## Altura máxima / largura com a tela em pé.
const WIDE_SIZE := Vector2i(400, 224)
## Na web, no máximo quantos tiques de física por quadro. O normal do Godot (8)
## vira uma bola de neve numa máquina lenta: cada quadro atrasado pede mais tiques, que
## atrasam mais o seguinte. Abaixo de 20 quadros por segundo a corrida fica um pouco
## mais lenta, em vez de travar.
const WEB_MAX_TICKS := 3

var mode := Mode.AUTO
var size := BASE  ## Resolução interna atual.
var zoom := 1  ## Quantas vezes a resolução interna é ampliada na janela.
var high_detail := true  ## Opção "Definição": corrida em definição alta.


func _ready() -> void:
	if OS.has_feature("web"):
		Engine.max_physics_steps_per_frame = WEB_MAX_TICKS
	get_tree().root.size_changed.connect(_refresh)
	_refresh()


func set_mode(value: int) -> void:
	mode = clampi(value, Mode.AUTO, Mode.WIDE) as Mode
	_refresh()


## Resolução interna para uma janela de [param window] pixels.
static func size_for(window: Vector2i, p_mode: int = Mode.AUTO) -> Vector2i:
	match p_mode:
		Mode.CLASSIC:
			return BASE
		Mode.WIDE:
			return WIDE_SIZE
	if window.x <= 0 or window.y <= 0:
		return BASE
	# Maior escala inteira em que o tamanho mínimo ainda cabe.
	var s := maxi(1, mini(window.x / BASE.x, window.y / BASE.y))
	var w := clampi(window.x / s, BASE.x, MAX_SIZE.x)
	var max_h := maxi(MAX_SIZE.y, int(w * MAX_PORTRAIT))
	return Vector2i(w, clampi(window.y / s, BASE.y, max_h))


## Maior ampliação inteira de [param content] que cabe em [param window].
static func zoom_for(window: Vector2i, content: Vector2i) -> int:
	return maxi(1, mini(window.x / content.x, window.y / content.y))


## Pixels internos tapados pela câmera ou pelos cantos da tela à esquerda (x) e
## à direita (y). Só o Android informa.
func side_insets() -> Vector2:
	if not OS.has_feature("android"):
		return Vector2.ZERO
	return insets_for(get_window().size.x, DisplayServer.get_display_safe_area(), size.x, zoom)


## Parte de [param safe] (área livre, em pixels da janela) que falta de cada
## lado do jogo, descontadas as faixas pretas.
static func insets_for(window_w: int, safe: Rect2i, content_w: int, p_zoom: int) -> Vector2:
	if safe.size.x <= 0:
		return Vector2.ZERO
	var bar := (window_w - content_w * p_zoom) / 2.0
	var cut := Vector2(safe.position.x, window_w - safe.end.x)
	return ((cut - Vector2(bar, bar)) / p_zoom).max(Vector2.ZERO)


## Fator do [PixelDetail] para a corrida nesta janela.
func race_detail() -> int:
	return PixelDetail.for_zoom(zoom) if high_detail else 1


## Verdadeiro com a tela em pé (mais alta que larga).
func is_portrait() -> bool:
	return size.y > size.x


## Deslocamento para centralizar um conteúdo de [param content] pixels.
static func center_offset(screen: Vector2, content: Vector2 = Vector2(BASE)) -> Vector2:
	return ((screen - content) / 2.0).max(Vector2.ZERO).floor()


func _refresh() -> void:
	var window := get_window()
	if window == null:
		return
	var new_size := size_for(window.size, mode)
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	if window.content_scale_size != new_size:
		window.content_scale_size = new_size
	var new_zoom := zoom_for(window.size, new_size)
	if new_size != size or new_zoom != zoom:
		size = new_size
		zoom = new_zoom
		size_changed.emit(size)
