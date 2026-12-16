shader_type canvas_item;
render_mode blend_add;

// Halo del anillo de Hal con la silueta exacta de sus piezas PNG: dilata el alfa de cada
// pieza (dos anillos de muestras, el exterior más tenue) y lo pinta con el color y la
// intensidad del modulate del dibujo. Aditivo, para que sume luz al escenario en vez de
// pegarse encima. Lo usa `HalRig` (clase interna `HaloPiezas`); se omite con Game.perf() >= 2.

uniform float radio = 18.0; // en texels del PNG (las piezas se ven ~5 veces más pequeñas)
const int MUESTRAS = 12;

void fragment() {
	float a = 0.0;
	for (int i = 0; i < MUESTRAS; i++) {
		float ang = 6.2831853 * float(i) / float(MUESTRAS);
		vec2 d = vec2(cos(ang), sin(ang)) * TEXTURE_PIXEL_SIZE * radio;
		a = max(a, texture(TEXTURE, UV + d).a * 0.5);
		a = max(a, texture(TEXTURE, UV + d * 0.5).a);
	}
	COLOR = vec4(COLOR.rgb, a * COLOR.a);
}
