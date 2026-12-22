shader_type canvas_item;
// Niebla de la portada: banda con volumen que separa los planos de la ciudad y
// se agarra a los tejados. Densidad máxima en «crest» (0 = arriba, 1 = abajo).
#include "res://scenes/shaders/title_noise.gdshaderinc"

uniform vec2 area = vec2(1920.0, 500.0);
uniform vec3 mist_color : source_color = vec3(0.16, 0.20, 0.26);
uniform float density = 0.5;
uniform float crest = 0.6;
uniform float drift = 0.02;
uniform float seed = 0.0;
// Escala de los jirones: más alto = más pequeños (más cerca de un tejado).
uniform float detail = 1.0;
uniform float flash = 0.0;
uniform bool lite = false;

void fragment() {
	vec2 p = UV * area / 1080.0 * detail;
	float a = title_fbm(vec2(p.x * 2.1 + TIME * drift + seed, p.y * 4.6 - TIME * drift * 0.35), lite ? 2 : 4);
	float b = lite ? a : title_fbm(vec2(p.x * 4.6 - TIME * drift * 1.6 + a * 1.3, p.y * 7.5 + seed), 3);
	float wisps = smoothstep(0.28, 0.80, a * 0.6 + b * 0.4);
	float band = smoothstep(0.0, crest, UV.y) * (1.0 - smoothstep(crest, 1.0, UV.y));
	float alpha = band * density * (0.30 + 0.95 * wisps);
	COLOR = vec4(mist_color * (1.0 + flash * 0.9), clamp(alpha + title_dither(FRAGCOORD.xy) * 2.0, 0.0, 1.0));
}
