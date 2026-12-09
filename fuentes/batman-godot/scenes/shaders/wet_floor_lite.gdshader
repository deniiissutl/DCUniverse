shader_type canvas_item;
// Modo Rendimiento: asfalto mojado sin reflejo de pantalla (no copia el búfer).
// Mismos uniformes que wet_floor.gdshader para poder intercambiarlos en caliente.
uniform float horizon_y = 0.7;
uniform float strength = 0.42;
uniform vec4 base_color : source_color = vec4(0.03, 0.035, 0.045, 1.0);

void fragment() {
	vec2 uv = SCREEN_UV;
	float d = uv.y - horizon_y;
	float fade = clamp(1.0 - d * 4.5, 0.0, 1.0);
	float puddle = smoothstep(0.35, 0.7, fract(sin(floor(uv.x * 22.0) * 12.9898) * 43758.5453)) * 0.35 + 0.65;
	float sheen = 0.5 + 0.5 * sin(uv.y * 340.0 + TIME * 4.0);
	vec3 col = base_color.rgb + vec3(0.11, 0.13, 0.17) * strength * fade * puddle * (0.8 + sheen * 0.2);
	COLOR = vec4(col, 1.0);
}
