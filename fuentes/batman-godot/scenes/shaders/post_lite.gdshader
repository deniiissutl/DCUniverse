shader_type canvas_item;
render_mode blend_mul, unshaded;
// Modo Rendimiento: post-proceso sin copiar la pantalla. Multiplica el
// fotograma por la viñeta, el tinte del modo detective y el rojo del daño.
// Mismos uniformes que post.gdshader para poder intercambiarlos en caliente.
uniform float detective = 0.0;
uniform float damage = 0.0;
uniform float flash = 0.0;

void fragment() {
	vec2 dv = SCREEN_UV - 0.5;
	float vig = 1.0 - dot(dv, dv) * 1.1;
	vec3 m = vec3(vig);
	m *= mix(vec3(1.0), vec3(0.42, 0.62, 0.9), detective);
	m = mix(m, m * vec3(1.0, 0.32, 0.32), damage * smoothstep(0.15, 0.55, length(dv)));
	COLOR = vec4(m, 1.0);
}
