extends ChapterBase
## CAPÍTULO 5 · EL GUARDIÁN DEL SECTOR (2012). Ver docs/CAPITULOS_03_08.md.
##
## Cinco años después de Oa, Hal es un Linterna veterano que cuida de su sector. Un día de
## trabajo: patrulla, Oa, un rescate y un encargo rutinario. Sinestro es su mentor y su amigo;
## nada en este capítulo señala otra cosa. John Stewart no aparece.
##
## prologo     negro, seis estampas (2007-2012) y cartel
## patrulla    balizas, vuelo de crucero, baliza siete a la deriva, estación comercial
## oa_<zona>   Oa recorrible: cinco zonas en anillo, dos puertas en cada una (sistema Hub)
##             acto 0 · avisar a Kilowog, Ch'p y Tomar-Re y acudir a la Cámara
##             acto 1 · tras el rescate, informar a Salaak (el resto es opcional)
## sinestro    la terraza: discos de luz y charla después de la reunión
## localizar → fragmentos → estabilizar → pasajeros → causa   el rescate de la Aurora
## aviso → destino   el encargo de Korugar y el viaje
## side_<id>   siete historias opcionales; vuelven a la zona de la que salieron
##
## Progreso: `cap5_side` (historias hechas) y `expedientes` (ver scripts/expedientes.gd).

const D := preload("res://scripts/levels/cap05_decorado.gd")
const C3 := preload("res://scripts/levels/cap03.gd")
const RAIDERS := Color(1.0, 0.72, 0.6)

const SIDES := ["kilowog", "tomar_re", "arisia", "chp", "katma", "salaak", "gnort"]
const SIDE_NOMBRE := {
	"kilowog": "El entrenamiento nunca termina", "tomar_re": "Recuerdos de Abin Sur", "arisia": "Demostrar su valor",
	"chp": "Una solución inesperada", "katma": "Un planeta complicado", "salaak": "Incidencias del sector",
	"gnort": "Una patrulla accidentada",
}
const SIDE_ZONA := {
	"kilowog": "entreno", "tomar_re": "archivo", "arisia": "entreno", "chp": "laboratorios", "katma": "camara",
	"salaak": "plataforma", "gnort": "plataforma",
}
const QUIEN := {
	"kilowog": "KILOWOG", "tomar_re": "TOMAR-RE", "arisia": "ARISIA", "chp": "CH'P", "katma": "KATMA TUI",
	"salaak": "SALAAK", "gnort": "G'NORT", "sinestro": "SINESTRO",
}

## Zonas de Oa en anillo: la puerta derecha lleva a la siguiente y la izquierda a la anterior.
const ANILLO := ["plataforma", "camara", "archivo", "laboratorios", "entreno"]
const ZONA := {
	"plataforma": "Plataforma de patrullaje", "camara": "Cámara de los Guardianes", "archivo": "Archivo del Cuerpo",
	"laboratorios": "Laboratorios", "entreno": "Centro de entrenamiento",
}
## Conversaciones que cierran el aviso de Salaak y la zona de cada una.
const AVISOS := {"kilowog_0": "entreno", "chp_0": "laboratorios", "tomar_re_0": "archivo"}
const EXPEDIENTE_X := {
	"sector_2814": 880.0, "ultima_patrulla": 2280.0, "estacion_k7": 2880.0, "metodo_kilowog": 2720.0,
	"luz_solida": 2420.0, "red_balizas": 2480.0,
}
const SITIO_SIETE := Vector2(4950.0, 330.0)    # posición correcta de la baliza siete (x, altura)
const DISCOS := 6

var _acto: int = 0
var _zona_act: String = ""
var _entrada: String = ""        # "": llegada volando · "izq"/"der": puerta · "lado": vuelve de una historia
var _lado: String = ""
var _puertas: Dictionary = {}    # zona de destino → Hub.Portal
var _hitos: D.Hitos = null
var _nave: Rescate.Nave = null
var _salaak: Node2D = null
var _sinestro: Node2D = null
var _discos_idos: int = 0
var _discos_dados: int = 0
var _disco_t: float = 0.0
var _discos_en_juego: bool = false


# ---------------------------------------------------------------- datos del capítulo

func phases() -> Array:
	return ["prologo", "patrulla", "oa_plataforma", "oa_camara", "oa_archivo", "oa_laboratorios", "oa_entreno",
		"sinestro", "localizar", "fragmentos", "estabilizar", "pasajeros", "causa", "aviso", "destino"]


func chapter_num() -> int:
	return 5


func chapter_title() -> String:
	return "EL GUARDIÁN DEL SECTOR"


func chapter_year() -> String:
	return "2012"


func files_seen() -> Array:
	return ["tomar_re", "salaak", "arisia", "chp", "katma_tui", "gnort"]


func end_text() -> String:
	return "Fin del capítulo 5"


func chapter_card() -> void:
	title_card("GREEN LANTERN", "2012", "CAPÍTULO 5 — EL GUARDIÁN DEL SECTOR")


func _configure_hal(h: Hal) -> void:
	super._configure_hal(h)
	h.veterano = true


func _setup() -> void:
	# exploración: expedientes por recoger, dos ecos de la señal y cuatro rastros de la causa
	pois_total = Expedientes.LISTA.size() - Expedientes.recogidos() + 2 + 4
	super._setup()


func _start_phase(p: String) -> void:
	if p not in ["prologo", "patrulla"] and is_instance_valid(_hitos):
		_hitos.queue_free()
	super._start_phase(p)


func clear_stage() -> void:
	super.clear_stage()
	_puertas.clear()
	_zona_act = ""
	_nave = null
	_salaak = null
	_sinestro = null
	_discos_en_juego = false
	hal.rig.scale = Vector2.ONE
	hal.rot_escena = 0.0


## Fundido corto entre escenas. La entrada queda bloqueada hasta que se ve la escena nueva:
## una puerta pulsada a medio abrir no se pierde.
func _fundido(monta: Callable, rotulo: String = "") -> void:
	blackout(func() -> void:
		monta.call()
		lock_input(1.1), rotulo, 0.4, 0.5, 0.6)


## Hal en el espacio: sin suelo que pisar y con estela al ir en crucero.
func _en_vuelo(a: float) -> void:
	place_hal(hal.wx, hal.wz, a)
	var e := EstelaLinterna.new()
	e.target = hal
	e.zona = func() -> bool: return hal.crucero > 0.3
	world.add_child(e)
	_decor.append(e)


func _sin_suelo() -> void:
	if hal.alt < 70.0 and hal.state != "dead":
		hal.alt = 70.0
		hal.valt = maxf(hal.valt, 0.0)


func _asteroides(largo: float, densidad: float = 1.0) -> void:
	for cerca: bool in [false, true]:
		var r := D.Rocas.new()
		r.length = largo
		r.delante = cerca
		r.densidad = densidad * (0.28 if cerca else 1.0)
		decor(r, 0.0, 3200 if cerca else -62)


# ---------------------------------------------------------------- prólogo: 2007-2012

func _ph_prologo() -> void:
	stage("space", 3000, 900.0, 150.0)
	_en_vuelo(340.0)
	if is_instance_valid(_hitos):
		_hitos.queue_free()
	_hitos = D.Hitos.new()
	add_child(_hitos)
	var pasos: Array = [["wait", 0.9],
		["line", "HAL", "Creía que aprender a usar el anillo era cuestión de fuerza.", 3.6]]
	var voz := [
		"Me eligió a mí. Nunca me explicó por qué.",
		"Kilowog me enseñó a aguantar.",
		"Sinestro, a pensar antes de apuntar.",
		"La gente a la que llegué a tiempo, para qué servía todo eso.",
		"Y el Cuerpo, que no tenía que hacerlo solo.",
		"Han pasado cinco años. Sigo aprendiendo.",
	]
	for i in voz.size():
		pasos.append_array([["call", _hitos.mostrar.bind(i)], ["wait", 0.7], ["line", "HAL", voz[i], 3.2]])
	pasos.append_array([["call", _hitos.a_negro], ["wait", 0.9], ["call", chapter_card], ["wait", 3.2]])
	cine.play(pasos, next_phase)


# ---------------------------------------------------------------- patrulla del sector 2814

func _ph_patrulla() -> void:
	stage("space", 7000, 500.0, 150.0)
	_en_vuelo(340.0)
	_asteroides(7000.0)
	decor(D.Estacion.new(), 6150.0, -58)
	var paso := [[1350.0, 330.0], [2100.0, 500.0], [2850.0, 210.0], [3600.0, 450.0], [4350.0, 300.0]]
	var puertas: Array = []
	for p: Array in paso:
		puertas.append([p[0], 150.0, p[1], "aro"])
		_baliza(float(p[0]), float(p[1]) + 230.0)
	var c: Vuelo.Circuito = Vuelo.circuito(self, puertas)
	c.on_gate = func(i: int) -> void:
		if i == 1:
			say("SALAAK", "Jordan. Consta que tu patrulla empezó hace nueve minutos. Debía empezar hace doce.", 3.6)
			say("HAL", "Buenos días a ti también, Salaak.", 2.2)
		elif i == 3:
			say("SALAAK", "Alerta menor de navegación: la baliza siete emite fuera de su posición.", 3.4)
			say("HAL", "Me pilla de camino.", 1.8)
	var siete: D.Baliza = _baliza(SITIO_SIETE.x + 260.0, SITIO_SIETE.y + 190.0)
	siete.wz = 150.0
	siete.en_rumbo = false
	siete.sitio = SITIO_SIETE
	siete.on_golpe = func() -> void: say_once("siete", "ANILLO", "A golpes se alejará. El gancho puede llevarla a su sitio.", 3.0)
	targets.append(siete)
	if is_instance_valid(_hitos):
		_hitos.cerrar(1.6)
	cine.play([
		["cam", 1150.0, 400.0, 0.78, 5.0],
		["wait", 2.0],
		["line", "HAL", "Sector 2814. Todo en su sitio. Casi todo."],
		["cam_free"],
	], func() -> void:
		hud.hint("crucero")
		goal_n("Sigue las balizas", func() -> int: return c.idx, paso.size(), _patrulla_baliza.bind(siete)))


func _baliza(x: float, a: float) -> D.Baliza:
	var b := D.Baliza.new()
	b.level = self
	b.wx = x
	b.wz = 60.0
	b.alt = a
	world.add_child(b)
	_decor.append(b)
	return b


func _patrulla_baliza(siete: D.Baliza) -> void:
	hud.hint("baliza")
	goal("Devuelve la baliza siete a su sitio", func() -> bool: return is_instance_valid(siete) and siete.en_rumbo, func() -> void:
		say("ANILLO", "Baliza siete en posición. Once mil kilómetros de desvío corregidos.", 3.0)
		goal("Pasa por la estación comercial", func() -> bool: return hal.wx > 5750.0, _patrulla_estacion))


func _patrulla_estacion() -> void:
	cine.play([
		["cam", 6150.0, 420.0, 0.72, 1.6],
		["line", "ESTACIÓN", "Estación Tesal a Linterna Verde. La baliza siete vuelve a salir en el mapa. Se agradece."],
		["line", "HAL", "Para eso estoy. ¿Queda café?"],
		["line", "ESTACIÓN", "Cerrado por inventario. Como la última vez."],
		["line", "SALAAK", "Alerta cerrada. Preséntate en Oa, Jordan: los Guardianes reúnen a los veteranos."],
		["line", "HAL", "¿He hecho algo?"],
		["line", "SALAAK", "No consta nada. Por eso pregunto."],
	], func() -> void: leave("fly", "Oa", _llegar_a_oa.bind(0)))


func _tk_patrulla(_d: float) -> void:
	_sin_suelo()


## Vuelve a Oa volando, a la plataforma: `acto` 0 antes de la reunión, 1 tras el rescate.
func _llegar_a_oa(acto: int) -> void:
	_acto = acto
	_entrada = ""
	_start_phase("oa_plataforma")


# ---------------------------------------------------------------- Oa recorrible

## Monta lo común de una zona: puertas, expedientes, posición de Hal y objetivo.
func _zona(id: String, cielo: String, largo: float) -> void:
	stage(cielo, largo, 440.0, 150.0)
	_zona_act = id
	var i: int = ANILLO.find(id)
	var izq: String = ANILLO[posmod(i - 1, ANILLO.size())]
	var der: String = ANILLO[(i + 1) % ANILLO.size()]
	_puertas[izq] = Hub.puerta(self, izq, 230.0, ZONA[izq], izq)
	_puertas[der] = Hub.puerta(self, der, largo - 230.0, ZONA[der], der)
	if _entrada == "der":
		place_hal(largo - 440.0, 150.0)
		hal.facing = -1
		cam.position.x = hal.wx - 200.0
	for e: Dictionary in Expedientes.de_zona(id):
		if not Expedientes.tiene(String(e["id"])):
			add_poi("exp_" + String(e["id"]), float(EXPEDIENTE_X[e["id"]]), 60.0, "Guardar expediente").set_meta("look", "glow")
	_objetivo()


## Plano general la primera vez que se pisa una zona.
func _presenta(x: float, y: float, zoom: float) -> void:
	if _talked.has("vista_" + _zona_act) or _entrada == "lado":
		return
	_talked["vista_" + _zona_act] = true
	cine.play([["cam", x, y, zoom, 1.5], ["wait", 1.9], ["cam_free"]])


func _hecha(k: String) -> bool:
	return (Game.progress.get("cap5_side", []) as Array).has(k)


## Personaje del reparto con su conversación (`poi` = false: solo está) y, si la tiene, su
## historia opcional al lado.
func _personaje(k: String, x: float, z: float, mira: int = -1, habla: bool = true) -> Node2D:
	var n: Node2D = npc(k, x, z, mira)
	if habla:
		var id: String = "%s_%d" % [k, _acto]
		if _talked.has(id):
			id += "b"
		talk_poi(id, x - 60.0, clampf(z + 40.0, 0.0, 240.0), "Hablar con " + String(Reparto.cast(QUIEN[k])["name"]), _dialogo(id))
		interactables[-1].set_meta("npc", n)
		interactables[-1].draw_shadow = false
	if SIDES.has(k):
		var p := add_poi("side_" + k, x + 170.0, clampf(z + 70.0, 0.0, 240.0), ("Repetir · " if _hecha(k) else "Historia · ") + String(SIDE_NOMBRE[k]))
		p.set_meta("look", "none" if _hecha(k) else "glow")
	if _entrada == "lado" and _lado == k:
		place_hal(x - 220.0, 150.0)
	return n


func on_interact(id: String, p: Prop) -> void:
	if id.begins_with("talk_") and p.has_meta("npc"):
		var n: Variant = p.get_meta("npc")
		if is_instance_valid(n):
			n.call("stop_walk")
			n.set("facing", 1 if hal.wx > n.wx else -1)
			hal.facing = 1 if n.wx > hal.wx else -1
	super.on_interact(id, p)


func _hub_check() -> void:
	super._hub_check()
	if _zona_act != "" and phase.begins_with("oa_"):
		_objetivo()


## Texto del objetivo y puerta que lleva a él por el camino más corto.
func _objetivo() -> void:
	var metas: Array = []
	if _acto > 0:
		hud.objective = "Informa a Salaak"
		metas = ["plataforma"]
	else:
		for k: String in AVISOS:
			if not _talked.has(k):
				metas.append(AVISOS[k])
		if metas.is_empty():
			hud.objective = "Acude a la Cámara de los Guardianes"
			metas = ["camara"]
		else:
			hud.objective = "Avisa a Kilowog, Ch'p y Tomar-Re (%d/%d)" % [AVISOS.size() - metas.size(), AVISOS.size()]
	var por: String = ""
	if not metas.has(_zona_act):
		var aqui: int = ANILLO.find(_zona_act)
		var mejor: int = ANILLO.size()
		for m: String in metas:
			var dif: int = posmod(ANILLO.find(m) - aqui, ANILLO.size())
			var pasos: int = mini(dif, ANILLO.size() - dif)
			if pasos < mejor:
				mejor = pasos
				por = ANILLO[posmod(aqui + (1 if dif == pasos else -1), ANILLO.size())]
	for k: String in _puertas:
		if is_instance_valid(_puertas[k]):
			_puertas[k].guia = k == por


func on_poi(id: String, p: Prop) -> void:
	if id.begins_with("zona_"):
		_entrada = "der" if p.wx < bounds.y * 0.5 else "izq"
		_ir(id.trim_prefix("zona_"))
	elif id.begins_with("exp_"):
		_guarda_expediente(id.trim_prefix("exp_"), p)
	elif id.begins_with("side_"):
		_lado = id.trim_prefix("side_")
		_fundido(_start_phase.bind(id), SIDE_NOMBRE[_lado])
	elif id == "audiencia":
		_audiencia()
	elif id == "aviso":
		_start_phase("aviso")


func _ir(zona: String) -> void:
	_fundido(_start_phase.bind("oa_" + zona), ZONA[zona])


func _guarda_expediente(id: String, p: Prop) -> void:
	if not Expedientes.recoger(id):
		return
	pois_found += 1
	add_score("explore", 250)
	burst("ring", p.wx, p.wz, 40.0, Color(0.5, 1.0, 0.7), 1.0)
	Sfx.play("ring", -4.0, 0.0, 0.9)
	say("ANILLO", "«%s», en el Archivo. Expedientes: %d de %d." % [Expedientes.ficha(id)["titulo"], Expedientes.recogidos(), Expedientes.LISTA.size()], 3.4)
	p.queue_free()


func _extra(x: float, z: float, mira: int, piel: String, sombra: String, cresta: bool = false) -> Node2D:
	return npc("alien", x, z, mira, {"skin": Color(piel), "skin_dk": Color(sombra), "crest": cresta})


# ---- Plataforma de patrullaje

func _monta_plataforma() -> void:
	_zona("plataforma", "dusk" if _acto > 0 else "oa", 3400.0)
	oa_decor(2000.0)
	decor(D.Pista.new(), 0.0, -56)
	decor(D.Anillos.new(), 0.0, -48)
	Hub.despegue(self, _extra(1150.0, 40.0, 1, "#8fa0d8", "#4c5a8a", true), 13.0, 5.0)
	Hub.despegue(self, _extra(2650.0, 40.0, -1, "#c8b87a", "#7a6a3a"), 17.0, 11.0)
	var c := _extra(1980.0, 30.0, 1, "#7ac8a0", "#3a7a5a")
	var d := _extra(2130.0, 50.0, -1, "#d08a8a", "#7a4040", true)
	Hub.charla(self, [c, d], [[0, "¿Sector 1600? Eso son nueve días de vuelo."], [1, "Ocho, si no paras a comer."], [0, "¿Y tú no paras?"], [1, "Yo como volando."]] if _acto == 0
		else [[0, "¿Has oído lo de la Aurora?"], [1, "Treinta y ocho. Los sacó a todos."], [0, "¿Cómo se sujeta una nave a una piedra?"], [1, "Pregúntale a Ch'p. Dice que es idea suya."]])
	_salaak = _personaje("salaak", 1560.0, 90.0, -1, _acto == 0)


func _ph_oa_plataforma() -> void:
	_monta_plataforma()
	if _acto > 0:
		add_poi("aviso", 1500.0, 130.0, "Informar a Salaak").set_meta("look", "none")
	var gn := _personaje("gnort", 2860.0, 100.0)
	if _acto == 0:
		Hub.paseo(self, gn, [[2760.0, 2.5, -1], [2900.0, 3.0, 1]], 110.0)
	if _entrada != "":
		return
	# llegada volando
	place_hal(1200.0, 150.0, 640.0)
	_talked["vista_plataforma"] = true
	var pasos: Array = [
		["cam", 1500.0, 420.0, 0.8, 4.0],
		["call", land_hal.bind(1.5)],
		["wait", 1.7],
		["cam", 1400.0, 560.0, 1.05, 1.6]]
	if _acto == 0:
		pasos.append_array([
			["line", "SALAAK", "Cuarenta segundos de retraso."],
			["line", "HAL", "Había una baliza fuera de sitio."],
			["line", "SALAAK", "Lo sé. Ya lo he descontado. Siguen siendo doce."],
			["line", "SALAAK", "Kilowog, Ch'p y Tomar-Re no contestan a la convocatoria. Avísalos tú: te pilla de camino."],
			["line", "HAL", "¿Por qué no contestan?"],
			["line", "SALAAK", "Porque trabajan, Jordan. Es una costumbre muy extendida aquí."],
		])
	else:
		pasos.append_array([
			["line", "G'NORT", "¡Hal! ¡Dicen que has rescatado una nave entera!"],
			["line", "HAL", "Casi entera. La popa sigue por allí."],
		])
	pasos.append(["cam_free"])
	cine.play(pasos, func() -> void:
		hud.hint("walk")
		_objetivo())


# ---- Cámara de los Guardianes

func _ph_oa_camara() -> void:
	_zona("camara", "night", 2000.0)
	var ch: Node2D = C2.Chamber.new()
	decor(ch, 0.0, -60)
	ch.position = Vector2.ZERO
	guardians_row(660.0, 5, 300.0)
	_sinestro = _personaje("sinestro", 1130.0, 90.0, 1)
	var kt := _personaje("katma", 1290.0, 110.0)
	if _acto == 0 and talked_count(AVISOS.keys()) >= AVISOS.size():
		npc("kilowog", 640.0, 50.0, 1)
		npc("chp", 760.0, 100.0, 1)
		npc("tomar_re", 1520.0, 30.0, -1)
		add_poi("audiencia", 900.0, 200.0, "Comenzar la reunión").set_meta("look", "glow")
	elif _acto == 0:
		Hub.charla(self, [_sinestro, kt], [[1, "¿Vas a proponerlo hoy?"], [0, "Si Jordan llega a tiempo."], [1, "Entonces, mañana."], [0, "Le he visto llegar a tiempo. Dos veces."]], 520.0)
	_presenta(1000.0, 380.0, 0.78)


## La reunión: partes de servicio, un reconocimiento y una propuesta de Sinestro.
func _audiencia() -> void:
	hud.objective = ""
	cine.play([
		["cam", 1000.0, 490.0, 0.8, 1.2],
		["walk", 960.0],
		["line", "ANCIANO", "Un ciclo entero sin perder un solo mundo en los sectores del borde. El mérito es vuestro."],
		["line", "KILOWOG", "¿Puedo decírselo así a los reclutas?"],
		["line", "PRAGMATICO", "Preferiríamos que no. Jordan: una baliza desplazada en tu sector."],
		["line", "HAL", "Recolocada. Me gustaría saber qué la movió."],
		["line", "TOMAR-RE", "Ese campo de asteroides se desplaza cada pocos años. Abin también tenía que corregirlo."],
		["line", "MEDIADOR", "Que se revisen las demás cuando haya ocasión. ¿Algo más?"],
		["cam", 1120.0, 540.0, 1.0, 1.4],
		["line", "SINESTRO", "Una propuesta. La próxima promoción del borde necesita instructor de vuelo. Propongo a Jordan."],
		["line", "HAL", "¿A quién?"],
		["line", "CH'P", "¡A ti! ¡Di que sí antes de que lo piensen!"],
		["line", "ANCIANO", "Lo estudiaremos con buena disposición. Podéis volver a vuestras tareas."],
	], func() -> void: _fundido(_start_phase.bind("sinestro"), "Terraza de la Ciudadela"))


# ---- Archivo del Cuerpo

func _ph_oa_archivo() -> void:
	_zona("archivo", "inside", 3400.0)
	var lib := C3.Library.new()
	lib.length = 3400.0
	decor(lib, 0.0, -70)
	_personaje("tomar_re", 1620.0, 90.0, 1)
	var m := C3.MemoryHolo.new()
	m.kind = "sectores" if _acto == 0 else "legado"
	m.position = wpos(2020.0, 60.0, 0.0)
	m.z_index = 55
	world.add_child(m)
	_decor.append(m)
	var a := _extra(1180.0, 40.0, 1, "#8fa0d8", "#4c5a8a", true)
	Hub.paseo(self, a, [[1180.0, 5.0, 1], [700.0, 4.0, -1]], 100.0)
	var b := _extra(2560.0, 60.0, 1, "#c8b87a", "#7a6a3a")
	var c := _extra(2700.0, 50.0, -1, "#b08ad0", "#5a407a")
	Hub.charla(self, [b, c], [[0, "¿Dónde se archivan las misiones sin incidentes?"], [1, "En esa sala."], [0, "Está vacía."], [1, "Exacto."]])
	_presenta(1700.0, 330.0, 0.74)


# ---- Laboratorios

func _ph_oa_laboratorios() -> void:
	_zona("laboratorios", "inside", 3000.0)
	var lab := D.Laboratorio.new()
	lab.length = 3000.0
	decor(lab, 0.0, -70)
	_personaje("chp", 1500.0, 90.0, 1)
	var a := _extra(820.0, 40.0, -1, "#7ac8a0", "#3a7a5a")
	var b := _extra(980.0, 60.0, -1, "#8fa0d8", "#4c5a8a", true)
	Hub.charla(self, [a, b], [[0, "La muestra cuatro vuelve a cantar."], [1, "Las muestras no cantan."], [0, "Escucha."], [1, "...Es pegadiza."]])
	var c := _extra(2100.0, 50.0, 1, "#d08a8a", "#7a4040")
	Hub.paseo(self, c, [[2100.0, 4.0, 1], [2340.0, 5.0, 1]], 90.0)
	_presenta(1500.0, 360.0, 0.78)


# ---- Centro de entrenamiento

func _ph_oa_entreno() -> void:
	_zona("entreno", "inside", 3200.0)
	var sala := D.SalaEntreno.new()
	sala.length = 3200.0
	decor(sala, 0.0, -70)
	_personaje("kilowog", 1240.0, 80.0, 1)
	var a := _extra(1640.0, 40.0, 1, "#8fa0d8", "#4c5a8a", true)
	var b := _extra(1760.0, 210.0, 1, "#d08a8a", "#7a4040")
	Hub.practica(self, a, 2120.0, 190.0, 2.4)
	Hub.practica(self, b, 2200.0, 330.0, 3.1)
	Hub.charla(self, [a, b], [[0, "¿Cuántas llevas?"], [1, "Doce. ¿Tú?"], [0, "Doce... si cuentas la columna."], [1, "Kilowog no cuenta la columna."]])
	_personaje("arisia", 2460.0, 100.0)
	_presenta(1500.0, 360.0, 0.76)


## Conversaciones. `<personaje>_<acto>` la primera vez; con «b», las siguientes.
func _dialogo(id: String) -> Array:
	match id:
		"salaak_0":
			return [["line", "SALAAK", "He recibido tu informe del mes pasado."], ["line", "HAL", "¿Y?"],
				["line", "SALAAK", "Está escrito a mano. Con un dibujo."], ["line", "HAL", "El dibujo explica la maniobra."],
				["line", "SALAAK", "...La explica. Eso es lo que me molesta."]]
		"salaak_0b":
			return [["line", "SALAAK", "Kilowog, Ch'p, Tomar-Re. En el orden que prefieras."]]
		"kilowog_0":
			return [["line", "KILOWOG", "¡Más arriba ese codo, novato! ...Jordan. Dime que vienes a sudar."],
				["line", "HAL", "A avisarte. Los Guardianes nos esperan."],
				["line", "KILOWOG", "¿Ya? Se me va la mañana con estos poozers."], ["line", "HAL", "¿Qué tal son?"],
				["line", "KILOWOG", "Verdes. Como tú, que vomitaste en el tercer aro."], ["line", "HAL", "Fue en el cuarto."]]
		"kilowog_0b":
			return [["line", "KILOWOG", "Voy para allá. En cuanto este acierte una."]]
		"kilowog_1":
			return [["line", "KILOWOG", "Treinta y ocho fuera y la nave de una pieza. Se lo he puesto de ejemplo a los nuevos."],
				["line", "HAL", "¿De lo que hay que hacer?"], ["line", "KILOWOG", "De lo que hay que hacer. No te acostumbres."]]
		"kilowog_1b":
			return [["line", "KILOWOG", "Hay sitio en la fila, si te aburres."]]
		"arisia_0":
			return [["line", "ARISIA", "Hola, vecino. ¿Todo bien en el 2814?"], ["line", "HAL", "Tranquilo. ¿Y el 2815?"],
				["line", "ARISIA", "Tan tranquilo que he venido a repetir el circuito once veces."], ["line", "HAL", "¿Once?"],
				["line", "ARISIA", "Diez salieron bien."]]
		"arisia_0b":
			return [["line", "ARISIA", "Doce. Ya puedo irme a comer."]]
		"arisia_1":
			return [["line", "ARISIA", "He visto la grabación. Amarraste una nave a tres rocas."], ["line", "HAL", "No había otra cosa a mano."],
				["line", "ARISIA", "Por eso la he visto cuatro veces."]]
		"arisia_1b":
			return [["line", "ARISIA", "Cinco."]]
		"chp_0":
			return [["line", "CH'P", "¡Quieto! ¡No pises ahí!"], ["line", "HAL", "¿Qué hay ahí?"],
				["line", "CH'P", "Una trampa de luz del tamaño de un grano de arena."], ["line", "HAL", "¿Y para qué sirve?"],
				["line", "CH'P", "Para saber quién no mira dónde pisa."], ["line", "HAL", "Te esperan los Guardianes, genio."],
				["line", "CH'P", "¡Sabía que me zumbaban las orejas por algo!"]]
		"chp_0b":
			return [["line", "CH'P", "¡Ya voy, ya voy! Apago esto... Eso no era el interruptor."]]
		"chp_1":
			return [["line", "CH'P", "¡Tres puntos de apoyo! ¡Eso lo publiqué yo!"], ["line", "HAL", "¿En un estudio?"],
				["line", "CH'P", "En una servilleta. Pero circuló muchísimo."]]
		"chp_1b":
			return [["line", "CH'P", "Si encuentras la servilleta, es mía."]]
		"tomar_re_0":
			return [["line", "TOMAR-RE", "Hal. Precisamente estaba leyendo sobre ti."], ["line", "HAL", "¿Algo bueno?"],
				["line", "TOMAR-RE", "El informe de la estación K-7. Sinestro usa la palabra «aceptable»."], ["line", "HAL", "¿Tanto?"],
				["line", "TOMAR-RE", "Dos veces."], ["line", "HAL", "Pues hoy estamos convocados los dos."],
				["line", "TOMAR-RE", "Voy enseguida. Cuando tengas un rato, hay una estantería que me gustaría enseñarte."]]
		"tomar_re_0b":
			return [["line", "TOMAR-RE", "Dejo esto en su sitio y voy. Un archivo desordenado es solo un montón."]]
		"tomar_re_1":
			return [["line", "TOMAR-RE", "Abin perdió dos días buscando una nave en ese mismo campo."], ["line", "HAL", "¿La encontró?"],
				["line", "TOMAR-RE", "Siempre las encontraba. Le habría gustado ver cómo lo has hecho tú."]]
		"tomar_re_1b":
			return [["line", "TOMAR-RE", "Tu rescate ya tiene estante. Al lado de los suyos."]]
		"katma_0":
			return [["line", "KATMA TUI", "Hal Jordan. Hoy vienes sin chamuscar."], ["line", "HAL", "El día es joven."],
				["line", "KATMA TUI", "Eso dijo Sinestro. Apostó a que aguantabas hasta mediodía."], ["line", "HAL", "¿Y tú?"],
				["line", "KATMA TUI", "Yo no apuesto contra un compañero. Dije que hasta la tarde."]]
		"katma_0b":
			return [["line", "KATMA TUI", "Sigues entero. Voy ganando."]]
		"katma_1":
			return [["line", "KATMA TUI", "Buen trabajo ahí fuera."], ["line", "HAL", "Una junta gastada. Nada épico."],
				["line", "KATMA TUI", "Hay treinta y ocho personas cenando en su casa. Quédate con eso."]]
		"katma_1b":
			return [["line", "KATMA TUI", "Descansa, Hal. Mañana seguirá habiendo sector."]]
		"sinestro_0":
			return [["line", "SINESTRO", "Llegas antes de la hora. ¿Estás enfermo?"], ["line", "HAL", "Salaak me ha hecho mensajero."],
				["line", "SINESTRO", "No empezaremos sin ellos. Ni sin ti."]]
		"sinestro_0b":
			return [["line", "SINESTRO", "Después de esto, la terraza. Traigo los discos."]]
		"sinestro_1":
			return [["line", "SINESTRO", "He leído el informe de la Aurora. No le cambiaría nada."], ["line", "HAL", "¿Nada?"],
				["line", "SINESTRO", "Una coma."], ["line", "HAL", "Lo voy a enmarcar."]]
		"sinestro_1b":
			return [["line", "SINESTRO", "Ve a dormir, Hal. Es un consejo de amigo, que son los que no sigues."]]
		"gnort_0":
			return [["line", "G'NORT", "¡Hal! ¿Sabes dónde está la plataforma nueve?"], ["line", "HAL", "Solo hay una plataforma, G'nort."],
				["line", "G'NORT", "¡Ah! Entonces voy bien de tiempo."]]
		"gnort_0b":
			return [["line", "G'NORT", "El mapa está bien. Lo que pasa es que lo tenía del revés."]]
		"gnort_1":
			return [["line", "G'NORT", "Hoy también he ayudado. Una nave de grano, sin luces. La acompañé hasta el puerto."],
				["line", "HAL", "¿Tú solo?"], ["line", "G'NORT", "Me perdí a la vuelta. A la ida, no."], ["line", "HAL", "La ida es la que contaba."]]
		"gnort_1b":
			return [["line", "G'NORT", "La capitana me dio un saco de grano. No sé qué hacer con él."]]
	return []


# ---------------------------------------------------------------- la terraza

func _ph_sinestro() -> void:
	stage("dusk", 3000, 1020.0, 150.0)
	oa_decor(1900.0, true)
	decor(D.Barandilla.new(), 0.0, -53)
	_sinestro = npc("sinestro", 1300.0, 110.0, -1)
	_discos_idos = 0
	_discos_dados = 0
	_disco_t = 0.8
	cine.play([
		["cam", 1180.0, 560.0, 1.05, 3.0],
		["line", "SINESTRO", "¿Cuántas reuniones llevamos, Jordan?"],
		["line", "HAL", "Dejé de contar en la cuarenta."],
		["line", "SINESTRO", "Cincuenta y tres. Y después de cada una, seis discos."],
		["line", "HAL", "¿Qué nos jugamos hoy?"],
		["line", "SINESTRO", "Tu orgullo. Lo de siempre."],
		["cam_free"],
	], func() -> void:
		_discos_en_juego = true
		goal("Alcanza los discos", _discos_fin, _terraza_charla))


func _discos_fin() -> bool:
	hud.objective = "Alcanza los discos (%d/%d)" % [_discos_dados, DISCOS]
	return _discos_idos >= DISCOS


func _tk_sinestro(delta: float) -> void:
	if not _discos_en_juego or cine.active or not is_instance_valid(_sinestro):
		return
	_disco_t -= delta
	if _disco_t > 0.0:
		return
	_discos_en_juego = false      # el siguiente sale cuando este acabe
	var lado: float = 1.0 if _discos_idos % 2 == 0 else -1.0
	_sinestro.set("facing", int(lado))
	npc_act(_sinestro, "cast", 0.6)
	var d := D.Disco.new()
	d.level = self
	d.wx = _sinestro.wx + lado * 60.0
	d.wz = _sinestro.wz
	d.alt = 150.0
	d.vel = Vector2(lado * (250.0 + 38.0 * _discos_idos), 440.0 + 24.0 * float(_discos_idos % 3))
	d.on_fin = _disco_acaba
	world.add_child(d)
	_decor.append(d)
	targets.append(d)
	Sfx.play("whoosh", -8.0, 0.05, 1.3)


func _disco_acaba(acertado: bool) -> void:
	_discos_idos += 1
	if acertado:
		_discos_dados += 1
		add_score("combat", 120)
	_disco_t = 0.7
	_discos_en_juego = _discos_idos < DISCOS


func _terraza_charla() -> void:
	_discos_en_juego = false
	var nota: String = "%d. Persigues el disco. Espéralo donde va a estar." % _discos_dados
	if _discos_dados >= DISCOS:
		nota = "Seis. Vas a obligarme a lanzarlos en serio."
	elif _discos_dados >= 4:
		nota = "%d. Ya no miras el disco: miras adónde va." % _discos_dados
	cine.play([
		["call", land_hal.bind(0.7)],
		["cam", (hal.wx + _sinestro.wx) * 0.5, 560.0, 1.05, 1.4],
		["line", "SINESTRO", nota],
		["line", "HAL", "¿Por qué yo? Lo de los reclutas."],
		["line", "SINESTRO", "Porque yo les enseñaría a no fallar. Tú les enseñarás a levantarse después."],
		["line", "HAL", "Eso lo aprendí de ti."],
		["line", "SINESTRO", "No. Eso lo traías puesto. Yo solo te enseñé a apuntar."],
		["line", "HAL", "...Gracias. Por lo de dentro. Y por las cincuenta y tres veces."],
		["line", "SINESTRO", "A mí también me vienen bien. No se lo digas a Kilowog."],
		["line", "SALAAK", "Jordan. Señal de socorro en tu sector: nave civil, campo de asteroides de Tesal."],
		["line", "SINESTRO", "¿Quieres compañía?"],
		["line", "HAL", "Es mi sector. Guárdame los discos."],
		["line", "SINESTRO", "Ve. Ya me lo contarás."],
	], func() -> void: leave("fly", "Sector 2814 · Campo de Tesal", next_phase))


# ---------------------------------------------------------------- el rescate de la Aurora

## 1. Localizar la nave: la señal rebota en los asteroides y el anillo la va afinando.
func _ph_localizar() -> void:
	stage("space", 7200, 500.0, 150.0)
	_en_vuelo(340.0)
	_asteroides(7200.0, 1.5)
	_nave = Rescate.nave(self, 6350.0, 150.0, 340.0)
	for r: Array in [["maleta", 2350.0, 540.0], ["timon", 4250.0, 170.0]]:
		var resto := D.Resto.new()
		resto.level = self
		resto.kind = String(r[0])
		resto.wx = float(r[1])
		resto.wz = 130.0
		resto.alt = float(r[2])
		world.add_child(resto)
		_decor.append(resto)
	var s: Rescate.Senal = Rescate.senal(self, [[2350.0, 540.0], [4250.0, 170.0], [6350.0, 340.0, 760.0]])
	s.on_eco = _eco
	cine.play([
		["line", "ANILLO", "Señal de socorro dispersa por los asteroides. Varios ecos."],
		["line", "HAL", "Pues los seguimos de uno en uno."],
	], func() -> void:
		hud.hint("crucero")
		goal("Localiza la nave: sigue la señal", func() -> bool: return bool(s.fuentes[2]["found"]), _nave_hallada))


func _tk_localizar(_d: float) -> void:
	_sin_suelo()


func _eco(i: int) -> void:
	if i > 1:
		return
	# al reintentar la fase no se cuenta dos veces
	if not _talked.has("eco_%d" % i):
		_talked["eco_%d" % i] = true
		pois_found += 1
		add_score("explore", 250)
	if i == 0:
		say("ANILLO", "Contenedor de equipaje de la Aurora. Se desprendió hace dos horas.", 3.2)
	else:
		say("ANILLO", "Parte del timón. Congelada y partida.", 2.6)
		say("HAL", "Van sin gobierno.", 1.8)


func _nave_hallada() -> void:
	cine.play([
		["cam", 6250.0, 440.0, 0.86, 1.8],
		["line", "ANILLO", "Nave de pasaje Aurora. Treinta y ocho personas a bordo. Todas con vida."],
		["line", "CAPITANA", "¡Aquí la Aurora! ¡No tengo timón y vamos de cabeza a las rocas!"],
		["line", "HAL", "La veo, capitana. Que se agarren todos a algo."],
	], func() -> void: _fundido(next_phase))


## 2. Que los fragmentos no la destruyan.
func _ph_fragmentos() -> void:
	stage("space", 3200, 1050.0, 150.0)
	_en_vuelo(340.0)
	_asteroides(3200.0, 1.3)
	_nave = Rescate.nave(self, 1600.0, 150.0, 350.0)
	_nave.barra = true
	_nave.max_hp = 100.0 * [1.5, 1.25, 1.0, 0.9, 0.8][clampi(Game.diff(), 0, 4)]
	_nave.hp = _nave.max_hp
	_nave.on_lost = func() -> void:
		say("ANILLO", "La Aurora no ha resistido.", 2.0)
		on_hal_dead()
	var ll: Rescate.Lluvia = Rescate.lluvia(self, _nave, [
		[0.5, 1, 540, false], [4.0, 1, 250, false], [7.5, -1, 430, false], [10.0, 1, 380, true], [14.5, -1, 240, false],
		[16.0, -1, 540, false], [20.0, 1, 300, true], [22.0, -1, 420, false], [26.0, 1, 580, false], [27.5, 1, 220, false],
		[31.0, -1, 380, true], [34.0, 1, 430, false], [36.5, -1, 280, false], [39.0, 1, 360, true]])
	say("ANILLO", "Fragmentos en rumbo de colisión. Los grandes ceden antes al gancho o al escudo.", 3.6)
	hud.hint("gancho")
	goal_n("Protege la nave de los fragmentos", func() -> int: return ll.resueltos, ll.total(), func() -> void:
		add_score("objectives", 100 * maxi(0, ll.total() - ll.impactos * 2))
		cine.play([
			["cam", 1600.0, 430.0, 0.9, 1.8],
			["line", "CAPITANA", "¡El casco aguanta! Pero seguimos girando, no puedo abrir las compuertas."],
			["line", "HAL", "Entonces, primero la paramos."],
		], func() -> void: _fundido(next_phase)))


func _tk_fragmentos(_d: float) -> void:
	_sin_suelo()


## 3. El sistema de estabilización: tres amarres de luz a tres asteroides.
func _ph_estabilizar() -> void:
	stage("space", 3200, 1050.0, 150.0)
	_en_vuelo(340.0)
	_asteroides(3200.0, 1.0)
	_nave = Rescate.nave(self, 1600.0, 150.0, 410.0)
	var amarres := [[960.0, 150.0, 480.0, [Entorno.GANCHO]], [1600.0, 150.0, 20.0, [Entorno.ESCUDO]], [2240.0, 150.0, 480.0, [Entorno.CANON]]]
	for i in amarres.size():
		var ap := D.Apoyo.new()
		ap.level = self
		ap.wx = float(amarres[i][0])
		ap.wz = float(amarres[i][1])
		ap.alt = float(amarres[i][2])
		ap.semilla = 5 + i * 3
		world.add_child(ap)
		_decor.append(ap)
	var pz: Entorno.Puzle = Entorno.puzle(self, amarres)
	Rescate.armazon(self, _nave, pz)
	pz.on_node = func(_n: Entorno.Nodo) -> void:
		# el nodo se marca encendido justo después de este aviso: se cuenta desde el nivel
		shake(5.0)
	cine.play([
		["cam", 1600.0, 420.0, 0.74, 2.0],
		["line", "ANILLO", "Tres asteroides estables alrededor. Cada amarre pide una construcción."],
		["cam_free"],
	], func() -> void:
		goal_n("Estabiliza la nave", func() -> int: return _amarres(pz), 3, _nave_quieta))


## Amarres encendidos; de paso ajusta cuánto gira aún la nave.
func _amarres(pz: Entorno.Puzle) -> int:
	var n: int = pz.lit_count()
	if is_instance_valid(_nave):
		_nave.giro_meta = 1.0 - n / 3.0
	return n


func _tk_estabilizar(_d: float) -> void:
	_sin_suelo()


func _nave_quieta() -> void:
	if is_instance_valid(_nave):
		_nave.giro_meta = 0.0
	cine.play([
		["cam", 1600.0, 420.0, 0.74, 1.6],
		["wait", 1.4],
		["line", "CAPITANA", "Nos hemos parado. ¡Nos hemos parado!"],
		["line", "HAL", "Voy a entrar. Que nadie se mueva de su sitio."],
	], func() -> void: _fundido(next_phase, "A bordo de la Aurora"))


## 4. Sacar a los pasajeros.
func _ph_pasajeros() -> void:
	stage("inside", 3300, 640.0, 150.0)
	var cab := D.Cabina.new()
	cab.length = 3300.0
	cab.giro = 0.12
	decor(cab, 0.0, -70)
	decor(D.Exclusa.new(), 330.0, -58)
	safe_x = 480.0
	safe_left = true
	add_civ(1080.0, 150.0, true, false, Color("#a8b8d0"))
	add_civ(1520.0, 90.0, true, false, Color("#c9a48a"))
	var br: Construcciones.Brecha = Construcciones.brecha(self, 2000.0, 2330.0, 3)
	for c: Civ in br.people:
		c.holo = false
		c.rig.modulate = Color.WHITE
	for i in civs.size():
		(civs[i].rig as LanternRig).dress(i)
	cine.play([
		["line", "CAPITANA", "Treinta y tres ya están en tu cápsula. Faltan cinco: la cabina de popa se ha partido."],
		["line", "HAL", "Salga con los demás, capitana. Yo traigo a los cinco."],
	], func() -> void:
		goal_n("Rescata a los pasajeros", func() -> int: return 5 - civs_left(), 5, _pasajeros_fin))


func _tk_pasajeros(_d: float) -> void:
	if hal.wx > 1700.0 and not _talked.has("puente"):
		_talked["puente"] = true
		hud.hint("bridge")
		say("PASAJERA", "¡Aquí! ¡El suelo se ha abierto!", 2.4)


func _pasajeros_fin() -> void:
	cine.play([
		["line", "PASAJERA", "¿Eres de los de verdad? ¿De los del anillo?"],
		["line", "HAL", "De los de verdad. Cuidado con el escalón."],
		["line", "ANILLO", "Treinta y ocho ocupantes en la cápsula. La nave está vacía."],
		["line", "HAL", "Antes de irnos quiero saber por qué ha pasado esto."],
	], func() -> void: _fundido(next_phase, "Sala de máquinas"))


## 5. La causa: un desgaste y una carta sin actualizar. Nadie a quien detener.
func _ph_causa() -> void:
	stage("inside", 3000, 420.0, 150.0)
	var cab := D.Cabina.new()
	cab.length = 3000.0
	cab.maquinas = true
	cab.giro = 0.1
	decor(cab, 0.0, -70)
	var r: Investigacion.Rastreo = Investigacion.pista(self, [[900.0, 120.0, "Refrigerante"], [1450.0, 80.0, "Registro de rumbo"],
		[2000.0, 170.0, "Carta de navegación"], [2560.0, 110.0, "Casco de popa"]])
	var hallazgo := {
		"Refrigerante": "Junta fatigada. Perdió presión durante horas, por debajo del umbral de aviso.",
		"Registro de rumbo": "Rumbo correcto según la carta de a bordo. La capitana no cometió ningún error.",
		"Carta de navegación": "La carta sitúa la baliza siete a once mil kilómetros de su posición real.",
		"Casco de popa": "Impacto a baja velocidad. El timón, helado por la fuga, no llegó a responder.",
	}
	r.on_found = func(t: Investigacion.Rastro) -> void: say("ANILLO", String(hallazgo.get(t.label, "")), 3.8)
	say("ANILLO", "Quédate quieto un momento: el anillo revelará los rastros.", 3.0)
	goal_n("Averigua qué ha pasado", func() -> int: return r.found, r.total(), _tras_la_radio.bind(_causa_fin))


## Deja terminar la frase en curso antes de la escena (una cinemática corta la radio).
func _tras_la_radio(escena: Callable) -> void:
	goal(hud.objective, func() -> bool: return hud.radio_libre(), escena)


func _causa_fin() -> void:
	cine.play([
		["line", "HAL", "La baliza siete. La que he recolocado esta mañana."],
		["line", "ANILLO", "La Aurora zarpó seis horas antes con la carta anterior."],
		["line", "HAL", "Una junta gastada y un mapa viejo. No hay nadie a quien detener."],
		["line", "SALAAK", "¿Causa del accidente, Jordan?"],
		["line", "HAL", "Desgaste y mala suerte. Quiero revisar las otras once balizas esta semana."],
		["line", "SALAAK", "Eso son once informes."],
		["line", "HAL", "Los hago yo."],
		["line", "SALAAK", "...Tomo nota de la fecha."],
	], func() -> void: _fundido(_llegar_a_oa.bind(1), "Oa · Horas después"))


# ---------------------------------------------------------------- cierre: rumbo a Korugar

func _ph_aviso() -> void:
	# desde la plataforma se sigue en la misma escena, sin corte
	if _zona_act != "plataforma" or not is_instance_valid(_salaak):
		_acto = 1
		_entrada = "izq"
		_monta_plataforma()
		place_hal(1330.0, 150.0)
	for p: Prop in interactables.duplicate():
		p.queue_free()
	interactables.clear()
	hud.objective = ""
	_salaak.set("facing", 1 if hal.wx > _salaak.wx else -1)
	hal.facing = 1 if _salaak.wx > hal.wx else -1
	cine.play([
		["cam", (hal.wx + _salaak.wx) * 0.5, 560.0, 1.05, 1.6],
		["line", "SALAAK", "Informe recibido. Legible. Sin dibujos."],
		["line", "HAL", "Estaba cansado."],
		["line", "SALAAK", "Hay otra cosa. Una anomalía administrativa en el sector de Korugar: sus registros de energía no cuadran con los nuestros."],
		["line", "HAL", "¿Lo sabe Sinestro?"],
		["line", "SALAAK", "Está al tanto. No ha pedido prioridad. Será un desfase entre archivos."],
		["line", "HAL", "¿Y por qué no va él?"],
		["line", "SALAAK", "El procedimiento pide a alguien de fuera del sector. Y tú estás aquí de pie."],
		["line", "HAL", "Korugar. Cinco años oyendo hablar de ese sitio y nunca lo he visto."],
		["line", "SALAAK", "Entonces aprovecha el viaje. Y trae los registros por duplicado."],
	], func() -> void: leave("fly", "", next_phase))


func _ph_destino() -> void:
	stage("korugar_space", 4000, 780.0, 150.0)
	set_bg_visible(BG_PLANET, false)
	decor(D.Trazos.new(), 0.0, -61)
	var k := D.Mundo.new()
	k.radio = 400.0
	decor(k, 1980.0, -62)
	k.position.y = FLOOR_Y - 330.0
	_pose_viaje()
	cine.play([
		["call", _pose_viaje],
		["cam", 1120.0, 440.0, 1.0, 6.0],
		["wait", 1.6],
		["line", "SINESTRO", "Salaak dice que vas a conocer mi casa."],
		["line", "HAL", "Papeleo. Dos días, si no me pierdo."],
		["line", "SINESTRO", "Korugar no es la Tierra, Hal. Observa, escucha y comprende antes de actuar."],
		["line", "HAL", "¿Otra lección?"],
		["line", "SINESTRO", "Un consejo. Las lecciones ya te las sabes."],
		["line", "HAL", "Guárdame los discos."],
		["call", _se_aleja],
		["cam", 1560.0, 400.0, 0.62, 0.45],
		["wait", 3.6],
		["call", _a_negro],
		["wait", 2.4],
	], _end_chapter)


func _pose_viaje() -> void:
	hal.state = "cutscene"
	hal.alt = 330.0
	hal.facing = 1
	hal.rot_escena = 1.25
	hal.rig.set_pose(Hal.POSES["fly"], 12.0)


func _tk_destino(delta: float) -> void:
	if hal.state == "cutscene" and _hal_tw == null:
		hal.wx += 16.0 * delta
		hal.alt = 330.0 + sin(phase_t * 1.3) * 10.0


## Hal se pierde hacia Korugar mientras la cámara se queda atrás.
func _se_aleja() -> void:
	_kill_hal_tween()
	_hal_tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_hal_tw.tween_property(hal, "wx", 1900.0, 4.6)
	_hal_tw.tween_property(hal, "alt", 470.0, 4.6)
	_hal_tw.tween_property(hal.rig, "scale", Vector2(0.06, 0.06), 4.6).set_ease(Tween.EASE_OUT)


func _a_negro() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 39      # por debajo de la cartela de cierre
	add_child(cl)
	var r := ColorRect.new()
	r.color = Color(0, 0, 0, 0)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(r)
	create_tween().tween_property(r, "color:a", 1.0, 2.0)


# ---------------------------------------------------------------- historias opcionales

func _side_done(k: String) -> void:
	if not _hecha(k):
		var hechas: Array = (Game.progress.get("cap5_side", []) as Array).duplicate()
		hechas.append(k)
		Game.progress["cap5_side"] = hechas
		Game.save_game()
	add_score("objectives", 400)
	_entrada = "lado"
	_lado = k
	_fundido(_start_phase.bind("oa_" + String(SIDE_ZONA[k])), ZONA[SIDE_ZONA[k]])


## Suma puntos de exploración de una historia una sola vez, aunque se repita.
func _suma_exploracion(clave: String, n: int) -> void:
	if not _talked.has("suma_" + clave):
		_talked["suma_" + clave] = true
		pois_total += n


## Kilowog · proteger a los reclutas en una simulación.
func _ph_side_kilowog() -> void:
	stage("inside", 3000, 760.0, 150.0)
	var sala := D.SalaEntreno.new()
	sala.length = 3000.0
	decor(sala, 0.0, -70)
	var kw: Node2D = npc("kilowog", 400.0, 40.0, 1)
	add_ward(560.0, 200.0, 0.0, "recruits", 100.0)
	ally_fight(kw, 3.0, 10.0)
	cine.play([
		["line", "KILOWOG", "Cinco años dándote órdenes. Hoy las das tú."],
		["line", "HAL", "¿A ellos?"],
		["line", "KILOWOG", "Son nuevos y es de mentira. Pero ellos no lo saben. Que no les toque ni un rayo."],
	], func() -> void:
		spawn_wave([["infantry", 2000, 60], ["infantry", 2200, 200], ["drone", 1800, 150, 340]])
		goal("Protege a los reclutas · 1/2", func() -> bool: return enemies_alive() == 0, _side_kilowog_2))


func _side_kilowog_2() -> void:
	spawn_wave([["infantry", 2100, 80], ["heavy", 2400, 140], ["drone", 1900, 90, 320], ["infantry", 60, 120]])
	goal("Protege a los reclutas · 2/2", func() -> bool: return enemies_alive() == 0, func() -> void:
		cine.play([
			["line", "HAL", "¿Nunca has pensado en dejarlo? Volver a patrullar."],
			["line", "KILOWOG", "Cada vez que uno sale por esa puerta. Y luego vuelve a contarme cómo le ha ido."],
			["line", "HAL", "Yo volví."],
			["line", "KILOWOG", "Tú no te callas desde entonces. Venga, otra ronda, poozer."],
		], _side_done.bind("kilowog")))


## Tomar-Re · tres recuerdos de Abin Sur en el Archivo.
func _ph_side_tomar_re() -> void:
	stage("inside", 3400, 420.0, 150.0)
	var lib := C3.Library.new()
	lib.length = 3400.0
	decor(lib, 0.0, -70)
	companion(npc("tomar_re", 640.0, 80.0, 1), 190.0)
	_suma_exploracion("tomar_re", 3)
	var r: Investigacion.Rastreo = Investigacion.pista(self, [[1150.0, 110.0, "La primera patrulla"], [1950.0, 80.0, "La frontera"], [2750.0, 130.0, "El último registro"]])
	var recuerdos := {
		"La primera patrulla": ["raise", "Nuestros sectores se tocan. Discutió conmigo la frontera durante un año. Tenía razón él."],
		"La frontera": ["idle", "Aquí acababa de perder una ciudad. Volvió al día siguiente a ayudar a reconstruirla. Y al otro."],
		"El último registro": ["cast", "Lo grabó camino de tu mundo. Dice que le gustaría verlo con calma, algún día."],
	}
	r.on_found = func(t: Investigacion.Rastro) -> void:
		var d: Array = recuerdos[t.label]
		var h := D.Recuerdo.new()
		h.pose = Hal.POSES[d[0]]
		decor(h, t.wx + 150.0, 40)
		h.position.y = FLOOR_Y + 40.0
		say("TOMAR-RE", String(d[1]), 5.0)
	cine.play([
		["line", "TOMAR-RE", "Esta es la estantería. Los registros de Abin. Tres los guardé yo aparte."],
		["line", "HAL", "Solo hablé con él unos minutos."],
		["line", "TOMAR-RE", "Entonces ven. Te presento al resto."],
	], func() -> void:
		goal_n("Encuentra los recuerdos de Abin Sur", func() -> int: return r.found, 3, _tras_la_radio.bind(_side_tomar_fin)))


func _side_tomar_fin() -> void:
	cine.play([
		["line", "HAL", "A veces me pregunto si se equivocó conmigo. Si el anillo buscaba a otro."],
		["line", "TOMAR-RE", "Abin discutía por todo, Hal. Con el anillo también. Si no hubiera estado de acuerdo, seguirían discutiendo."],
	], _side_done.bind("tomar_re"))


## Arisia · su circuito, en vuelo guiado.
func _ph_side_arisia() -> void:
	stage("space", 3000, 400.0, 150.0)
	_asteroides(16000.0, 0.7)
	lead_flight(npc_fly("arisia", 800.0, 150.0, 400.0, 1))
	var ev: Array = [[0.4, func() -> void: say("ARISIA", "Lo he trazado yo. Los instructores dicen que es imposible a esta velocidad.", 3.2)],
		[9.5, func() -> void: say("ARISIA", "Cuando dije mi apellido me aprobaron el examen. Pedí que me suspendieran y lo repetí.", 4.0)],
		[21.0, _side_arisia_fin]]
	for i in 9:
		ev.append([1.6 + i * 2.0, spawn_ring.bind(270.0 + float((i * 113) % 280))])
	for i in 5:
		ev.append([4.4 + i * 3.2, spawn_mine.bind(290.0 + float((i * 71) % 230))])
	begin_guided(22000.0, ev, 400.0)
	hud.objective = "Sigue a Arisia"
	hud.hint("guided")


func _side_arisia_fin() -> void:
	if phase != "side_arisia" or not hal.guided:
		return
	end_guided()
	cine.play([
		["line", "HAL", "Imposible no es. Desagradable, bastante."],
		["line", "ARISIA", "Es la primera vez que alguien lo termina detrás de mí."],
		["line", "HAL", "Pues que lo pongan en el temario. Con tu nombre. El de pila."],
		["line", "ARISIA", "...Eso sí lo acepto."],
	], _side_done.bind("arisia"))


## Ch'p · el orden de un circuito de luz que nadie consigue cerrar.
func _ph_side_chp() -> void:
	stage("inside", 2800, 420.0, 150.0)
	var lab := D.Laboratorio.new()
	lab.length = 2800.0
	decor(lab, 0.0, -70)
	npc("chp", 640.0, 70.0, 1)
	var pz: Entorno.Puzle = Entorno.puzle(self, [[1900.0, 150.0, 0.0, [Entorno.ESPADA]], [1000.0, 90.0, 0.0, [Entorno.PUNO]],
		[2300.0, 90.0, 0.0, [Entorno.CANON]], [1450.0, 150.0, 0.0, [Entorno.GANCHO]]], "orden")
	pz.on_reset = func() -> void: say("CH'P", "¡Ese no! Mira los puntos de la base: uno, dos, tres... ¡Los pinté yo!", 3.4)
	cine.play([
		["line", "CH'P", "Llevan un mes intentando cerrar este circuito a base de potencia."],
		["line", "HAL", "¿Y tú qué harías?"],
		["line", "CH'P", "Empezar por el tercero. Nadie empieza por el tercero."],
	], func() -> void:
		goal_n("Enciende los emisores en orden", func() -> int: return pz.lit_count(), 4, func() -> void:
			cine.play([
				["line", "CH'P", "¡Funciona! ¡Con un puño, una espada y un gancho! ¡Van a llorar!"],
				["line", "HAL", "¿Cómo se te ocurrió?"],
				["line", "CH'P", "Mido treinta centímetros, Hal. Llevo toda la vida buscando otra manera de abrir las puertas."],
			], _side_done.bind("chp"))))


## Katma Tui · realinear el repetidor que une Oa con su casa.
func _ph_side_katma() -> void:
	stage("night", 4600, 420.0, 150.0)
	oa_decor(2600.0)
	var kt: Node2D = npc("katma", 700.0, 80.0, 1)
	var c: Vuelo.Circuito = Vuelo.circuito(self, [[1200.0, 150.0, 260.0, "aro"], [1800.0, 150.0, 260.0, "bajo"], [2400.0, 150.0, 420.0, "aro"],
		[3000.0, 150.0, 300.0, "alto"], [3600.0, 150.0, 200.0, "aro"], [4150.0, 150.0, 480.0, "aro"]], 24.0)
	c.on_fail = func() -> void: say("KATMA TUI", "Se ha perdido la señal. Otra vez, desde el principio.", 2.6)
	cine.play([
		["line", "KATMA TUI", "El repetidor de Korugar está desalineado y hoy es el cumpleaños de mi hermana."],
		["line", "HAL", "¿Cuánto tiempo tienes?"],
		["line", "KATMA TUI", "Lo que tardes en llevar la señal de aro en aro antes de que se apague."],
	], func() -> void:
		goal_n("Lleva la señal hasta el repetidor", func() -> int: return c.idx, 6, func() -> void:
			_fundido(_side_katma_fin.bind(kt))))


func _side_katma_fin(kt: Node2D) -> void:
	place_hal(1030.0, 150.0)
	hal.facing = -1
	if is_instance_valid(kt):
		kt.set("facing", 1)
	cine.play([
		["cam", 870.0, 560.0, 1.05, 12.0],
		["wait", 0.8],
		["line", "KATMA TUI", "Ha contestado. Dice que canto igual de mal que siempre."],
		["line", "HAL", "¿Cómo es Korugar?"],
		["line", "KATMA TUI", "Complicado. Cada korugariano te contaría uno distinto."],
		["line", "HAL", "¿Y el tuyo?"],
		["line", "KATMA TUI", "Una calle en cuesta, una panadería y mucho ruido. Lo echo de menos los días como hoy."],
	], _side_done.bind("katma"))


## Salaak · una incidencia con el procedimiento en la mano.
func _ph_side_salaak() -> void:
	stage("inside", 3200, 440.0, 150.0)
	var st: Node2D = StationInterior.new()
	st.set("length", 3200.0)
	decor(st, 0.0, -70)
	safe_x = 420.0
	safe_left = true
	for d: Array in [[1500.0, 180.0], [2500.0, 90.0]]:
		add_civ(float(d[0]), float(d[1]), true)
	var nucleo: Construcciones.Contencion = Construcciones.contencion(self, 2000.0, 130.0, 4.0, 22.0)
	nucleo.on_blast = func(_c: Construcciones.Contencion) -> void: say("SALAAK", "El núcleo se ha reiniciado. Consta como «susto». Sigue.", 3.0)
	cine.play([
		["line", "SALAAK", "Almacén 40. Un núcleo inestable y dos técnicos encerrados. El protocolo tiene diecinueve pasos."],
		["line", "HAL", "¿Y cuál es el primero?"],
		["line", "SALAAK", "Envolver el núcleo con el escudo. Los otros dieciocho los relleno yo mientras."],
	], func() -> void:
		hud.hint("shield")
		goal("Contén el núcleo con el ESCUDO", func() -> bool: return is_instance_valid(nucleo) and nucleo.done, func() -> void:
			goal_n("Saca a los técnicos", func() -> int: return 2 - civs_left(), 2, func() -> void:
				cine.play([
					["line", "HAL", "¿Cuántas de estas llevas hoy?"],
					["line", "SALAAK", "Ciento doce. Esta es la única en la que alguien me lo ha preguntado."],
				], _side_done.bind("salaak")))))


## G'nort · se equivoca de desvío y acierta en lo importante.
func _ph_side_gnort() -> void:
	stage("hull", 3200, 620.0, 150.0)
	var gn: Node2D = npc("gnort", 420.0, 100.0, 1)
	companion(gn, 200.0)
	ally_fight(gn, 2.2, 10.0)
	cine.play([
		["line", "HAL", "G'nort, esto no es el puesto de observación."],
		["line", "G'NORT", "El mapa decía «a la izquierda en el pecio». ¡Y hay un pecio!"],
		["line", "HAL", "Hay un pecio lleno de chatarreros. Quédate cerca."],
	], func() -> void:
		spawn_real([["infantry", 2000, 80], ["drone", 1900, 160, 340], ["infantry", 2300, 200]], RAIDERS)
		goal("Ahuyenta a los chatarreros · 1/2", func() -> bool: return enemies_alive() == 0, _side_gnort_2))


func _side_gnort_2() -> void:
	spawn_real([["heavy", 2500, 100], ["infantry", 2700, 200], ["drone", 200, 120, 320]], RAIDERS)
	say("G'NORT", "¡Detrás de ti! ¡Ese es mío!", 2.2)
	goal("Ahuyenta a los chatarreros · 2/2", func() -> bool: return enemies_alive() == 0, func() -> void:
		cine.play([
			["line", "HAL", "El de atrás me tenía a tiro. No lo vi."],
			["line", "G'NORT", "Yo sí. Cuando voy el último, es lo único que miro."],
			["line", "HAL", "Pues sigue yendo el último, G'nort."],
		], _side_done.bind("gnort")))


# ---------------------------------------------------------------- pruebas

## Además de lo de la base: `acto1` abre Oa tras el rescate, `reunion` empieza la audiencia y `side_<id>` abre una historia.
## En Oa, «avanza» recorre las zonas y cierra los avisos por el camino.
func debug_phase(p: String) -> void:
	if p in ["acto1", "reunion"] or p.begins_with("side_") or p in phases():
		# al saltar, una escena puede encadenar otra: se cierran todas antes de cambiar de fase
		for i in 4:
			if cine.active:
				cine.skip()
	if p in ["acto1", "reunion"] or p.begins_with("side_"):
		if p == "acto1":
			_llegar_a_oa(1)
		elif p == "reunion":
			for k: String in AVISOS:
				_talked[k] = true
			_talked["vista_camara"] = true
			_start_phase("oa_camara")
			_audiencia()
		else:
			_start_phase(p)
		return
	if p == "avanza" and _zona_act != "" and phase.begins_with("oa_"):
		if cine.active:
			cine.skip()
		if not _blacking:
			_avanza_hub()
		return
	super.debug_phase(p)


func _avanza_hub() -> void:
	if _acto > 0:
		if _zona_act == "plataforma":
			_start_phase("aviso")
		else:
			_entrada = "der"
			_ir("plataforma")
		return
	for k: String in AVISOS:
		if AVISOS[k] == _zona_act:
			_talked[k] = true
	if _zona_act == "camara" and talked_count(AVISOS.keys()) >= AVISOS.size():
		_audiencia()
	else:
		_entrada = "der"
		_ir(ANILLO[posmod(ANILLO.find(_zona_act) - 1, ANILLO.size())])
