class_name Expedientes
extends RefCounted
## Expedientes coleccionables del Archivo del Cuerpo (Capítulo 5 en adelante).
## Cada uno se recoge en una zona de Oa y queda guardado en `Game.progress["expedientes"]`;
## el menú los enseña en Archivo del Cuerpo → Operaciones (`title.gd`).
## Los de capítulos futuros se añaden aquí, sin tocar el menú.

const CLAVE := "expedientes"
## id, título, categoría, zona de Oa (id de la fase sin «oa_») y texto.
const LISTA := [
	{"id": "sector_2814", "titulo": "Sector 2814", "sub": "Jurisdicción", "zona": "archivo",
		"texto": "Cuarenta y siete mundos habitados, tres rutas comerciales y un planeta azul que no figura en ninguna de ellas. Titular anterior: Abin Sur. Titular actual: Hal Jordan. Nota del archivero: «Presenta los informes tarde, pero los presenta»."},
	{"id": "ultima_patrulla", "titulo": "La última patrulla de Abin Sur", "sub": "Registro de vuelo · 2007", "zona": "archivo",
		"texto": "Ruta trazada hasta un mundo sin contacto previo. Últimas órdenes al anillo: proteger a los habitantes de la zona de impacto y buscar un sucesor. En ese orden."},
	{"id": "estacion_k7", "titulo": "Evacuación de la estación K-7", "sub": "Operación · 2007", "zona": "archivo",
		"texto": "Primera operación conjunta de Sinestro y Jordan. Todos los ocupantes, evacuados. El Cuerpo la usa hoy como ejercicio de coordinación para reclutas."},
	{"id": "metodo_kilowog", "titulo": "Método Kilowog, novena revisión", "sub": "Adiestramiento", "zona": "entreno",
		"texto": "«Regla uno: el recluta se levanta. Regla dos: si no se levanta, lo levantas tú. Regla tres: que nunca sepa que existe la regla dos»."},
	{"id": "luz_solida", "titulo": "Estudio sobre la luz sólida", "sub": "Investigación", "zona": "laboratorios",
		"texto": "La resistencia de una construcción no depende de la potencia del anillo, sino de la claridad con que su portador la imagina. Firma el estudio Ch'p. La muestra principal es una nuez."},
	{"id": "red_balizas", "titulo": "Red de balizas del 2814", "sub": "Navegación", "zona": "plataforma",
		"texto": "Doce balizas marcan el paso seguro entre los campos de asteroides del sector. Se revisan una vez por ciclo. Se desplazan más a menudo."},
]


static func de_zona(zona: String) -> Array:
	return LISTA.filter(func(e: Dictionary) -> bool: return e["zona"] == zona)


static func ficha(id: String) -> Dictionary:
	for e: Dictionary in LISTA:
		if e["id"] == id:
			return e
	return {}


static func tiene(id: String) -> bool:
	return (Game.progress.get(CLAVE, []) as Array).has(id)


static func recogidos() -> int:
	var n: int = 0
	for e: Dictionary in LISTA:
		if tiene(String(e["id"])):
			n += 1
	return n


## Guarda el expediente. Devuelve false si ya se tenía o no existe.
static func recoger(id: String) -> bool:
	if tiene(id) or ficha(id).is_empty():
		return false
	var l: Array = (Game.progress.get(CLAVE, []) as Array).duplicate()
	l.append(id)
	Game.progress[CLAVE] = l
	Game.save_game()
	return true
