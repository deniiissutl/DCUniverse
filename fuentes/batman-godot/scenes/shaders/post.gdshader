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
	float maxc = max(max(col.r, col.g), col.b);
	float sat = maxc - min(min(col.r, col.g), col.b);
	// Visión Detective con contraste semántico: el escenario se apaga a un azul
	// noche de bajo contraste (#0B1622) y solo sobreviven, a plena intensidad,
	// los colores saturados con los que se dibujan pistas (ámbar), rastreo
	// (cian), enemigos (rojo) y ácido (verde).
	vec3 det = vec3(0.043, 0.086, 0.133) + vec3(0.07, 0.13, 0.19) * smoothstep(0.02, 0.5, l);
	float scan = 0.96 + 0.04 * sin(SCREEN_UV.y * 1100.0 + TIME * 6.0);
	float keep = smoothstep(0.3, 0.55, sat);
	vec3 pure = col / max(maxc, 0.001);
	vec3 kept = mix(col, pure * max(maxc, 0.9), 0.8);
	col = mix(col, mix(det * scan, kept, keep), detective);
	vec2 dv = SCREEN_UV - 0.5;
	float vig = 1.0 - dot(dv, dv) * 1.1;
	col *= vig;
	col = mix(col, col * vec3(1.4, 0.4, 0.4), damage * smoothstep(0.15, 0.55, length(dv)));
	col += (h(SCREEN_UV * 731.0 + fract(TIME) * 10.0) - 0.5) * 0.035;
	col += vec3(0.6, 0.7, 0.9) * flash;
	COLOR = vec4(col, 1.0);
}
