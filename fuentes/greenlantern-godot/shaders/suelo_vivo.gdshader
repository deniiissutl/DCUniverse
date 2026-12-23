shader_type canvas_item;
render_mode blend_premul_alpha;

// Superficie del suelo de un capítulo (piedra pulida, acera mojada, metal, arena) sobre el dibujo
// que ya hay: desgaste, brillo del horizonte y reflejo de las luces de la escena. Hermano de
// `asfalto.gdshader`, que es solo del aeródromo de Ferris. No lee la pantalla. Lo monta `Ambiente`;
// se omite con Game.perf() >= 2.

const int MAX_LUCES = 14;
const int MAX_FOSOS = 6;

uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec4 luces[MAX_LUCES];        // x, y de la base, semiancho, fuerza
uniform vec3 colores[MAX_LUCES];
uniform int n_luces = 0;
uniform vec2 fosos[MAX_FOSOS];        // x inicial y final: ahí no hay suelo
uniform int n_fosos = 0;
uniform vec3 horizonte : source_color = vec3(0.3, 0.5, 0.45);
uniform float fondo = 682.0;
uniform float frente = 1030.0;
uniform float humedad : hint_range(0.0, 1.0) = 0.5;   // cuánto refleja
uniform float pulido : hint_range(0.0, 1.0) = 0.0;    // 0 = charcos sueltos, 1 = espejo parejo
uniform float desgaste : hint_range(0.0, 1.0) = 1.0;  // suciedad y grano
uniform float ancla = 0.0;            // si el mundo se recoloca, el grano no salta
varying vec2 v_mundo;

void vertex() {
	v_mundo = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 w = v_mundo;
	float hay = step(fondo, w.y) * step(w.y, frente);
	for (int f = 0; f < n_fosos; f++) {
		hay *= 1.0 - step(fosos[f].x, w.x) * step(w.x, fosos[f].y);
	}
	float v = clamp((w.y - fondo) / (frente - fondo), 0.0, 1.0);
	float xm = w.x;
	w.x -= ancla;
	// en escorzo: el ruido va aplastado en vertical
	float a = texture(ruido, vec2(w.x * 0.00042, w.y * 0.0021)).r;
	float b = texture(ruido, vec2(w.x * 0.0017 + 0.3, w.y * 0.0066)).r;
	float grano = texture(ruido, vec2(w.x * 0.0053, w.y * 0.0131)).r * 0.5 + texture(ruido, vec2(w.x * 0.0197 + w.y * 0.004, w.y * 0.043)).r * 0.5;
	float charco = mix(smoothstep(0.5, 0.64, a * 0.72 + b * 0.28), 0.42 + 0.22 * b, pulido) * humedad;
	float mojado = humedad * (0.2 + 0.35 * b);
	float sucio = (clamp((grano - 0.44) * 0.6, 0.0, 0.2) + (1.0 - smoothstep(0.3, 0.5, b)) * 0.16) * desgaste;
	float tapa = clamp(sucio + charco * mix(0.5, 0.16, pulido), 0.0, 0.8);
	float onda = (texture(ruido, vec2(w.x * 0.003, w.y * 0.012 - TIME * 0.012 * (1.0 - pulido))).r - 0.5) * mix(1.0, 0.35, pulido);
	float rasante = pow(1.0 - v, 2.6);
	vec3 suma = horizonte * rasante * (0.10 * mojado + 0.42 * charco);
	for (int i = 0; i < n_luces; i++) {
		vec4 l = luces[i];
		float baja = max(w.y - l.y, 0.0);
		float dx = (xm - l.x + onda * (18.0 + baja * 0.22)) / (l.z * (1.0 + baja * 0.0016));
		float cae = exp(-baja * 0.0062) * smoothstep(l.y - 14.0, l.y + 4.0, w.y);
		suma += colores[i] * l.w * exp(-dx * dx * 1.5) * cae * (0.2 * mojado + 0.75 * charco) * (0.75 + 0.5 * grano);
	}
	COLOR = vec4(suma * COLOR.a, tapa * COLOR.a) * hay;
}
