shader_type canvas_item;
// Capa de atmósfera a pantalla completa, sin leer la pantalla (apta para Web
// y móvil): viñeta suave y, con poca vida, un pulso cálido en los bordes.

uniform float vignette : hint_range(0.0, 1.0) = 0.35;
uniform vec3 vignette_color : source_color = vec3(0.0, 0.03, 0.02);
uniform float danger : hint_range(0.0, 1.0) = 0.0;
uniform vec3 danger_color : source_color = vec3(0.85, 0.12, 0.08);

void fragment() {
	vec2 p = UV - 0.5;
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	p.x *= aspect;
	float d = length(p) / length(vec2(0.5 * aspect, 0.5));
	float v = smoothstep(0.55, 1.05, d) * vignette;
	float pulse = 0.6 + 0.4 * sin(TIME * 6.0);
	float edge = smoothstep(0.62, 1.0, d) * danger * pulse;
	vec3 col = mix(vignette_color, danger_color, clamp(edge / max(v + edge, 0.001), 0.0, 1.0));
	COLOR = vec4(col, clamp(v + edge * 0.55, 0.0, 0.85));
}
