extends CanvasLayer
## Autoload `ScreenFx`: efeitos de tela opcionais por cima de tudo.
## Modos: 0 desligado (padrão), 1 suave (brilho nas luzes e vinheta),
## 2 CRT (linhas de varredura, máscara de fósforo, brilho e vinheta).
## No CRT a janela passa a desenhar na resolução da tela (escala inteira
## mantida), para as linhas ficarem mais finas que um pixel do jogo.

enum Mode { OFF, SOFT, CRT }

const SHADER_PATH := "res://shaders/screen_fx.gdshader"
const NAMES: Array[String] = ["DESLIGADO", "SUAVE", "CRT"]

var mode := Mode.OFF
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
	mode = clampi(value, Mode.OFF, Mode.CRT) as Mode
	if _rect == null:
		return
	_rect.visible = mode != Mode.OFF
	var window := get_window()
	if window != null:
		window.content_scale_mode = (
			Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
			if mode == Mode.CRT
			else Window.CONTENT_SCALE_MODE_VIEWPORT
		)
	var crt := mode == Mode.CRT
	_material.set_shader_parameter("bloom", 0.55 if mode != Mode.OFF else 0.0)
	_material.set_shader_parameter("vignette", 0.35 if crt else 0.25)
	_material.set_shader_parameter("scanlines", 0.45 if crt else 0.0)
	_material.set_shader_parameter("mask", 0.12 if crt else 0.0)
