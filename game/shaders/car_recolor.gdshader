shader_type canvas_item;
// Recolore os sprites de carro (assets/sprites/car_*.png) na placa de vídeo.
//
// O CarSprite desenha a folha com o modulate = cor da carroceria e alfa numa
// faixa estreita que marca "isto é um carro" (0,997 normal, 0,993 freando).
// Pixels magenta (cores-marcador) viram a rampa da carroceria, os verdes
// viram as lanternas e o resto do carro (vidro, pneus, contorno) passa sem
// tingir. Com 2 somado ao vermelho do modulate, sai só a silhueta na cor
// pedida (neblina e noite). Com 2 somado ao verde, a folha é de números da paleta
// (car_rear_*.png, um canal só): a cor de cada nível de mipmap é procurada e
// trocada antes de misturar os níveis, sem franja magenta nos carros distantes.
// Qualquer outro desenho do mesmo nó segue o caminho normal.

const vec3 OFF_1 = vec3(0.784, 0.290, 0.235); // c84a3c
const vec3 OFF_2 = vec3(0.604, 0.125, 0.094); // 9a2018
const vec3 OFF_3 = vec3(0.345, 0.063, 0.047); // 58100c
const vec3 ON_1 = vec3(1.0, 0.941, 0.784);    // fff0c8
const vec3 ON_2 = vec3(1.0, 0.231, 0.188);    // ff3b30
const vec3 ON_3 = vec3(0.690, 0.110, 0.078);  // b01c14

vec3 body_ramp(vec3 body, float v) {
	// Marcadores 250, 200, 150, 100, 60 → clareado 50%, 22%, base, escurecido 32%, 58%.
	vec3 c0 = mix(body, vec3(1.0), 0.5);
	vec3 c1 = mix(body, vec3(1.0), 0.22);
	vec3 c3 = body * 0.68;
	vec3 c4 = body * 0.42;
	if (v >= 0.784) return mix(c1, c0, clamp((v - 0.784) / 0.196, 0.0, 1.0));
	if (v >= 0.588) return mix(body, c1, (v - 0.588) / 0.196);
	if (v >= 0.392) return mix(c3, body, (v - 0.392) / 0.196);
	return mix(c4, c3, clamp((v - 0.235) / 0.157, 0.0, 1.0));
}

vec3 light_ramp(float g, bool on) {
	vec3 a = on ? ON_1 : OFF_1;
	vec3 b = on ? ON_2 : OFF_2;
	vec3 c = on ? ON_3 : OFF_3;
	if (g >= 0.706) return mix(b, a, clamp((g - 0.706) / 0.274, 0.0, 1.0));
	return mix(c, b, clamp((g - 0.431) / 0.275, 0.0, 1.0));
}

uniform vec3 palette[64];
uniform float index_step = 1.0;

varying vec4 tag;

vec3 recolor(vec3 c, vec3 body, bool braking) {
	if (c.g < 0.03 && abs(c.r - c.b) < 0.03 && c.r > 0.1) return body_ramp(body, c.r);
	if (c.r < 0.03 && c.b < 0.03 && c.g > 0.2) return light_ramp(c.g, braking);
	return c;
}

// Cor do número [r] lido da folha. (O TEXTURE não pode ir para uma função no
// renderizador de compatibilidade, então quem chama lê a folha.)
vec4 palette_color(float r, vec3 body, bool braking) {
	int i = int(r * 255.0 / index_step + 0.5);
	return i == 0 ? vec4(0.0) : vec4(recolor(palette[i - 1], body, braking), 1.0);
}

void vertex() {
	// No fragment o COLOR já vem multiplicado pela textura; guarda o modulate puro.
	tag = COLOR;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec2 px = UV / TEXTURE_PIXEL_SIZE;
	float step_px = max(length(dFdx(px)), length(dFdy(px)));
	float a = tag.a;
	vec3 body = tag.rgb;
	bool braking = a < 0.9945;
	bool indexed = body.g > 1.5;
	if (indexed) {
		body.g -= 2.0;
		float lod = log2(max(step_px, 1.0));
		float level = floor(lod);
		t = palette_color(textureLod(TEXTURE, UV, level).r, body, braking);
		if (lod > level) {
			float next = textureLod(TEXTURE, UV, level + 1.0).r;
			t = mix(t, palette_color(next, body, braking), lod - level);
		}
	}
	if (body.r > 1.5) {
		// Neblina por cima do carro: a silhueta da folha numa cor só.
		COLOR = vec4(body.r - 2.0, body.gb, a * t.a);
	} else if (indexed) {
		COLOR = vec4(t.rgb / max(t.a, 0.001), t.a);
	} else if (a > 0.985 && a < 0.9995 && t.a > 0.0) {
		COLOR = vec4(recolor(t.rgb / max(t.a, 0.001), body, braking), t.a);
	}
}
