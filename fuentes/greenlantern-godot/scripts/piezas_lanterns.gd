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
		"torso": [Vector2(130, 79), Vector2(130, 420)],
		"head": [Vector2(136, 91), Vector2(136, 169)],
		"upper_arm": [Vector2(67, 57), Vector2(65, 234)],
		"thigh": [Vector2(77, 56), Vector2(77, 326)],
		"shin": [Vector2(70, 45), Vector2(66, 308)],
		"forearm": [Vector2(60, 63), Vector2(98, 385)],
		"boot": [Vector2(54, 68), Vector2(54, 127)],
		"upper_arm_l": [Vector2(44, 29), Vector2(71, 168)],
		"forearm_l": [Vector2(39, 33), Vector2(75, 211)],
	},
	"arisia": {
		"torso": [Vector2(108, 95), Vector2(108, 493)],
		"head": [Vector2(194, 119), Vector2(194, 220)],
		"upper_arm": [Vector2(49, 54), Vector2(46, 222)],
		"thigh": [Vector2(69, 55), Vector2(68, 327)],
		"shin": [Vector2(63, 49), Vector2(58, 338)],
		"forearm": [Vector2(46, 65), Vector2(86, 402)],
		"boot": [Vector2(40, 77), Vector2(40, 151)],
		"upper_arm_l": [Vector2(49, 54), Vector2(46, 222)],
		"forearm_l": [Vector2(46, 65), Vector2(86, 402)],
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
		"torso": [Vector2(257, 89), Vector2(257, 477)],
		"head": [Vector2(141, 33), Vector2(141, 174)],
		"upper_arm": [Vector2(82, 56), Vector2(80, 232)],
		"thigh": [Vector2(104, 56), Vector2(104, 326)],
		"shin": [Vector2(86, 45), Vector2(81, 308)],
		"forearm": [Vector2(76, 63), Vector2(121, 385)],
		"boot": [Vector2(56, 60), Vector2(56, 127)],
		"upper_arm_l": [Vector2(82, 56), Vector2(80, 232)],
		"forearm_l": [Vector2(76, 63), Vector2(121, 385)],
	},
}

## Huesos propios del esqueleto (unidades) para los looks con piezas que los necesitan.
const HUESOS := {
	"kilowog": {"torso_len": 58.0, "head_r": 13.4, "neck_len": -5.5, "thigh": 46.0, "shin": 43.5, "upper_arm": 35.0, "fore_arm": 45.0},
	"arisia": {"upper_arm": 20.5, "fore_arm": 41.5},
	"katma": {"upper_arm": 21.2, "fore_arm": 40.8},
	"chp": {"thigh": 17.0, "shin": 23.3, "upper_arm": 19.2, "fore_arm": 21.8},
	"gnort": {"upper_arm": 21.8, "fore_arm": 40.2},
}

## Ajustes del esqueleto sacados del montaje a mano (`herramientas/montaje_piezas.py`):
## hombro y cadera (unidades; x hacia delante, y hacia abajo), desfase del lado de atrás
## y si la cabeza y la pierna de delante van encima del torso.
const MONTAJE := {
	"chp": {"hombro_off": Vector2(-2.1, 3.0), "hombro_atras": Vector2(29.9, -3.3), "cadera_off": Vector2(-7.0, 0.0), "cadera_atras": Vector2(17.1, 0.0), "piezas_encima": true},
}
