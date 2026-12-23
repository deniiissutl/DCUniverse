shader_type canvas_item;
render_mode blend_premul_alpha;

// Asfalto húmedo sobre el suelo ya dibujado: grano, desgaste y charcos que recogen el horizonte y
// las luces de la escena. No lee la pantalla: las luces llegan en `luces`. Se pinta en un rectángulo
// que sigue a la cámara; el dibujo va anclado al mundo. Se omite con Game.perf() >= 2.

const int MAX_LUCES = 14;

uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec4 luces[MAX_LUCES];        // x, y de la base, semiancho, fuerza
uniform vec3 colores[MAX_LUCES];
uniform int n_luces = 0;
uniform vec3 horizonte : source_color = vec3(0.86, 0.42, 0.26);
uniform float fondo = 682.0;          // y del borde lejano del suelo
uniform float frente = 1100.0;
uniform float humedad : hint_range(0.0, 1.0) = 0.6;
varying vec2 v_mundo;

void vertex() {
	v_mundo = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 w = v_mundo;
	float v = clamp((w.y - fondo) / (frente - fondo), 0.0, 1.0);
	// el suelo se ve en escorzo: el ruido va aplastado en vertical
	float a = texture(ruido, vec2(w.x * 0.00042, w.y * 0.0021)).r;
	float b = texture(ruido, vec2(w.x * 0.0017 + 0.3, w.y * 0.0066)).r;
	// dos escalas que no casan entre sí: con una sola, la textura se repite y parece camuflaje
	float grano = texture(ruido, vec2(w.x * 0.0053, w.y * 0.0131)).r * 0.5 + texture(ruido, vec2(w.x * 0.0197 + w.y * 0.004, w.y * 0.043)).r * 0.5;
	float charco = smoothstep(0.5, 0.64, a * 0.72 + b * 0.28) * humedad;
	float mojado = humedad * (0.2 + 0.35 * b);
	// suciedad: oscurece también la pintura de las marcas, que así se ve gastada
	float sucio = clamp((grano - 0.44) * 0.6, 0.0, 0.2) + (1.0 - smoothstep(0.3, 0.5, b)) * 0.16;
	float tapa = clamp(sucio + charco * 0.5, 0.0, 0.8);
	float onda = (texture(ruido, vec2(w.x * 0.003, w.y * 0.012 - TIME * 0.012)).r - 0.5);
	// horizonte: solo al fondo, donde la mirada llega rasante
	float rasante = pow(1.0 - v, 2.6);
	vec3 suma = horizonte * rasante * (0.10 * mojado + 0.42 * charco);
	for (int i = 0; i < n_luces; i++) {
		vec4 l = luces[i];
		float baja = max(w.y - l.y, 0.0);
		float dx = (w.x - l.x + onda * (18.0 + baja * 0.22)) / (l.z * (1.0 + baja * 0.0016));
		float cae = exp(-baja * 0.0062) * step(l.y - 1.0, w.y);
		suma += colores[i] * l.w * exp(-dx * dx * 1.5) * cae * (0.2 * mojado + 0.75 * charco) * (0.75 + 0.5 * grano);
	}
	COLOR = vec4(suma * COLOR.a, tapa * COLOR.a);
}
