shader_type canvas_item;
// Ar quente sobre o asfalto (HeatShimmer): desloca cada linha da imagem já
// desenhada até um pixel do jogo para o lado, mais forte no meio da faixa.

uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float strength = 1.0;
uniform float clock = 0.0;
uniform float pixel = 1.0; // pixels de desenho por pixel do jogo (PixelDetail)

void fragment() {
	float row = floor(FRAGCOORD.y / pixel);
	float wave = sin(row * 0.6 + clock * 9.0) + 0.4 * sin(row * 0.27 - clock * 6.0);
	float shift = floor(wave * sin(UV.y * PI) * strength * 1.1 * pixel + 0.5);
	COLOR = vec4(texture(screen, SCREEN_UV + vec2(shift * SCREEN_PIXEL_SIZE.x, 0.0)).rgb, 1.0);
}
