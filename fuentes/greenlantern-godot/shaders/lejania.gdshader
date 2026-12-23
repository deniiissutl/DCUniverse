shader_type canvas_item;

// Personaje en un plano de fondo: menos contraste, color hacia el aire de la escena y un
// desenfoque suave (sube de mipmap, sin leer la pantalla). Se aplica al nodo del rig.

uniform vec4 aire : source_color = vec4(0.05, 0.27, 0.19, 1.0);
uniform float lejos : hint_range(0.0, 1.0) = 0.3;     // cuánto aire hay de por medio
uniform float desenfoque : hint_range(0.0, 3.0) = 1.2;
varying vec4 v_tono;

void vertex() {
	v_tono = COLOR;      // color del vértice y modulate, sin la textura
}

void fragment() {
	vec4 c = texture(TEXTURE, UV, desenfoque) * v_tono;
	// el desenfoque se corta en el borde del PNG: ahí se funde (sin textura no hay UV: no se toca)
	vec2 paso = fwidth(UV) * exp2(desenfoque);
	if (paso.x > 0.0 && paso.y > 0.0) {
		vec2 al_borde = clamp(min(UV, 1.0 - UV) / paso, 0.0, 1.0);
		c.a *= al_borde.x * al_borde.y;
	}
	float gris = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	c.rgb = mix(c.rgb, vec3(gris), lejos * 0.35);                 // apagado
	c.rgb = mix(c.rgb, aire.rgb, lejos);                          // las sombras suben y las luces bajan
	COLOR = c;
}
