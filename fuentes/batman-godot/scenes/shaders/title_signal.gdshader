shader_type canvas_item;
render_mode blend_add, unshaded;
// Batseñal de la portada: un foco difuso sobre las nubes y su haz en la niebla.
// Todo son caídas continuas (gaussianas): ni elipses apiladas ni polígonos.
#include "res://scenes/shaders/title_noise.gdshaderinc"

uniform sampler2D logo : source_color, filter_linear, repeat_disable;
// Medidas en píxeles lógicos, relativas a la esquina del nodo.
uniform vec2 area = vec2(900.0, 900.0);
uniform vec2 source_pos = vec2(560.0, 880.0);
uniform vec2 spot_pos = vec2(450.0, 146.0);
uniform vec2 spot_radius = vec2(112.0, 66.0);
uniform vec3 light_color : source_color = vec3(0.70, 0.77, 0.86);
uniform float spot_strength = 0.165;
uniform float beam_strength = 0.075;
uniform float intensity = 1.0;
uniform bool lite = false;

// Emblema dentro del PNG (896×468 desde 64,22 en una imagen de 1024×512).
float bat(vec2 uv) {
	vec2 inside = step(vec2(0.0), uv) * step(uv, vec2(1.0));
	return textureLod(logo, vec2(64.0 / 1024.0, 22.0 / 512.0) + uv * vec2(896.0 / 1024.0, 468.0 / 512.0), 0.0).a * inside.x * inside.y;
}

void fragment() {
	vec2 p = UV * area;
	float fog = title_fbm(p * vec2(0.0052, 0.0095) + vec2(TIME * 0.035, -TIME * 0.012), lite ? 2 : 4);

	// haz: el ancho crece con la distancia y el borde se disuelve en la niebla
	vec2 axis = spot_pos - source_pos;
	float len = length(axis);
	vec2 dir = axis / len;
	float t = dot(p - source_pos, dir) / len;
	float side = dot(p - source_pos, vec2(-dir.y, dir.x));
	float width = mix(16.0, spot_radius.x * 0.74, clamp(t, 0.0, 1.2));
	float beam = exp(-(side * side) / (width * width) * 1.9);
	beam *= smoothstep(0.02, 0.45, t) * (1.0 - smoothstep(0.80, 1.06, t));
	beam *= 0.35 + 1.15 * smoothstep(0.25, 0.75, fog);

	// foco sobre las nubes
	vec2 e = (p - spot_pos) / spot_radius;
	float r2 = dot(e, e);
	float spot = 1.0 / (1.0 + pow(r2, 2.6) * 0.9);
	float glow = exp(-r2 * 0.42) * 0.30;

	// sombra del murciélago, desenfocada con nueve muestras solo donde hay foco
	if (r2 < 1.6) {
		vec2 size = vec2(spot_radius.x * 1.22, spot_radius.x * 1.22 * 468.0 / 896.0);
		vec2 uv = (p - spot_pos) / size + 0.5;
		vec2 b = vec2(3.2) / size;
		float shape = bat(uv) * 0.28;
		shape += (bat(uv + vec2(b.x, 0.0)) + bat(uv - vec2(b.x, 0.0)) + bat(uv + vec2(0.0, b.y)) + bat(uv - vec2(0.0, b.y))) * 0.11;
		shape += (bat(uv + b) + bat(uv - b) + bat(uv + vec2(b.x, -b.y)) + bat(uv + vec2(-b.x, b.y))) * 0.07;
		spot *= 1.0 - shape * 0.84;
	}

	float light = (spot + glow) * spot_strength * (0.55 + 0.85 * fog) + beam * beam_strength;
	// el rectángulo del nodo nunca se nota: la luz muere antes del borde
	vec2 edge = smoothstep(vec2(0.0), vec2(0.10, 0.02), UV) * smoothstep(vec2(0.0), vec2(0.10, 0.06), 1.0 - UV);
	light *= edge.x * mix(1.0, edge.y, step(0.5, UV.y)) * intensity;
	COLOR = vec4(max(light_color * light + title_dither(FRAGCOORD.xy) * step(0.0005, light), 0.0), 1.0);
}
