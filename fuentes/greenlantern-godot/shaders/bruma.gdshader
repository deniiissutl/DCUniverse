shader_type canvas_item;

// Bruma, polvo o humo que se desplaza despacio. Se apaga arriba y abajo del rectángulo.
// Se omite con Game.perf() >= 2.

uniform sampler2D ruido : repeat_enable, filter_linear;
uniform vec4 tono : source_color = vec4(0.5, 0.6, 0.75, 0.5);
uniform vec2 viento = vec2(0.012, 0.0);
uniform vec2 escala = vec2(1.0, 0.45);
uniform float corte : hint_range(0.0, 0.9) = 0.3;

void fragment() {
	vec2 p = UV * escala;
	float n = texture(ruido, p + viento * TIME).r;
	float n2 = texture(ruido, p * 2.1 - viento * TIME * 0.7 + n * 0.12).r;
	float v = smoothstep(corte, 1.0, n * 0.65 + n2 * 0.35);
	float alto = smoothstep(0.0, 0.45, UV.y) * smoothstep(1.0, 0.6, UV.y);
	COLOR = vec4(tono.rgb, v * alto * tono.a * COLOR.a);
}
