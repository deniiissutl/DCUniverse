shader_type canvas_item;

// Mesetas del fondo con volumen: estrías verticales de erosión, filo encendido en el lado del sol
// (o de la luna) y aire que se las come por abajo. Va en los sprites de las capas de parallax; el
// tinte del nivel (modulate) sigue mandando. Se omite con Game.perf() >= 2.

uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec4 aire : source_color = vec4(0.86, 0.5, 0.36, 1.0);
uniform vec3 filo : source_color = vec3(1.0, 0.66, 0.4);
uniform vec2 lado = vec2(1.0, -1.0);           // de dónde viene la luz
uniform float lejos : hint_range(0.0, 1.0) = 0.5;
uniform float base : hint_range(0.0, 1.0) = 0.95;   // V a la que el aire es total
varying vec4 v_tono;

void vertex() {
	v_tono = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE;
	// repeticiones enteras en X: la capa se repite y no puede haber costura
	float e1 = texture(ruido, vec2(UV.x * 9.0, UV.y * 0.35)).r;
	float e2 = texture(ruido, vec2(UV.x * 23.0, UV.y * 0.9 + 0.4)).r;
	float estria = (e1 * 0.62 + e2 * 0.38 - 0.5);
	c.rgb *= 1.0 + estria * 1.5;
	// cara a la luz: falta materia unos píxeles hacia ella
	float cerca = 1.0 - texture(TEXTURE, UV + lado * px * 7.0).a;
	float medio = 1.0 - texture(TEXTURE, UV + lado * px * 26.0).a;
	c.rgb += filo * (cerca * 0.55 + medio * 0.2) * (0.7 + estria) * c.a;
	float baja = smoothstep(0.3, base, UV.y);
	vec4 s = vec4(c.rgb * v_tono.rgb, c.a * v_tono.a);
	s.rgb = mix(s.rgb, aire.rgb, clamp(lejos * 0.45 + baja * lejos, 0.0, 0.92));
	COLOR = s;
}
