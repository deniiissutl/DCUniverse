shader_type canvas_item;
// Reflejo del asfalto mojado: refleja la pantalla en espejo sobre la línea de suelo.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float horizon_y = 0.7;
uniform float strength = 0.42;
uniform vec4 base_color : source_color = vec4(0.03, 0.035, 0.045, 1.0);

void fragment() {
	vec2 uv = SCREEN_UV;
	float d = uv.y - horizon_y;
	float ripple = sin(uv.y * 340.0 + TIME * 4.0) * 0.0018 + sin(uv.x * 90.0 + TIME * 2.3) * 0.0012;
	vec2 ruv = vec2(uv.x + ripple, horizon_y - d * 1.1);
	vec3 refl = textureLod(screen_tex, ruv, 1.8).rgb;
	float fade = clamp(1.0 - d * 4.5, 0.0, 1.0);
	float puddle = smoothstep(0.35, 0.7, fract(sin(floor(uv.x * 22.0) * 12.9898) * 43758.5453)) * 0.35 + 0.65;
	vec3 col = base_color.rgb + refl * strength * fade * puddle;
	COLOR = vec4(col, 1.0);
}
