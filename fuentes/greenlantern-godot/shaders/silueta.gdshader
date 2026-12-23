shader_type canvas_item;

// Figura a contraluz: un solo tono, algo más claro hacia los pies (se funde con el humo del suelo).

uniform vec4 tono : source_color = vec4(0.07, 0.045, 0.055, 1.0);
uniform vec4 humo : source_color = vec4(0.4, 0.2, 0.14, 1.0);
uniform float pies = 0.35;
uniform float alto = 170.0;
varying float v_alto;

void vertex() {
	v_alto = clamp(-VERTEX.y / alto, 0.0, 1.0);
}

void fragment() {
	COLOR = vec4(mix(tono.rgb, humo.rgb, pies * (1.0 - v_alto) * (1.0 - v_alto)), COLOR.a);
}
