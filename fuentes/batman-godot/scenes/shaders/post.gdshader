shader_type canvas_item;
// Post-proceso: viñeta, grano, modo detective y daño.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float detective = 0.0;
uniform float damage = 0.0;
uniform float flash = 0.0;

float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec4 c = texture(screen_tex, SCREEN_UV);
	vec3 col = c.rgb;
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	float sat = max(max(col.r, col.g), col.b) - min(min(col.r, col.g), col.b);
	vec3 det = vec3(0.03, 0.08, 0.14) + vec3(0.25, 0.5, 0.7) * l * 1.8;
	float scan = 0.93 + 0.07 * sin(SCREEN_UV.y * 1100.0 + TIME * 6.0);
	float keep = smoothstep(0.25, 0.55, sat);
	col = mix(col, det * scan, detective * (1.0 - keep));
	vec2 dv = SCREEN_UV - 0.5;
	float vig = 1.0 - dot(dv, dv) * 1.1;
	col *= vig;
	col = mix(col, col * vec3(1.4, 0.4, 0.4), damage * smoothstep(0.15, 0.55, length(dv)));
	col += (h(SCREEN_UV * 731.0 + fract(TIME) * 10.0) - 0.5) * 0.035;
	col += vec3(0.6, 0.7, 0.9) * flash;
	COLOR = vec4(col, 1.0);
}
