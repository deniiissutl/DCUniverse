shader_type canvas_item;
// Centelleo de estrellas para los cielos (noche del desierto, espacio).
// Solo afecta a puntos pequeños mucho más brillantes que su entorno: la luna,
// las nebulosas y los degradados quedan intactos. Barato: 5 lecturas por píxel.

uniform float intensity : hint_range(0.0, 2.0) = 1.2;
uniform float speed = 1.6;
uniform float radius_px = 3.5;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 o = TEXTURE_PIXEL_SIZE * radius_px;
	float around = (luma(texture(TEXTURE, UV + vec2(o.x, 0.0)).rgb)
		+ luma(texture(TEXTURE, UV - vec2(o.x, 0.0)).rgb)
		+ luma(texture(TEXTURE, UV + vec2(0.0, o.y)).rgb)
		+ luma(texture(TEXTURE, UV - vec2(0.0, o.y)).rgb)) * 0.25;
	float star = smoothstep(0.08, 0.3, luma(c.rgb) - around);
	// cada estrella (celda de unos píxeles) tiene su fase y su ritmo
	vec2 cell = floor(UV / TEXTURE_PIXEL_SIZE / 4.0);
	float ph = hash(cell) * 6.2831;
	float rate = 0.6 + hash(cell + 17.0) * 1.4;
	float tw = 0.5 + 0.5 * sin(TIME * speed * rate + ph);
	tw = tw * tw;
	c.rgb *= 1.0 + star * intensity * (tw - 0.45);
	COLOR = c * COLOR;
}
