class_name HeatShimmer
extends Node2D
## Ar quente tremendo sobre o asfalto ao longe: uma faixa em volta do horizonte
## que balança a imagem já desenhada atrás dela, um pixel para cada lado.
## Fica entre a estrada e o carro do jogador, que não treme.

const ABOVE := 0.05  ## Quanto a faixa sobe do horizonte (fração da tela)...
const BELOW := 0.1  ## ...e quanto desce.
const STEPS_PER_SECOND := 15.0  ## Muda em passos, como uma animação de 16 bits.

var _clock := 0.0
var _band := Rect2()


func _init() -> void:
	var shader_material := ShaderMaterial.new()
	shader_material.shader = preload("res://shaders/heat_shimmer.gdshader")
	material = shader_material
	visible = false


func update_from(road: RoadRenderer, delta: float) -> void:
	var level := road.heat_level()
	visible = level > 0.0
	if not visible:
		return
	_clock = fposmod(_clock + delta, 3600.0)
	var size := get_viewport_rect().size
	var horizon := road.vanishing_point().y + road.position.y
	_band = Rect2(0, roundf(horizon - size.y * ABOVE), size.x, roundf(size.y * (ABOVE + BELOW)))
	var shader_material := material as ShaderMaterial
	shader_material.set_shader_parameter("strength", level)
	shader_material.set_shader_parameter("pixel", float(PixelDetail.factor))
	shader_material.set_shader_parameter(
		"clock", floorf(_clock * STEPS_PER_SECOND) / STEPS_PER_SECOND
	)
	queue_redraw()


func _draw() -> void:
	# Polígono com UV de 0 a 1, para o shader saber a altura dentro da faixa.
	var a := _band.position
	var b := _band.end
	draw_polygon(
		PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]),
		PackedColorArray([Color.WHITE]),
		PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])
	)
