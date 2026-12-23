shader_type canvas_item;

// Desierto a ras de suelo: la textura del flashback de 2007 en luminancia, teñida por la hora, con
// rizos de viento y el horizonte comido por el aire. Anclada al mundo (`ancla`: al recolocarlo no
// salta). Se omite con Game.perf() >= 2: queda el suelo dibujado.

uniform sampler2D suelo : repeat_enable, filter_linear_mipmap;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 sombra : source_color = vec3(0.17, 0.09, 0.08);
uniform vec3 luz : source_color = vec3(0.78, 0.46, 0.29);
uniform vec3 aire : source_color = vec3(0.8, 0.46, 0.33);
uniform float ancla = 0.0;
uniform float fondo = 682.0;
varying vec2 v_mundo;

void vertex() {
	v_mundo = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 w = vec2(v_mundo.x - ancla, v_mundo.y);
	float v = (w.y - fondo) / 420.0;
	// ida y vuelta en X: la imagen no casa consigo misma por los bordes
	float u = abs(fract(w.x / 5120.0) * 2.0 - 1.0);
	float l = dot(texture(suelo, vec2(u, 0.06 + clamp(v, 0.0, 1.0) * 0.5)).rgb, vec3(0.3, 0.5, 0.2));
	float n = texture(ruido, vec2(w.x * 0.00036, w.y * 0.0019)).r;
	// rizos: finos al fondo, anchos delante
	float esc = 1.0 + v * 1.6;
	float rizo = sin((w.y * 0.62 + texture(ruido, vec2(w.x * 0.0011, w.y * 0.003)).r * 46.0) / esc);
	float t = clamp(l * 3.1 + (n - 0.5) * 0.7 + rizo * 0.055 * (0.4 + n), 0.0, 1.0);
	vec3 c = mix(sombra, luz, t);
	c *= mix(1.0, 0.36, smoothstep(0.55, 1.5, v));            // el primer término queda en sombra
	c = mix(c, aire, exp(-max(v, 0.0) * 7.5) * 0.72);
	COLOR = vec4(c, COLOR.a);
}
