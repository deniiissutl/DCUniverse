// Ruido del fondo de la portada. A diferencia de noise.gdshaderinc usa un hash
// ENTERO: el de «fract(sin(x) * 43758)» pierde precisión en D3D12 y las nubes
// se rompían en bloques rectangulares.
float title_hash(vec2 cell) {
	ivec2 q = ivec2(cell);
	uint h = uint(q.x) * 374761393u + uint(q.y) * 668265263u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	return float((h ^ (h >> 16u)) & 0xFFFFFFu) / 16777215.0;
}

float title_vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(title_hash(i), title_hash(i + vec2(1.0, 0.0)), u.x),
			mix(title_hash(i + vec2(0.0, 1.0)), title_hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Cada octava gira para que no se note la rejilla del ruido.
float title_fbm(vec2 p, int octaves) {
	float v = 0.0;
	float a = 0.5;
	float total = 0.0;
	for (int i = 0; i < octaves; i++) {
		v += a * title_vnoise(p);
		total += a;
		p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.03 + 17.3;
		a *= 0.5;
	}
	return v / total;
}

// Tramado de ±0,5 niveles de 8 bits: deshace los anillos de los degradados oscuros.
float title_dither(vec2 frag) {
	return (fract(52.9829189 * fract(dot(floor(frag), vec2(0.06711056, 0.00583715)))) - 0.5) / 255.0;
}
