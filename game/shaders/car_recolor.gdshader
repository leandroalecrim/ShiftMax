shader_type canvas_item;
// Recolore os sprites de carro (assets/sprites/car_rear.png) na placa de vídeo.
//
// O CarSprite desenha a folha com o modulate = cor da carroceria e alfa numa
// faixa estreita que marca "isto é um carro" (0,997 normal, 0,993 freando).
// Pixels magenta (cores-marcador) viram a rampa da carroceria, os verdes
// viram as lanternas e o resto do carro (vidro, pneus, contorno) passa sem
// tingir. Com 2 somado ao vermelho do modulate, sai só a silhueta na cor
// pedida (neblina e noite). Qualquer outro desenho do mesmo nó segue o caminho normal.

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

varying vec4 tag;

void vertex() {
	// No fragment o COLOR já vem multiplicado pela textura; guarda o modulate puro.
	tag = COLOR;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float a = tag.a;
	if (tag.r > 1.5) {
		// Neblina por cima do carro: a silhueta da folha numa cor só.
		COLOR = vec4(tag.r - 2.0, tag.gb, a * t.a);
	} else if (a > 0.985 && a < 0.9995 && t.a > 0.0) {
		vec3 c = t.rgb / max(t.a, 0.001);
		bool braking = a < 0.9945;
		if (c.g < 0.03 && abs(c.r - c.b) < 0.03 && c.r > 0.1) {
			c = body_ramp(tag.rgb, c.r);
		} else if (c.r < 0.03 && c.b < 0.03 && c.g > 0.2) {
			c = light_ramp(c.g, braking);
		}
		COLOR = vec4(c, t.a);
	}
}
