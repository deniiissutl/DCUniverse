shader_type canvas_item;
// Emblema dorado envejecido: degradado vertical #C9A24B -> #8C6D2E y bisel
// (canto superior iluminado, inferior en sombra) a partir del alfa del PNG.
uniform vec4 top_col : source_color = vec4(0.788, 0.635, 0.294, 1.0);
uniform vec4 bottom_col : source_color = vec4(0.549, 0.427, 0.180, 1.0);
uniform float bevel_px = 3.0;

void fragment() {
	float a = texture(TEXTURE, UV).a;
	vec2 px = TEXTURE_PIXEL_SIZE * bevel_px;
	float above = texture(TEXTURE, UV - vec2(px.x * 0.5, px.y)).a;
	float below = texture(TEXTURE, UV + vec2(px.x * 0.5, px.y)).a;
	vec3 c = mix(top_col.rgb, bottom_col.rgb, smoothstep(0.0, 1.0, UV.y));
	c += vec3(1.0, 0.92, 0.7) * clamp(a - above, 0.0, 1.0) * 0.45;   // luz en el canto superior
	c *= 1.0 - clamp(a - below, 0.0, 1.0) * 0.45;                     // sombra en el canto inferior
	COLOR = vec4(c, a * COLOR.a);
}
