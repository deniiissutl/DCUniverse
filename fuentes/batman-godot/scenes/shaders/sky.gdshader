shader_type canvas_item;
#include "res://scenes/shaders/noise.gdshaderinc"

uniform float flash = 0.0;
uniform vec2 moon_pos = vec2(0.76, 0.17);
uniform float cam_x = 0.0;
// Modo Rendimiento (gráficos bajos): nubes con una sola capa de ruido.
uniform bool lite = false;

void fragment() {
	vec2 uv = UV;
	vec3 top = vec3(0.008, 0.012, 0.022);
	vec3 hor = vec3(0.06, 0.075, 0.11);
	vec3 col = mix(top, hor, pow(uv.y, 1.5));
	col += vec3(0.17, 0.09, 0.035) * smoothstep(0.5, 1.0, uv.y) * 0.55;
	// proporción real de la pantalla: la luna sigue redonda en cualquier ventana
	vec2 asp = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float d = length((uv - moon_pos) * asp);
	col += vec3(0.78, 0.84, 0.9) * smoothstep(0.052, 0.047, d);
	col += vec3(0.3, 0.4, 0.5) * exp(-d * 8.0) * 0.45;
	float c;
	float c2;
	if (lite) {
		c = fbm_lite(vec2(uv.x * 2.6 + cam_x * 0.00004 + TIME * 0.006, uv.y * 5.0));
		c2 = c * 0.8 + 0.08;
	} else {
		c = fbm(vec2(uv.x * 2.6 + cam_x * 0.00004 + TIME * 0.006, uv.y * 5.0));
		c2 = fbm(vec2(uv.x * 5.5 - TIME * 0.011 + cam_x * 0.00008, uv.y * 9.0) + 3.0);
	}
	float cl = smoothstep(0.42, 0.85, c * 0.7 + c2 * 0.45) * (1.0 - uv.y * 0.35);
	col = mix(col, vec3(0.07, 0.085, 0.11) + vec3(0.22, 0.27, 0.33) * exp(-d * 3.5), cl * 0.88);
	col += vec3(0.55, 0.65, 0.85) * flash * (0.35 + cl * 0.9);
	COLOR = vec4(col, 1.0);
}
