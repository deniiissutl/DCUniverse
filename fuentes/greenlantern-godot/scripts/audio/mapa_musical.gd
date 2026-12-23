class_name MapaMusical
extends RefCounted
## Solo datos: qué temas hay, de qué capas se componen, qué archivo suena para cada
## capa y qué tema corresponde a cada capítulo y fase. Diseño en docs/BANDA_SONORA.md.
##
## Archivos de cada capa, por orden de preferencia (el primero que exista):
##   1. definitivo  res://assets/musica/<tema>/<sección>_<capa>.ogg  (o .wav)
##   2. provisional res://assets/musica/provisional/<tema base>_<sección>_<capa>.ogg
##      (placeholders sintetizados por herramientas/generar_audio.py)
##   3. respaldo    res://assets/audio/<respaldo>.ogg  (mezcla antigua, una sola capa)
## Para estrenar la música definitiva basta con copiar los .ogg a assets/musica/<tema>/
## con esos nombres: no hay que tocar la lógica. En cuanto un tema tiene un archivo
## definitivo, sus capas que falten se omiten (no se mezclan con las provisionales). Todas las capas y secciones de un tema
## deben durar lo mismo (compases enteros al tempo indicado) y empezar en el tiempo 1.
##
## Campos de un tema:
##   bpm        tempo (para los cambios de sección en la barra siguiente)
##   secciones  {sección: [capas]}; con más de una se monta un AudioStreamInteractive
##   encadenar  true = las secciones se suceden solas (a → b → a…) para no repetir
##   intensidad intensidad inicial (0..1) si la llamada no indica otra
##   amenaza    cuánto sube la intensidad por enemigo vivo (0 = no se adapta)
##   umbrales   intensidad desde la que entra cada capa (por defecto UMBRALES)
##   respaldo   mezcla antigua de assets/audio si no hay ninguna capa
##   db         ganancia del tema
##   como       hereda todo de otro tema (y usa sus placeholders) hasta tener archivos propios

const DEFINITIVA := "res://assets/musica/%s/%s_%s"
const PROVISIONAL := "res://assets/musica/provisional/%s_%s_%s.ogg"
const LEGADO := "res://assets/audio/%s.ogg"

## Capas estándar, de menos a más: lecho armónico, bajo, percusión, arpegio y motivo.
const UMBRALES := {"base": 0.0, "pulso": 0.15, "ritmo": 0.35, "brillo": 0.55, "melodia": 0.75}
const CAPAS := ["base", "pulso", "ritmo", "brillo", "melodia"]
const CAPAS_SUAVES := ["base", "pulso", "brillo", "melodia"]

const TEMAS := {
	# Pantalla de título: la mezcla de siempre.
	"menu": {"bpm": 84, "secciones": {"principal": ["base"]}, "respaldo": "musica_menu", "db": -4.0},
	# Familias reutilizables (docs/BANDA_SONORA.md, §3).
	"exploracion": {"bpm": 80, "secciones": {"a": CAPAS_SUAVES, "b": CAPAS_SUAVES}, "encadenar": true,
		"intensidad": 0.6, "respaldo": "musica_menu", "db": -4.0},
	"entrenamiento": {"bpm": 112, "secciones": {"a": CAPAS, "b": CAPAS}, "encadenar": true,
		"intensidad": 0.8, "amenaza": 0.1, "respaldo": "musica_combate", "db": -4.0},
	"tension": {"bpm": 92, "secciones": {"principal": CAPAS}, "intensidad": 0.4, "amenaza": 0.15,
		"respaldo": "musica_menu", "db": -4.0},
	"combate": {"bpm": 128, "secciones": {"a": CAPAS, "b": CAPAS}, "encadenar": true,
		"intensidad": 0.7, "amenaza": 0.1, "respaldo": "musica_combate", "db": -4.0},
	"crisis": {"bpm": 140, "secciones": {"principal": CAPAS}, "intensidad": 0.85, "amenaza": 0.1,
		"respaldo": "musica_jefe", "db": -4.0},
	"cierre": {"bpm": 72, "secciones": {"principal": CAPAS_SUAVES}, "intensidad": 0.8,
		"respaldo": "musica_menu", "db": -4.0},
	# Variantes de época y lugar: hoy suenan con los placeholders de su familia; con
	# archivos en assets/musica/<tema>/ suenan los suyos.
	"oa_2007": {"como": "exploracion"},
	"cuerpo_2012": {"como": "entrenamiento"},
	"korugar": {"como": "tension"},
	"fractura": {"como": "crisis"},
}

## Ambientes en bucle (bus Ambiente), con el mismo esquema de archivos.
const AMBIENTES := {
	"amb_oa": {"secciones": {"principal": ["base"]}, "db": -10.0},
	"amb_espacio": {"secciones": {"principal": ["base"]}, "db": -12.0},
	"amb_korugar": {"secciones": {"principal": ["base"]}, "db": -11.0},
	# Ferris Aircraft (Capítulo 1): viento, motores lejanos (pulso) y taller con radio (brillo).
	# Las dos últimas las enciende el decorado según dónde esté Hal.
	"amb_aerodromo": {"secciones": {"principal": ["base", "pulso", "brillo"]}, "intensidad": 0.0, "db": -9.0},
}

## Nombres antiguos de Sfx.music(): siguen funcionando.
const ALIAS := {"musica_menu": "menu", "musica_combate": "combate", "musica_jefe": "crisis"}

## Ambiente de fondo de cada capítulo (se puede cambiar por fase con «amb»).
const AMBIENTE_CAPITULO := {
	3: "amb_oa", 4: "amb_oa", 5: "amb_espacio", 6: "amb_korugar", 7: "amb_korugar", 8: "amb_korugar",
}

## Capítulo → fase → [tema, intensidad] o {"tema", "i", "amb"}. Una fase que no está
## deja sonar lo que haya. «side_*» vale para todas las historias opcionales.
const FASES := {
	3: {
		"jornada": ["oa_2007", 0.4], "historia": ["oa_2007", 0.8], "rescate": ["entrenamiento", 0.6],
		"sinestro": ["entrenamiento", 0.7], "sectores": ["oa_2007", 0.6], "bateria": ["oa_2007", 0.9],
		"guardianes": ["tension", 0.2], "conjunta": ["combate", 0.7], "companeros": ["cierre", 0.6],
		"visita": ["oa_2007", 0.5], "final": ["cierre", 1.0],
	},
	4: {
		"entreno": ["entrenamiento", 0.8], "mision": ["cierre", 0.5],
		"llegada": {"tema": "tension", "i": 0.3, "amb": "amb_espacio"}, "interior": ["tension", 0.6],
		"evacuacion": ["crisis", 0.6], "combate": ["combate", 0.8], "cooperacion": ["entrenamiento", 1.0],
		"despues": ["cierre", 0.6], "regreso": {"tema": "exploracion", "i": 0.5, "amb": "amb_oa"},
		"ultima": ["cierre", 1.0],
	},
	5: {
		"prologo": ["cierre", 0.4], "patrulla": {"tema": "cuerpo_2012", "i": 0.5, "amb": "amb_espacio"},
		"oa_plataforma": {"tema": "exploracion", "i": 0.5, "amb": "amb_oa"}, "oa_camara": {"tema": "exploracion", "i": 0.3, "amb": "amb_oa"},
		"oa_entreno": {"tema": "entrenamiento", "i": 0.4, "amb": "amb_oa"}, "oa_archivo": {"tema": "exploracion", "i": 0.4, "amb": "amb_oa"},
		"oa_laboratorios": {"tema": "exploracion", "i": 0.6, "amb": "amb_oa"},
		"sinestro": {"tema": "cierre", "i": 0.4, "amb": "amb_oa"}, "localizar": {"tema": "tension", "i": 0.3, "amb": "amb_espacio"},
		"fragmentos": ["crisis", 0.6], "estabilizar": ["tension", 0.6], "pasajeros": ["tension", 0.5],
		"causa": ["tension", 0.2], "aviso": {"tema": "exploracion", "i": 0.3, "amb": "amb_oa"},
		"destino": {"tema": "cierre", "i": 1.0, "amb": "amb_espacio"}, "side_*": ["cuerpo_2012", 0.5],
	},
	6: {
		"aproximacion": {"tema": "korugar", "i": 0.3, "amb": "amb_espacio"}, "plataforma": {"tema": "korugar", "i": 0.2, "amb": "amb_korugar"},
		"ciudad": ["korugar", 0.3], "senal": ["tension", 0.3], "encuentro": ["fractura", 0.3],
		"localizar": ["korugar", 0.5], "infiltracion": ["tension", 0.6], "registros": ["korugar", 0.4],
		"colaboradores": ["crisis", 0.6], "escape": ["crisis", 0.9], "refugio": ["fractura", 0.3],
		"emboscada": ["combate", 0.8], "comandante": ["crisis", 1.0], "llamada": ["fractura", 0.6],
		"final": ["cierre", 0.5],
	},
	7: {
		"refugio": {"tema": "fractura", "i": 0.2, "amb": "amb_korugar"}, "resistencia": ["fractura", 0.3],
		"localizar": ["korugar", 0.5], "seguridad": ["tension", 0.4], "prisioneros": ["tension", 0.5],
		"desaparecidos": ["tension", 0.6], "liberar": ["crisis", 0.5], "guardia": ["combate", 0.9],
		"katma": ["fractura", 0.2], "general": ["crisis", 1.0], "archivos": ["korugar", 0.4],
		"despedida": ["cierre", 0.4], "regreso": {"tema": "fractura", "i": 0.6, "amb": "amb_espacio"},
	},
	8: {
		"orden": ["korugar", 0.4], "division": ["fractura", 0.3], "vigilancia": ["tension", 0.5],
		"plataforma": ["combate", 0.7], "transportes": ["combate", 0.8], "defensas": ["crisis", 0.8],
		"heridos": ["cierre", 0.4], "zonas": ["combate", 0.8], "ruta": ["cuerpo_2012", 0.8],
		"prisioneros": ["crisis", 1.0], "golpe": ["fractura", 1.0], "caida": ["cierre", 0.8],
	},
}


## Nombre de tema para una llamada antigua o nueva.
static func alias(nombre: String) -> String:
	return String(ALIAS.get(nombre, nombre))


## Definición completa de un tema del catálogo (resuelve «como»). Vacía si no existe.
## Añade «_placeholder»: el tema cuyos archivos provisionales usa.
static func definicion(catalogo: Dictionary, tema: String) -> Dictionary:
	if not catalogo.has(tema):
		return {}
	var d: Dictionary = (catalogo[tema] as Dictionary).duplicate()
	var placeholder: String = tema
	var saltos: int = 0
	while d.has("como") and saltos < 4:
		placeholder = String(d["como"])
		var padre: Dictionary = (catalogo.get(placeholder, {}) as Dictionary).duplicate()
		d.erase("como")
		padre.merge(d, true)
		d = padre
		saltos += 1
	d["_placeholder"] = placeholder
	return d


## Rutas candidatas de una capa, por orden de preferencia. Con «solo_definitiva» (el tema
## ya tiene archivos propios) no se mezclan sus capas con las provisionales.
static func rutas(tema: String, placeholder: String, seccion: String, capa: String, solo_definitiva: bool = false) -> PackedStringArray:
	var base: String = DEFINITIVA % [tema, seccion, capa]
	var out := PackedStringArray([base + ".ogg", base + ".wav"])
	if not solo_definitiva:
		out.append(PROVISIONAL % [placeholder, seccion, capa])
	return out


## Señal de fase: {"tema", "intensidad"} y/o {"ambiente"} (solo si la fase lo cambia
## expresamente; el de fondo del capítulo está en AMBIENTE_CAPITULO). Vacía si nada cambia.
static func cue(capitulo: int, fase: String) -> Dictionary:
	var out := {}
	var fases: Dictionary = FASES.get(capitulo, {})
	var e: Variant = fases.get(fase, fases.get("side_*") if fase.begins_with("side_") else null)
	if e is Array:
		out["tema"] = String(e[0])
		out["intensidad"] = float(e[1])
	elif e is Dictionary:
		out["tema"] = String(e["tema"])
		out["intensidad"] = float(e.get("i", -1.0))
		if e.has("amb"):
			out["ambiente"] = String(e["amb"])
	return out
