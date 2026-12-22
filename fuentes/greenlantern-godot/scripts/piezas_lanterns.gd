class_name PiezasLanterns
extends RefCounted
## GENERADO por herramientas/lanterns_piezas.py: no editar a mano.
## Piezas PNG de cada Green Lantern en assets/art/<look>/: dos anclas por pieza (en
## píxeles del PNG) que caen sobre dos puntos del esqueleto, como `HalRig.PIEZAS`.
## Lo que no está aquí sale de las piezas de Hal.

const ANCLAS := {
	"tomar_re": {
		"head": [Vector2(51, 121), Vector2(51, 195)],
	},
	"salaak": {
		"head": [Vector2(63, 109), Vector2(63, 183)],
	},
	"kilowog": {
		"torso": [Vector2(285, 98), Vector2(285, 571)],
		"head": [Vector2(131, 98), Vector2(131, 186)],
		"upper_arm": [Vector2(124, 87), Vector2(118, 280)],
		"thigh": [Vector2(77, -6), Vector2(77, 242)],
		"shin": [Vector2(67, 30), Vector2(127, 326)],
		"forearm": [Vector2(68, 109), Vector2(69, 223)],
		"boot": [Vector2(94, 59), Vector2(94, 127)],
		"upper_arm_l": [Vector2(44, 29), Vector2(62, 120)],
		"forearm_l": [Vector2(51, 24), Vector2(51, 207)],
	},
	"arisia": {
		"torso": [Vector2(108, 95), Vector2(108, 493)],
		"head": [Vector2(167, 96), Vector2(167, 197)],
		"upper_arm": [Vector2(49, 49), Vector2(47, 158)],
		"thigh": [Vector2(69, 84), Vector2(68, 321)],
		"shin": [Vector2(64, 56), Vector2(58, 372)],
		"forearm": [Vector2(41, 93), Vector2(44, 328)],
		"boot": [Vector2(46, 77), Vector2(46, 151)],
		"upper_arm_l": [Vector2(49, 54), Vector2(4, 181)],
		"forearm_l": [Vector2(-8, 9), Vector2(24, 296)],
	},
	"katma": {
		"torso": [Vector2(117, 95), Vector2(117, 500)],
		"head": [Vector2(129, 118), Vector2(129, 219)],
		"upper_arm": [Vector2(53, 56), Vector2(48, 227)],
		"thigh": [Vector2(68, 54), Vector2(71, 319)],
		"shin": [Vector2(62, 44), Vector2(57, 303)],
		"forearm": [Vector2(48, 64), Vector2(87, 392)],
		"boot": [Vector2(47, 53), Vector2(47, 127)],
		"upper_arm_l": [Vector2(53, 56), Vector2(48, 227)],
		"forearm_l": [Vector2(48, 64), Vector2(87, 392)],
	},
	"chp": {
		"torso": [Vector2(268, 70), Vector2(268, 365)],
		"head": [Vector2(80, 77), Vector2(80, 205)],
		"upper_arm": [Vector2(77, 31), Vector2(51, 127)],
		"thigh": [Vector2(79, 79), Vector2(85, 174)],
		"shin": [Vector2(4, 0), Vector2(4, 8)],
		"forearm": [Vector2(61, 44), Vector2(78, 157)],
		"boot": [Vector2(48, 100), Vector2(48, 147)],
		"upper_arm_l": [Vector2(55, 28), Vector2(66, 126)],
		"forearm_l": [Vector2(53, 52), Vector2(90, 156)],
	},
	"gnort": {
		"torso": [Vector2(257, 80), Vector2(257, 427)],
		"head": [Vector2(79, 75), Vector2(79, 178)],
		"upper_arm": [Vector2(62, 56), Vector2(76, 197)],
		"thigh": [Vector2(102, 112), Vector2(102, 248)],
		"shin": [Vector2(81, 102), Vector2(78, 284)],
		"forearm": [Vector2(97, 83), Vector2(124, 290)],
		"boot": [Vector2(56, 42), Vector2(56, 105)],
		"upper_arm_l": [Vector2(65, 56), Vector2(63, 226)],
		"forearm_l": [Vector2(30, 149), Vector2(30, 405)],
	},
	"hal_piloto": {
		"torso": [Vector2(115, 79), Vector2(115, 446)],
		"head": [Vector2(51, 105), Vector2(51, 197)],
		"upper_arm": [Vector2(62, 55), Vector2(62, 232)],
		"thigh": [Vector2(72, 55), Vector2(72, 335)],
		"shin": [Vector2(57, 45), Vector2(57, 361)],
		"forearm": [Vector2(57, 40), Vector2(88, 224)],
		"boot": [Vector2(68, 59), Vector2(68, 126)],
		"upper_arm_l": [Vector2(68, 40), Vector2(62, 232)],
		"forearm_l": [Vector2(58, 56), Vector2(102, 237)],
	},
	"abin_sur": {
		"torso": [Vector2(115, 79), Vector2(115, 446)],
		"head": [Vector2(42, 101), Vector2(42, 196)],
		"upper_arm": [Vector2(62, 55), Vector2(62, 232)],
		"thigh": [Vector2(72, 55), Vector2(72, 335)],
		"shin": [Vector2(57, 45), Vector2(57, 361)],
		"forearm": [Vector2(57, 40), Vector2(88, 224)],
		"boot": [Vector2(68, 59), Vector2(68, 126)],
		"upper_arm_l": [Vector2(59, 35), Vector2(76, 181)],
		"forearm_l": [Vector2(48, 48), Vector2(110, 185)],
	},
}

## Huesos propios del esqueleto (unidades) para los looks con piezas que los necesitan.
const HUESOS := {
	"kilowog": {"torso_len": 58.0, "head_r": 13.4, "neck_len": -5.5, "thigh": 45.9, "shin": 45.3, "upper_arm": 20.7, "fore_arm": 22.4},
	"arisia": {"upper_arm": 16.5, "fore_arm": 38.2, "thigh": 39.2, "shin": 48.1},
	"katma": {"upper_arm": 21.2, "fore_arm": 40.8},
	"chp": {"thigh": 17.0, "shin": 23.3, "upper_arm": 19.2, "fore_arm": 21.8},
	"gnort": {"upper_arm": 29.8, "fore_arm": 38.6, "thigh": 17.3, "shin": 27.7},
}

## Ajustes del esqueleto sacados del montaje a mano (`herramientas/montaje_piezas.py`):
## hombro y cadera (unidades; x hacia delante, y hacia abajo), desfase del lado de atrás
## si la cabeza y la pierna de delante van encima del torso y el orden de las piezas de
## cada miembro.
const MONTAJE := {
	"kilowog": {"hombro_off": Vector2(-15.3, 5.2), "hombro_atras": Vector2(30.5, -2.3), "cadera_off": Vector2(-15.4, 0.0), "cadera_atras": Vector2(12.2, 0.0), "cabeza_encima": true, "pierna_encima": false, "orden_pierna": ["boot", "shin", "thigh"], "orden_brazo": ["forearm", "upper_arm"], "orden_brazo_l": ["upper_arm", "forearm"]},
	"arisia": {"hombro_off": Vector2(-2.1, 0.2), "hombro_atras": Vector2(19.9, -0.7), "cadera_off": Vector2(-5.2, 0.0), "cadera_atras": Vector2(10.8, 0.0), "cabeza_encima": true, "pierna_encima": true, "orden_pierna": ["boot", "shin", "thigh"], "orden_brazo": ["upper_arm", "forearm"], "orden_brazo_l": ["upper_arm", "forearm"]},
	"chp": {"hombro_off": Vector2(-2.1, 3.0), "hombro_atras": Vector2(29.9, -3.3), "cadera_off": Vector2(-7.0, 0.0), "cadera_atras": Vector2(17.1, 0.0), "cabeza_encima": true, "pierna_encima": true, "orden_pierna": ["thigh", "shin", "boot"], "orden_brazo": ["upper_arm", "forearm"], "orden_brazo_l": ["upper_arm", "forearm"]},
	"gnort": {"hombro_off": Vector2(-0.6, 0.8), "hombro_atras": Vector2(23.4, 2.2), "cadera_off": Vector2(-6.7, 0.0), "cadera_atras": Vector2(19.2, 0.0), "cabeza_encima": true, "pierna_encima": true, "orden_pierna": ["boot", "shin", "thigh"], "orden_brazo": ["upper_arm", "forearm"], "orden_brazo_l": ["upper_arm", "forearm"]},
}
