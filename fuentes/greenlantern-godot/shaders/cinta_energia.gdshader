shader_type canvas_item;
render_mode blend_add;

// Estela de vuelo sobre un Line2D con textura estirada: UV.x va de los pies (0) a la cola (1) y
// UV.y cruza la cinta. Bordes difuminados, hilos que corren hacia atrás y cola deshilachada.

uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float correr = 0.7;
uniform float semilla = 0.0;

void fragment() {
	float n = texture(ruido, vec2(UV.x * 1.1 - TIME * correr, UV.y * 0.35 + semilla)).r;
	float n2 = texture(ruido, vec2(UV.x * 2.6 - TIME * correr * 1.8, UV.y * 0.9 + semilla * 1.7)).r;
	float y = abs(UV.y - 0.5) * 2.0;
	float borde = exp(-y * y * 3.6) * (1.0 - smoothstep(0.75, 1.0, y));
	float hilo = exp(-pow((UV.y - 0.5 + (n - 0.5) * 0.35 * UV.x) * 11.0, 2.0));
	float roto = mix(1.0, smoothstep(0.25, 0.8, n2), smoothstep(0.1, 0.9, UV.x));
	float a = borde * (0.4 + 0.6 * n) * roto + hilo * 0.7 * (1.0 - UV.x);
	COLOR = vec4(mix(COLOR.rgb, vec3(0.92, 1.0, 0.95), hilo * (1.0 - UV.x) * 0.8), a * COLOR.a);
}
