shader_type canvas_item;
// Silueta de la cornisa (sobre un CanvasGroup): apaga el arte hasta casi negro
// y enciende solo los cantos que miran a la luna.
#include "res://scenes/shaders/title_noise.gdshaderinc"

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 view_size = vec2(1920.0, 1080.0);
uniform vec2 moon_pos = vec2(1834.0, 389.0);
uniform vec3 rim_color : source_color = vec3(0.56, 0.70, 0.77);
uniform float rim_strength = 1.10;
uniform vec3 body_tint : source_color = vec3(0.13, 0.165, 0.22);
uniform float flash = 0.0;

float solid(vec2 uv) {
	return textureLod(screen_texture, uv, 0.0).a;
}

void fragment() {
	vec4 c = textureLod(screen_texture, SCREEN_UV, 0.0);
	if (c.a > 0.0001) {
		c.rgb /= c.a;
	}
	vec2 p = SCREEN_UV * view_size;
	vec2 to_moon = moon_pos - p;
	float dist = length(to_moon);
	vec2 step_uv = to_moon / max(dist, 1.0) / view_size;
	float thin = 1.0 - solid(SCREEN_UV + step_uv * 1.6);
	float soft = 1.0 - (solid(SCREEN_UV + step_uv * 3.0) + solid(SCREEN_UV + step_uv * 5.0) + solid(SCREEN_UV + step_uv * 8.0)) / 3.0;
	float fall = exp(-max(dist - 120.0, 0.0) / 260.0);
	float rim = (thin * 0.75 + soft * 0.30) * fall * rim_strength * (1.0 + flash * 0.8);
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 body = c.rgb * body_tint;
	body = mix(body, c.rgb * 0.75, smoothstep(0.62, 0.90, lum));   // lentes de la capucha
	COLOR = vec4(body + rim_color * rim + title_dither(FRAGCOORD.xy), c.a);
}
