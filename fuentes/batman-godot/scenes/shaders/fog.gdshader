shader_type canvas_item;
#include "res://scenes/shaders/noise.gdshaderinc"

uniform vec4 fog_color : source_color = vec4(0.42, 0.5, 0.6, 1.0);
uniform float density = 0.4;
uniform float speed = 0.02;
uniform float scale = 3.0;
// Modo Rendimiento (gráficos bajos): una sola capa de ruido de tres octavas.
uniform bool lite = false;

void fragment() {
	vec2 uv = UV * vec2(scale * 6.0, scale);
	float n;
	float n2;
	if (lite) {
		n = fbm_lite(uv + vec2(TIME * speed * 4.0, 0.0));
		n2 = n * 0.85 + 0.06;
	} else {
		n = fbm(uv + vec2(TIME * speed * 4.0, 0.0));
		n2 = fbm(uv * 1.7 - vec2(TIME * speed * 2.5, TIME * speed));
	}
	float band = smoothstep(0.0, 0.55, UV.y) * smoothstep(1.0, 0.6, UV.y);
	float a = clamp((n * 0.6 + n2 * 0.5 - 0.38) * density * 2.4, 0.0, 1.0) * band;
	COLOR = vec4(fog_color.rgb, a * fog_color.a);
}
