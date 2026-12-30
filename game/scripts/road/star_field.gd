class_name StarField
extends RefCounted
## Estrelas do céu limpo da noite.

const COUNT := 60
const PARALLAX := 0.2


## Espalha as estrelas num céu de [param size] pixels de largura até [param horizon].
## [param pitch] é quanto o horizonte saiu do lugar e [param top], o quanto a estrada
## desceu na tela: se sobra céu em cima, elas se repetem lá.
static func draw(
	ci: CanvasItem,
	size: Vector2,
	horizon: float,
	shift: float,
	pitch: float,
	alpha: float,
	top: float
) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var px := float(PixelDetail.factor)
	for i in COUNT:
		var sx := fposmod(rng.randf() * size.x * 2.0 - shift * PARALLAX, size.x)
		var sy := rng.randf() * horizon * 0.85 + pitch
		var c := Color(1, 1, 1, rng.randf_range(0.3, 0.9) * alpha)
		ci.draw_rect(Rect2(floorf(sx), floorf(sy), px, px), c)
		if top + pitch > 0.0:
			ci.draw_rect(Rect2(floorf(sx), floorf(sy - horizon * 0.85), px, px), c)
