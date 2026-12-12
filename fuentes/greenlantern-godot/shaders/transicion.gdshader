shader_type canvas_item;
// Transición de escena: un iris que se cierra hacia el centro con un aro de
// luz verde, como el anillo. El progreso es el alfa del ColorRect (COLOR.a),
// así los tweens de Game («color:a» de 0 a 1) no cambian.

uniform vec3 rim_color : source_color = vec3(0.35, 1.0, 0.55);
uniform float softness = 0.035;
uniform float rim_width = 0.05;

void fragment() {
	float k = COLOR.a;
	vec2 p = UV - 0.5;
	p.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float d = length(p);
	float maxr = length(vec2(0.5 * SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 0.5)) + rim_width + softness;
	float r = (1.0 - k) * maxr;
	float cover = smoothstep(r - softness, r + softness, d);
	float rim = (1.0 - smoothstep(0.0, rim_width, abs(d - r))) * sin(k * 3.14159);
	// por debajo del iris, el fundido de siempre para que no quede «vacío»
	float a = max(max(cover, k * k * 0.85), smoothstep(0.9, 1.0, k));
	vec3 col = mix(COLOR.rgb, rim_color, rim * (1.0 - cover * 0.6));
	COLOR = vec4(col, clamp(max(a, rim * 0.9), 0.0, 1.0));
}
