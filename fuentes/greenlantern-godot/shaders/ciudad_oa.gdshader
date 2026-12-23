shader_type canvas_item;

// Torres de Oa en los planos de fondo: piedra oscura con volumen en vez de silueta verde. La luz
// verde queda en las ventanas y en el lado de la Batería; la niebla se come la base. Va en los
// sprites de las capas de parallax. Se omite con Game.perf() >= 2.

uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec4 aire : source_color = vec4(0.1, 0.24, 0.25, 1.0);
uniform vec3 piedra : source_color = vec3(0.075, 0.125, 0.14);
uniform float lejos : hint_range(0.0, 1.0) = 0.4;
varying vec4 v_tono;

void vertex() {
	v_tono = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE;
	float brillo = max(c.g, c.b);
	float ventana = smoothstep(0.42, 0.75, brillo);
	float e = texture(ruido, vec2(UV.x * 31.0, UV.y * 0.6)).r;
	float losa = step(0.93, fract(UV.y * 26.0)) * 0.35;
	vec3 muro = piedra * (0.75 + 0.7 * e) * (1.0 - losa);
	// sube la luz hacia la coronación: abajo hay ciudad, arriba cielo
	muro *= mix(1.35, 0.8, UV.y);
	float filo_i = 1.0 - texture(TEXTURE, UV - vec2(px.x * 4.0, 0.0)).a;
	float filo_d = 1.0 - texture(TEXTURE, UV + vec2(px.x * 4.0, 0.0)).a;
	muro += vec3(0.16, 0.42, 0.34) * filo_i * 0.7 + vec3(0.1, 0.16, 0.24) * filo_d * 0.7;
	vec3 luz = c.rgb * mix(vec3(1.0), vec3(1.0, 0.94, 0.86), 0.5) * 1.05;
	c.rgb = mix(muro, luz, ventana) * v_tono.rgb;
	float baja = smoothstep(0.25, 0.98, UV.y);
	c.rgb = mix(c.rgb, aire.rgb, clamp(lejos * (0.35 + baja * 0.9), 0.0, 0.94));
	// el pie se deshace en la niebla de `OaLejos`: en vuelo no se ve dónde acaba la capa
	COLOR = vec4(c.rgb, c.a * v_tono.a * (1.0 - smoothstep(0.86, 1.0, UV.y)));
}
