shader_type canvas_item;
render_mode blend_add;

// Cono de luz de un foco: nace arriba (UV.y = 0), se abre y se pierde hacia abajo, con bordes
// blandos y polvo que cruza el haz. Se pinta en un rectángulo; se omite con Game.perf() >= 2.

uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float base : hint_range(0.0, 0.5) = 0.05;   // semiancho en la lámpara
uniform float polvo : hint_range(0.0, 1.0) = 0.5;

void fragment() {
	float semi = mix(base, 0.46, UV.y);
	float d = abs(UV.x - 0.5) / semi;
	float borde = exp(-d * d * 3.2) * (1.0 - smoothstep(0.75, 1.08, d));
	float n = texture(ruido, vec2(UV.x * 0.55 + TIME * 0.012, UV.y * 0.8 - TIME * 0.008)).r;
	float cae = pow(1.0 - UV.y, 1.25) * smoothstep(0.0, 0.02, UV.y);
	COLOR = vec4(COLOR.rgb, COLOR.a * borde * cae * mix(1.0, 0.35 + 1.3 * n, polvo));
}
