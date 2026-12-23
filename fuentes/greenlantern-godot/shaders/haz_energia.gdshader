shader_type canvas_item;
render_mode blend_add;

// Haz de energía que nace abajo (UV.y = 1) y se abre y se pierde hacia arriba. Núcleo claro,
// resplandor ancho e hilos que suben. Se pinta en un rectángulo (`cap05_flashback.gd`).

uniform sampler2D ruido : repeat_enable, filter_linear;
uniform vec4 halo : source_color = vec4(0.18, 0.95, 0.45, 1.0);
uniform vec4 nucleo : source_color = vec4(0.88, 1.0, 0.92, 1.0);
uniform float fuerza = 1.0;
uniform float alcance : hint_range(0.1, 1.0) = 1.0;   // hasta dónde llega antes de apagarse
uniform float base : hint_range(0.0, 0.5) = 0.05;     // semiancho en el origen
uniform float boca : hint_range(0.0, 0.5) = 0.34;     // semiancho arriba

void fragment() {
	float s = 1.0 - UV.y;
	float n = texture(ruido, vec2(UV.x * 0.5, s * 0.8 - TIME * 0.35)).r;
	float n2 = texture(ruido, vec2(UV.x * 2.2 + n * 0.12, s * 0.9 - TIME * 0.8)).r;
	float semi = mix(base, boca, pow(s, 0.8));
	float x = (UV.x - 0.5) + (n - 0.5) * 0.05 * s;
	float d = abs(x) / semi;
	float resplandor = exp(-d * d * 2.6);
	float centro = exp(-pow(abs(x) / (semi * 0.16 + 0.004), 2.0));
	float hilos = smoothstep(0.5, 0.95, n2) * exp(-d * d * 1.8);
	float arriba = 1.0 - smoothstep(0.12 * alcance, alcance, s);
	float nace = smoothstep(0.0, 0.03, s);
	float lados = smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x);
	vec3 c = halo.rgb * (resplandor * (0.42 + 0.35 * n) + hilos * 0.55) + nucleo.rgb * centro * (0.75 + 0.25 * n2) * (1.0 - s * 0.55);
	COLOR = vec4(c * COLOR.rgb, arriba * nace * lados * fuerza * COLOR.a);
}
