shader_type canvas_item;
// Cielo de la portada: degradado nocturno, luna con halo y nubes que la cruzan.
#include "res://scenes/shaders/title_noise.gdshaderinc"

uniform vec2 view_size = vec2(1920.0, 1080.0);
// Centro y radio de la luna en píxeles lógicos.
uniform vec2 moon_pos = vec2(1834.0, 389.0);
uniform float moon_radius = 50.0;
uniform float moon_light = 0.94;
uniform float flash = 0.0;
// Perfiles Medio y Aula: menos octavas.
uniform bool lite = false;

void fragment() {
	vec2 p = UV * view_size;
	vec2 q = p / 1080.0;
	vec3 col = mix(vec3(0.007, 0.010, 0.018), vec3(0.066, 0.086, 0.120), smoothstep(0.0, 0.62, UV.y));
	// resplandor sucio de la ciudad, contenido y solo cerca del horizonte
	col += vec3(0.040, 0.026, 0.014) * smoothstep(0.30, 0.70, UV.y);

	float slow = TIME * 0.006;
	float big = title_fbm(vec2(q.x * 1.5 + slow, q.y * 3.4), lite ? 3 : 5);
	float fine = lite ? big : title_fbm(vec2(q.x * 3.2 + slow * 2.2 + big * 0.9, q.y * 8.0 + 4.0), 4);
	float cloud = smoothstep(0.36, 0.78, big * 0.62 + fine * 0.38) * (1.0 - UV.y * 0.4);

	float d = length(p - moon_pos);
	float near = exp(-d / 330.0);
	col = mix(col, vec3(0.070, 0.088, 0.118) + vec3(0.105, 0.135, 0.175) * near, cloud * 0.85);

	float disc = smoothstep(moon_radius * 1.05, moon_radius * 0.90, d);
	if (disc > 0.0) {
		// jirones que cruzan el disco: tapan parte de la luna en vez de rodearla
		float streak = title_fbm(vec2(q.x * 4.2 + slow * 5.0 + 3.0, q.y * 24.0 + fine * 2.0), lite ? 2 : 4);
		float veil = smoothstep(0.36, 0.72, streak * 0.8 + fine * 0.2);
		float r = clamp(d / moon_radius, 0.0, 1.0);
		float limb = 0.70 + 0.30 * sqrt(1.0 - r * r);
		float maria = title_fbm((p - moon_pos) * 0.048 + 23.0, lite ? 2 : 4);
		vec3 face = vec3(0.86, 0.93, 1.0) * moon_light * limb * (0.80 + 0.24 * smoothstep(0.30, 0.68, maria));
		col = mix(col, face, disc * (1.0 - veil * 0.55));
	}

	// halo en tres anchos; las nubes lo recogen y el cielo limpio apenas
	float halo = 0.20 * exp(-max(d - moon_radius * 0.8, 0.0) / 34.0) + 0.095 * exp(-d / 120.0) + 0.045 * exp(-d / 380.0);
	col += vec3(0.58, 0.72, 0.90) * halo * (0.55 + 0.75 * cloud) * (1.0 - disc * 0.75);

	col += vec3(0.42, 0.52, 0.70) * flash * (0.16 + cloud * 0.62) * (1.0 - disc * 0.85);
	COLOR = vec4(col + title_dither(FRAGCOORD.xy), 1.0);
}
