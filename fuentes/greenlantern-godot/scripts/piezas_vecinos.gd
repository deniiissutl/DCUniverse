class_name PiezasVecinos
extends RefCounted
## Generado por herramientas/vecinos_piezas.py. No editar a mano.

const CARPETA := "res://assets/art/vecinos/"

## pieza -> [ancla a, ancla b] en px del PNG
const ANCLAS := {
	"cara_h": [Vector2(114.4, 124.8), Vector2(114.4, 200.2)],
	"cara_m": [Vector2(114.4, 124.8), Vector2(114.4, 200.2)],
	"cara_v": [Vector2(114.4, 124.8), Vector2(114.4, 200.2)],
	"oreja_k": [Vector2(114.4, 124.8), Vector2(114.4, 200.2)],
	"oreja": [Vector2(114.4, 124.8), Vector2(114.4, 200.2)],
	"pelo_0": [Vector2(114.4, 124.8), Vector2(114.4, 200.2)],
	"pelo_1": [Vector2(114.4, 124.8), Vector2(114.4, 200.2)],
	"pelo_2": [Vector2(114.4, 124.8), Vector2(114.4, 200.2)],
	"pelo_3": [Vector2(114.4, 124.8), Vector2(114.4, 200.2)],
	"pelo_4": [Vector2(114.4, 124.8), Vector2(114.4, 200.2)],
	"pelo_5": [Vector2(114.4, 124.8), Vector2(114.4, 200.2)],
	"tocado_0": [Vector2(114.4, 124.8), Vector2(114.4, 200.2)],
	"tocado_4": [Vector2(114.4, 124.8), Vector2(114.4, 200.2)],
	"torso_0": [Vector2(124.8, 72.8), Vector2(124.8, 374.4)],
	"torso_1": [Vector2(124.8, 72.8), Vector2(124.8, 374.4)],
	"torso_2": [Vector2(124.8, 72.8), Vector2(124.8, 374.4)],
	"torso_3": [Vector2(124.8, 72.8), Vector2(124.8, 374.4)],
	"torso_4": [Vector2(124.8, 72.8), Vector2(124.8, 374.4)],
	"torso_5": [Vector2(124.8, 72.8), Vector2(124.8, 374.4)],
	"falda_2": [Vector2(114.4, 0.0), Vector2(114.4, 260.0)],
	"falda_3": [Vector2(114.4, 0.0), Vector2(114.4, 239.2)],
	"falda_5": [Vector2(114.4, 0.0), Vector2(114.4, 291.2)],
	"upper_arm": [Vector2(67.6, 72.8), Vector2(67.6, 239.2)],
	"forearm": [Vector2(62.4, 57.2), Vector2(62.4, 213.2)],
	"forearm_piel": [Vector2(62.4, 57.2), Vector2(62.4, 213.2)],
	"remangue": [Vector2(62.4, 57.2), Vector2(62.4, 213.2)],
	"mano": [Vector2(52.0, -93.6), Vector2(52.0, 62.4)],
	"tapa": [Vector2(41.6, 41.6), Vector2(41.6, 72.8)],
	"thigh": [Vector2(83.2, 83.2), Vector2(83.2, 317.2)],
	"shin": [Vector2(72.8, 67.6), Vector2(72.8, 296.4)],
	"boot": [Vector2(67.6, 41.6), Vector2(67.6, 93.6)],
	"carpeta": [Vector2(67.6, 67.6), Vector2(67.6, 119.6)],
	"taburete": [Vector2(228.8, 270.4), Vector2(228.8, 478.4)],
	"mesa": [Vector2(228.8, 270.4), Vector2(228.8, 478.4)],
	"taza": [Vector2(41.6, 46.8), Vector2(41.6, 78.0)],
	"cuchara": [Vector2(20.8, 20.8), Vector2(72.8, 20.8)],
}
