extends CanvasLayer
## Autoload `ScreenFx`: efeitos de tela opcionais por cima de tudo.
## Modos: 0 desligado (padrão), 1 suave (brilho nas luzes e vinheta),
## 2 CRT (linhas de varredura, máscara de fósforo, brilho e vinheta),
## 3 16 bits (cores limitadas às 512 de um console de 16 bits: 8 níveis por
## canal, como o hardware da época) e 4 16 bits + CRT.
## No CRT a janela passa a desenhar na resolução da tela (escala inteira
## mantida), para as linhas ficarem mais finas que um pixel do jogo.

enum Mode { OFF, SOFT, CRT, RETRO, RETRO_CRT }

## Os 8 níveis de saída por canal do DAC de um console de 16 bits (iguais aos
## do shader).
const LEVELS: Array[float] = [0.0, 0.204, 0.341, 0.455, 0.565, 0.675, 0.808, 1.0]
const SHADER_PATH := "res://shaders/screen_fx.gdshader"
const NAMES: Array[String] = ["DESLIGADO", "SUAVE", "CRT", "16 BITS", "16 BITS + CRT"]

var mode := Mode.OFF
## A corrida em definição alta também precisa da janela na resolução da tela.
var sharp := false:
	set(value):
		sharp = value
		_apply_scale_mode()
var _rect: ColorRect
var _material: ShaderMaterial


func _ready() -> void:
	layer = 120
	_material = ShaderMaterial.new()
	_material.shader = load(SHADER_PATH)
	_rect = ColorRect.new()
	_rect.material = _material
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)
	set_mode(mode)


func set_mode(value: int) -> void:
	mode = clampi(value, Mode.OFF, Mode.RETRO_CRT) as Mode
	if _rect == null:
		return
	_rect.visible = mode != Mode.OFF
	var crt := is_crt()
	_apply_scale_mode()
	var glow := mode == Mode.SOFT or crt
	_material.set_shader_parameter("levels_9bit", is_retro())
	_material.set_shader_parameter("bloom", 0.55 if glow else 0.0)
	_material.set_shader_parameter("vignette", (0.35 if crt else 0.25) if glow else 0.0)
	_material.set_shader_parameter("scanlines", 0.45 if crt else 0.0)
	_material.set_shader_parameter("mask", 0.12 if crt else 0.0)


func _apply_scale_mode() -> void:
	var window := get_window() if is_inside_tree() else null
	if window == null:
		return
	window.content_scale_mode = (
		Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		if sharp or is_crt()
		else Window.CONTENT_SCALE_MODE_VIEWPORT
	)


func is_crt() -> bool:
	return mode == Mode.CRT or mode == Mode.RETRO_CRT


## Cores limitadas à grade de 9 bits (modos 16 BITS).
func is_retro() -> bool:
	return mode == Mode.RETRO or mode == Mode.RETRO_CRT


## Leva [param c] à cor mais próxima da grade de 9 bits, como o shader faz.
static func to_9bit(c: Color) -> Color:
	return Color(_level(c.r), _level(c.g), _level(c.b), c.a)


static func _level(v: float) -> float:
	var best := 0.0
	for level in LEVELS:
		if absf(v - level) < absf(v - best):
			best = level
	return best
