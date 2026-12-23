shader_type canvas_item;

// Espacio profundo: nebulosa con deriva, dos campos de estrellas a distinta distancia que centellean
// y polvo que tapa. Llena el encuadre (lo monta `Cosmos`); `mira` es la posición de la cámara. Se
// omite con Game.perf() >= 2: queda la capa de parallax de siempre.

uniform sampler2D nebulosa : repeat_enable, filter_linear_mipmap;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec2 mira = vec2(0.0);
uniform vec2 lienzo = vec2(1920.0, 1080.0);
uniform vec3 tinte : source_color = vec3(1.0);
uniform float fuerza : hint_range(0.0, 2.0) = 1.0;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec3 estrellas(vec2 p, float celda, float umbral, float radio) {
	vec2 g = floor(p / celda);
	float h = azar(g);
	if (h < umbral) {
		return vec3(0.0);
	}
	vec2 c = (g + vec2(0.2 + 0.6 * azar(g + 3.1), 0.2 + 0.6 * azar(g + 7.7))) * celda;
	float d = length(p - c);
	float tam = radio * (0.5 + azar(g + 1.3));
	float late = 0.72 + 0.28 * sin(TIME * (0.6 + 2.0 * azar(g + 9.2)) + h * 50.0);
	float k = exp(-d * d / (tam * tam)) + 0.18 * exp(-d / (tam * 2.6));
	return mix(vec3(0.7, 0.86, 1.0), vec3(1.0, 0.86, 0.72), azar(g + 5.5)) * k * late;
}

void fragment() {
	vec2 p = UV * lienzo;
	vec2 u = (p + mira * 0.03) / vec2(4096.0, 2304.0) + vec2(0.04, 0.1);
	// espejo: la imagen no casa por los bordes
	vec2 m = abs(fract(u * 0.5) * 2.0 - 1.0);
	vec3 neb = texture(nebulosa, m).rgb;
	float polvo = texture(ruido, u * 1.7 + vec2(TIME * 0.0006, 0.0)).r;
	vec3 c = neb * mix(0.62, 1.25, polvo) * tinte * fuerza;
	c += tinte * vec3(0.012, 0.02, 0.034);
	float claro = 1.0 - 0.55 * smoothstep(0.5, 0.8, polvo);
	c += estrellas(p + mira * 0.05, 46.0, 0.8, 1.0) * 0.55 * claro;
	c += estrellas(p + mira * 0.14 + 900.0, 168.0, 0.76, 1.7) * claro;
	COLOR = vec4(c, COLOR.a);
}
