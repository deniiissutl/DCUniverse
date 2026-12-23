shader_type canvas_item;

// Silueta lisa de una pieza PNG, del color con que se dibuja. `RigBase` la pone detrás del
// personaje, corrida hacia la luz: lo que asoma es la luz de contorno. Una sola muestra.

varying vec4 v_tono;

void vertex() {
	v_tono = COLOR;
}

void fragment() {
	COLOR = vec4(v_tono.rgb, texture(TEXTURE, UV).a * v_tono.a);
}
