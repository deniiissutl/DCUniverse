class_name Expedientes
extends RefCounted
## Expedientes coleccionables del Archivo del Cuerpo (Capítulo 5 en adelante).
## Cada uno se recoge en una zona de su capítulo y queda guardado en `Game.progress["expedientes"]`;
## el menú los enseña en Archivo del Cuerpo → Operaciones (`title.gd`).
## Los de capítulos futuros se añaden aquí, sin tocar el menú.

const CLAVE := "expedientes"
## Dónde se recogen los de cada capítulo (lo dice el menú mientras faltan).
const LUGAR := {5: "Se recoge recorriendo Oa", 6: "Se recoge en Korugar", 7: "Clasificado · Se recoge en Korugar"}
## id, capítulo, título, categoría, zona (Oa: id de la fase sin «oa_»; Korugar: id de la fase) y texto.
const LISTA := [
	{"id": "sector_2814", "cap": 5, "titulo": "Sector 2814", "sub": "Jurisdicción", "zona": "archivo",
		"texto": "Cuarenta y siete mundos habitados, tres rutas comerciales y un planeta azul que no figura en ninguna de ellas. Titular anterior: Abin Sur. Titular actual: Hal Jordan. Nota del archivero: «Presenta los informes tarde, pero los presenta»."},
	{"id": "ultima_patrulla", "cap": 5, "titulo": "La última patrulla de Abin Sur", "sub": "Registro de vuelo · 2007", "zona": "archivo",
		"texto": "Ruta trazada hasta un mundo sin contacto previo. Últimas órdenes al anillo: proteger a los habitantes de la zona de impacto y buscar un sucesor. En ese orden."},
	{"id": "estacion_k7", "cap": 5, "titulo": "Evacuación de la estación K-7", "sub": "Operación · 2007", "zona": "archivo",
		"texto": "Primera operación conjunta de Sinestro y Jordan. Todos los ocupantes, evacuados. El Cuerpo la usa hoy como ejercicio de coordinación para reclutas."},
	{"id": "metodo_kilowog", "cap": 5, "titulo": "Método Kilowog, novena revisión", "sub": "Adiestramiento", "zona": "entreno",
		"texto": "«Regla uno: el recluta se levanta. Regla dos: si no se levanta, lo levantas tú. Regla tres: que nunca sepa que existe la regla dos»."},
	{"id": "luz_solida", "cap": 5, "titulo": "Estudio sobre la luz sólida", "sub": "Investigación", "zona": "laboratorios",
		"texto": "La resistencia de una construcción no depende de la potencia del anillo, sino de la claridad con que su portador la imagina. Firma el estudio Ch'p. La muestra principal es una nuez."},
	{"id": "red_balizas", "cap": 5, "titulo": "Red de balizas del 2814", "sub": "Navegación", "zona": "plataforma",
		"texto": "Doce balizas marcan el paso seguro entre los campos de asteroides del sector. Se revisan una vez por ciclo. Se desplazan más a menudo."},
	# Korugar: las cinco pruebas del archivo de la Administración y un cuaderno
	{"id": "kor_detenciones", "cap": 6, "titulo": "Detenciones preventivas", "sub": "Korugar · Administración Central", "zona": "registros",
		"texto": "1.208 detenciones en un año. Causa más repetida: «actitud». Casilla de fecha de salida: en blanco en 412. En el margen, a lápiz, alguien preguntó si era un error. La pregunta también está archivada."},
	{"id": "kor_desaparecidos", "cap": 6, "titulo": "Lista de traslados", "sub": "Korugar · Administración Central", "zona": "registros",
		"texto": "Cuatrocientos doce nombres. Origen: detención preventiva. Destino: «reubicación». No consta dirección, ni vehículo, ni quién firmó la llegada. A las familias se les comunica que el interesado se ha mudado."},
	{"id": "kor_restricciones", "cap": 6, "titulo": "Medidas excepcionales", "sub": "Korugar · Decreto y prórrogas", "zona": "registros",
		"texto": "Decreto 1: toque de queda durante treinta días tras el atentado del puerto. Prórrogas: 151. A partir de la número doce el documento deja de incluir la fecha de vencimiento. Nadie la reclamó."},
	{"id": "kor_control_civil", "cap": 6, "titulo": "Vecinos colaboradores", "sub": "Korugar · Control civil", "zona": "registros",
		"texto": "Descuento del quince por ciento en el alquiler por cada informe útil. El programa se amplió dos veces por exceso de solicitudes. El edificio con más informes de la capital tiene once viviendas y once informantes."},
	{"id": "kor_clasificacion", "cap": 6, "titulo": "Clasificación de la población", "sub": "Korugar · Registro general", "zona": "registros",
		"texto": "Una letra por habitante. A: fiable. B: a observar. C: a tratar. Se revisa cada noche. Tui, Katma: C, con una nota al pie: «No intervenir. Orden directa de T. Sinestro»."},
	{"id": "kor_diario", "cap": 6, "titulo": "Cuaderno de un soldado", "sub": "Korugar · Entregado en mano", "zona": "refugio",
		"texto": "«Dren cree en esto de verdad, y es buena persona. Yo no sé en qué creo. En el turno somos nueve: tres están convencidos, uno disfruta y los demás miramos el reloj. Hoy he pedido los papeles a mi maestra»."},
	# Korugar, clasificados: los registros de la prisión y las órdenes del archivo central
	{"id": "kor_periodistas", "cap": 7, "titulo": "Módulo de prensa", "sub": "Korugar · Registro de prisioneros", "zona": "prisioneros",
		"texto": "Diecinueve periodistas de cuatro cabeceras. Motivo común: publicar el número de detenidos. La última, de treinta y un años, publicó solo el número, sin comentario. El registro lo llama «agravante»."},
	{"id": "kor_desobediencia", "cap": 7, "titulo": "Módulo militar", "sub": "Korugar · Registro de prisioneros", "zona": "prisioneros",
		"texto": "Once soldados y un sargento. Recibieron la orden de disparar sobre una fila de gente y no lo hicieron. Consta que la fila esperaba para comprar pan. Consta también que nadie más disparó ese día."},
	{"id": "kor_protestas", "cap": 7, "titulo": "Módulo civil", "sub": "Korugar · Registro de prisioneros", "zona": "prisioneros",
		"texto": "Sesenta y cinco nombres de una sentada en la plaza del canal. Duración: veinte minutos. Pancartas: ninguna. Oficio más repetido: panadero. Cuatro no estaban allí; pasaban por la calle."},
	{"id": "kor_ordenes", "cap": 7, "titulo": "Órdenes de detención", "sub": "Korugar · Archivo central", "zona": "archivos",
		"texto": "Mil doscientas ocho órdenes con el mismo formato: nombre, hora y una línea para el motivo. En las del último año la línea viene ya impresa. Dice «prevención»."},
	{"id": "kor_desapariciones", "cap": 7, "titulo": "Destinos", "sub": "Korugar · Archivo central", "zona": "archivos",
		"texto": "De los cuatrocientos doce trasladados: noventa y seis en la instalación de los hornos, doscientos setenta y cinco repartidos en presas, túneles y minas. En los cuarenta y uno restantes pone «destino pendiente». El 388 es uno de ellos."},
	{"id": "kor_operaciones", "cap": 7, "titulo": "Operaciones civiles", "sub": "Korugar · Archivo central", "zona": "archivos",
		"texto": "Trescientas dos operaciones en barrios de la capital. Cada calle tiene número, plano de escaleras y una lista de quién abre la puerta a quién. En ninguna se menciona un delito."},
	{"id": "kor_autorizaciones", "cap": 7, "titulo": "Autorizaciones directas", "sub": "Korugar · Archivo central · 2007-2012", "zona": "archivos",
		"texto": "Sesenta autorizaciones, una por mes durante cinco años, firmadas por Thaal Sinestro sin pasar por el consejo. Junto a la primera, a mano: «Hasta que puedan prescindir de mí». La nota no se repite en las demás."},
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


static func de_cap(cap: int) -> Array:
	return LISTA.filter(func(e: Dictionary) -> bool: return int(e["cap"]) == cap)


## Cuántos se tienen de un capítulo (0 = de todos).
static func recogidos(cap: int = 0) -> int:
	var n: int = 0
	for e: Dictionary in (LISTA if cap == 0 else de_cap(cap)):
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
