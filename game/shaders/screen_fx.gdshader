shader_type canvas_item;
// Efeitos de tela opcionais (Opções > Efeitos de tela): brilho nas luzes,
// vinheta e, no modo CRT, linhas de varredura e máscara de fósforo. Desenhado
// por cima de tudo pelo autoload ScreenFx.

uniform sampler2D screen_sharp : hint_screen_texture, filter_nearest;
uniform sampler2D screen_soft : hint_screen_texture, filter_linear;
uniform vec2 game_size = vec2(320.0, 224.0);
uniform float bloom = 0.0;          // força do brilho
uniform float bloom_threshold = 0.8;
uniform float vignette = 0.0;
uniform float scanlines = 0.0;      // 0 = sem linhas
uniform float mask = 0.0;           // máscara RGB de fósforo

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec3 c = texture(screen_sharp, SCREEN_UV).rgb;
	// Tamanho de um pixel do jogo em coordenadas de tela.
	vec2 texel = vec2(dFdx(SCREEN_UV.x) / dFdx(UV.x), dFdy(SCREEN_UV.y) / dFdy(UV.y)) / game_size;
	if (bloom > 0.0) {
		vec3 glow = vec3(0.0);
		float total = 0.0;
		for (int ring = 1; ring <= 3; ring++) {
			float r = float(ring) * 1.5;
			float w = 1.0 / float(ring);
			for (int k = 0; k < 8; k++) {
				float a = float(k) * 0.785398 + float(ring) * 0.39;
				vec3 s = texture(screen_soft, SCREEN_UV + vec2(cos(a), sin(a)) * r * texel).rgb;
				glow += max(s - vec3(bloom_threshold), vec3(0.0)) * w;
				total += w;
			}
		}
		// O halo vai para o entorno escuro; áreas já claras (neve, céu) quase
		// não mudam.
		c += glow / total * bloom * 4.0 * (1.0 - luma(c));
	}
	if (scanlines > 0.0) {
		// Cada linha do jogo vira um feixe: claro no meio, escuro nas bordas.
		float row = fract(UV.y * game_size.y);
		float beam = 1.0 - scanlines * pow(abs(row - 0.5) * 2.0, 2.0);
		// Linhas claras "abrem" um pouco o feixe, como num tubo de verdade.
		c *= mix(beam, 1.0, clamp(luma(c) - 0.6, 0.0, 0.4));
	}
	if (mask > 0.0) {
		int col = int(mod(FRAGCOORD.x, 3.0));
		vec3 m = vec3(col == 0 ? 1.0 : 1.0 - mask, col == 1 ? 1.0 : 1.0 - mask, col == 2 ? 1.0 : 1.0 - mask);
		c *= m * (1.0 + mask * 0.6);
	}
	if (vignette > 0.0) {
		vec2 d = UV - 0.5;
		c *= 1.0 - vignette * smoothstep(0.25, 0.75, length(d * vec2(1.0, 0.9)) * 1.2);
	}
	COLOR = vec4(c, 1.0);
}
