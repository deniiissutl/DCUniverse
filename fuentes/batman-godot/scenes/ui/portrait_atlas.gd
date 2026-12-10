class_name PortraitAtlas
extends RefCounted
## GENERADO por herramientas/retratos.py: no editar a mano.
## Variantes de expresión de cada retrato PNG y posición (en píxeles del
## retrato de 512) de los recortes de habla y parpadeo.

const VARIANTS := {
	"gordon": {"default": "neutral", "list": ["neutral", "serio", "preocupado"]},
	"cobblepot": {"default": "arrogante", "list": ["arrogante", "ira"]},
	"alfred": {"default": "neutral", "list": ["neutral", "preocupado", "sarcastico"]},
	"lucius": {"default": "neutral", "list": ["neutral", "sarcastico"]},
	"thomas": {"default": "neutral", "list": ["neutral", "preocupado"]},
	"martha": {"default": "neutral", "list": ["neutral", "miedo"]},
	"bruce": {"default": "neutral", "list": ["neutral", "serio"]},
	"bruce_civil": {"default": "serio", "list": ["neutral", "serio", "dolor"]},
	"bruce_young": {"default": "serio", "list": ["serio"]},
	"bruce_child": {"default": "neutral", "list": ["neutral", "llanto"]},
	"chill": {"default": "neutral", "list": ["neutral", "panico"]},
	"ducard": {"default": "neutral", "list": ["neutral", "sonrisa", "feral"]},
	"league": {"default": "neutral", "list": ["neutral"]},
	"nygma": {"default": "neutral", "list": ["neutral", "sonrisa", "ira"]},
	"thug": {"default": "neutral", "list": ["neutral", "miedo"]},
	"gcpd": {"default": "neutral", "list": ["neutral", "serio"]},
	"executive": {"default": "neutral", "list": ["neutral"]},
	"civil_f": {"default": "neutral", "list": ["neutral", "miedo"]},
}

## Expresiones del guion sin variante propia -> variante más cercana.
const ALIASES := {
	"gordon": {"ira": "serio", "analiza": "serio"},
	"cobblepot": {"neutral": "arrogante", "sonrisa": "arrogante", "serio": "arrogante", "sarcastico": "arrogante"},
	"alfred": {"sonrisa": "sarcastico", "serio": "neutral"},
	"lucius": {"sonrisa": "sarcastico"},
	"thomas": {"sonrisa": "neutral", "miedo": "preocupado"},
	"martha": {"sonrisa": "neutral", "preocupado": "miedo"},
	"bruce": {"analiza": "serio", "ira": "serio", "dolor": "serio"},
	"bruce_civil": {"analiza": "neutral", "ira": "serio"},
	"bruce_young": {"neutral": "serio"},
	"bruce_child": {"sonrisa": "neutral", "miedo": "llanto"},
	"chill": {"ira": "neutral", "miedo": "panico"},
	"ducard": {"serio": "neutral"},
	"nygma": {"arrogante": "sonrisa", "sarcastico": "sonrisa", "miedo": "ira", "dolor": "ira", "serio": "neutral"},
	"thug": {"arrogante": "neutral", "dolor": "miedo", "preocupado": "miedo"},
	"gcpd": {"ira": "serio"},
	"civil_f": {"preocupado": "miedo"},
}

const CROPS := {
	"alfred__neutral__blink": Vector2(201, 198),
	"alfred__neutral__talk": Vector2(223, 292),
	"alfred__preocupado__blink": Vector2(201, 197),
	"alfred__preocupado__talk": Vector2(223, 292),
	"alfred__sarcastico__blink": Vector2(201, 198),
	"alfred__sarcastico__talk": Vector2(223, 292),
	"bruce__neutral__blink": Vector2(199, 197),
	"bruce__neutral__talk": Vector2(223, 289),
	"bruce__serio__blink": Vector2(199, 198),
	"bruce__serio__talk": Vector2(223, 289),
	"bruce_child__llanto__blink": Vector2(201, 210),
	"bruce_child__neutral__blink": Vector2(201, 211),
	"bruce_child__neutral__talk": Vector2(229, 287),
	"bruce_civil__dolor__blink": Vector2(199, 199),
	"bruce_civil__dolor__talk": Vector2(227, 296),
	"bruce_civil__neutral__blink": Vector2(199, 198),
	"bruce_civil__neutral__talk": Vector2(223, 289),
	"bruce_civil__serio__blink": Vector2(199, 198),
	"bruce_civil__serio__talk": Vector2(223, 289),
	"bruce_young__serio__blink": Vector2(199, 198),
	"bruce_young__serio__talk": Vector2(224, 289),
	"chill__neutral__blink": Vector2(199, 199),
	"chill__neutral__talk": Vector2(222, 291),
	"chill__panico__blink": Vector2(197, 196),
	"civil_f__miedo__blink": Vector2(199, 194),
	"civil_f__miedo__talk": Vector2(230, 295),
	"civil_f__neutral__blink": Vector2(200, 197),
	"civil_f__neutral__talk": Vector2(226, 282),
	"cobblepot__arrogante__blink": Vector2(200, 201),
	"cobblepot__arrogante__talk": Vector2(220, 300),
	"cobblepot__ira__blink": Vector2(199, 199),
	"ducard__feral__blink": Vector2(199, 197),
	"ducard__neutral__blink": Vector2(201, 199),
	"ducard__neutral__talk": Vector2(225, 297),
	"ducard__sonrisa__blink": Vector2(201, 199),
	"ducard__sonrisa__talk": Vector2(225, 297),
	"executive__neutral__blink": Vector2(199, 198),
	"executive__neutral__talk": Vector2(221, 289),
	"gcpd__neutral__blink": Vector2(199, 198),
	"gcpd__neutral__talk": Vector2(223, 298),
	"gcpd__serio__blink": Vector2(199, 199),
	"gcpd__serio__talk": Vector2(223, 298),
	"gordon__neutral__blink": Vector2(199, 203),
	"gordon__neutral__talk": Vector2(222, 299),
	"gordon__preocupado__blink": Vector2(198, 203),
	"gordon__preocupado__talk": Vector2(222, 299),
	"gordon__serio__blink": Vector2(199, 203),
	"gordon__serio__talk": Vector2(222, 299),
	"league__neutral__blink": Vector2(199, 199),
	"league__neutral__talk": Vector2(242, 300),
	"lucius__neutral__blink": Vector2(200, 198),
	"lucius__neutral__talk": Vector2(223, 298),
	"lucius__sarcastico__blink": Vector2(200, 198),
	"lucius__sarcastico__talk": Vector2(223, 298),
	"martha__miedo__blink": Vector2(199, 194),
	"martha__miedo__talk": Vector2(229, 297),
	"martha__neutral__blink": Vector2(200, 196),
	"martha__neutral__talk": Vector2(226, 281),
	"nygma__ira__blink": Vector2(199, 196),
	"nygma__neutral__blink": Vector2(201, 198),
	"nygma__neutral__talk": Vector2(219, 288),
	"nygma__sonrisa__blink": Vector2(201, 198),
	"nygma__sonrisa__talk": Vector2(224, 293),
	"thomas__neutral__blink": Vector2(199, 197),
	"thomas__neutral__talk": Vector2(222, 289),
	"thomas__preocupado__blink": Vector2(198, 196),
	"thomas__preocupado__talk": Vector2(222, 289),
	"thug__miedo__blink": Vector2(197, 196),
	"thug__neutral__blink": Vector2(199, 199),
	"thug__neutral__talk": Vector2(223, 293),
}


## Nombre del PNG base de «who» con la expresión «expr», o "" si no hay retrato PNG.
static func variant(who: String, expr: String) -> String:
	if not VARIANTS.has(who):
		return ""
	var v: Dictionary = VARIANTS[who]
	var e: String = expr
	if not e in v["list"]:
		e = String(ALIASES.get(who, {}).get(expr, v["default"]))
		if not e in v["list"]:
			e = v["default"]
	return "%s__%s" % [who, e]
