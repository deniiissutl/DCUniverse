extends KorugarBase
## CAPÍTULO 7 · ORDEN ABSOLUTO (2012, Korugar). Ver docs/CAPITULOS_03_08.md.
##
## Sigue donde acabó el 6: Hal se ha quedado en Korugar para reunir pruebas y descubre que no
## basta con reunirlas. No hay ejército rebelde ni villanos de una pieza: hay vecinos que no se
## ponen de acuerdo, soldados que dudan y un general que duerme bien. Sinestro sigue siendo un
## Green Lantern respetado, con su anillo verde; el Capítulo 8 parte de ahí.
##
## refugio → resistencia                  la decisión y la gente que se ha quedado
## localizar · seguridad · prisioneros · desaparecidos · liberar
##                                        operación «Los desaparecidos»: los cinco objetivos
## guardia                                la unidad de élite y el soldado que tira el arma
## katma                                  por qué se queda
## general                                el general Orvak (scripts/general_boss.gd)
## archivos → despedida → regreso         las órdenes firmadas y la vuelta a Oa
##
## Progreso: los expedientes van a `expedientes` (scripts/expedientes.gd).

const E := preload("res://scripts/levels/cap07_decorado.gd")
const ROJO := Vigilancia.ROJO
const DETENIDOS := 24               # personas por pabellón
## Galería: vano de cada pabellón y salida a la que camina su gente.
const PABELLONES := [[1, 0], [3, 0], [6, 1], [8, 1]]
const SALIDAS := [2430.0, 5670.0]
const GALERIA_X1 := 6100.0
const CAJAS_DX := 92.0              # las cajas, respecto al centro de cada túnel
## Rastros del perímetro: [x, z, nombre, lo que dice el anillo].
const SEGURIDAD := [
	[1000.0, 170.0, "Rondas", "Dos rondas. Se cubren la espalda, pero nunca las dos a la vez."],
	[1750.0, 120.0, "Cámaras", "Cámaras con un segundo de pausa en cada extremo."],
	[2700.0, 170.0, "Sensores", "Sensores de vibración en las paredes. Los golpes se oyen. Un corte limpio o un tirón, no."],
	[3650.0, 120.0, "Enlace de alarma", "Si salta la alarma, el refuerzo tarda once segundos. La orden adjunta dice: «Sin testigos»."],
]
## Registros de la prisión: [expediente, x, etiqueta, quién comenta, comentario].
const FICHAS := [
	["kor_periodistas", 700.0, "Copiar el módulo de prensa", "KATMA TUI", "Conozco esa cabecera. Dijeron que había cerrado por falta de lectores."],
	["kor_desobediencia", 1650.0, "Copiar el módulo militar", "HAL", "Soldados. Encierran a sus propios soldados."],
	["kor_protestas", 2600.0, "Copiar el módulo civil", "KATMA TUI", "Una sentada por el precio del pan. Yo creí que se habían ido al sur."],
]
## Archivo central: igual que `FICHAS`.
const ORDENES := [
	["kor_ordenes", 800.0, "Leer las órdenes de detención", "HAL", "Ni un nombre mal escrito. Ni una duda."],
	["kor_desapariciones", 1400.0, "Leer los destinos", "KATMA TUI", "«Destino pendiente». Cuarenta y una veces."],
	["kor_operaciones", 2000.0, "Leer las operaciones civiles", "KATMA TUI", "Esa es mi calle. Tiene número de operación."],
	["kor_autorizaciones", 2600.0, "Leer las autorizaciones", "ANILLO", "Sesenta autorizaciones, una por mes. Las sesenta, de Thaal Sinestro."],
]

var jefe: GeneralBoss = null
var _convoy: E.Convoy = null
var _galeria: E.Galeria = null
var _archivo: E.ArchivoCentral = null
var _rejas: Array[E.Reja] = []
var _cerrojos: Array[E.Cerrojo] = []
var _grupos: Array[E.Detenidos] = []
var _soldado: Captura.Armado = null
var _copiadas: int = 0
var _lectura: float = 0.0           # identificando a los de un pabellón
var _libres: Array = []             # pabellones ya a salvo: se conservan al reintentar
var _silencio: int = 0              # pabellones que han salido sin que nadie se entere
var _reintento: bool = false
var _en_alarma: bool = false
var _hubo_alarma: bool = false      # en toda la fuga, reintentos incluidos
var _perdido: bool = false          # un grupo ha caído: la fase está a punto de repetirse
var _tiro_t: float = 0.0
var _tiro_g: E.Detenidos = null
var _oleada: int = 0


# ---------------------------------------------------------------- datos del capítulo

func phases() -> Array:
	return ["refugio", "resistencia", "localizar", "seguridad", "prisioneros", "desaparecidos", "liberar",
		"guardia", "katma", "general", "archivos", "despedida", "regreso"]


func chapter_num() -> int:
	return 7


func chapter_title() -> String:
	return "ORDEN ABSOLUTO"


func chapter_year() -> String:
	return "2012"


func files_seen() -> Array:
	return ["katma_tui", "sinestro"]


func end_text() -> String:
	return "Fin del capítulo 7"


func chapter_card() -> void:
	title_card("GREEN LANTERN", "2012", "CAPÍTULO 7 — ORDEN ABSOLUTO")


## Rodilla en tierra y asomada por encima de las cajas.
const AGACHADA := {"lean": 0.22, "head": -0.1, "l_sh": 0.2, "l_el": 0.7, "r_sh": 0.1, "r_el": 0.6, "l_hip": 1.45, "l_knee": 2.1, "r_hip": -0.15, "r_knee": 1.9, "drop": -8.0}
var _katma_oculta: bool = false


func clear_stage() -> void:
	super.clear_stage()
	jefe = null
	_convoy = null
	_galeria = null
	_archivo = null
	_soldado = null
	_tiro_g = null
	_en_alarma = false
	_perdido = false
	_rejas.clear()
	_cerrojos.clear()
	_grupos.clear()


func retry_phase() -> void:
	_reintento = true
	super.retry_phase()
	_reintento = false


func _pon(a: Actor, x: float, z: float, altura: float = 0.0) -> void:
	a.level = self
	a.wx = x
	a.wz = z
	a.alt = altura
	world.add_child(a)
	_decor.append(a)


## Objetivo de hablar o mirar: cuenta desde cero cada vez que se entra en la fase.
func _escuchar(texto: String, ids: Array, entonces: Callable) -> void:
	for id: String in ids:
		_talked.erase(id)
	goal_n(texto, talked_count.bind(ids), ids.size(), _tras_la_radio.bind(entonces))


# ---------------------------------------------------------------- 1. una decisión difícil

func _ph_refugio() -> void:
	interior(D.Refugio.new(), 2700.0, 420.0)
	suelo = "tierra"
	katma = npc("katma", 1900.0, 110.0, -1)
	vecino(2380.0, 60.0, -1, 1)
	look_poi("detenciones", 800.0, 70.0, "Revisar las detenciones", [
		["line", "ANILLO", "Mil doscientas ocho detenciones. Ninguna antes de las tres de la madrugada, ninguna después de las cinco."],
		["line", "HAL", "Eso no son arrestos. Es un turno."],
	])
	look_poi("traslados", 1200.0, 60.0, "Revisar los traslados", [
		["line", "ANILLO", "Cuatrocientos doce traslados. El mismo vehículo en todos. Vuelve siempre vacío."],
		["line", "HAL", "¿Vuelve de dónde?"],
		["line", "ANILLO", "El campo «destino» no está borrado. No existe."],
	])
	look_poi("trabajos", 1560.0, 60.0, "Revisar los suministros", [
		["line", "ANILLO", "Raciones, botas y herramientas para un lugar sin nombre. Las botas se repiten cada tres meses."],
		["line", "HAL", "Nadie gasta unas botas en una celda. Los tienen trabajando."],
	])
	cine.play([
		_plano(1150.0, 0.8, 5.0),
		["wait", 0.6],
		["call", chapter_card],
		["wait", 3.6],
		["line", "KATMA TUI", "Cuatro noches copiando papeles. Deberías dormir."],
		["line", "HAL", "Mañana. Falta poner juntos los tres montones."],
		["cam_free"],
	], func() -> void:
		_escuchar("Revisa los registros", ["detenciones", "traslados", "trabajos"], _decision))


func _decision() -> void:
	cine.play([
		["call", land_hal.bind(0.6)],
		["walk", 1720.0],
		_plano(1810.0, 1.06, 1.4),
		["line", "HAL", "Los detienen por la noche, los borran y los ponen a trabajar. Está todo aquí. Solo falta dónde."],
		["line", "KATMA TUI", "Con eso ya puedes volver a Oa."],
		["line", "HAL", "¿Y ellos?"],
		["line", "KATMA TUI", "Ellos seguirán donde están mientras los Guardianes leen."],
		["wait", 0.8],
		["line", "KATMA TUI", "Escúchame antes de decir nada. Hace tres años ayudé a un hombre a salir del planeta. A él no lo cogieron. A su escalera, sí. Once vecinos."],
		["line", "HAL", "No me lo habías contado."],
		["line", "KATMA TUI", "Te lo cuento ahora. Si te metes en esto, lo pagará alguien que no llevará anillo."],
		["line", "HAL", "¿Y si no me meto?"],
		["line", "KATMA TUI", "También. Más despacio."],
		["wait", 1.0],
		["line", "HAL", "Entonces no me sirve copiar papeles e irme. No sabría qué contestar cuando me pregunten qué hice al enterarme."],
		["line", "KATMA TUI", "Hay gente a la que deberías oír primero. No te van a dar las gracias."],
	], func() -> void: _fundido(next_phase, "Taller textil, distrito bajo"))


# ---------------------------------------------------------------- 2. la resistencia de Korugar

func _ph_resistencia() -> void:
	interior(E.Taller.new(), 2700.0, 420.0)
	suelo = "tierra"
	katma = npc("katma", 560.0, 120.0, 1)
	var obrera := vecino(980.0, 110.0, -1, 0)
	vecino(1330.0, 70.0, -1, 4)
	vecino(1720.0, 80.0, -1, 3)
	vecino(2100.0, 70.0, -1, 2)
	talk_poi("obrera", 1010.0, 150.0, "Hablar con la obrera", [
		["line", "OBRERA", "Somos sesenta en la fundición. Con lo que cabe en un carro de chatarra se abre la puerta de un cuartel. Esta noche, si hace falta."],
		["line", "HAL", "¿Y al día siguiente?"],
		["line", "OBRERA", "Al día siguiente ya no estarán. Eso me vale."],
	])
	talk_poi("maestra", 1370.0, 140.0, "Hablar con la maestra", [
		["line", "MAESTRA", "Yo no quiero echar a nadie. Quiero que mis alumnos escriban una redacción sin preguntarme si la va a leer alguien más."],
		["line", "HAL", "Suena a poco."],
		["line", "MAESTRA", "Pues llevo nueve años sin conseguirlo."],
	])
	talk_poi("exfuncionario", 1760.0, 140.0, "Hablar con el exfuncionario", [
		["line", "EXFUNCIONARIO", "Trabajé con él. Leía cada informe, incluso los malos. Si alguien le enseña hasta dónde ha llegado esto, rectificará."],
		["line", "HAL", "Yo también lo pienso."],
		["line", "EXFUNCIONARIO", "Lo digo cada vez que nos reunimos. Cada vez me contesta menos gente."],
	])
	talk_poi("comerciante", 2140.0, 140.0, "Hablar con el comerciante", [
		["line", "COMERCIANTE", "¿Qué quiere que le diga? Abro a las siete, cierro a las seis. Antes me robaban dos veces al mes. Ahora, ninguna."],
		["line", "HAL", "Pero ha venido."],
		["line", "COMERCIANTE", "Mi mujer reparte la comida. Yo sujeto la puerta. No me pida más."],
	])
	cine.play([
		_plano(760.0, 0.92, 5.0),
		["wait", 0.6],
		["line", "OBRERA", "Apaga eso. Apágalo, que se ve desde la calle."],
		["line", "HAL", "No he venido a..."],
		["line", "OBRERA", "Sé lo que eres. El de los carteles lleva el mismo anillo. ¿Nos has traído a uno de los suyos, Katma?"],
		["call", func() -> void: obrera.call("walk_to", 900.0, 90.0, -1)],
		["wait", 0.8],
		["line", "KATMA TUI", "Yo también lo llevo. Y llevo cuatro años trayéndote la harina."],
		["line", "OBRERA", "Tú eres de aquí."],
		["line", "KATMA TUI", "Por eso sé lo que cuesta entrar por esa puerta. Él podía haberse ido con lo que tiene. Ha preguntado por vosotros."],
		["wait", 0.6],
		["line", "HAL", "Me voy si queréis. Pero antes me gustaría escuchar."],
		["line", "OBRERA", "Pues escucha. Aquí no pensamos todos lo mismo."],
		["cam_free"],
	], func() -> void:
		_escuchar("Escucha a los que se han quedado", ["obrera", "maestra", "exfuncionario", "comerciante"], _acuerdo))


func _acuerdo() -> void:
	cine.play([
		_plano(clampf(hal.wx, 900.0, 1900.0), 0.86, 1.6),
		["line", "OBRERA", "Ya ves. Ni para el té nos ponemos de acuerdo."],
		["line", "MAESTRA", "En una cosa sí. Queremos saber dónde están."],
		["line", "COMERCIANTE", "Yo vendo la lona de los transportes. Uno sale cada noche por la vía de servicio, hacia los hornos viejos. Allí no hay nada."],
		["line", "EXFUNCIONARIO", "En el plano de obras figura como «reserva». Lo tramité yo. No pregunté de qué."],
		["line", "HAL", "Entonces esta noche lo sigo."],
		["line", "OBRERA", "Si entras a golpes, los matan antes de que llegues a la segunda puerta."],
		["line", "HAL", "Pues no entraré a golpes."],
	], func() -> void: _fundido(next_phase, "Vía de servicio"))


# ---------------------------------------------------------------- 3. los desaparecidos

## Objetivo 1 · localizar la instalación siguiendo un transporte. Lleva un foco atrás: hay que
## quedarse lejos, pasar por encima o esconderse tras su parada, sin perderlo.
func _ph_localizar() -> void:
	korugar(7000.0, 320.0, 2, 0.8)
	suelo = "metal"
	decor(E.Periferia.new(), 0.0, -58)
	var b := D.Bloque.new()
	b.x0 = 6350.0
	b.x1 = 8600.0
	decor(b, 0.0, -57)
	red = Vigilancia.red(self)
	red.tolerancia = 1.5
	_convoy = E.Convoy.new()
	_convoy.destino = 6050.0
	_convoy.paradas = [2300.0, 3600.0, 4900.0]
	red._pon(_convoy, _convoy.ultima, 130.0, 0.0)
	red.dron(1700.0, 2500.0, 150.0, 640.0, 150.0)
	red.dron(3900.0, 4700.0, 150.0, 640.0, 170.0)
	red.on_alarma = _alerta.bind("¡Nos siguen! ¡Luces a la vía!", _tras_el_convoy)
	cine.play([
		_plano(1000.0, 0.78, 5.0),
		["line", "KATMA TUI", "Ese es. Lleva un foco atrás y para en cada control."],
		["line", "HAL", "¿Y si lo pierdo?"],
		["line", "KATMA TUI", "Mañana habrá otro. Con otra gente dentro."],
		["cam_free"],
	], func() -> void:
		hud.hint("vigilancia")
		goal("1/5 · Sigue el transporte sin que te vean", _convoy_en_destino, _localizada))


func _convoy_en_destino() -> bool:
	return is_instance_valid(_convoy) and _convoy.llegado and hal.wx > _convoy.destino - 1400.0


func _tras_el_convoy() -> void:
	place_hal(maxf(320.0, _convoy.ultima - 1000.0), 150.0)


func _tk_localizar(_delta: float) -> void:
	if not is_instance_valid(_convoy) or cine.active or _blacking or _convoy.llegado:
		return
	if _convoy.wx - hal.wx > 2300.0:
		say("ANILLO", "Señal perdida. Volviendo al último control.", 2.2)
		_fundido(func() -> void:
			if is_instance_valid(red):
				red.reinicia()
				_tras_el_convoy())
	elif _convoy.wx - hal.wx > 1700.0:
		say_once("convoy_lejos", "ANILLO", "El transporte se aleja.", 1.8)


func _localizada() -> void:
	red.activa = false
	cine.play([
		["call", land_hal.bind(0.7)],
		["cam", 6500.0, 340.0, 0.66, 1.2],
		["wait", 1.6],
		["line", "HAL", "«Reserva»."],
		["line", "ANILLO", "Noventa y seis firmas térmicas bajo el nivel del suelo. Están vivas."],
		["line", "KATMA TUI", "Noventa y seis. De cuatrocientos doce."],
	], func() -> void: _fundido(next_phase, "Instalación militar · Perímetro"))


## Objetivo 2 · identificar los sistemas de seguridad: escáner del anillo entre rondas.
func _ph_seguridad() -> void:
	korugar(4300.0, 300.0, 2)
	suelo = "metal"
	var b := D.Bloque.new()
	b.x0 = 620.0
	b.x1 = 5200.0
	decor(b, 0.0, -56)
	red = Vigilancia.red(self)
	red.tolerancia = 1.2
	red.ruido = 0.5
	red.patrulla(1250.0, 1650.0, 130.0, 115.0)
	red.camara(2100.0, 20.0, 470.0, PI * 0.5 - 0.65, PI * 0.5 + 0.65, 3.8, 520.0)
	red.sensor(2400.0, 0.0, 380.0, 1.7, 1.8)
	red.patrulla(2950.0, 3400.0, 140.0, 120.0)
	red.dron(3100.0, 3800.0, 150.0, 640.0, 130.0)
	var pistas: Array = []
	for s: Array in SEGURIDAD:
		pistas.append([s[0], s[1], s[2]])
	var r: Investigacion.Rastreo = Investigacion.pista(self, pistas)
	r.on_found = func(t: Investigacion.Rastro) -> void:
		for s: Array in SEGURIDAD:
			if s[2] == t.label:
				say("ANILLO", String(s[3]), 4.0)
	red.on_alarma = _alerta.bind("¡Movimiento en el perímetro!", func() -> void:
		var x: float = 300.0
		for t: Investigacion.Rastro in r.traces:
			if t.found:
				x = maxf(x, t.wx - 120.0)
		place_hal(x, 150.0))
	cine.play([
		_plano(1200.0, 0.76, 4.0),
		["line", "HAL", "Antes de entrar quiero saber qué hay. Todo."],
		["line", "ANILLO", "Permanece quieto y el anillo revelará los sistemas cercanos."],
		["cam_free"],
	], func() -> void:
		goal_n("2/5 · Identifica los sistemas de seguridad", func() -> int: return r.found, r.total(), _tras_la_radio.bind(_seguridad_fin)))


func _seguridad_fin() -> void:
	red.activa = false
	cine.play([
		["line", "HAL", "«Sin testigos». Si salta la alarma, disparan a los presos."],
		["line", "KATMA TUI", "Entonces que no salte. La ESPADA corta sin ruido, y el gancho tira sin ruido. Lo demás, se oye."],
	], func() -> void: _fundido(next_phase, "Galería de registro"))


## Objetivo 3 · los registros de prisioneros: tres módulos con cierre silencioso.
func _ph_prisioneros() -> void:
	_galeria = E.Galeria.new()
	interior(_galeria, 3200.0, 320.0)
	_copiadas = 0
	red = Vigilancia.red(self)
	red.tolerancia = 1.3
	red.ruido = 0.4
	red.patrulla(1250.0, 2150.0, 150.0, 115.0, 2.0)
	red.on_alarma = _alerta.bind("¿Quién anda ahí? ¡Luz!", func() -> void: place_hal(320.0, 150.0))
	var pz: Entorno.Puzle = Entorno.puzle(self, [[1000.0, 90.0, 0.0, [Entorno.ESPADA]], [1900.0, 90.0, 0.0, [Entorno.GANCHO]],
		[2850.0, 90.0, 0.0, [Entorno.ESPADA]]], "todos")
	cine.play([
		_plano(900.0, 0.8, 5.0),
		["wait", 0.8],
		["line", "HAL", "Las puertas no tienen nombre. Solo número."],
		["line", "KATMA TUI", "El número lo asignan al llegar. Los registros dicen quién era antes."],
		["cam_free"],
	], func() -> void:
		hud.hint("switch")
		goal_n("3/5 · Abre los cierres de los registros", func() -> int: return pz.lit_count(), 3, _fichas_abiertas))


func _fichas_abiertas() -> void:
	say("ANILLO", "Registros abiertos. Tres módulos.", 2.2)
	_pon_fichas(FICHAS)
	goal_n("3/5 · Copia los registros de prisioneros", func() -> int: return _copiadas, FICHAS.size(), _tras_la_radio.bind(_prisioneros_fin))


func _pon_fichas(cuales: Array) -> void:
	for f: Array in cuales:
		add_poi("exp_" + String(f[0]), float(f[1]), 60.0, String(f[2])).set_meta("look", "glow")
		pois_total += 1


func _copia(id: String, p: Prop) -> void:
	_copiadas += 1
	_guarda_expediente(id, p)
	say("ANILLO", "«%s», en el Archivo del Cuerpo." % Expedientes.ficha(id)["titulo"], 2.2)
	for f: Array in FICHAS + ORDENES:
		if f[0] == id:
			say(String(f[3]), String(f[4]), 3.4)


func _prisioneros_fin() -> void:
	red.activa = false
	cine.play([
		["line", "HAL", "Una redactora. Un sargento. Veintidós panaderos. ¿Qué tienen en común?"],
		["line", "KATMA TUI", "Que dijeron que no. Una vez."],
		["line", "ANILLO", "Los registros señalan cuatro pabellones, dos niveles por debajo."],
	], func() -> void: _fundido(next_phase, "Nivel inferior"))


## La galería de los pabellones, común a los dos últimos objetivos.
func _monta_galeria(hx: float) -> void:
	_galeria = E.Galeria.new()
	for p: Array in PABELLONES:
		_galeria.huecos.append(p[0])
	interior(_galeria, GALERIA_X1, hx)
	fondo_min = 36.0   # las rejas están en z = 12: nadie pasa al otro lado
	for x: float in SALIDAS:
		decor(E.Salida.new(), x, -56)
		_pon(E.Cajas.new(), x + CAJAS_DX, 16.0)
	for i in PABELLONES.size():
		var x: float = (float(PABELLONES[i][0]) + 0.5) * D.Sala.VANO
		var g := E.Detenidos.new()
		g.idx = i
		g.meta_x = float(SALIDAS[PABELLONES[i][1]])
		_pon(g, x, 4.0)
		_grupos.append(g)
		var r := E.Reja.new()
		r.numero = i + 1
		_pon(r, x, 12.0)
		_rejas.append(r)
	red = Vigilancia.red(self)
	red.tolerancia = 1.25
	red.ruido = 0.5
	red.patrulla(1050.0, 1650.0, 160.0, 115.0)
	red.camara(1350.0, 20.0, 470.0, PI * 0.5 - 0.6, PI * 0.5 + 0.6, 4.0, 520.0)
	red.patrulla(2750.0, 3250.0, 140.0, 120.0)
	red.camara(3000.0, 20.0, 470.0, PI * 0.5 - 0.6, PI * 0.5 + 0.6, 4.2, 520.0)
	red.patrulla(3850.0, 4350.0, 160.0, 125.0, 2.0)
	red.camara(5130.0, 20.0, 470.0, PI * 0.5 - 0.65, PI * 0.5 + 0.65, 3.6, 520.0)


## Objetivo 4 · encontrar a los desaparecidos.
func _ph_desaparecidos() -> void:
	_monta_galeria(300.0)
	_lectura = 0.0
	red.on_alarma = _alerta.bind("¡Alto! ¡Intruso en la galería!", func() -> void:
		var x: float = 300.0
		for r: E.Reja in _rejas:
			if r.hallado:
				x = maxf(x, r.wx)
		place_hal(x, 150.0))
	cine.play([
		_plano(800.0, 0.8, 5.0),
		["wait", 1.0],
		["line", "HAL", "Oigo toses."],
		["line", "KATMA TUI", "Yo entro por el túnel de carga. Encuéntralos tú. No abras nada todavía."],
		["cam_free"],
	], func() -> void:
		goal_n("4/5 · Encuentra a los desaparecidos", _hallados, _rejas.size(), _tras_la_radio.bind(_encontrados)))


func _hallados() -> int:
	return _rejas.filter(func(r: E.Reja) -> bool: return r.hallado).size()


func _tk_desaparecidos(delta: float) -> void:
	if cine.active or _blacking:
		return
	for r: E.Reja in _rejas:
		if r.hallado or absf(hal.wx - r.wx) > 170.0 or hal.alt > 260.0:
			continue
		_lectura += delta / 1.3
		hud.prompt = "Leyendo constantes vitales"
		if _lectura >= 1.0:
			_lectura = 0.0
			r.hallado = true
			hud.prompt = ""
			burst("ring", r.wx, 40.0, 160.0, D.VERDE, 1.4)
			add_score("explore", 200)
			match _hallados():
				1: say("PRISIONERO", "¿Es la hora del recuento? Si aún no han llamado...", 2.8)
				2: say("ANILLO", "Veinticuatro personas. Desnutrición leve. Manos quemadas por cal.", 3.0)
				3: say("PRISIONERO", "No hable alto. Al que habla lo cambian de pabellón.", 2.8)
				4: say("ANILLO", "Noventa y seis. Están todos.", 2.2)
		return
	if _lectura > 0.0:
		hud.prompt = ""
	_lectura = 0.0


func _encontrados() -> void:
	red.activa = false
	_fundido(func() -> void:
		var x: float = _rejas[1].wx
		place_hal(x - 190.0, 150.0)
		katma = npc("katma", x + 170.0, 130.0, -1)
		cine.play([
			_plano(x, 1.02, 6.0),
			["wait", 0.6],
			["line", "PRISIONERO", "Esa voz. ¿Eres la pequeña de los Tui?"],
			["line", "KATMA TUI", "¿Quién es?"],
			["line", "PRISIONERO", "Te arreglaba los zapatos. Rompías siempre el izquierdo."],
			["wait", 0.8],
			["line", "KATMA TUI", "Maestro Reth. Nos dijeron que se había jubilado en la costa."],
			["line", "PRISIONERO", "Qué bien suena. Escucha: tu cuñado dormía en esa litera. El 388. Se lo llevaron en primavera, con otros veinte. Preguntaba por tu hermana todas las noches."],
			["line", "KATMA TUI", "¿Adónde?"],
			["line", "PRISIONERO", "No lo sé, niña. Aquí nadie sabe adónde."],
			["wait", 1.0],
			["line", "HAL", "Katma. Podemos parar un momento."],
			["line", "KATMA TUI", "No. Hay noventa y seis que sí están."],
		], func() -> void: _fundido(next_phase)))


## Objetivo 5 · liberar a los detenidos sin provocar una masacre. La ESPADA y el gancho abren sin
## ruido. A golpes, o si ven a Hal o a los presos, salta la alarma: llegan refuerzos con orden de
## disparar al grupo y hay que cubrirlo. No es un fallo inmediato; lo es perder a un grupo.
func _ph_liberar() -> void:
	if not _reintento:
		_libres.clear()
		_silencio = 0
		_hubo_alarma = false
	_monta_galeria(300.0)
	_oleada = 0
	_tiro_t = 0.0
	katma = npc("katma", SALIDAS[0] + CAJAS_DX, 4.0, -1)
	_katma_a_cubierto(true)
	red.on_alarma = _alarma
	red.otros = func() -> Array: return _grupos.filter(_fuera)
	red.on_ruido = func() -> void: say_once("ruido", "ANILLO", "Impacto detectado por los sensores. Usa la ESPADA o el gancho.", 2.8)
	for i in _grupos.size():
		var g: E.Detenidos = _grupos[i]
		var r: E.Reja = _rejas[i]
		r.hallado = true
		if _libres.has(i):
			r.abre = true
			g.on_fin = Callable()
			g.a_salvo = true
			g.visible = false
			continue
		g.on_fin = _grupo_fin.bind(i)
		var c := E.Cerrojo.new()
		c.activo = true
		c.on_abre = _abre.bind(i)
		_pon(c, r.wx + 300.0, 70.0)
		targets.append(c)
		_cerrojos.append(c)
	if _reintento:
		_objetivo_liberar()
		return
	cine.play([
		_plano(900.0, 0.8, 5.0),
		["line", "KATMA TUI", "La gente del taller espera en los dos túneles. Tú abres y los acompañas; yo los saco."],
		["line", "HAL", "¿Y las rondas?"],
		["line", "KATMA TUI", "También los verán a ellos. Despeja el camino antes de abrir."],
		["line", "ANILLO", "ESPADA y gancho: sin ruido. Si salta la alarma, el escudo cubre al grupo."],
		["cam_free"],
	], func() -> void:
		hud.hint("vigilancia")
		_objetivo_liberar())


func _objetivo_liberar() -> void:
	goal_n("5/5 · Lleva a los detenidos a los túneles", func() -> int: return _libres.size(), PABELLONES.size(), _todos_libres)


func _abre(en_silencio: bool, i: int) -> void:
	var g: E.Detenidos = _grupos[i]
	_rejas[i].abre = true
	g.encerrado = false
	if _en_alarma:
		g.silencio = false
	g.create_tween().tween_property(g, "wz", 90.0 + 40.0 * (i % 2), 0.9)
	if en_silencio:
		say_once("abre", "PRISIONERO", "¿Nos vamos? ¿De verdad nos vamos?", 2.4)
	else:
		say_once("abre_ruido", "SOLDADO", "¡El pabellón! ¡Han reventado un pabellón!", 2.2)
		_alarma()


func _fuera(g: E.Detenidos) -> bool:
	return is_instance_valid(g) and not g.encerrado and not g.a_salvo and not g.perdidos


func _alarma() -> void:
	if _en_alarma or phase != "liberar" or not _goal_done.is_valid():
		return
	_en_alarma = true
	_hubo_alarma = true
	_oleada += 1
	_tiro_t = 3.4
	red.activa = false
	red.sospecha = 0.0
	red.alarmas = maxi(red.alarmas, _oleada)
	Sfx.play("alarm", -3.0)
	for g: E.Detenidos in _grupos:
		g.alarma = true
		if _fuera(g):
			g.silencio = false
	var d: float = 1.0 if hal.wx < GALERIA_X1 * 0.5 else -1.0
	var tropa: Array = [["infantry", hal.wx + d * 780.0, 70], ["infantry", hal.wx + d * 900.0, 190]]
	if _oleada > 1 or Game.diff() >= 2:
		tropa.append(["heavy", hal.wx + d * 860.0, 130])
	if _oleada > 2:
		tropa.append(["drone", hal.wx + d * 700.0, 120, 340])
	spawn_real(tropa, FRIO)
	say_once("alarma7", "KATMA TUI", "¡Van a por ellos! ¡Ponte delante y levanta el ESCUDO!", 2.8)
	hud.hint("shield")


## Katma espera agachada en la sombra del túnel más cercano, tras las cajas. Solo se levanta para
## llamar a un grupo que ya llega; cambia de túnel cuando ninguno de los dos está a la vista.
func _katma_vigila() -> void:
	if not is_instance_valid(katma):
		return
	var mejor: float = SALIDAS[0] if absf(hal.wx - SALIDAS[0]) < absf(hal.wx - SALIDAS[1]) else SALIDAS[1]
	var x: float = mejor + CAJAS_DX
	if not is_equal_approx(katma.wx, x) and minf(absf(hal.wx - katma.wx), absf(hal.wx - x)) > 1350.0:
		katma.wx = x
	var llega: bool = not _en_alarma and _grupos.any(func(g: E.Detenidos) -> bool:
		return _fuera(g) and katma.wx - g.wx < 520.0 and katma.wx > g.wx)
	if llega == _katma_oculta:
		_katma_a_cubierto(not llega)


func _katma_a_cubierto(si: bool) -> void:
	_katma_oculta = si
	var p: Dictionary = AGACHADA if si else ACTS["point"]
	katma.set("pose", p)
	(katma.get("rig") as RigBase).set_pose(p, 9.0)
	var luz: Color = Color(0.4, 0.47, 0.5) if si else Color(0.9, 0.95, 0.92)
	katma.create_tween().tween_property(katma, "modulate", luz, 0.35)


func _tk_liberar(delta: float) -> void:
	_katma_vigila()
	if is_instance_valid(_galeria):
		_galeria.alarma = move_toward(_galeria.alarma, 1.0 if _en_alarma else 0.0, delta * 2.0)
	if cine.active or _blacking or hal.state == "dead" or _perdido or not _en_alarma:
		return
	if enemies_alive() == 0:
		_en_alarma = false
		_tiro_g = null
		for g: E.Detenidos in _grupos:
			g.alarma = false
		red.activa = true
		red.reinicia()
		say("HAL", "Ya está. Seguid andando. No miréis atrás.", 2.2)
		return
	_tiro_t -= delta
	if _tiro_t > 0.0:
		return
	if _tiro_g != null:
		_descarga(_tiro_g)
		_tiro_g = null
		_tiro_t = 3.0 - 0.3 * Game.diff()
		return
	# apuntan al grupo más cercano a Hal: siempre se llega a cubrirlo
	for g: E.Detenidos in _grupos:
		if _fuera(g) and (_tiro_g == null or absf(g.wx - hal.wx) < absf(_tiro_g.wx - hal.wx)):
			_tiro_g = g
	_tiro_t = 1.5
	if _tiro_g != null:
		telegraph_world(_tiro_g.wx, _tiro_g.wz, 0.0, 1.5, ROJO)
		say_once("orden_tiro", "SOLDADO", "¡Orden siete! ¡Sin testigos!", 1.8)


func _descarga(g: E.Detenidos) -> void:
	if not _fuera(g):
		return
	Sfx.play("enemy_shot", -3.0, 0.05, 0.8)
	if hal.shielding and absf(hal.wx - g.wx) < Hal.SHIELD_RX + 60.0:
		burst("guard", hal.wx, hal.wz, hal.alt + 130.0, D.VERDE, 1.6)
		Sfx.play("block", -1.0)
		add_score("constructs", 80)
		return
	g.danar(24.0)


func _grupo_fin(a_salvo: bool, i: int) -> void:
	if phase != "liberar":
		return
	var g: E.Detenidos = _grupos[i]
	if not a_salvo:
		if _perdido or hal.state == "dead":
			return  # la fase ya se está repitiendo
		_perdido = true
		hal.invuln = 3.0
		say("ANILLO", "Hemos perdido al grupo. Volviendo a la última salida segura.", 2.6)
		on_hal_dead()
		return
	_libres.append(i)
	saved += DETENIDOS
	add_score("objectives", 500 if g.silencio else 250)
	if g.silencio:
		_silencio += 1
	burst("ring", g.wx, g.wz, 90.0, D.VERDE, 1.6)
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, 0.7)
	tw.tween_callback(g.hide)
	if _libres.size() < PABELLONES.size():
		say("KATMA TUI", ["Los tengo. Sigue.", "Cuarenta y ocho fuera. Quedan dos pabellones, al fondo.", "Uno más."][_libres.size() - 1], 2.2)


func _todos_libres() -> void:
	red.activa = false
	clear_enemies()
	_en_alarma = false
	cine.play([
		["call", land_hal.bind(0.6)],
		["line", "ANILLO", "Noventa y seis fuera. " + ("Nadie ha dado la alarma." if not _hubo_alarma else "Ninguna baja.")],
		["line", "PRISIONERO", "¿Cómo se llama usted?"],
		["line", "HAL", "Hal."],
		["line", "PRISIONERO", "Yo me llamo Reth. Hacía dos años que no lo decía en voz alta."],
		["wait", 0.8],
		["line", "CONTROL DE KORUGAR", "Unidad de protección del Estado a la vía de servicio. Autorizado todo el armamento."],
		["line", "KATMA TUI", "Ahora sí se han enterado. Hay que darles tiempo a los camiones."],
	], func() -> void: _fundido(next_phase, "Vía de servicio"))


# ---------------------------------------------------------------- 4. la Guardia de Sinestro

func _ph_guardia() -> void:
	korugar(3600.0, 1500.0, 2, 0.8)
	suelo = "metal"
	decor(E.Periferia.new(), 0.0, -58)
	katma = npc("katma", 1320.0, 90.0, 1)
	_aliada = Aliado.crea(self, katma, "KATMA TUI")
	_escuadra = Escuadra.crea(self, _aliada)
	_aliada.escuadra = _escuadra
	_escuadra.maniobra_nueva.connect(_canta_maniobra)
	cine.play([
		_plano(1500.0, 0.84, 5.0),
		["line", "KATMA TUI", "Escudos, tiradores y drones, y se hablan entre ellos. Estos no son los del canal: son los que entrenan a los del canal."],
		["line", "HAL", "¿Cuánto necesitan los camiones?"],
		["line", "KATMA TUI", "Todo lo que podamos darles."],
		["cam_free"],
	], _guardia_1)


func _guardia_1() -> void:
	spawn_real([["guardia", 2450, 70], ["infantry", 2650, 180], ["infantry", 500, 130], ["drone", 2350, 110, 340]], FRIO)
	hud.hint("heavy")
	goal("Contén a la unidad de élite · 1/3", func() -> bool: return enemies_alive() == 0, _guardia_2)


func _guardia_2() -> void:
	spawn_real([["heavy", 2550, 130], ["infantry", 2720, 90], ["infantry", 2800, 180], ["drone", 700, 180, 380], ["drone", 2400, 60, 360]], FRIO)
	say("SOLDADO", "¡Cambio de turno! ¡Tiradores detrás del escudo!", 2.4)
	goal("Contén a la unidad de élite · 2/3", func() -> bool: return enemies_alive() == 0, _guardia_3)


func _guardia_3() -> void:
	spawn_real([["guardia", 2500, 50], ["guardia", 600, 190], ["infantry", 2800, 130]], FRIO)
	say("KATMA TUI", "Uno por cada lado. ¡Yo cubro la espalda!", 2.2)
	goal("Contén a la unidad de élite · 3/3", func() -> bool: return enemies_alive() == 0, _soldado_solo)


## Queda uno. Es muy joven y no dispara: basta con quitarle el arma.
func _soldado_solo() -> void:
	_aliada.retira()
	_escuadra.queue_free()
	var x: float = clampf(hal.wx, 700.0, bounds.y - 900.0)
	_soldado = Captura.armado(self, x + 520.0, 130.0, FRIO)
	_soldado.rig.uniforme_korugar()
	_soldado._cd = INF
	_soldado.grit = INF
	cine.play([
		["call", land_hal.bind(0.6)],
		["call", _katma_a.bind(x - 220.0, 0.0, 0.7)],
		_plano(x + 240.0, 0.98, 2.0),
		["wait", 0.7],
		["line", "SOLDADO", "¡No se acerque! ¡Tengo... tengo orden de no retroceder!"],
		["line", "KATMA TUI", "Está solo. Los demás lo han dejado atrás."],
		["line", "HAL", "Baja el arma. No voy a hacerte nada."],
		["line", "SOLDADO", "Eso dijeron que diría."],
		["cam_free"],
	], func() -> void:
		goal("Desármalo sin herirlo · ESPADA o gancho", func() -> bool: return not is_instance_valid(_soldado) or _soldado.state != "armado", _soldado_rendido))


func _soldado_rendido() -> void:
	if is_instance_valid(_soldado):
		targets.erase(_soldado)
		_soldado.disarm()
		_soldado.rig.surrender = true
		_soldado.rig.set_pose(Enemy.POSES["surrender"], 8.0)
	cine.play([
		["call", land_hal.bind(0.6)],
		["wait", 0.8],
		["line", "SOLDADO", "Hágalo ya. No me haga esperar."],
		["line", "HAL", "¿Cuántos años tienes?"],
		["line", "SOLDADO", "Diecinueve. Mi madre firmó. Daban casa."],
		["wait", 0.6],
		["line", "HAL", "Vete. Di que se te encasquilló."],
		["line", "SOLDADO", "Ahí dentro... Yo llevaba la comida. Siempre ponía una ración de más. No es mucho."],
		["line", "KATMA TUI", "Alguien la contó, créeme."],
		["call", _soldado_se_va],
		["wait", 1.4],
		["line", "HAL", "Llevaba el mismo uniforme que los otros."],
		["line", "KATMA TUI", "No todos se lo creen. Algunos solo se lo ponen."],
	], func() -> void: _fundido(next_phase, "Distrito bajo · Casa de su hermana"))


func _soldado_se_va() -> void:
	if is_instance_valid(_soldado):
		var tw := _soldado.create_tween()
		tw.tween_property(_soldado, "modulate:a", 0.0, 1.2)


# ---------------------------------------------------------------- 5. la historia de Katma

func _ph_katma() -> void:
	interior(E.Cocina.new(), 2160.0, 420.0)
	suelo = "tierra"
	_pon(E.Mesa.new(), E.Cocina.MESA_X, 50.0)
	katma = npc("katma", E.Cocina.MESA_X + 290.0, 80.0, -1)
	add_poi("mesa", E.Cocina.MESA_X - 200.0, 120.0, "Quedarse un rato").set_meta("look", "none")
	cine.play([
		_plano(900.0, 0.92, 5.0),
		["wait", 1.2],
		["line", "KATMA TUI", "Mi hermana está con los del taller. Repartiendo mantas."],
		["cam_free"],
	], func() -> void: hud.objective = "Quédate con Katma")


func _historia() -> void:
	hud.objective = ""
	var x: float = E.Cocina.MESA_X
	cine.play([
		["walk", x - 230.0],
		_plano(x, 1.06, 1.2),
		["wait", 0.8],
		["line", "HAL", "Hay tres platos."],
		["line", "KATMA TUI", "El de él lo pone boca abajo. Para que no coja polvo."],
		["wait", 1.2],
		["line", "KATMA TUI", "Yo tenía su foto en el cuarto. La de Sinestro. Mis amigas tenían cantantes."],
		["line", "HAL", "No te imagino."],
		["line", "KATMA TUI", "Vino a mi escuela el año del puerto. Se agachó para hablarnos. Dijo que nadie volvería a dormir en un sótano. Y cumplió."],
		["line", "KATMA TUI", "Cuando me llegó el anillo pensé: ahora soy como él."],
		["wait", 0.8],
		["line", "HAL", "¿Cuándo dejaste de pensarlo?"],
		["line", "KATMA TUI", "No hubo un día. Primero hubo una lista de sitios peligrosos. Luego, de cosas peligrosas. Luego, de personas. Cada paso tenía sentido si mirabas solo el anterior."],
		["line", "KATMA TUI", "La seguridad iba a ser un puente. Nos quedamos a vivir en él."],
		["line", "HAL", "Podrías haber pedido otro sector. Te lo habrían dado."],
		["line", "KATMA TUI", "Me lo ofrecieron. Dos veces."],
		["line", "HAL", "¿Por qué te quedas?"],
		["wait", 1.4],
		["line", "KATMA TUI", "Porque es mi hogar."],
		["wait", 1.8],
		["call", func() -> void: Sfx.play("alarm", -14.0, 0.0, 0.6)],
		["line", "GENERAL", "Ciudadanos. Habla el general Orvak. Esta noche han escapado noventa y seis detenidos. Se registrará cada casa, distrito por distrito, hasta que vuelvan."],
		["line", "GENERAL", "Quien los entregue no tiene nada que temer. Quien los esconda ya sabe lo que ha hecho."],
		["line", "KATMA TUI", "Empezará por aquí. Siempre empiezan por aquí."],
		["line", "HAL", "Entonces hay que quitarle la voz antes de que amanezca. Quédate con ellos."],
		["line", "KATMA TUI", "Orvak no es Dren, Hal. Dren tenía dudas."],
	], func() -> void: _fundido(next_phase, "Patio de armas"))


# ---------------------------------------------------------------- 6. el general de Korugar

## Bucle de fases y ataques en docs/JEFE_GENERAL.md.
func _ph_general() -> void:
	korugar(2900.0, 620.0, 2, 0.8)
	suelo = "metal"
	var patio := E.Patio.new()
	decor(patio, 0.0, -58)
	_cierra_calle(70.0, true)
	bounds = Vector2(150.0, 2700.0)
	jefe = GeneralBoss.new()
	jefe.patio = Vector2(150.0, 2700.0)
	jefe.level = self
	jefe.wx = E.Patio.TRIBUNA_X
	jefe.wz = 0.0
	jefe.alt = E.Patio.TRIBUNA_ALT
	world.add_child(jefe)
	_decor.append(jefe)
	targets.append(jefe)
	jefe.despliega()
	boss = jefe
	hud.boss = jefe
	hud.boss_name = "GENERAL ORVAK"
	jefe.fase_nueva.connect(_orvak_fase)
	jefe.sistema_caido.connect(_orvak_sistema)
	jefe.pide_tropa.connect(_orvak_tropa)
	jefe.ventana.connect(_orvak_ventana)
	jefe.rendido_ya.connect(_orvak_rendido)
	var j: GeneralBoss = jefe
	cine.play([
		["cam", 2250.0, 380.0, 0.86, 5.0],
		["wait", 1.0],
		["line", "GENERAL", "Green Lantern Jordan. Llega usted andando. Se lo agradezco: los de abajo merecen ver la cara de quien les abre la puerta."],
		["line", "HAL", "Retire la orden, general."],
		["line", "GENERAL", "¿Cuál? Tengo doce años de órdenes. Cada una ha evitado un entierro."],
		["line", "HAL", "Había gente encerrada por protestar por el pan."],
		["line", "GENERAL", "En el puerto también empezaron por el pan. La libertad es para quien puede pagarla. Nosotros pusimos a doscientos muertos de entrada."],
		["line", "GENERAL", "Este patio es Korugar. Pise donde yo le diga."],
		["cam", 1000.0, 420.0, 0.8, 1.6],
		["line", "ANILLO", "Tres balizas cierran el patio por sectores. Sin baliza, el sector queda libre."],
		["cam_free"],
	], func() -> void:
		hud.hint("fly")
		j.empieza()
		goal("Quítale el patio · destruye las balizas", Callable(), Callable()))


func _orvak_fase(n: int) -> void:
	hud.clear_comms(false)
	clear_enemies()
	if n == 2:
		say("GENERAL", "Nunca he mandado a nadie a hacer algo que no haría yo.", 2.6)
		goal("Vence al general Orvak", Callable(), Callable())
		return
	say("GENERAL", "Mientras yo siga en pie, esto sigue en pie.", 2.4)
	say("ANILLO", "Blindaje, mando y cerco. Tres sistemas lo sostienen.", 2.8)
	goal("Destruye los sistemas que lo sostienen", Callable(), Callable())


func _orvak_sistema(kind: String) -> void:
	if not is_instance_valid(jefe):
		return
	if jefe.fase == 1:
		match jefe.en_pie():
			2: say("GENERAL", "Un sector no es una ciudad.", 2.0)
			1: say("ANILLO", "Queda una baliza.", 1.6)
		return
	say("ANILLO", {"blindaje": "Blindaje caído.", "mando": "Mando caído. Los drones ya no responden.", "cerco": "Cerco caído. El patio es seguro."}.get(kind, ""), 2.0)
	if jefe.en_pie() == 0:
		goal("Vence al general Orvak", Callable(), Callable())


func _orvak_tropa(que: String) -> void:
	var d: float = -1.0 if hal.wx > 1400.0 else 1.0
	if que == "drones":
		spawn_real([["drone", hal.wx + d * 700.0, 90, 380], ["drone", hal.wx - d * 500.0, 190, 420]], FRIO)
		return
	say_once("orvak_tropa", "GENERAL", "Segunda sección, al patio.", 1.8)
	spawn_real([["infantry", hal.wx + d * 760.0, 80], ["infantry", hal.wx + d * 860.0, 190]], FRIO)


func _orvak_ventana() -> void:
	if hud.radio_libre():
		say_once("orvak_ventana", "ANILLO", "La armadura suelta calor. Ahora.", 1.6)


func _orvak_rendido() -> void:
	hud.boss = null
	boss = null
	hud.objective = ""
	clear_enemies()
	for p: Variant in projectiles:
		if is_instance_valid(p):
			p.queue_free()
	var x: float = jefe.wx
	var lado: float = -1.0 if x > 700.0 else 1.0
	cine.play([
		["call", land_hal.bind(0.7)],
		["walk", x + lado * 250.0],
		_plano(x + lado * 110.0, 1.06, 1.6),
		["wait", 1.0],
		["line", "HAL", "Los registros se paran esta noche."],
		["line", "GENERAL", "Ya se han parado. Ha caído quien los mandó. Así funciona una cadena. Usted lleva uniforme: debería entenderlo."],
		["line", "HAL", "¿Quién firmaba los traslados?"],
		["line", "GENERAL", "Yo. Uno por uno. Y no espere que le diga que me obligaron."],
		["line", "HAL", "¿Dónde están los otros trescientos dieciséis?"],
		["line", "GENERAL", "Donde hicieron falta. Presas, túneles, minas. ¿Creía que este planeta se levantó solo?"],
		["wait", 0.8],
		["line", "HAL", "¿Y él lo sabía?"],
		["line", "GENERAL", "Me preguntó una vez si podía dormir. Le dije que sí. No me lo volvió a preguntar."],
		["call", _katma_entra.bind(x + lado * 470.0)],
		["wait", 0.8],
		["line", "GENERAL", "El archivo central está debajo de nosotros. Mi clave aún abre. Léalo todo: no he escondido nada, porque no me avergüenzo de nada."],
		["line", "KATMA TUI", "Eso es lo peor que ha dicho esta noche."],
		["line", "GENERAL", "Katma Tui. Mañana habrá una calle sin nadie que la guarde y un hombre con hambre. ¿Quién decide? ¿Usted?"],
		["line", "KATMA TUI", "No. Ellos."],
		["line", "GENERAL", "Entonces escuche bien este silencio. Es el último que va a oír en años."],
		["wait", 1.4],
	], func() -> void: _fundido(next_phase, "Archivo central"))


func _katma_entra(x: float) -> void:
	katma = npc("katma", clampf(x - 500.0, 200.0, 2600.0), 60.0, 1)
	katma.set("alt", 540.0)
	_katma_a(clampf(x, 260.0, 2600.0), 0.0, 1.0)
	(katma.get("rig") as RigBase).set_pose(Hal.POSES["hover"], 100.0)


# ---------------------------------------------------------------- 7. pruebas, decisión y regreso

func _ph_archivos() -> void:
	_archivo = E.ArchivoCentral.new()
	interior(_archivo, 3300.0, 380.0)
	katma = npc("katma", 620.0, 90.0, 1)
	companion(katma, 190.0)
	_copiadas = 0
	_pon_fichas(ORDENES)
	cine.play([
		_plano(1100.0, 0.74, 5.0),
		["wait", 1.2],
		["line", "HAL", "No hay polvo."],
		["line", "KATMA TUI", "Lo limpian. Están orgullosos."],
		["cam_free"],
	], func() -> void:
		goal_n("Reúne las pruebas definitivas", func() -> int: return _copiadas, ORDENES.size(), _tras_la_radio.bind(_firma)))


func _tk_archivos(delta: float) -> void:
	if is_instance_valid(_archivo):
		_archivo.leidas = move_toward(_archivo.leidas, float(_copiadas) / ORDENES.size(), delta * 0.5)


func _firma() -> void:
	cine.play([
		["call", land_hal.bind(0.5)],
		_plano(clampf(hal.wx, 700.0, 2700.0), 1.0, 1.4),
		["line", "HAL", "Los primeros años firma el consejo. Los cinco últimos, solo él. ¿De cuándo es la primera?"],
		["line", "ANILLO", "De 2007. Tercera semana de su adiestramiento en Oa, Hal Jordan."],
		["wait", 1.6],
		["line", "HAL", "Esa semana me enseñó a hacer un escudo."],
		["wait", 0.8],
		["line", "KATMA TUI", "Lo siento."],
		["line", "HAL", "Lo firmaba por la noche. Y por la mañana tenía paciencia conmigo."],
		["line", "KATMA TUI", "Las dos cosas son verdad. Por eso cuesta."],
	], func() -> void: _fundido(next_phase, "Mirador del distrito alto"))


func _ph_despedida() -> void:
	korugar(2400.0, 1080.0, 1, 0.6)
	suelo = "azotea"
	decor(D.Azoteas.new(), 0.0, -56)
	katma = npc("katma", 1300.0, 140.0, -1)
	hal.state = "cutscene"
	hal.rig.set_pose(Hal.POSES["idle"], 100.0)
	cine.play([
		_plano(1200.0, 0.84, 6.0),
		["wait", 1.4],
		["line", "KATMA TUI", "Han abierto la panadería a oscuras. Para los del taller."],
		["line", "HAL", "¿Los esconderán?"],
		["line", "KATMA TUI", "Hoy, sí. Mañana habrá que volver a preguntárselo."],
		["line", "HAL", "Ven conmigo. Los Guardianes te escucharán si estamos los dos."],
		["line", "KATMA TUI", "Si me voy yo, no queda nadie que sepa qué escaleras hay que vigilar. Tú tienes los papeles. Yo, las llaves."],
		["wait", 0.8],
		["line", "KATMA TUI", "Vas a ponerte delante de los Guardianes y a acusar a tu maestro. Nadie lo ha hecho nunca."],
		["line", "HAL", "Lo sé."],
		["line", "KATMA TUI", "¿Estás preparado para eso?"],
		["wait", 1.4],
		["line", "HAL", "No. Pero voy a hacerlo."],
		["wait", 1.2],
		["line", "KATMA TUI", "Cuando mires hacia aquí desde arriba, verás una ciudad muy tranquila. Acuérdate de cómo suena por dentro."],
		["line", "HAL", "Volveré."],
		["line", "KATMA TUI", "Tráete harina."],
		["cam", 1200.0, 330.0, 0.62, 0.4],
		["wait", 2.6],
	], _despega)


## Si la escena se salta con el fundido de entrada aún abierto, espera: `leave` perdería el suyo.
func _despega() -> void:
	if not _blacking:
		Viaje.despegar(self)
		return
	var tw := create_tween()
	tw.tween_interval(0.1)
	tw.tween_callback(func() -> void:
		if phase == "despedida":
			_despega())


## Transición común entre planetas (scripts/sistemas/viaje.gd). Se queda en negro: el 8 abre ahí.
func _ph_regreso() -> void:
	Viaje.rumbo_a(self, "oa", [
		["line", "ANILLO", "Transmisión entrante. Thaal Sinestro."],
		["wait", 0.8],
		["line", "SINESTRO", "El general Orvak me ha presentado su dimisión. En doce años no había faltado un solo día."],
		["line", "HAL", "Había noventa y seis personas en esas celdas."],
		["line", "SINESTRO", "Y ahora hay noventa y seis casas que esta noche no duermen. Eso también lo has hecho tú."],
		["wait", 0.6],
		["line", "HAL", "Llevo tus autorizaciones. Las sesenta."],
		["line", "SINESTRO", "¿Las has leído?"],
		["line", "HAL", "Todas."],
		["wait", 1.4],
		["line", "SINESTRO", "Entonces tendremos que hablar cuando regreses."],
		["wait", 0.6],
		["line", "ANILLO", "Transmisión terminada."],
	], _end_chapter)


# ---------------------------------------------------------------- pruebas

## El general no es un `Enemy`: el recorrido automático lo rinde aparte.
func debug_phase(p: String) -> void:
	if p == "matar" and is_instance_valid(jefe) and jefe.state != "rendido":
		jefe.rinde()
	super.debug_phase(p)
	# atajos de captura (luego=… en el ejecutor)
	match p:
		"convoy":
			place_hal(700.0, 150.0)
		"rastros":
			place_hal(900.0, 150.0)
		"reja":
			place_hal(_rejas[0].wx - 60.0, 150.0)
		"abre":
			place_hal(_rejas[0].wx + 200.0, 150.0)
			_cerrojos[0].abre(true)
		"tunel":
			_abre(true, 1)
			_grupos[1].wx = SALIDAS[0] - 330.0
			place_hal(SALIDAS[0] - 480.0, 150.0)
		"alarma":
			place_hal(_rejas[0].wx + 200.0, 150.0)
			_cerrojos[0].abre(false)
		"reconoce":
			_encontrados()
		"soldado":
			clear_enemies()
			_goal_check = Callable()
			_soldado_solo()
		"mesa":
			_historia()
		"patio":
			for s: GeneralBoss.Sistema in jefe.sistemas.duplicate():
				s.rompe()
		"sistemas":
			debug_phase("patio")
			jefe._en_el_patio()
			jefe.hp = jefe.max_hp * GeneralBoss.FASE_3 + 1.0
			jefe._purga()
			jefe.take_hit({"dmg": 300.0, "dir": 1})


# ---------------------------------------------------------------- puntos propios

func on_poi(id: String, p: Prop) -> void:
	if id.begins_with("exp_"):
		_copia(id.trim_prefix("exp_"), p)
	elif id == "mesa":
		_historia()
