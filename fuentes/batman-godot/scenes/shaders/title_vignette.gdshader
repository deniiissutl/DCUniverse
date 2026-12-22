shader_type canvas_item;
render_mode unshaded;
// Oscurecido direccional de la portada: protege el menú izquierdo y la columna
// de capítulos (que van a píxeles fijos) y cierra las esquinas.
#include "res://scenes/shaders/title_noise.gdshaderinc"

uniform vec2 view_size = vec2(1920.0, 1080.0);
uniform vec3 shade_color : source_color = vec3(0.008, 0.012, 0.020);
// x donde empieza y termina de disolverse la sombra del menú izquierdo.
uniform vec2 menu_fade = vec2(380.0, 860.0);
uniform float menu_shade = 0.46;
// Borde izquierdo y derecho de la columna de capítulos.
uniform vec2 panel_span = vec2(1040.0, 1780.0);
uniform vec2 panel_feather = vec2(190.0, 130.0);
uniform float panel_shade = 0.56;
uniform float corner_shade = 0.26;

void fragment() {
	vec2 p = UV * view_size;
	float left = menu_shade * (1.0 - smoothstep(menu_fade.x, menu_fade.y, p.x));
	float panel = smoothstep(panel_span.x - panel_feather.x, panel_span.x + 40.0, p.x)
			* (1.0 - smoothstep(panel_span.y - 60.0, panel_span.y + panel_feather.y, p.x));
	panel *= panel_shade * (0.72 + 0.28 * smoothstep(0.0, 0.18, UV.y));
	vec2 v = (UV - 0.5) * vec2(0.92, 1.0);
	float corner = corner_shade * smoothstep(0.16, 0.50, dot(v, v) * 1.25);
	float open = (1.0 - left) * (1.0 - panel) * (1.0 - corner);
	COLOR = vec4(shade_color, clamp(1.0 - open + title_dither(FRAGCOORD.xy), 0.0, 1.0));
}
