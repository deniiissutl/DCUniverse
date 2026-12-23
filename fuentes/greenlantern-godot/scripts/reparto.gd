class_name Reparto
extends RefCounted
## Reparto de los diálogos (equivalente al CAST de CinematicManager y al
## PortraitAtlas de Batman): quién habla, cómo se llama en pantalla, su rol,
## su color, si habla por radio y qué retrato usa.
##
## Retratos: PNG de 512x512 hechos fuera (nunca dibujados por código) en
## res://assets/art/retratos/. Por cada retrato «id»:
##   id.png                   base (obligatoria para que se vea la cara)
##   id__<expresion>.png      variante de expresión (opcional)
##   <base>__talk.png         fotograma con la boca abierta (opcional, 512 entero)
##   <base>__blink.png        fotograma con los ojos cerrados (opcional, 512 entero)
## Si falta la variante se usa ALIASES y después la base; si falta la base, el
## marco muestra el hueco «RETRATO PENDIENTE».

const DIR := "res://assets/art/retratos/"

const G := Color(0.35, 1.0, 0.55)
const AMBER := Color(1.0, 0.8, 0.5)
const GUARDIAN := Color(0.6, 0.85, 1.0)
const KORUGAR := Color(0.78, 0.86, 1.0)

## Clave del guion -> ficha. «self»: la voz es de Hal o de su anillo (nunca
## suena por radio); «hero»: marco doble con el emblema, como Batman en el suyo.
const CAST := {
	"HAL": {"name": "Hal Jordan", "role": "GREEN LANTERN · SECTOR 2814", "portrait": "hal", "color": G, "radio": false, "self": true, "hero": true},
	"HAL_PILOTO": {"name": "Hal Jordan", "role": "PILOTO DE PRUEBAS · PROTOTIPO 7", "portrait": "hal_piloto", "color": Color(0.92, 0.97, 0.9), "radio": false, "self": true, "hero": false},
	"ABIN SUR": {"name": "Abin Sur", "role": "GREEN LANTERN · SECTOR 2814", "portrait": "abin_sur", "color": G, "radio": false, "hero": true},
	"KILOWOG": {"name": "Kilowog", "role": "INSTRUCTOR DEL CUERPO · OA", "portrait": "kilowog", "color": G, "radio": false},
	"TORRE DE CONTROL": {"name": "Torre de control", "role": "◉ FRECUENCIA DE PRUEBAS", "portrait": "torre", "color": AMBER, "radio": true},
	"ANILLO": {"name": "Anillo de poder", "role": "VOLUNTAD · CUERPO DE GREEN LANTERN", "portrait": "anillo", "color": Color(0.75, 1.0, 0.82), "radio": false, "self": true},
	"SINESTRO": {"name": "Sinestro", "role": "GREEN LANTERN · KORUGAR", "portrait": "sinestro", "color": G, "radio": false, "hero": true},
	"TOMAR-RE": {"name": "Tomar-Re", "role": "CONSEJERO VETERANO", "portrait": "tomar_re", "color": G, "radio": false},
	"SALAAK": {"name": "Salaak", "role": "COORDINACIÓN OPERATIVA · OA", "portrait": "salaak", "color": G, "radio": false},
	"GUARDIANES": {"name": "Los Guardianes", "role": "GUARDIANES DEL UNIVERSO", "portrait": "guardianes", "color": GUARDIAN, "radio": false},
	# el consejo habla por varias voces: el anciano (melena blanca larga) es el portavoz
	# y los cinco Guardianes destacados intervienen con su propio punto de vista
	"ANCIANO": {"name": "Guardián anciano", "role": "PORTAVOZ · GUARDIANES DEL UNIVERSO", "portrait": "guardian_anciano", "color": GUARDIAN, "radio": false},
	"REFORMISTA": {"name": "Guardián reformista", "role": "GUARDIANES DEL UNIVERSO", "portrait": "guardianes", "color": GUARDIAN, "radio": false},
	"TRADICIONALISTA": {"name": "Guardián tradicionalista", "role": "GUARDIANES DEL UNIVERSO", "portrait": "guardianes", "color": GUARDIAN, "radio": false},
	"PRAGMATICO": {"name": "Guardián pragmático", "role": "GUARDIANES DEL UNIVERSO", "portrait": "guardianes", "color": GUARDIAN, "radio": false},
	"INVESTIGADOR": {"name": "Guardián investigador", "role": "GUARDIANES DEL UNIVERSO", "portrait": "guardianes", "color": GUARDIAN, "radio": false},
	"MEDIADOR": {"name": "Guardián mediador", "role": "GUARDIANES DEL UNIVERSO", "portrait": "guardianes", "color": GUARDIAN, "radio": false},
	"ARISIA": {"name": "Arisia Rrab", "role": "GREEN LANTERN", "portrait": "arisia", "color": G, "radio": false},
	"CH'P": {"name": "Ch'p", "role": "GREEN LANTERN", "portrait": "chp", "color": G, "radio": false},
	"KATMA TUI": {"name": "Katma Tui", "role": "GREEN LANTERN · KORUGAR", "portrait": "katma_tui", "color": G, "radio": false},
	# Korugar (Capítulo 6): autoridades en acero frío y vecinos
	"CONTROL DE KORUGAR": {"name": "Control planetario", "role": "◉ KORUGAR · FRECUENCIA OFICIAL", "portrait": "kor_control", "color": AMBER, "radio": true},
	"COMANDANTE": {"name": "Comandante Dren", "role": "GUARDIA DE SINESTRO", "portrait": "kor_dren", "color": KORUGAR, "radio": false},
	"OFICIAL": {"name": "Oficial", "role": "FUERZAS DE KORUGAR", "portrait": "kor_oficial", "color": KORUGAR, "radio": false},
	"SOLDADO": {"name": "Soldado", "role": "FUERZAS DE KORUGAR", "portrait": "kor_soldado", "color": KORUGAR, "radio": false},
	"PANADERA": {"name": "Panadera", "role": "CAPITAL DE KORUGAR", "portrait": "kor_panadera", "color": KORUGAR, "radio": false},
	"KORUGARIANO": {"name": "Korugariano", "role": "CAPITAL DE KORUGAR", "portrait": "kor_vecino", "color": KORUGAR, "radio": false},
	"KORUGARIANA": {"name": "Korugariana", "role": "CAPITAL DE KORUGAR", "portrait": "kor_vecina", "color": KORUGAR, "radio": false},
	# Korugar (Capítulo 7): la resistencia, un preso y el general
	"OBRERA": {"name": "Obrera", "role": "FUNDICIÓN · DISTRITO BAJO", "portrait": "kor_obrera", "color": KORUGAR, "radio": false},
	"MAESTRA": {"name": "Maestra", "role": "ESCUELA DEL CANAL", "portrait": "kor_maestra", "color": KORUGAR, "radio": false},
	"EXFUNCIONARIO": {"name": "Exfuncionario", "role": "ANTIGUA OFICINA DE OBRAS", "portrait": "kor_exfuncionario", "color": KORUGAR, "radio": false},
	"COMERCIANTE": {"name": "Comerciante", "role": "DISTRITO BAJO", "portrait": "kor_comerciante", "color": KORUGAR, "radio": false},
	"PRISIONERO": {"name": "Reth", "role": "ZAPATERO · PABELLÓN 2", "portrait": "kor_reth", "color": KORUGAR, "radio": false},
	"GENERAL": {"name": "General Orvak", "role": "EJÉRCITO DE KORUGAR", "portrait": "kor_orvak", "color": KORUGAR, "radio": false},
	"G'NORT": {"name": "G'nort", "role": "GREEN LANTERN", "portrait": "gnort", "color": G, "radio": false},
}

## Expresiones admitidas en el guion.
const EXPRESSIONS := ["neutral", "serio", "ira", "sonrisa", "preocupado", "dolor", "sorpresa", "determinado"]

## Expresión sin PNG propio -> la más cercana (y si tampoco está, la base).
const ALIASES := {
	"ira": "serio",
	"determinado": "serio",
	"dolor": "preocupado",
	"sorpresa": "preocupado",
}


## Ficha de `who` (clave del guion). Si no está en el reparto se crea una
## genérica con el nombre tal cual y sin retrato.
static func cast(who: String) -> Dictionary:
	if CAST.has(who):
		return CAST[who]
	return {"name": who.capitalize(), "role": "", "portrait": "", "color": G, "radio": false}


static var _tex: Dictionary = {}
static var _warned: Dictionary = {}
## Retratos cambiados en tiempo de ejecución (ejecutor: retrato=hal:RUTA, para comparar
## diseños en el motor): retrato -> textura que sustituye a la base y a sus variantes.
static var sustitutos: Dictionary = {}


## Sustituye el retrato `portrait` por la imagen de `ruta`, fuera del proyecto. Sus variantes
## (__talk y __blink son recortes de boca y ojos de la imagen original; expresiones) dejan de
## usarse: el sustituto no habla ni parpadea. Devuelve false si no se puede leer.
static func sustituir(portrait: String, ruta: String) -> bool:
	var img := Image.load_from_file(ruta)
	if img == null or img.is_empty():
		return false
	sustitutos[portrait] = ImageTexture.create_from_image(img)
	return true


## Textura `file` (sin .png) de la carpeta de retratos, o null si no existe.
static func tex(file: String) -> Texture2D:
	if file == "":
		return null
	var raiz: String = file.get_slice("__", 0)
	if sustitutos.has(raiz):
		return sustitutos[raiz] if file == raiz else null
	if not _tex.has(file):
		var path: String = DIR + file + ".png"
		_tex[file] = load(path) if ResourceLoader.exists(path) else null
	return _tex[file]


## Nombre del PNG base para `portrait` con `expr` («kilowog__ira», «kilowog»…)
## o "" si no hay ningún PNG de ese personaje todavía.
static func base_file(portrait: String, expr: String) -> String:
	if portrait == "":
		return ""
	for e in [expr, String(ALIASES.get(expr, ""))]:
		if e != "" and e != "neutral" and tex("%s__%s" % [portrait, e]) != null:
			return "%s__%s" % [portrait, e]
	if tex(portrait) != null:
		return portrait
	if OS.is_debug_build() and not _warned.has(portrait):
		_warned[portrait] = true
		print("RETRATO PENDIENTE: ", DIR, portrait, ".png")
	return ""


## Iniciales para el hueco «RETRATO PENDIENTE» («Abin Sur» -> «AS»).
static func initials(name_: String) -> String:
	var ini := ""
	for w in name_.split(" ", false):
		if w.length() > 2 or ini == "":
			ini += w.substr(0, 1)
	return ini.substr(0, 2).to_upper()
