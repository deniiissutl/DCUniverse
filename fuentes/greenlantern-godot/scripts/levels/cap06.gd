extends KorugarBase
## CAPÍTULO 6 · EL MUNDO DE SINESTRO (2012, Korugar). Ver docs/CAPITULOS_03_08.md.
##
## Hal llega a Korugar por un trámite y encuentra un planeta próspero en el que nadie termina
## las frases. Sinestro gobierna con vigilancia y miedo, convencido de que es el precio de la
## paz: es un hombre sereno, no un villano. Aún es un Green Lantern. Katma Tui ayuda, pero no
## gobierna nada. No todos los soldados son fanáticos: unos creen que protegen su casa y otros
## obedecen por miedo.
##
## aproximacion → plataforma              llegada: pasillo escoltado y registro
## ciudad → senal → encuentro             la calle, el mensaje cifrado y el refugio de Katma
## localizar · infiltracion · registros · colaboradores · escape
##                                        la Administración Central: los cinco objetivos
## refugio                                la discusión con Katma
## emboscada → comandante                 la Guardia de Sinestro y el comandante Dren
## llamada → final                        Sinestro contesta; Hal decide volver con pruebas
##
## Progreso: los expedientes de Korugar van a `expedientes` (scripts/expedientes.gd).

## Repetidores de las azoteas: [x, altura].
const REPETIDORES := [[1000.0, 0.0], [2200.0, 260.0], [3400.0, 430.0]]
## Instalación: [x a partir de la que vale, altura] de cada punto de control.
const PUNTOS := [[300.0, 0.0], [1950.0, 0.0], [3250.0, 330.0]]
const ESCOTILLA := Vector2(4900.0, 420.0)
## Pruebas del archivo: [expediente, x, etiqueta, lo que dice Katma al recibirla].
const PRUEBAS := [
	["kor_detenciones", 1050.0, "Copiar las detenciones", "Sin cargo. Sin juicio. Sin fecha de salida."],
	["kor_desaparecidos", 1450.0, "Copiar la lista de traslados", "Esos son los que buscamos. Nadie ha vuelto de un traslado."],
	["kor_restricciones", 1900.0, "Copiar las restricciones", "La primera era para un mes. Mira cuántas prórrogas."],
	["kor_control_civil", 2350.0, "Copiar el control civil", "Los vecinos se vigilan entre ellos. Les descuentan el alquiler."],
	["kor_clasificacion", 2800.0, "Copiar la clasificación", "¿Hay una letra al lado de mi nombre? No me la digas."],
]
## Huida: [x, z, altura de la base, x de la salida, altura de la salida] de cada columna.
const COLUMNAS := [
	[950.0, 150.0, 0.0, 1700.0, 60.0],
	[2150.0, 150.0, 230.0, 2900.0, 40.0],
	[3400.0, 150.0, 0.0, 4050.0, 430.0],
	[4550.0, 150.0, 300.0, 5250.0, 30.0],
	[5750.0, 150.0, 130.0, 6500.0, 120.0],
]
## Segundos de vuelo propio por dificultad (volar sin un fallo gasta 4): cargar y ser lanzado no cuentan.
const PLAZOS := [15.0, 12.0, 10.0, 9.0, 8.0]

var jefe: ComandanteBoss = null
var _mundo: Viaje.Mundo = null
var _archivo: D.Registros = null
var _bloque: D.Bloque = null
var _grupo: D.Colaboradores = null
var _torretas: Array[D.Torreta] = []
var _impulso: Impulso.Red = null
var _repetidores: Array[D.Repetidor] = []
var _tropa: Array = []              # soldados del fondo en el duelo
var _soldados: Array = []           # los que patrullan la calle
var _esquivos: Array = []           # vecinos que apartan la vista
var _copiadas: int = 0
var _punto: int = 0
var _oleada: int = 0
var _pasada_t: float = 0.0


# ---------------------------------------------------------------- datos del capítulo

func phases() -> Array:
	return ["aproximacion", "plataforma", "ciudad", "senal", "encuentro", "localizar", "infiltracion", "registros",
		"colaboradores", "escape", "refugio", "emboscada", "comandante", "llamada", "final"]


func chapter_num() -> int:
	return 6


func chapter_title() -> String:
	return "EL MUNDO DE SINESTRO"


func chapter_year() -> String:
	return "2012"


func files_seen() -> Array:
	return ["katma_tui", "sinestro"]


func end_text() -> String:
	return "Fin del capítulo 6"


func chapter_card() -> void:
	title_card("GREEN LANTERN", "2012", "CAPÍTULO 6 — EL MUNDO DE SINESTRO")


func clear_stage() -> void:
	super.clear_stage()
	jefe = null
	_mundo = null
	_archivo = null
	_bloque = null
	_grupo = null
	_impulso = null
	_torretas.clear()
	_repetidores.clear()
	_tropa.clear()
	_soldados.clear()
	_esquivos.clear()


# ---------------------------------------------------------------- 1. llegada

func _ph_aproximacion() -> void:
	stage("korugar_space", 3000, 900.0, 150.0)
	set_bg_visible(BG_PLANET, false)
	place_hal(900.0, 150.0, 340.0)
	var datos: Dictionary = Viaje.PLANETAS["korugar"]
	_mundo = Viaje.Mundo.new()
	_mundo.tono = datos["tono"]
	_mundo.halo = datos["halo"]
	_mundo.luz = datos["luz"]
	_mundo.radio = 620.0
	decor(_mundo, 0.0, -62)
	decor(D.Orbita.new(), 0.0, -60)
	_tk_aproximacion(0.0)
	cine.play([
		["cam", 1100.0, 400.0, 0.82, 6.0],
		["wait", 0.8],
		["call", chapter_card],
		["wait", 3.6],
		["line", "HAL", "Cinco años oyendo hablar de este sitio. Nadie mencionó las baterías."],
		["line", "ANILLO", "Cuarenta y una plataformas de defensa orbital. El Cuerpo tiene registradas seis."],
		["line", "CONTROL DE KORUGAR", "Contacto sin identificar. Nombre, procedencia y motivo."],
		["line", "HAL", "Green Lantern Hal Jordan, del Sector 2814. Solicito autorización para aterrizar."],
		["line", "CONTROL DE KORUGAR", "Motivo."],
		["line", "HAL", "Registros de energía. Los pide Oa, por duplicado."],
		["wait", 1.2],
		["line", "CONTROL DE KORUGAR", "Autorizado. Siga el pasillo asignado. No se desvíe. No se detenga."],
	], _aprox_vuelo)


func _aprox_vuelo() -> void:
	var ev: Array = [
		[1.2, func() -> void: decor(D.Escolta.new(), 0.0, -40)],
		[3.0, func() -> void: say("ANILLO", "Tres patrulleras se aproximan. Llevan las armas activas.", 3.0)],
		[7.0, func() -> void: say("HAL", "¿Una escolta para mí solo?", 2.2)],
		[9.8, func() -> void: say("CONTROL DE KORUGAR", "Es el procedimiento. Todas las visitas reciben la misma atención.", 3.4)],
		[17.5, _aprox_fin]]
	for i in 8:
		ev.append([1.0 + i * 1.9, spawn_ring.bind(330.0 + 120.0 * sin(i * 0.9))])
	begin_guided(9000.0, ev, 340.0)
	hud.objective = "Sigue el pasillo asignado"
	hud.hint("guided")


## El planeta crece según se acerca Hal; va con la cámara.
func _tk_aproximacion(delta: float) -> void:
	if not is_instance_valid(_mundo):
		return
	if hal.guided:
		_mundo.radio = move_toward(_mundo.radio, 1080.0, 28.0 * delta)
	_mundo.position = Vector2(cam.position.x + 620.0, 560.0)


func _aprox_fin() -> void:
	if phase != "aproximacion" or not hal.guided:
		return
	_fundido(func() -> void:
		end_guided()
		clear_guided_props()
		next_phase(), "Korugar · Plataforma siete")


func _ph_plataforma() -> void:
	korugar(3000.0, 700.0, 0)
	suelo = "metal"
	decor(D.Pista.new(), 0.0, -58)
	for x: float in [1180.0, 1330.0, 1480.0]:
		militar(x, 20.0, -1)
	var ronda := militar(1900.0, 60.0, 1)
	Hub.paseo(self, ronda, [[2350.0, 2.0, 1], [1850.0, 2.0, -1]], 110.0)
	militar(1620.0, 90.0, -1)
	talk_poi("oficial", 1560.0, 130.0, "Presentarse en el control", [
		["line", "OFICIAL", "Green Lantern Jordan. Llega con dos minutos de adelanto."],
		["line", "HAL", "Puedo dar otra vuelta."],
		["line", "OFICIAL", "No será necesario. El anillo, por favor. Solo la lectura."],
		["call", _lectura],
		["wait", 1.3],
		["line", "HAL", "¿Registráis a todo el que entra?"],
		["line", "OFICIAL", "Y a todo el que sale. Y a todo el que se queda. Así nadie se siente señalado."],
		["line", "OFICIAL", "Permiso de treinta horas, zona centro. Que tenga una estancia tranquila."],
		["line", "HAL", "¿Y si me pierdo?"],
		["line", "OFICIAL", "No se perderá."],
	])
	look_poi("naves", 1010.0, 90.0, "Observar las patrulleras", [
		["line", "ANILLO", "Seis naves de combate, motores calientes. Ningún conflicto registrado en este mundo en doce años."]])
	look_poi("recluta", 2350.0, 110.0, "Saludar al soldado", [
		["line", "SOLDADO", "¿Es verdad que vuela usted sin nave? Mi hija dice que... Perdone. Circule, por favor."],
		["line", "HAL", "Dile que sí."]])
	hub_require(["oficial"], func() -> void:
		goal("Entra en la ciudad", func() -> bool: return hal.wx > 2680.0, func() -> void: leave("walk", "Korugar · Avenida central")))
	place_hal(700.0, 150.0, 620.0)
	cine.play([
		["cam", 1100.0, 380.0, 0.74, 5.0],
		["call", land_hal.bind(2.0)],
		["wait", 2.6],
		["line", "CONTROL DE KORUGAR", "Permanezca en la plataforma hasta completar el registro."],
		["cam_free"],
	], func() -> void:
		hud.objective = "Preséntate en el control"
		hud.hint("walk"))


func _lectura() -> void:
	burst("ring", hal.wx, hal.wz, 90.0, D.AMBAR, 1.6)
	Sfx.play("ui_ok", -5.0, 0.0, 0.6)


# ---------------------------------------------------------------- 2. un planeta bajo vigilancia

func _ph_ciudad() -> void:
	calle(5300.0, 380.0, 0)
	decor(D.Pantalla.new(), 1600.0, -56)
	decor(D.Arco.new(), 3560.0, -56)
	decor(D.Pantalla.new(), 4160.0, -56)
	# de menos a más: primero la gente habla; luego se calla antes
	var a := vecino(900.0, 40.0, 1, 1)
	var b := vecino(1030.0, 50.0, -1, 3)
	_charla([a, b], [[0, "Han vuelto a bajar el pan."], [1, "Y el agua. Yo no me quejo."], [0, "No, claro. Nadie se queja."]])
	var c := vecino(2860.0, 40.0, 1, 2)
	var d := vecino(2990.0, 50.0, -1, 4)
	_charla([c, d], [[0, "¿Tu hermano sigue en el taller?"], [1, "Se ha mudado."], [0, "¿Adónde?"], [1, "Se ha mudado."]])
	var e := vecino(4100.0, 40.0, 1, 5)
	var f := vecino(4230.0, 50.0, -1, 0)
	_charla([e, f], [[0, "Anoche se llevaron a los del cuarto."], [1, "Baja la voz."], [0, "Si no he dicho nada."], [1, "Pues eso."]])
	for g: Array in [[1420.0, 210.0, 2], [2480.0, 220.0, 5], [3160.0, 200.0, 1], [4650.0, 210.0, 3]]:
		var v := vecino(float(g[0]), float(g[1]), -1, int(g[2]))
		Hub.paseo(self, v, [[float(g[0]) - 260.0, 3.0, -1], [float(g[0]) + 200.0, 4.0, 1]], 95.0)
		_esquivos.append(v)
	for r: Array in [[700.0, 2500.0], [2750.0, 4700.0]]:
		var s := militar(float(r[0]) + 500.0, 90.0, 1)
		Hub.paseo(self, s, [[float(r[1]), 2.5, 1], [float(r[0]), 2.5, -1]], 135.0)
		_soldados.append(s)
	# panadería: la primera persona que lo reconoce
	var pan := vecino(2330.0, 40.0, -1, 0)
	talk_poi("panadera", 2280.0, 90.0, "Hablar con la panadera", [
		["line", "PANADERA", "Recién salido. El oscuro aguanta tres días y... ¿Eso es un anillo?"],
		["line", "HAL", "Hal Jordan, Green Lantern. Huele desde la plataforma."],
		["line", "PANADERA", "Tengo el registro en regla. Y el del horno. Si es por la harina, ya lo aclaré."],
		["line", "HAL", "No vengo a inspeccionar nada. Soy amigo de Sinestro."],
		["wait", 1.6],
		["line", "PANADERA", "Entonces no tendrá ningún problema aquí."],
		["line", "HAL", "Eso ha sonado a que usted sí."],
		["line", "PANADERA", "Invita la casa. Por favor. Lléveselo."],
		["call", func() -> void: pan.set("facing", 1)],
	])
	interactables[-1].draw_shadow = false
	# control de documentos
	militar(3480.0, 60.0, 1)
	militar(3700.0, 40.0, -1)
	vecino(3590.0, 70.0, -1, 3)
	look_poi("documentos", 3560.0, 140.0, "Acercarse al control", [
		["line", "SOLDADO", "Documentación."],
		["line", "KORUGARIANO", "Se la acabo de enseñar a su compañero. Ahí mismo."],
		["line", "SOLDADO", "Y ahora me la enseña a mí."],
		["line", "HAL", "¿Hay algún problema?"],
		["line", "SOLDADO", "Ninguno, señor. Aquí nunca hay ninguno."],
	])
	look_poi("camaras", 1280.0, 130.0, "Contar las cámaras", [
		["line", "ANILLO", "Treinta y dos lentes en esta calle. Once te siguen a ti."],
		["line", "HAL", "¿Y las otras veintiuna?"],
		["line", "ANILLO", "A quien te mira."],
	])
	look_poi("pantalla", 1660.0, 60.0, "Mirar la pantalla", [
		["line", "HAL", "Le han sacado su lado bueno. ¿Está en todas las calles?"],
		["line", "ANILLO", "En todas."],
	])
	look_poi("permisos", 4800.0, 90.0, "Leer la ventanilla de permisos", [
		["line", "ANILLO", "Trámites disponibles: permiso de mudanza, permiso de reunión, permiso de luto. Máximo, seis personas."],
		["line", "HAL", "¿Permiso de luto?"],
	])
	hub_require(["panadera", "camaras", "documentos"], _ciudad_mensaje)
	cine.play([
		_plano(1000.0, 0.72, 5.0),
		["wait", 2.2],
		["line", "HAL", "Limpio. Puntual. Las farolas funcionan todas. Sinestro no exageraba."],
		["cam_free"],
	], func() -> void:
		hud.objective = "Recorre la avenida"
		hud.hint("walk"))


func _tk_ciudad(_delta: float) -> void:
	hud.objective = "Recorre la avenida (%d/3)" % talked_count(["panadera", "camaras", "documentos"]) if not _hub_need.is_empty() else hud.objective
	# las conversaciones se cortan cuando pasa un soldado
	for ch: Hub.Charla in _charlas:
		if not is_instance_valid(ch) or ch.i < 0 or ch.gente.is_empty():
			continue
		for s: Variant in _soldados:
			if is_instance_valid(s) and absf(s.wx - ch.gente[0].wx) < 330.0:
				ch._acabar(9.0)
				ch.gente[0].set("facing", -1)
				ch.gente[1].set("facing", 1)
				break
	# y los vecinos apartan la vista cuando Hal se acerca
	for v: Variant in _esquivos:
		if is_instance_valid(v) and absf(v.wx - hal.wx) < 190.0 and float(v.get("_walk_t")) <= 0.0:
			v.set("facing", 1 if v.wx > hal.wx else -1)


func _ciudad_mensaje() -> void:
	cine.play([
		["wait", 0.6],
		["line", "ANILLO", "Señal cifrada. Clave del Cuerpo, en desuso. No figura el remitente."],
		["line", "KATMA TUI", "No mires alrededor. No digas mi nombre. Sigue andando como si te aburrieras."],
		["line", "HAL", "Eso se me da bien."],
		["line", "KATMA TUI", "Al caer la tarde cierran la calle del canal. Al fondo hay una puerta sin cámara. Es la única. Que no te vean entrar."],
		["line", "HAL", "¿Desde cuándo hablamos así?"],
		["line", "KATMA TUI", "Desde que has aterrizado."],
	], func() -> void: leave("walk", "Calle del canal · Toque de queda"))


# ---------------------------------------------------------------- 3. Katma Tui

func _ph_senal() -> void:
	calle(3200.0, 300.0, 1, true)
	red = Vigilancia.red(self)
	red.tolerancia = 1.7
	red.camara(1050.0, 20.0, 430.0, PI * 0.5 - 0.75, PI * 0.5 + 0.75, 3.6)
	red.dron(1500.0, 2150.0, 150.0, 520.0, 130.0)
	red.camara(2450.0, 20.0, 430.0, PI * 0.5 - 0.7, PI * 0.5 + 0.7, 3.0)
	_punto = 0
	red.on_alarma = _alerta.bind("Zona cerrada. Vuelva a la avenida.", func() -> void: place_hal(300.0, 150.0))
	add_poi("puerta", 2900.0, 60.0, "Entrar").set_meta("look", "glow")
	cine.play([
		["cam", 1050.0, 420.0, 0.8, 4.0],
		["line", "KATMA TUI", "Lo que ilumina, lo ve. Espera a que mire a otro lado. O déjala ciega."],
		["cam_free"],
	], func() -> void:
		hud.hint("vigilancia")
		hud.objective = "Llega a la puerta sin que te vean")


func _ph_encuentro() -> void:
	interior(D.Refugio.new(), 2160.0, 480.0)
	suelo = "tierra"
	katma = npc("katma", 1150.0, 120.0, -1)
	cine.play([
		_plano(900.0, 0.92, 5.0),
		["walk", 900.0],
		["line", "KATMA TUI", "Cierra. Despacio."],
		["line", "HAL", "Katma. Te hacía en Oa."],
		["line", "KATMA TUI", "Eso dice mi parte de servicio. Vengo cuando puedo."],
		_plano(1030.0, 1.08, 1.2),
		["line", "HAL", "¿Qué pasa aquí? ¿Estáis en guerra?"],
		["line", "KATMA TUI", "Hace doce años que no hay guerra. Ni robos. Ni huelgas. Ni nadie que pregunte por qué."],
		["line", "HAL", "He visto controles. En la Tierra también los hay."],
		["line", "KATMA TUI", "¿Y también te dan permiso para enterrar a tu madre?"],
		["wait", 0.8],
		["line", "HAL", "Sinestro no sabrá que su gobierno..."],
		["line", "KATMA TUI", "Es su gobierno, Hal. No mira hacia otro lado. Lo ha construido él, orden a orden. Control absoluto."],
		["line", "HAL", "No, Katma. Tú no lo conoces como yo."],
		["line", "KATMA TUI", "Quizá ese sea precisamente el problema, Hal."],
		["wait", 1.2],
		["line", "HAL", "Casi todo lo que sé hacer con esto me lo enseñó él."],
		["line", "KATMA TUI", "Y es verdad. No te pido que lo olvides. Te pido que mires."],
		["line", "HAL", "Entonces enséñame algo que se pueda tocar. Un papel. Un nombre."],
		["line", "KATMA TUI", "Nombres tengo cuatrocientos doce. Los papeles están en la Administración Central, y no hay mapa que diga dónde."],
		["line", "HAL", "¿Esconden un edificio entero?"],
		["line", "KATMA TUI", "No lo esconden. Es que nadie se atreve a preguntar."],
	], func() -> void: _fundido(next_phase, "Azoteas del centro"))


# ---------------------------------------------------------------- 4. la Administración Central

## Objetivo 1 · localizarla: tres repetidores, cada uno más alto que el anterior.
func _ph_localizar() -> void:
	korugar(4400.0, 320.0, 2, 0.62)
	suelo = "azotea"
	decor(D.Azoteas.new(), 0.0, -56)
	for i in REPETIDORES.size():
		var r := D.Repetidor.new()
		r.level = self
		r.wx = float(REPETIDORES[i][0])
		r.wz = 40.0
		r.alt = float(REPETIDORES[i][1])
		r.destino = wpos(5000.0, 0.0, 330.0)
		r.on_leido = _repetidor_leido
		world.add_child(r)
		_decor.append(r)
		_repetidores.append(r)
	red = Vigilancia.red(self)
	red.tolerancia = 1.3
	red.dron(1350.0, 1950.0, 150.0, 660.0, 150.0)
	red.dron(2500.0, 3150.0, 150.0, 690.0, 180.0)
	red.on_alarma = _alerta.bind("¡Luces! ¡Hay alguien en los tejados!", func() -> void:
		var x: float = 320.0
		for r: D.Repetidor in _repetidores:
			if r.leido:
				x = maxf(x, r.wx)
		place_hal(x, 150.0))
	cine.play([
		_plano(1000.0, 0.8, 4.0),
		["line", "KATMA TUI", "Todas las cámaras mandan lo que ven a un mismo sitio. Lo que no sé es a cuál."],
		["line", "HAL", "Si mido tres repetidores, las señales se cruzarán."],
		["cam_free"],
	], func() -> void:
		hud.hint("fly")
		goal_n("Mide los repetidores", _leidos, REPETIDORES.size(), _tras_la_radio.bind(_localizada)))


func _leidos() -> int:
	return _repetidores.filter(func(r: D.Repetidor) -> bool: return r.leido).size()


func _repetidor_leido() -> void:
	match _leidos():
		1: say("ANILLO", "Primera dirección fijada. El siguiente está más alto.", 2.6)
		2: say("KATMA TUI", "Desde ahí arriba se ve mi calle. Hacía ruido, antes.", 3.0)
		3: say("ANILLO", "Las tres señales se cruzan.", 2.2)


func _localizada() -> void:
	cine.play([
		["call", land_hal.bind(0.8)],
		["cam", 4300.0, 360.0, 0.74, 1.2],
		["wait", 1.4],
		["line", "HAL", "Ese bloque sin ventanas. ¿Qué es?"],
		["line", "KATMA TUI", "El almacén de grano. Paso por delante cada vez que vengo."],
		["line", "HAL", "Gasta mucha energía para guardar grano."],
		["line", "KATMA TUI", "Eso es lo que no le cuadraba a Salaak."],
	], func() -> void: leave("fly", "Administración Central"))


## Objetivo 2 · entrar sin que salte la alarma. Se puede ir por el suelo, por las cornisas o
## por arriba: cada nivel tiene sus ojos.
func _ph_infiltracion() -> void:
	korugar(5300.0, 300.0, 2)
	suelo = "metal"
	_bloque = D.Bloque.new()
	_bloque.x0 = 600.0
	_bloque.x1 = 5400.0
	_bloque.escotilla = ESCOTILLA
	decor(_bloque, 0.0, -56)
	red = Vigilancia.red(self)
	# patio: ronda en el suelo y cámara desde la cornisa
	red.patrulla(900.0, 1320.0, 140.0, 115.0)
	red.camara(1280.0, 20.0, 560.0, PI * 0.5 - 0.6, PI * 0.5 + 0.6, 4.0, 520.0)
	red.camara(1700.0, 20.0, 250.0, -PI * 0.5 - 0.6, -PI * 0.5 + 0.5, 4.6, 520.0)
	# galería: cortinas de luz que se alternan entre arriba y abajo, y un dron
	for i in 2:
		var x: float = 2150.0 + i * 480.0
		red.sensor(x, 0.0, 330.0, 1.7, 1.7, i * 0.8)
		red.sensor(x, 345.0, 780.0, 1.7, 1.7, 1.7 + i * 0.8)
	red.dron(2500.0, 2900.0, 140.0, 660.0, 120.0)
	# muro norte: pareja que se cubre y cámaras cruzadas sobre el conducto
	red.patrulla(3450.0, 4050.0, 120.0, 120.0)
	red.patrulla(3950.0, 4600.0, 160.0, 120.0, 2.2)
	red.camara(3750.0, 20.0, 690.0, PI * 0.5 - 0.65, PI * 0.5 + 0.65, 3.8, 480.0)
	red.camara(4500.0, 20.0, 690.0, PI * 0.5 - 0.75, PI * 0.5 + 0.35, 4.4, 520.0)
	_punto = 0
	red.on_alarma = _alerta.bind("¡Alto! ¡Intruso en el perímetro!", _al_punto)
	cine.play([
		_plano(1300.0, 0.74, 4.0),
		["line", "KATMA TUI", "Las rondas miran al frente. Las cámaras, hacia donde alumbran. Entre unas y otras siempre queda un hueco."],
		["line", "HAL", "¿Y los soldados?"],
		["line", "KATMA TUI", "Por la espalda, y sin hacerles daño. La mitad no ha elegido estar ahí."],
		["cam", ESCOTILLA.x, 300.0, 0.86, 2.0],
		["wait", 1.6],
		["line", "KATMA TUI", "El conducto de la fachada norte. Está alto: nadie lo mira."],
		["cam_free"],
	], func() -> void:
		hud.hint("vigilancia")
		goal("Alcanza el conducto sin dar la alarma", _en_la_escotilla, _entra_en_el_bloque))


func _al_punto() -> void:
	place_hal(float(PUNTOS[_punto][0]), 150.0, float(PUNTOS[_punto][1]))


func _tk_infiltracion(delta: float) -> void:
	if _punto + 1 < PUNTOS.size() and hal.wx > float(PUNTOS[_punto + 1][0]) and not _blacking:
		_punto += 1
		burst("ring", hal.wx, hal.wz, hal.alt + 20.0, D.VERDE, 0.7)
	if is_instance_valid(_bloque):
		_bloque.abierta = move_toward(_bloque.abierta, 1.0 if absf(hal.wx - ESCOTILLA.x) < 520.0 and hal.wx > 4300.0 else 0.0, delta * 1.6)


func _en_la_escotilla() -> bool:
	return absf(hal.wx - ESCOTILLA.x) < 90.0 and absf(hal.alt - ESCOTILLA.y) < 120.0


func _entra_en_el_bloque() -> void:
	red.activa = false
	add_score("objectives", 600 if red.alarmas == 0 else 300)
	_fundido(next_phase, "Archivo de la Administración")


## Objetivo 3 · abrir la consola y copiar las pruebas.
func _ph_registros() -> void:
	_archivo = D.Registros.new()
	interior(_archivo, 3300.0, 380.0)
	_copiadas = 0
	var pz: Entorno.Puzle = Entorno.puzle(self, [[1650.0, 110.0, 0.0, [Entorno.CANON]], [850.0, 110.0, 0.0, [Entorno.PUNO]],
		[1250.0, 150.0, 0.0, [Entorno.ESPADA]]], "orden")
	pz.on_reset = func() -> void: say_once("orden", "ANILLO", "Secuencia incorrecta. Los puntos de la base marcan el orden.", 3.2)
	cine.play([
		_plano(1300.0, 0.74, 4.0),
		["wait", 1.4],
		["line", "HAL", "Esto no es grano."],
		["line", "ANILLO", "Novecientos cuatro millones de fichas. Una por habitante."],
		["line", "KATMA TUI", "Los archivadores tienen tres cierres. Van en orden, y cada uno pide una herramienta distinta."],
		["cam_free"],
	], func() -> void:
		hud.hint("switch")
		goal_n("Abre los cierres en orden", func() -> int: return pz.lit_count(), 3, _registros_abiertos))


func _registros_abiertos() -> void:
	say("ANILLO", "Acceso concedido. Hay cinco archivos con la firma del gobierno.", 3.0)
	for p: Array in PRUEBAS:
		add_poi("prueba_" + String(p[0]), float(p[1]), 60.0, String(p[2])).set_meta("look", "glow")
		pois_total += 1
	goal_n("Copia las pruebas", func() -> int: return _copiadas, PRUEBAS.size(), _tras_la_radio.bind(_registros_fin))


func _tk_registros(delta: float) -> void:
	if is_instance_valid(_archivo):
		_archivo.volcado = move_toward(_archivo.volcado, float(_copiadas) / PRUEBAS.size(), delta * 0.5)


func _copia_prueba(id: String, p: Prop) -> void:
	_copiadas += 1
	for d: Array in PRUEBAS:
		if d[0] == id:
			_guarda_expediente(id, p)
			say("ANILLO", "«%s», en el Archivo del Cuerpo." % Expedientes.ficha(id)["titulo"], 2.2)
			say("KATMA TUI", String(d[3]), 3.4)


func _registros_fin() -> void:
	cine.play([
		_plano(1650.0, 0.9, 1.4),
		["line", "HAL", "Todas las órdenes llevan la misma firma."],
		["line", "ANILLO", "Thaal Sinestro. Autenticidad confirmada."],
		["wait", 1.6],
		["line", "HAL", "Comprueba otra vez."],
		["line", "ANILLO", "Confirmada."],
		["call", _salta_la_alarma],
		["wait", 1.0],
		["line", "CONTROL DE KORUGAR", "Acceso irregular en Registros. Localicen a los contactos de Katma Tui."],
		["line", "KATMA TUI", "Hal, la gente que me ayudó a encontrar la entrada trabaja ahí. En el muelle, debajo de ti."],
		["line", "HAL", "Voy."],
	], func() -> void: _fundido(next_phase, "Muelle de carga"))


func _salta_la_alarma() -> void:
	if is_instance_valid(_archivo):
		_archivo.alarma = 1.0
	Sfx.play("alarm", -3.0)


## Objetivo 4 · sacar a los colaboradores. Hal los cubre con el escudo entre descarga y descarga.
func _ph_colaboradores() -> void:
	interior(D.Muelle.new(), 4300.0, 620.0)
	_grupo = D.Colaboradores.new()
	_grupo.level = self
	_grupo.wx = 460.0
	_grupo.wz = 170.0
	_grupo.meta_x = 3850.0
	_grupo.on_fin = _colaboradores_fin
	world.add_child(_grupo)
	_decor.append(_grupo)
	for x: float in [1500.0, 2450.0, 3400.0]:
		var t := D.Torreta.new()
		t.level = self
		t.wx = x
		t.wz = 40.0
		t.alt = 470.0
		t.alcance = 470.0      # sin solaparse: entre dos torretas siempre queda un hueco para avanzar
		t.grupo = _grupo
		world.add_child(t)
		_decor.append(t)
		targets.append(t)
		_torretas.append(t)
	_oleada = 0
	cine.play([
		_plano(620.0, 1.0, 4.0),
		["line", "KORUGARIANA", "¿Es usted el amigo de Katma? Creíamos que vendría ella."],
		["line", "HAL", "Está abriéndonos la salida. ¿Cuántos sois?"],
		["line", "KORUGARIANA", "Tres. Ayer éramos cuatro."],
		["cam", 1500.0, 400.0, 0.86, 2.0],
		["line", "KATMA TUI", "Las torretas avisan antes de disparar. Ponte con ellos y levanta el escudo."],
		["cam_free"],
	], func() -> void:
		hud.hint("shield")
		goal("Acompáñalos a la salida · cúbrelos con el ESCUDO", func() -> bool: return is_instance_valid(_grupo) and _grupo.a_salvo, _colaboradores_salvos))


func _tk_colaboradores(_delta: float) -> void:
	if not is_instance_valid(_grupo):
		return
	_grupo.cubiertos = _torretas.any(func(t: D.Torreta) -> bool: return is_instance_valid(t) and t.apuntando())
	if cine.active or _oleada >= 2 or _grupo.wx < [1300.0, 2300.0][_oleada]:
		return
	_oleada += 1
	var a: Captura.Armado = Captura.armado(self, _grupo.wx + 1000.0, 120.0, FRIO)
	a.rig.uniforme_korugar()
	if _oleada == 1:
		say("KATMA TUI", "Un guardia. Quítale el arma con la ESPADA o con el gancho y retenlo.", 3.4)
		a.on_capture = func(_x: Captura.Armado) -> void: say("SOLDADO", "Yo no he visto su cara. ¿Me oye? No la he visto. Váyanse.", 3.2)
	else:
		a.on_capture = func(_x: Captura.Armado) -> void: say("SOLDADO", "¡Usted no estaba aquí antes! ¡No sabe lo que era esto!", 3.2)


func _colaboradores_fin(a_salvo: bool) -> void:
	if not a_salvo and phase == "colaboradores":
		say("ANILLO", "Los colaboradores han caído. Reiniciando la sección.", 2.4)
		hal.invuln = 3.0   # que no caiga además Hal y reinicie dos veces
		on_hal_dead()


func _colaboradores_salvos() -> void:
	saved += 3
	add_score("objectives", 600)
	cine.play([
		["line", "KORUGARIANA", "¿Servirá de algo? Lo que ha copiado."],
		["line", "HAL", "Voy a hacer que sirva."],
		["line", "KATMA TUI", "Los tengo. Ahora sal tú: la Guardia viene hacia aquí y van a cerrar el distrito calle a calle."],
	], func() -> void: _fundido(next_phase, "Distrito administrativo"))


## Objetivo 5 · salir antes de que se cierre el cerco. Cada calle tiene una cortina que no se
## cruza ni volando y, pegada a ella, una columna de evacuación que Katma ha puesto en verde:
## se entra y lanza a Hal al otro lado. Ver scripts/sistemas/impulso.gd.
func _ph_escape() -> void:
	calle(6800.0, 300.0, 2, true)
	_impulso = Impulso.red(self, COLUMNAS, PLAZOS[Game.diff()], 2.5)
	_impulso.on_columna = func(i: int) -> void:
		if i == 0:
			say("CONTROL DE KORUGAR", "Distrito administrativo cerrado. Los ciudadanos permanecerán en sus casas.", 3.2)
		elif i == COLUMNAS.size() - 2:
			say("KATMA TUI", "Queda una. ¡No pares!", 2.0)
	_impulso.on_fail = func() -> void:
		say("KATMA TUI", "Me han echado de la red. Entro otra vez: sigue desde donde estás.", 2.6)
		_fundido(func() -> void:
			if is_instance_valid(_impulso):
				_impulso.recoloca(Vector2(300.0, 150.0)))
	cine.play([
		_plano(950.0, 0.86, 3.0),
		["line", "KATMA TUI", "Estoy en su red. Las cortinas no puedo abrirlas. Las columnas de evacuación, sí."],
		["line", "KATMA TUI", "La que veas en verde, entra. Te lanza al otro lado. En cuanto uses la primera sabrán quién eres: corre."],
		["cam_free"],
	], func() -> void:
		hud.hint("impulso")
		goal("Escapa del distrito", _escapado, _escape_fin))


## El reloj no se enseña hasta que empieza a contar.
func _escapado() -> bool:
	if not is_instance_valid(_impulso):
		return false
	hud.objective = "Escapa del distrito (%d/%d)" % [_impulso.idx, _impulso.columnas.size()]
	if _impulso.corre:
		hud.objective += " · %d s" % ceili(_impulso.left)
	return _impulso.done


func _escape_fin() -> void:
	cine.play([
		["line", "ANILLO", "Fuera del cerco. La Guardia ha llegado al edificio hace cuatro segundos."],
		["line", "HAL", "Qué puntuales son aquí."],
	], func() -> void: leave("fly", "Refugio"))


# ---------------------------------------------------------------- 5. la realidad de Korugar

func _ph_refugio() -> void:
	interior(D.Refugio.new(), 2700.0, 420.0)
	suelo = "tierra"
	katma = npc("katma", 1900.0, 110.0, -1)
	var v := vecino(1230.0, 70.0, -1, 2)
	vecino(1360.0, 60.0, -1, 4)
	Hub.paseo(self, vecino(2380.0, 60.0, -1, 1), [[2380.0, 4.0, 1], [2180.0, 3.0, -1]], 80.0)
	look_poi("pared", 800.0, 70.0, "Mirar la pared", [
		["cam", 812.0, 500.0, 1.7, 1.4],
		["wait", 1.2],
		["line", "ANILLO", "Cuatrocientos doce retratos. Todos coinciden con la lista de traslados."],
		["line", "HAL", "Alguien los ha dibujado a mano."],
		["cam_free"],
	])
	look_poi("emisiones", 560.0, 170.0, "Escuchar la grabación", [
		["line", "ANILLO", "Dos versiones del mismo informativo. En la emitida faltan once minutos."],
		["line", "HAL", "¿Qué hay en los once minutos?"],
		["line", "ANILLO", "Una madre leyendo un nombre."],
	])
	talk_poi("vecina", 1190.0, 110.0, "Hablar con la colaboradora", [
		["line", "KORUGARIANA", "Diecinueve años archivando fichas. Una mañana me tocó la de mi vecino. Le puse el sello. Eso fue lo peor: que se lo puse."],
		["line", "HAL", "Y luego nos ha abierto la puerta."],
		["line", "KORUGARIANA", "Luego. Sí."],
		["call", func() -> void: v.set("facing", 1)],
	])
	if not Expedientes.tiene("kor_diario"):
		add_poi("diario", 1560.0, 60.0, "Leer el cuaderno").set_meta("look", "glow")
		pois_total += 1
	add_poi("katma", 1850.0, 150.0, "Hablar con Katma").set_meta("look", "none")
	cine.play([
		_plano(1150.0, 0.8, 5.0),
		["wait", 1.6],
		["line", "KATMA TUI", "Descansa. Mira lo que quieras. Aquí nada tiene contraseña."],
		["cam_free"],
	], func() -> void: hud.objective = "Habla con Katma cuando estés listo")


func _discusion() -> void:
	hud.objective = ""
	cine.play([
		_plano(1820.0, 1.08, 1.4),
		["line", "HAL", "Tiene que haber alguien por debajo. Un ministro, un general que firme en su nombre."],
		["line", "KATMA TUI", "Has visto la firma."],
		["line", "HAL", "He visto una firma."],
		["line", "KATMA TUI", "Hal."],
		["wait", 1.0],
		["line", "HAL", "¿Cómo empezó?"],
		["line", "KATMA TUI", "Con bombas. De verdad. En el puerto murieron doscientas personas. Él puso un control y no hubo más bombas."],
		["line", "KATMA TUI", "Le dimos las gracias. Yo también."],
		["line", "KATMA TUI", "Era por un mes. Luego, por un año. Luego dejaron de poner la fecha."],
		["line", "KATMA TUI", "La seguridad se convirtió en vigilancia. La justicia se convirtió en obediencia."],
		["line", "HAL", "¿Por qué no lo dijiste en Oa?"],
		["line", "KATMA TUI", "Lo dije. Me pidieron pruebas. Y se las pidieron a él."],
		["wait", 1.2],
		["line", "KATMA TUI", "El 388 de la pared es el marido de mi hermana. Ella le sigue poniendo el plato."],
		["line", "HAL", "Hace tres días estaba con él en una terraza, tirando discos. Me dijo que observara antes de actuar."],
		["line", "KATMA TUI", "No te mentía. Te aprecia. Y duerme bien por las noches. Eso es lo que da miedo."],
		["line", "HAL", "Tengo que oírselo a él."],
		["call", func() -> void: Sfx.play("alarm", -10.0, 0.0, 0.7)],
		["wait", 0.8],
		["line", "KORUGARIANA", "¡Motores! ¡En los dos extremos de la calle!"],
		["line", "KATMA TUI", "Nos han seguido. Los demás, por el canal. Hal y yo salimos por la puerta."],
	], func() -> void: _fundido(next_phase, "Calle del canal"))


# ---------------------------------------------------------------- 6. la Guardia de Sinestro


func _ph_emboscada() -> void:
	calle(3400.0, 1500.0, 2, true)
	katma = npc("katma", 1330.0, 90.0, 1)
	_aliada = Aliado.crea(self, katma, "KATMA TUI")
	_escuadra = Escuadra.crea(self, _aliada)
	_aliada.escuadra = _escuadra
	_escuadra.maniobra_nueva.connect(_canta_maniobra)
	_oleada = 0
	_pasada_t = 0.0
	cine.play([
		_plano(1500.0, 0.84, 4.0),
		["line", "CONTROL DE KORUGAR", "Green Lantern Jordan. Entregue el material y permanezca donde está."],
		["line", "HAL", "¿Y si no?"],
		["line", "CONTROL DE KORUGAR", "Permanecerá igualmente."],
		["line", "KATMA TUI", "A la mitad los conozco. No les hagas más daño del necesario."],
		["cam_free"],
	], _emboscada_1)


func _emboscada_1() -> void:
	_oleada = 1
	spawn_real([["infantry", 2350, 60], ["infantry", 2550, 200], ["infantry", 500, 130]], FRIO)
	goal("Rompe el cerco · 1/3", func() -> bool: return enemies_alive() == 0, _emboscada_2)


func _emboscada_2() -> void:
	_oleada = 2
	_pasada_t = 9.0
	spawn_real([["heavy", 2450, 130], ["infantry", 2620, 110], ["infantry", 2720, 160], ["drone", 2300, 80, 340], ["drone", 600, 190, 380]], FRIO)
	say("KATMA TUI", "Antidisturbios. Los de detrás disparan a cubierto: ábrele la guardia o éntrales por la espalda.", 3.2)
	goal("Rompe el cerco · 2/3", func() -> bool: return enemies_alive() == 0, _emboscada_3)


func _emboscada_3() -> void:
	_oleada = 3
	cine.play([
		["call", func() -> void: spawn_real([["guardia", 2500, 50], ["guardia", 2720, 125], ["infantry", 500, 150], ["infantry", 2850, 200]], FRIO)],
		_plano(2450.0, 1.0, 2.0),
		["line", "HAL", "¿Quiénes son esos?"],
		["line", "KATMA TUI", "La Guardia de Sinestro. Los elige él, uno a uno."],
		["line", "KATMA TUI", "De frente no les entra nada. Atacan por turnos: mientras uno apunta, el otro cubre."],
		["cam_free"],
	], func() -> void:
		hud.hint("heavy")
		goal("Rompe el cerco · 3/3", func() -> bool: return enemies_alive() == 0, _emboscada_fin))


func _tk_emboscada(delta: float) -> void:
	if _oleada != 2 or cine.active or hal.state == "dead":
		return
	_pasada_t -= delta
	# de una en una: la pasada espera a que acabe la maniobra de tierra
	if _pasada_t > 0.0 or _escuadra.maniobra != "":
		return
	_pasada_t = 8.5 - 0.8 * Game.diff()
	_pasada(1.0 if hal.wx < bounds.y * 0.5 else -1.0)


func _pasada(d: float) -> void:
	var p := D.Pasada.new()
	p.level = self
	p.d = d
	p.z = hal.wz
	p.fin = bounds.y + 900.0 if d > 0.0 else -900.0
	decor(p, -900.0 if d > 0.0 else bounds.y + 900.0, -40)
	p.position.y -= 610.0


## Katma sale de la línea: la patrulla va a por los colaboradores y solo ella puede llegar. Una
## cortina cierra la calle detrás. El duelo es de Hal.
func _emboscada_fin() -> void:
	_aliada.retira()
	_escuadra.queue_free()
	var x: float = clampf(hal.wx, 700.0, bounds.y - 700.0)
	cine.play([
		["call", land_hal.bind(0.7)],
		["call", _katma_a.bind(x - 230.0, 0.0, 0.7)],
		_plano(x - 80.0, 1.0, 2.0),
		["wait", 0.8],
		["line", "HAL", "¿Ya está?"],
		["line", "KATMA TUI", "No. Han encontrado el canal. Van a por los otros."],
		["line", "HAL", "Ve. Yo los entretengo aquí."],
		["line", "KATMA TUI", "El que viene es Dren. A ese no se le entretiene."],
		["line", "HAL", "Pues con más razón."],
		["call", _katma_se_va],
		["wait", 1.1],
		["call", _cierra_calle.bind(x - 520.0)],
		["wait", 0.7],
		["line", "ANILLO", "Calle cerrada en los dos extremos. Katma Tui ha quedado fuera."],
	], func() -> void: _fundido(next_phase))


## Duelo en solitario: ni Katma ni refuerzos. Bucle de fases y patrones en docs/JEFE_DREN.md.
func _ph_comandante() -> void:
	calle(2600.0, 760.0, 2, true)
	_cierra_calle(70.0, true)
	_cierra_calle(2530.0, true)
	bounds = Vector2(150.0, 2450.0)
	for x: float in [900.0, 1180.0, 1460.0, 1740.0]:
		var s := militar(x, 4.0, 1 if x < 1300.0 else -1)
		s.set("pose", Enemy.POSES["aim"])
		(s.get("rig") as RigBase).set_pose(Enemy.POSES["aim"], 100.0)
		_tropa.append(s)
	jefe = ComandanteBoss.new()
	jefe.level = self
	jefe.wx = 1750.0
	jefe.wz = 150.0
	world.add_child(jefe)
	_decor.append(jefe)
	targets.append(jefe)
	boss = jefe
	hud.boss = jefe
	hud.boss_name = "COMANDANTE DREN"
	jefe.ventana.connect(_canta_ventana)
	jefe.fase_nueva.connect(_dren_fase)
	jefe.rendido_ya.connect(_dren_rendido)
	var j: ComandanteBoss = jefe
	cine.play([
		_plano(1250.0, 0.9, 4.0),
		["line", "COMANDANTE", "Green Lantern Jordan. Comandante Dren, de la Guardia de Sinestro. Su permiso ha caducado."],
		["line", "HAL", "Me quedaban veinte horas."],
		["line", "COMANDANTE", "Entregue los registros. Tengo orden de no hacerle daño. Me lo ha pedido él, en persona."],
		["line", "HAL", "¿Sabe lo que pone aquí dentro?"],
		["line", "COMANDANTE", "Sé lo que ponía en el puerto. Yo recogí a mi hermano del suelo. No volverá a pasar."],
		["line", "ANILLO", "Su escudo detiene cualquier ataque frontal. Lo baja después de cada ataque."],
		["cam_free"],
	], func() -> void:
		hud.hint("heavy")
		j.empieza()
		goal("Vence al comandante Dren", Callable(), Callable()))


## El triángulo verde marca siempre el hueco; el anillo lo explica solo la primera vez.
func _canta_ventana() -> void:
	if hud.radio_libre():
		say_once("dren_ventana", "ANILLO", "Guardia baja. Ahora.", 1.6)


func _dren_fase(n: int) -> void:
	hud.clear_comms(false)
	if n == 2:
		say("ANILLO", "Dos emisores alimentan su escudo, uno en cada extremo. Destrúyelos.", 3.0)
		return
	# los suyos dudan y bajan las armas
	say("COMANDANTE", "¡Abran fuego! ¡Es una orden!", 2.0)
	say("SOLDADO", "...No, mi comandante.", 2.2)
	for s: Variant in _tropa:
		if is_instance_valid(s):
			s.set("pose", FIRMES)
			(s.get("rig") as RigBase).set_pose(FIRMES, 3.0)


func _dren_rendido() -> void:
	hud.boss = null
	boss = null
	clear_enemies()
	for p: Variant in projectiles:
		if is_instance_valid(p):
			p.queue_free()
	var x: float = jefe.wx
	cine.play([
		["call", land_hal.bind(0.7)],
		_plano(x - 60.0, 1.06, 1.6),
		["wait", 0.8],
		["line", "COMANDANTE", "Termine."],
		["line", "HAL", "Ya he terminado."],
		["line", "COMANDANTE", "Cuando esto vuelva a arder, acuérdese de a quién dejó de rodillas."],
		["line", "HAL", "Me acordaré de los dos. De usted y del 388."],
		["call", _katma_vuelve],
		_plano(1180.0, 0.95, 1.6),
		["wait", 0.7],
		["line", "KATMA TUI", "Los otros están a salvo."],
		["line", "SOLDADO", "La calle del canal está despejada. Hemos mirado y no hay nadie. ¿Verdad que no hay nadie?"],
		["line", "KATMA TUI", "Nadie. Gracias."],
	], func() -> void: _fundido(next_phase, "Mirador del distrito alto"))


func _katma_vuelve() -> void:
	katma = npc("katma", 520.0, 60.0, 1)
	katma.set("alt", 560.0)
	_katma_a(clampf(hal.wx - 240.0, 260.0, 1000.0), 0.0, 1.1)
	(katma.get("rig") as RigBase).set_pose(Hal.POSES["hover"], 100.0)


# ---------------------------------------------------------------- 7. la llamada

func _ph_llamada() -> void:
	korugar(2400.0, 700.0, 2, 0.6)
	suelo = "azotea"
	decor(D.Azoteas.new(), 0.0, -56)
	katma = npc("katma", 420.0, 90.0, 1)
	add_poi("llamar", 1100.0, 150.0, "Llamar a Sinestro").set_meta("look", "glow")
	cine.play([
		_plano(800.0, 0.9, 4.0),
		["line", "KATMA TUI", "Si lo llamas, sabrá dónde estás."],
		["line", "HAL", "Ya lo sabe."],
		["cam_free"],
	], func() -> void: hud.objective = "Llama a Sinestro")


func _conversacion() -> void:
	hud.objective = ""
	cine.play([
		["walk", 1140.0],
		["line", "HAL", "Anillo. Abre un canal con Sinestro."],
		["call", _holograma],
		_plano(1290.0, 1.04, 1.2),
		["wait", 1.4],
		["line", "SINESTRO", "Hal. Veintiséis horas en mi casa y es la primera vez que llamas."],
		["line", "HAL", "He estado en la Administración Central."],
		["line", "SINESTRO", "Lo sé. Por el conducto norte. Si lo hubieras pedido, te habrían abierto la puerta."],
		["line", "HAL", "Cuatrocientas doce personas detenidas sin juicio. De algunas no consta ni que existan."],
		["line", "SINESTRO", "Cuatrocientas doce. De novecientos millones. Me sé los nombres. ¿Se sabe alguien en Oa los de quienes murieron antes?"],
		["line", "HAL", "Eso no es una respuesta."],
		["line", "SINESTRO", "El orden tiene un precio, Hal. Siempre lo ha tenido. Yo soy el único que mira la cuenta."],
		["wait", 0.8],
		["line", "HAL", "Una panadera se echó a temblar cuando dije tu nombre."],
		["line", "SINESTRO", "Y esta noche dormirá sin atrancar la puerta. Hace doce años habría dormido en un sótano."],
		["line", "HAL", "Me enseñaste que la voluntad servía para proteger a la gente."],
		["line", "SINESTRO", "Te enseñé que la voluntad es hacer lo necesario cuando los demás solo lo desean. Nunca te dije que te lo fueran a agradecer."],
		["line", "HAL", "¿Y quién decide qué es necesario?"],
		["line", "SINESTRO", "Quien está dispuesto a imponerlo. Y a cargar con ello."],
		["wait", 1.0],
		["line", "HAL", "Suéltalos. Todavía puedes."],
		["line", "SINESTRO", "Llévales a los Guardianes lo que has copiado, si crees que debes. No voy a impedírtelo. Tampoco voy a detenerme."],
		["line", "SINESTRO", "Vuelve con cuidado. Te guardo los discos."],
		["call", _apaga_holograma],
		["wait", 1.8],
		["line", "HAL", "Lo sabía todo. Desde que puse un pie en la plataforma."],
	], func() -> void: _fundido(next_phase))


# ---------------------------------------------------------------- 8. final

func _ph_final() -> void:
	korugar(2400.0, 1080.0, 2, 0.6)
	suelo = "azotea"
	decor(D.Azoteas.new(), 0.0, -56)
	katma = npc("katma", 1290.0, 140.0, -1)
	hal.state = "cutscene"
	hal.rig.set_pose(Hal.POSES["idle"], 100.0)
	cine.play([
		_plano(1200.0, 0.9, 6.0),
		["wait", 1.2],
		["line", "KATMA TUI", "¿Qué vas a hacer?"],
		["line", "HAL", "Si llevo solo esto, me dirán que es un asunto interno."],
		["line", "KATMA TUI", "Es lo que me dijeron a mí."],
		["line", "HAL", "Entonces hace falta más. Testimonios. Órdenes con fecha. Lo que recortan de las emisiones."],
		["line", "KATMA TUI", "Serán días. Y ahora te esperan."],
		["line", "HAL", "Pues días. Y después lo pongo delante de los Guardianes, hoja por hoja."],
		["line", "KATMA TUI", "¿Y si prefieren no mirar?"],
		["wait", 1.0],
		["line", "HAL", "Él me enseñó a no apartar la vista. Que se atenga."],
		["cam", 1200.0, 330.0, 0.62, 0.35],
		["wait", 4.2],
		["fade", 1.0],
		["call", _amanece],
		["wait", 0.6],
		["cam", 2500.0, 300.0, 0.56, 0.22],
		["wait", 7.0],
		["call", _telon],
		["wait", 2.8],
	], _end_chapter)


## La mañana siguiente: todo funciona y los soldados siguen ahí.
func _amanece() -> void:
	calle(5300.0, 2500.0, 0)
	hal.rig.visible = false
	hal.state = "cutscene"
	decor(D.Pantalla.new(), 1600.0, -56)
	decor(D.Arco.new(), 3560.0, -56)
	for v: Array in [[1750.0, 60.0, 1, 1], [2250.0, 40.0, -1, 0], [2700.0, 200.0, 1, 3], [3150.0, 90.0, -1, 5]]:
		var n := vecino(float(v[0]), float(v[1]), int(v[2]), int(v[3]))
		n.call("walk_to", float(v[0]) + float(v[2]) * 900.0, 85.0)
	for s: Array in [[2050.0, 130.0, 1], [2900.0, 150.0, -1]]:
		var m := militar(float(s[0]), float(s[1]), int(s[2]))
		m.call("walk_to", float(s[0]) + float(s[2]) * 1000.0, 95.0)
	militar(3440.0, 60.0, 1)
	militar(3690.0, 50.0, -1)
	cam.position = Vector2(2500.0, 520.0)
	_cam_y = 520.0
	_cam_zoom = 0.95
	cine.cam_target = Vector2(2500.0, 520.0)
	cine.cam_zoom = 0.95


# ---------------------------------------------------------------- pruebas

## El comandante no es un `Enemy`: el recorrido automático lo rinde aparte.
func debug_phase(p: String) -> void:
	if p == "matar" and is_instance_valid(jefe) and jefe.is_target():
		jefe.rinde()
	super.debug_phase(p)
	# atajos de captura (luego=… en el ejecutor)
	match p:
		"llamar":
			_conversacion()
		"pared":
			for q: Variant in interactables:
				if is_instance_valid(q) and String(q.get_meta("id", "")) == "look_pared":
					on_interact("look_pared", q)
		"guardia":
			clear_enemies()
			_emboscada_3()
		"pasada":
			_pasada(1.0)
		"separa":
			clear_enemies()
			_goal_check = Callable()
			_emboscada_fin()
		"cruzado", "paves", "supresion":
			if p == "paves":
				clear_enemies()
				_emboscada_2()
			for e: Enemy in enemies:
				e._set_state("approach")
			_escuadra.lanza(p)
		"emisores":
			jefe.hp = jefe.max_hp * 0.67
			jefe.take_hit({"dmg": 300.0, "dir": 1, "breaks_guard": true})
			jefe.take_hit({"dmg": 300.0, "dir": 1})
		"galeria":
			place_hal(1950.0, 150.0)
		"columna", "columna_alta":
			_impulso.idx = 0 if p == "columna" else 1
			_impulso.columnas[_impulso.idx].estado = "lista"
			place_hal(COLUMNAS[_impulso.idx][0] - 60.0, 150.0, COLUMNAS[_impulso.idx][2] + 20.0)
		"ante_columna":
			_impulso.idx = 1
			_impulso.columnas[0].estado = "hecha"
			_impulso.columnas[1].estado = "lista"
			_impulso.corre = true
			place_hal(1700.0, 150.0, 60.0)


# ---------------------------------------------------------------- puntos propios

func on_poi(id: String, p: Prop) -> void:
	if id.begins_with("prueba_"):
		_copia_prueba(id.trim_prefix("prueba_"), p)
		return
	match id:
		"puerta":
			red.activa = false
			_fundido(next_phase)
		"diario":
			_guarda_expediente("kor_diario", p)
			cine.play([
				["line", "ANILLO", "Cuaderno de un soldado. Última página."],
				["line", "ANILLO", "«Hoy he pedido los papeles a mi maestra. Me los ha dado sin mirarme. Tengo dos hijos y un buen sueldo. Mañana, el mismo turno»."],
				["line", "HAL", "¿Cómo ha llegado aquí?"],
				["line", "KATMA TUI", "Lo trajo él."],
			], Callable(), false)
		"katma":
			_discusion()
		"llamar":
			_conversacion()


# ---------------------------------------------------------------- sala del gobierno (Capítulo 7)

## Palacio del gobierno de Korugar: sala alta, columnas negras con vetas
## doradas y un gran ventanal sobre la ciudad.
class Palace extends Node2D:
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var y0: float = Actor.FLOOR_Y
		draw_rect(Rect2(-600, y0 - 1600, 3600, 1620), Color(0.07, 0.03, 0.04))
		# ventanal con la ciudad de noche
		draw_rect(Rect2(700, y0 - 1100, 900, 700), Color(0.12, 0.03, 0.05))
		for i in 12:
			var bx: float = 720.0 + i * 74.0
			var h: float = 200.0 + float((i * 131) % 5) * 70.0
			draw_rect(Rect2(bx, y0 - 400 - h, 50, h), Color(0.22, 0.06, 0.08))
			draw_rect(Rect2(bx + 18, y0 - 380 - h, 12, 10), Color(1.0, 0.8, 0.4, 0.5))
		draw_rect(Rect2(700, y0 - 1100, 900, 700), Color(0.9, 0.7, 0.3, 0.6), false, 6.0)
		for c in [-200.0, 300.0, 1900.0, 2400.0]:
			draw_rect(Rect2(c, y0 - 1300, 110, 1300), Color(0.05, 0.04, 0.05))
			draw_rect(Rect2(c + 48, y0 - 1300, 14, 1300), Color(1.0, 0.8, 0.3, 0.25))
		# emblema del gobierno
		draw_arc(Vector2(1150, y0 - 1250), 70.0, 0, TAU, 32, Color(1.0, 0.82, 0.3, 0.8), 8.0, true)
		draw_line(Vector2(1080, y0 - 1250), Vector2(1220, y0 - 1250), Color(1.0, 0.82, 0.3, 0.8), 7.0)
