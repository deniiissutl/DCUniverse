extends ChapterBase
## CAPÍTULO 3 · BIENVENIDO A OA (2007, Oa). Ver docs/CAPITULOS_03_08.md.
##
## Canon: Sinestro sigue siendo un mentor admirable y exigente (sin señales de
## traición). Tomar-Re, Ch'p y Arisia no aparecen todavía.
## Mecánicas nuevas: rescate con soportes, multitarea de construcciones,
## gestión de energía y la prueba conjunta en seis objetivos.
##
## I   jornada (alojamientos y vida de Oa) → historia (el Gran Archivo)
## II  rescate (Kilowog, tres secciones) → sinestro (tres ejercicios)
## III sectores (centro de coordinación) → bateria (energía) → guardianes
## IV  conjunta (estación dañada) → companeros (el trío)
## V   visita (último recorrido) → final
##
## Entrenamientos (cada sección pide una forma distinta de usar el anillo):
##   Kilowog  sostener (soportes) · puente (PLATAFORMA sobre el abismo) ·
##            contención (ESCUDO mantenido junto a un núcleo inestable)
##   Sinestro multitarea (tres anclajes) · desvío (ESCUDO o CAÑÓN contra sus
##            orbes) · anclaje (GANCHO para traer restos antes de la grieta)
## Kilowog supervisa volando (`watch_over`): sigue a Hal desde el aire, le
## mira y comenta lo que hace.

var anchors: Array = []
var guide: Node2D = null
var _tour: Array = []
var _tour_i: int = -1
var _tries: int = 0
var _hold_t: float = 0.0
var _sub: int = 0
var drill: String = ""            # ejercicio en curso del entrenamiento
var _watchers: Array = []         # Supervision.Vigia activas
var _holo: Node2D = null          # recuerdo proyectado en la parada actual
# puente
var _gap := Vector2(-1, -1)
var _brecha: Construcciones.Brecha = null
var _crossed: int:
	get:
		return _brecha.crossed if is_instance_valid(_brecha) else 0
# contención
var core: Node2D = null
# desvío
var pod: Node2D = null
var _orbs: Array = []
var _stopped: int = 0
var _orb_t: float = 0.0
var _sn: Node2D = null
# anclaje
var shards: Array = []
var _anchored: int = 0
var _drifted: int = 0
var _shard_t: float = 0.0


func phases() -> Array:
	return ["jornada", "historia", "rescate", "sinestro", "sectores", "bateria", "guardianes", "conjunta", "companeros", "visita", "final"]


func chapter_num() -> int:
	return 3


func chapter_title() -> String:
	return "BIENVENIDO A OA"


func files_seen() -> Array:
	return ["kilowog", "sinestro", "guardianes"]


func clear_stage() -> void:
	super.clear_stage()
	for a in anchors + shards + _orbs:
		if is_instance_valid(a):
			a.queue_free()
	anchors.clear()
	shards.clear()
	_orbs.clear()
	for v in _watchers:
		if is_instance_valid(v):
			v.queue_free()
	_watchers.clear()
	for n in [core, pod, _brecha]:
		if is_instance_valid(n):
			n.queue_free()
	core = null
	pod = null
	_brecha = null
	_holo = null
	_sn = null
	_gap = Vector2(-1, -1)
	drill = ""


# ---------------------------------------------------------------- I. un universo por descubrir

func _ph_jornada() -> void:
	stage("oa", 4200, 400.0, 170.0)
	oa_decor(2400.0, false, 3900.0)
	var lodge: Node2D = C2.Lodge.new()
	decor(lodge, 260.0, -55)
	npc("alien", 1500.0, 60.0, 1, {"skin": Color("#d07a3a"), "skin_dk": Color("#7a4020"), "crest": true})
	npc("alien", 1700.0, 70.0, -1, {"skin": Color("#7fb6a0"), "skin_dk": Color("#3f6a58"), "masked": false})
	npc_fly("alien", 2300.0, 90.0, 260.0, 1)
	npc("alien", 3000.0, 200.0, -1, {"skin": Color("#9a8fc8"), "skin_dk": Color("#564c86")})
	look_poi("entreno", 1600.0, 140.0, "Observar el entrenamiento", [["line", "HAL", "Dos especies que ni respiran el mismo aire... entrenando juntas como si nada."]])
	look_poi("tecnicos", 2350.0, 200.0, "Observar a los técnicos", [["line", "ANILLO", "Personal técnico del Cuerpo: mantenimiento de la red de comunicación entre sectores."]])
	look_poi("coordinacion", 3050.0, 120.0, "Escuchar a los Linternas", [["line", "LINTERNA", "Sector 1416 pide apoyo. El 909 lo cubre hasta el relevo."], ["line", "HAL", "Como una torre de control... pero con galaxias."]])
	cine.play([
		["cam", 600.0, 470.0, 0.95, 1.2],
		["call", chapter_card],
		["wait", 2.4],
		["line", "ANILLO", "Buenos días, Hal Jordan. Agenda: visita al Gran Archivo, prueba con Kilowog, sesión con Sinestro."],
		["line", "HAL", "¿Sin café? Esto sí es otro planeta."],
		["cam_free"],
	], func() -> void:
		hud.hint("walk")
		goal_n("Observa la vida de Oa", talked_count.bind(["entreno", "tecnicos", "coordinacion"]), 3, func() -> void:
			cine.play([
				["line", "HAL", "No es un ejército. Es... una red. Civilizaciones enteras conectadas por un anillo."],
			], leave.bind("walk", "OA · EL GRAN ARCHIVO"))))


## El Gran Archivo de Oa: una biblioteca monumental de cristales de memoria.
## La archivera camina de sala en sala y en cada parada el archivo proyecta un
## recuerdo (holograma) mientras habla. Por el camino hay cristales que Hal
## puede consultar por su cuenta (cuentan para Exploración).
func _ph_historia() -> void:
	stage("inside", 6000, 420.0, 150.0)
	var lib := Library.new()
	lib.length = 6000.0
	decor(lib, 0.0, -70)
	guide = npc("alien", 760.0, 120.0, -1, {"skin": Color("#8fa0d8"), "skin_dk": Color("#4c5a8a"), "crest": true})
	# lectores del archivo: unos consultan de pie, otro flota entre las galerías
	npc("alien", 1900.0, 40.0, 1, {"skin": Color("#c8b87a"), "skin_dk": Color("#7a6a3a")})
	npc_fly("alien", 3200.0, 20.0, 330.0, -1)
	npc("alien", 4550.0, 210.0, -1, {"skin": Color("#c8a0b0"), "skin_dk": Color("#7a4a5a"), "masked": false})
	_tour = [
		[1300.0, "Vestíbulo de la memoria", "fundadores", [
			["line", "LINTERNA", "Bienvenido al Gran Archivo. Cada cristal guarda un recuerdo del Cuerpo: misiones, juramentos... y errores."],
			["line", "HAL", "¿Errores también?"],
			["line", "LINTERNA", "Sobre todo errores. Son los que más enseñan. Los Guardianes fundaron esto para no olvidar ninguno."]]],
		[2100.0, "Los primeros centinelas", "centinelas", [
			["line", "LINTERNA", "Antes del Cuerpo, los Guardianes confiaron el orden a centinelas mecánicos. Obedecían sin dudar..."],
			["line", "LINTERNA", "...y por eso fallaron. Una máquina no tiene voluntad. Desde entonces, el anillo elige a alguien que sí la tenga."],
			["line", "HAL", "O sea, que el plan B fuimos nosotros."]]],
		[2900.0, "Forja de anillos", "forja", [
			["line", "LINTERNA", "El registro de la forja. Ningún anillo se fabrica para nadie: el anillo elige."],
			["line", "HAL", "Eso me lo sé. Me eligió en mitad del desierto."]]],
		[3700.0, "Batería Central", "bateria", [
			["line", "LINTERNA", "La Batería Central. Todo anillo se carga en ella. Si te quedas sin voluntad, vuelves a ella."],
			["line", "HAL", "Así que hay que enchufarse de vez en cuando."]]],
		[4500.0, "Mapa de sectores", "sectores", [
			["line", "LINTERNA", "3600 sectores, dos Linternas cada uno. Si tu sector arde, los vecinos acuden. Esa luz que parpadea es el tuyo: 2814."],
			["line", "LINTERNA", "Toda alerta sigue la cadena: Linterna, sector vecino, Oa, Guardianes. Siempre."],
			["line", "HAL", "Cooperación, comunicación y confianza. Me lo apunto."]]],
		[5250.0, "Muro del legado", "legado", [
			["line", "LINTERNA", "Aquí está cada Linterna que cayó de servicio. Su nombre se graba en luz y no se apaga."],
			["line", "LINTERNA", "El último en añadirse fue Abin Sur. Hace muy pocos días."],
			["line", "HAL", "Le conocí. Poco... pero lo suficiente."],
			["line", "LINTERNA", "Entonces ya formas parte de su memoria. Kilowog te espera en el simulador. Suerte, humano."]]],
	]
	_tour_i = -1
	# cristales que se pueden consultar por libre
	_crystal("juramento", 1700.0, 200.0, "Consultar el cristal del juramento", [
		["line", "ANILLO", "Registro: el juramento cambia según quien lo pronuncia. La promesa de fondo es siempre la misma."],
		["line", "HAL", "En el día más brillante, en la noche más oscura... Ya. Me suena."]])
	_crystal("sinestro", 3300.0, 60.0, "Consultar el registro de Sinestro", [
		["line", "ANILLO", "Registro: Sinestro, Sector 1417. Miles de misiones. Ningún civil perdido bajo su protección en décadas."],
		["line", "HAL", "Y yo que pensaba que solo era serio."]])
	_crystal("kilowog", 4100.0, 220.0, "Consultar el registro de Kilowog", [
		["line", "ANILLO", "Registro: Kilowog, de Bolovax Vik. Instructor jefe. Ha formado a más Linternas que nadie en la historia del Cuerpo."],
		["line", "HAL", "Y a todos les ha llamado «poozer», seguro."]])
	talk_poi("guia", 720.0, 140.0, "Hablar con la archivera", [
		["line", "LINTERNA", "Primera visita, ¿humano? Soy la archivera de este pabellón. Te enseño lo básico. Sin discursos, prometido."],
		["line", "LINTERNA", "Puedes consultar los cristales que brillan. Pero no te separes mucho: este sitio es más grande de lo que parece."],
	])
	cine.play([
		["cam", 1100.0, 420.0, 0.78, 1.4],
		["wait", 1.2],
		["line", "HAL", "Vaya... Esto no es un archivo. Es una catedral."],
		["cam_free"],
	], func() -> void:
		goal("Habla con la archivera", func() -> bool: return _talked.has("guia"), _tour_next))


func _crystal(id: String, x: float, z: float, label: String, steps: Array) -> void:
	var pre: Array = [["call", _show_memory.bind(x + 120.0, z, "registro", 0.75)]]
	look_poi(id, x, z, label, pre + steps + [["call", _hide_memory]])


func _tour_next() -> void:
	_hide_memory()
	_tour_i += 1
	if _tour_i >= _tour.size():
		leave("walk", "SIMULADOR DE RESCATE")
		return
	var stop: Array = _tour[_tour_i]
	var x: float = float(stop[0])
	guide.call("walk_to", x, 260.0, -1)
	goal("Sigue a la archivera · %s (%d/%d)" % [String(stop[1]), _tour_i + 1, _tour.size()], _tour_arrived.bind(x), func() -> void:
		npc_act(guide, "point", 2.4)
		guide.set("facing", 1)
		_show_memory(x + 260.0, 40.0, String(stop[2]))
		cine.play(stop[3] as Array, _tour_next, false))


func _tour_arrived(x: float) -> bool:
	return absf(guide.wx - x) < 12.0 and absf(hal.wx - guide.wx) < 360.0


## Recuerdo proyectado sobre un pedestal del archivo.
func _show_memory(x: float, z: float, kind: String, size: float = 1.0) -> void:
	_hide_memory()
	var m := MemoryHolo.new()
	m.kind = kind
	m.size = size
	m.position = wpos(x, z, 0.0)
	m.z_index = clampi(int(z) - 5, -100, 4000)
	world.add_child(m)
	_decor.append(m)
	_holo = m
	Sfx.play("construct", -10.0, 0.05, 1.5)


func _hide_memory() -> void:
	if is_instance_valid(_holo):
		_holo.call("fade_out")
	_holo = null


# ---------------------------------------------------------------- supervisión desde el aire

## Pose de supervisión en vuelo: brazos cruzados, piernas sueltas.
## `n` despega y vigila a Hal desde el aire (módulo `Supervision`).
func watch_over(n: Node2D, dist: float = 320.0, height: float = 300.0) -> void:
	if not is_instance_valid(n):
		return
	var v: Variant = _vigia(n)
	if v != null:
		v.dist = dist
		v.height = height
		return
	_watchers.append(Supervision.vigilar(self, n, dist, height))


func _vigia(n: Variant) -> Variant:
	for v in _watchers:
		if is_instance_valid(v) and v.npc == n:
			return v
	return null


## Comentario del supervisor (una vez por `key`), señalando a Hal.
func _remark(n: Variant, key: String, who: String, text: String) -> void:
	var v: Variant = _vigia(n)
	if v != null:
		v.remark(key, who, text)


## Deja de vigilar y aterriza donde esté.
func _land(n: Variant) -> void:
	var v: Variant = _vigia(n)
	if v != null:
		_watchers.erase(v)
		v.land()


func _kw() -> Variant:
	for n in _npcs:
		if is_instance_valid(n) and n.get("rig") is LanternRig and (n.get("rig") as LanternRig).look == "kilowog":
			return n
	return null


# ---------------------------------------------------------------- II. una familia de Linterna

## Simulador de rescate de Kilowog, en tres secciones que piden cosas distintas:
## sostener y evacuar · tender un puente · contener un núcleo inestable.
func _ph_rescate() -> void:
	_rescate_sostener()


func _sim_station(length: float) -> Node2D:
	stage("inside", length, 300.0, 150.0)
	var st: Node2D = StationInterior.new()
	st.set("length", length)
	st.set("dark", 0.35)
	decor(st, 0.0, -70)
	return npc("kilowog", 160.0, 40.0, 1)


## Sección 1: soportes y evacuación (estructura herida, objetivos simulados).
func _rescate_sostener() -> void:
	var kw: Node2D = _sim_station(3600.0)
	drill = "sostener"
	safe_x = 360.0
	safe_left = true
	cine.play([
		["cam", 900.0, 470.0, 0.9, 1.2],
		["line", "KILOWOG", "Simulación de rescate. Tres secciones, tres problemas distintos. Gente simulada, pero no te lo tomes a broma."],
		["line", "KILOWOG", "Primera: sostén lo que se cae, libera a los atrapados y tráelos aquí. Yo miro desde arriba."],
		["line", "HAL", "Un Linterna se mide por cuántos saca de ahí. Entendido."],
		["call", watch_over.bind(kw, 340.0, 320.0)],
		["cam_free"],
	], func() -> void:
		add_strut(1300.0, 120.0, 26.0)
		add_strut(2500.0, 80.0, 34.0)
		add_civ(1420.0, 160.0, true, true)
		add_civ(2620.0, 100.0, true, true)
		add_civ(3100.0, 200.0, false, true)
		goal_n("Kilowog 1/3 · Sostén la estructura y evacua", func() -> int: return 3 - civs_left(), 3, func() -> void:
			var ok: bool = struts_fallen() == 0
			cine.play([
				["line", "KILOWOG", "¡Ja! Todos fuera." if ok else "Los sacaste... casi a todos. En la vida real eso pesa, poozer."],
				["line", "KILOWOG", "Siguiente sección. Y ahí no hay nada que sostener: hay un agujero."],
			], blackout.bind(_rescate_puente, "SIMULACIÓN · SECCIÓN 2"))))


## Sección 2: abismo entre dos orillas. Los atrapados no vuelan: Hal tiende un
## puente con PLATAFORMA y van cruzando de uno en uno mientras aguante.
func _rescate_puente() -> void:
	var kw: Node2D = _sim_station(3000.0)
	drill = "puente"
	_gap = Vector2(1500.0, 1720.0)
	pits = []
	_brecha = Construcciones.brecha(self, _gap.x, _gap.y, 3)
	kw.wx = 900.0
	cine.play([
		["cam", 1500.0, 470.0, 0.85, 1.2],
		["line", "KILOWOG", "Tres al otro lado del abismo. Ellos no vuelan, poozer. Y a cuestas no te los puedes llevar a todos."],
		["line", "KILOWOG", "Dales un camino. Una PLATAFORMA sobre el hueco, y que crucen mientras aguante."],
		["call", watch_over.bind(kw, 360.0, 340.0)],
		["cam_free"],
	], func() -> void:
		hud.hint("bridge")
		goal_n("Kilowog 2/3 · Tiende un puente con PLATAFORMA", func() -> int: return _crossed, 3, func() -> void:
			cine.play([
				["line", "KILOWOG", "¿Ves? No todo se arregla levantando cosas. A veces basta con unir dos orillas."],
				["line", "KILOWOG", "Última sección. Esta pica."],
			], blackout.bind(_rescate_nucleo, "SIMULACIÓN · SECCIÓN 3"))))


## Sección 3: núcleo de energía a punto de estallar. Golpearlo no sirve: hay
## que envolverlo con el ESCUDO mantenido hasta que se estabilice. Si estalla,
## la simulación lo reinicia.
func _rescate_nucleo() -> void:
	var kw: Node2D = _sim_station(2400.0)
	drill = "nucleo"
	core = Construcciones.contencion(self, 1500.0, 120.0)
	core.on_blast = on_core_blast
	kw.wx = 700.0
	cine.play([
		["cam", 1300.0, 470.0, 0.9, 1.2],
		["line", "KILOWOG", "Un núcleo de energía inestable. Si lo golpeas, revienta. Si huyes, revienta con todo el que haya cerca."],
		["line", "KILOWOG", "Envuélvelo. Ponte a su lado y mantén el ESCUDO hasta que se calme. Cuesta voluntad, así que aguanta."],
		["call", watch_over.bind(kw, 420.0, 360.0)],
		["cam_free"],
	], func() -> void:
		hud.hint("shield")
		goal("Kilowog 3/3 · Contén el núcleo con el ESCUDO", func() -> bool: return is_instance_valid(core) and bool(core.get("done")), _core_done))


func _core_done() -> void:
	drill = ""
	if is_instance_valid(core):
		core.set("done", true)
	add_score("constructs", 600)
	var kw: Variant = _kw()
	cine.play([
		["call", _land.bind(kw)],
		["wait", 0.9],
		["line", "KILOWOG", "¡Ja! Sostener, unir, contener. Tres problemas, tres respuestas. Eso es un Linterna."],
		["line", "KILOWOG", "Oye, Jordan. ¿Qué hacía un humano antes de esto? ¿Pilotar cosas que explotan?"],
		["line", "HAL", "Piloto de pruebas. Si no explotaba, es que no lo habíamos empujado lo bastante."],
		["line", "KILOWOG", "¡Ja! Eres un insensato. Me gustas. No se lo digas a nadie."],
	], leave.bind("pan", "OA · PLATAFORMA DE ENTRENAMIENTO"))


## Estallido del núcleo: daño alrededor y la contención vuelve a empezar.
func on_core_blast(_c: Node2D) -> void:
	lost += 1
	say("KILOWOG", "¡Bum! Reiniciando el núcleo. Esta vez no lo sueltes.", 2.6)


func _tk_rescate(delta: float) -> void:
	if cine.active:
		return
	var kw: Variant = _kw()
	match drill:
		"sostener":
			for s in struts:
				if is_instance_valid(s) and not s.braced and not s.fallen and s.left < s.life * 0.35:
					_remark(kw, "kw_col", "KILOWOG", "¡Jordan, la columna! ¡Mira arriba!")
			if struts_braced() > 0:
				_remark(kw, "kw_brace", "KILOWOG", "¡Eso es! Primero lo que se cae, luego lo que corre.")
			for c in civs:
				if is_instance_valid(c) and c.state == "follow":
					_remark(kw, "kw_follow", "KILOWOG", "Bien. No lo sueltes hasta la zona segura.")
		"puente":
			if is_instance_valid(_brecha) and _brecha.bridged():
				_remark(kw, "kw_bridge", "KILOWOG", "¡Ahí está el puente! ¡Que crucen, rápido!")
		"nucleo":
			if is_instance_valid(core) and float(core.get("k")) > 0.15:
				_remark(kw, "kw_core", "KILOWOG", "¡Aguanta el escudo! ¡No lo sueltes ahora!")


# ---------------------------------------------------------------- Sinestro: tres ejercicios

## Sesión con Sinestro: multitarea (el primer intento está pensado para salir
## mal), desvío de sus orbes y anclaje de restos antes de una grieta.
func _ph_sinestro() -> void:
	stage("oa", 2600, 1100.0, 150.0)
	oa_decor(1300.0)
	_sn = npc("sinestro", 300.0, 60.0, 1)
	_tries = 0
	drill = "multi"
	cine.play([
		["cam", 1100.0, 470.0, 0.9, 1.2],
		["line", "SINESTRO", "Hoy no vas a golpear nada, Jordan. Vas a sostener, desviar y retener. Tres ejercicios."],
		["line", "SINESTRO", "El primero: tres construcciones. Si una cae, fallas. Y habrá amenazas. Decide qué proteger y cuándo."],
		["cam_free"],
	], func() -> void:
		_multitask(1.6)
		goal("Sinestro 1/3 · Mantén las tres construcciones", func() -> bool: return false, _multi_done))


func _multitask(rate: float) -> void:
	_tries += 1
	_hold_t = 0.0
	for a in anchors:
		if is_instance_valid(a):
			a.queue_free()
	anchors.clear()
	for pr in interactables.duplicate():
		if is_instance_valid(pr) and String(pr.get_meta("id", "")) == "anchor":
			interactables.erase(pr)
			pr.queue_free()
	for x in [600.0, 1300.0, 2000.0]:
		var an := Anchor.new()
		an.level = self
		an.wx = x
		an.wz = 120.0
		an.rate = rate * randf_range(0.85, 1.15)
		world.add_child(an)
		anchors.append(an)
		_anchor_poi(an)
	hud.objective = "Sinestro 1/3 · Mantén las tres construcciones"


func _anchor_poi(an: Node2D) -> void:
	var p := add_poi("anchor", an.get("wx"), 150.0, "Reforzar la construcción")
	p.set_meta("look", "none")
	p.set_meta("anchor", an)


func on_poi(id: String, p: Prop) -> void:
	if id == "anchor":
		var an: Variant = p.get_meta("anchor")
		if is_instance_valid(an):
			if hal.will >= 10.0:
				hal.will -= 10.0
				an.set("charge", 1.0)
				burst("ring", an.get("wx"), 120.0, 160.0, Color(0.5, 1.0, 0.7), 0.8)
				Sfx.play("construct", -6.0)
			else:
				say("ANILLO", "Voluntad insuficiente.", 1.6)
			_anchor_poi(an)


const MULTI_SECS := 30.0


func _tk_sinestro(delta: float) -> void:
	if cine.active:
		return
	match drill:
		"multi":
			_tk_multi(delta)
		"desvio":
			_tk_desvio(delta)
		"anclaje":
			_tk_anclaje(delta)


func _tk_multi(delta: float) -> void:
	if anchors.is_empty():
		return
	_hold_t += delta
	var spawn_every: float = 7.0 if _tries == 1 else 9.0 - Game.diff() * 0.5
	if fmod(_hold_t, spawn_every) < delta and _hold_t > 2.0:
		spawn_wave([["drone", hal.wx + 900.0 * (1 if randf() < 0.5 else -1), randf_range(40, 220), 320.0]])
	var low: bool = false
	for a in anchors:
		if is_instance_valid(a) and float(a.get("charge")) <= 0.0:
			low = true
	if _tries == 1 and (_hold_t > 14.0 or low):
		clear_enemies()
		for a in anchors:
			a.set("rate", 0.0)
		cine.play([
			["line", "SINESTRO", "Alto."],
			["line", "SINESTRO", "Has corrido hacia cada fuego como si fuera el único. Así se pierden las tres cosas a la vez."],
			["line", "SINESTRO", "La voluntad sin disciplina es peligrosa, Jordan. Mira todo el campo. Elige. Después actúa."],
			["line", "HAL", "Vale. Otra vez."],
		], func() -> void: _multitask(1.0))
		return
	if _tries >= 2:
		hud.objective = "Sinestro 1/3 · Mantén las tres construcciones · %d s" % maxi(0, int(MULTI_SECS - _hold_t))
		if low:
			say("SINESTRO", "Una ha caído. Empieza de nuevo.", 2.0)
			clear_enemies()
			_multitask(1.0)
		elif _hold_t >= MULTI_SECS:
			_goal_check = Callable()
			_goal_done = Callable()
			_multi_done()


func _multi_done() -> void:
	drill = ""
	clear_enemies()
	add_score("constructs", 600)
	for a in anchors:
		if is_instance_valid(a):
			a.set("rate", 0.0)
	cine.play([
		["line", "SINESTRO", "Mejor. Has dejado de correr detrás de los problemas."],
		["line", "SINESTRO", "Segundo ejercicio. Yo ataco; tú proteges."],
	], blackout.bind(_desvio, "SINESTRO · EJERCICIO 2"))


## Ejercicio 2 · Desvío: Sinestro lanza orbes de práctica contra una cápsula.
## Dos maneras de pararlos: interponer el ESCUDO (rebota) o derribarlos con el
## CAÑÓN. A mitad del ejercicio cambia de lado y obliga a recolocarse.
const ORBS_NEEDED := 12


func _desvio() -> void:
	stage("oa", 2600, 1000.0, 150.0)
	oa_decor(1300.0)
	drill = "desvio"
	pod = Pod.new()
	pod.level = self
	pod.wx = 1300.0
	pod.wz = 140.0
	world.add_child(pod)
	_sn = npc_fly("sinestro", 1950.0, 60.0, 340.0, -1)
	_stopped = 0
	_orb_t = 2.0
	_orbs.clear()
	cine.play([
		["cam", 1500.0, 460.0, 0.85, 1.2],
		["line", "SINESTRO", "Esa cápsula es un transporte civil. Mis orbes son de práctica, pero la cápsula no lo sabe."],
		["line", "SINESTRO", "Interpón el ESCUDO y devuélvelos, o derríbalos con el CAÑÓN. Elige tú el método. Doce orbes."],
		["cam_free"],
	], func() -> void:
		hud.hint("shield")
		goal_n("Sinestro 2/3 · Protege la cápsula (ESCUDO o CAÑÓN)", func() -> int: return _stopped, ORBS_NEEDED, _desvio_done))


func _tk_desvio(delta: float) -> void:
	if not is_instance_valid(pod) or not is_instance_valid(_sn):
		return
	# a mitad del ejercicio Sinestro cruza al otro lado de la cápsula
	var want_x: float = 1950.0 if _stopped < ORBS_NEEDED / 2 else 650.0
	_sn.wx = move_toward(_sn.wx, want_x, 620.0 * delta)
	_sn.alt = lerpf(_sn.alt, 340.0 + sin(phase_t * 1.1) * 60.0, clampf(delta * 2.0, 0.0, 1.0))
	_sn.set("facing", 1 if pod.wx > _sn.wx else -1)
	var moving: bool = absf(_sn.wx - want_x) > 20.0
	if moving and _stopped >= ORBS_NEEDED / 2:
		say_once("sn_lado", "SINESTRO", "Ahora desde aquí. Un enemigo no te avisa de por dónde viene.", 2.8)
	_orb_t -= delta
	if _orb_t <= 0.0 and not moving:
		_orb_t = maxf(0.9, 1.9 - Game.diff() * 0.15 - _stopped * 0.03)
		_throw_orb()
	for o in _orbs.duplicate():
		if not is_instance_valid(o):
			# derribado con el cañón (o perdido sin tocar la cápsula)
			_orbs.erase(o)
			_stopped += 1
			continue
		var p: Projectile = o
		if p.team == 0:
			# devuelto con el escudo: ya no amenaza a la cápsula
			_orbs.erase(o)
			_stopped += 1
			_remark(_sn, "sn_refl", "SINESTRO", "Bien desviado. El escudo no es una pared: es una respuesta.")
			continue
		if Actor.overlap(p.my_box(), pod.call("box")):
			_orbs.erase(o)
			pod.call("hit", 14.0)
			burst("spark", p.wx, p.wz, p.alt, p.color(), 0.9)
			p.queue_free()
	if float(pod.get("hp")) <= 0.0:
		pod.set("hp", 100.0)
		_stopped = 0
		for o in _orbs:
			if is_instance_valid(o):
				o.queue_free()
		_orbs.clear()
		say("SINESTRO", "La cápsula ha caído. Desde el principio, Jordan.", 2.6)


func _throw_orb() -> void:
	var from := Vector3(_sn.wx + float(_sn.get("facing")) * 50.0, _sn.wz, _sn.alt + 130.0)
	var to := Vector3(pod.wx, pod.wz, 70.0)
	var dir: Vector3 = (to - from).normalized()
	var p: Projectile = spawn_projectile(1, from, dir * (480.0 + Game.diff() * 40.0), 8.0, {"radius": 18.0, "kind": "lantern", "hp": 6.0, "life": 6.0})
	_orbs.append(p)
	npc_act(_sn, "cast", 0.5)
	Sfx.play("shot", -8.0, 0.08, 0.9)


func _desvio_done() -> void:
	drill = ""
	for o in _orbs:
		if is_instance_valid(o):
			o.queue_free()
	_orbs.clear()
	add_score("constructs", 600)
	cine.play([
		["line", "SINESTRO", "Doce de doce. La cápsula ni se ha enterado."],
		["line", "SINESTRO", "Último ejercicio. Golpear es fácil. Retener es lo difícil."],
	], blackout.bind(_anclaje, "SINESTRO · EJERCICIO 3"))


## Ejercicio 3 · Anclaje: restos de una estación derivan hacia una grieta.
## Golpearlos solo los empuja más deprisa hacia ella; hay que engancharlos con
## el GANCHO (PLATAFORMA, golpe fuerte) para que queden anclados a la orilla.
const SHARDS_NEEDED := 5
const RIFT_X := 2450.0


func _anclaje() -> void:
	stage("oa", 2800, 1300.0, 150.0)
	oa_decor(1200.0)
	drill = "anclaje"
	decor(Rift.new(), RIFT_X, -40)
	_sn = npc_fly("sinestro", 900.0, 40.0, 300.0, 1)
	watch_over(_sn, 380.0, 320.0)
	_anchored = 0
	_drifted = 0
	_shard_t = 0.0
	cine.play([
		["cam", 1700.0, 450.0, 0.82, 1.2],
		["line", "SINESTRO", "Esa grieta se traga todo lo que se le acerca. Esos restos son pruebas de una investigación: los necesitamos enteros."],
		["line", "SINESTRO", "Si los golpeas, los empujas hacia ella. Engánchalos con el GANCHO y tráelos a esta orilla. Cinco."],
		["cam_free"],
	], func() -> void:
		hud.hint("hook")
		goal_n("Sinestro 3/3 · Ancla los restos con el GANCHO", func() -> int: return _anchored, SHARDS_NEEDED, _anclaje_done))


func _tk_anclaje(delta: float) -> void:
	shards = shards.filter(func(s: Variant) -> bool: return is_instance_valid(s))
	var free_n: int = 0
	for s in shards:
		if not bool(s.get("anchored")):
			free_n += 1
	_shard_t -= delta
	if free_n < 2 and _shard_t <= 0.0 and _anchored + free_n < SHARDS_NEEDED:
		_shard_t = 2.2
		_spawn_shard()


func _spawn_shard() -> void:
	var x: float = clampf(hal.wx + randf_range(-350.0, 350.0), 500.0, 1700.0)
	var s := Construcciones.ancla(self, x, randf_range(40.0, 220.0), randf_range(160.0, 420.0), RIFT_X, 38.0 + Game.diff() * 6.0 + _anchored * 4.0)
	s.on_anchor = on_shard_anchored
	s.on_push = on_shard_pushed
	s.on_lost = _shard_lost
	shards.append(s)


func _shard_lost(_s: Node2D) -> void:
	_drifted += 1
	say("SINESTRO", "Perdido. Una prueba menos para la investigación.", 2.2)


## Un resto enganchado vuela a la orilla y queda sujeto por un cable de luz.
func on_shard_anchored(s: Node2D) -> void:
	var slot: int = _anchored
	_anchored += 1
	s.moor(200.0 + slot * 90.0, 120.0 + (slot % 2) * 80.0)
	_remark(_sn, "sn_hook", "SINESTRO", "Eso es. No siempre hay que apartar el problema: a veces hay que sujetarlo.")


func on_shard_pushed(_s: Node2D = null) -> void:
	say_once("sn_push", "SINESTRO", "Golpearlo solo lo acerca a la grieta. Retenlo, Jordan. El GANCHO.", 3.0)


func _anclaje_done() -> void:
	drill = ""
	add_score("constructs", 600)
	cine.play([
		["call", _land.bind(_sn)],
		["wait", 0.8],
		["line", "SINESTRO", "Mejor. Mucho mejor."],
		["line", "SINESTRO", "Llevo más años en el Cuerpo de los que tu especie lleva escribiendo. He protegido a millones que nunca sabrán mi nombre."],
		["line", "SINESTRO", "No se hace por gloria. Se hace porque alguien tiene que mantener el orden donde nadie mira."],
		["line", "HAL", "¿Y nunca te has saltado una norma para hacerlo?"],
		["line", "SINESTRO", "...Haces preguntas incómodas. Bien. Un Linterna que no se cuestiona nada es solo un arma."],
	], leave.bind("fly", "CENTRO DE COORDINACIÓN"))


# ---------------------------------------------------------------- III. el funcionamiento del Cuerpo

func _ph_sectores() -> void:
	stage("night", 3400, 400.0, 160.0)
	var ar: Node2D = Archive.new()
	decor(ar, 0.0, -70)
	npc("alien", 900.0, 40.0, -1, {"skin": Color("#c8b87a"), "skin_dk": Color("#7a6a3a")})
	npc("alien", 2200.0, 60.0, 1, {"skin": Color("#7aa8c8"), "skin_dk": Color("#3a5a7a"), "crest": true})
	look_poi("conflicto", 1000.0, 120.0, "Consola: conflicto entre mundos", [["line", "OPERADOR", "Sector 3009: dos colonias al borde de la guerra. Se envía un mediador, no un ejército."]])
	look_poi("desastre", 1700.0, 180.0, "Consola: desastre natural", [["line", "OPERADOR", "Sector 77: tormenta solar. Evacuación civil con tres Linternas."]])
	look_poi("crimen", 2300.0, 100.0, "Consola: crimen interplanetario", [["line", "OPERADOR", "Sector 1103: red de contrabando. Investigación abierta, sin detenciones aún."]])
	look_poi("tecno", 2900.0, 160.0, "Consola: tecnología peligrosa", [["line", "OPERADOR", "Sector 616: arma abandonada. Contención y estudio."]])
	cine.play([
		["cam", 900.0, 470.0, 0.95, 1.2],
		["line", "ANILLO", "Centro de coordinación espacial. Aquí se reparten las solicitudes de apoyo entre sectores."],
		["cam_free"],
	], func() -> void:
		goal("Revisa las consolas de operaciones", func() -> bool: return talked_count(["conflicto", "desastre", "crimen", "tecno"]) >= 4, func() -> void:
			cine.play([
				["line", "HAL", "Negociar, investigar, evacuar... Casi nada de esto se arregla a puñetazos."],
				["line", "ANILLO", "Observación correcta."],
			], leave.bind("walk", "LA BATERÍA CENTRAL"))))


## Gestión de energía: construcciones simples y complejas gastan distinto, la
## voluntad se recupera despacio y la Batería recarga el anillo.
func _ph_bateria() -> void:
	stage("dusk", 3600, 500.0, 150.0)
	oa_decor(1800.0, true)
	var kw: Node2D = npc("kilowog", 900.0, 60.0, -1)
	companion(kw, 230.0)
	battery_poi(1700.0, 140.0)
	cine.play([
		["cam", 1500.0, 420.0, 0.8, 1.0],
		["line", "KILOWOG", "Ahí la tienes. La Batería Central. Todo anillo del Cuerpo bebe de ella."],
		["line", "KILOWOG", "Lección de hoy: la voluntad no es infinita. Un puño cuesta poco; un cañón o un avión, mucho."],
		["line", "KILOWOG", "En una pelea larga, gasta con cabeza y recarga cuando puedas. Te voy a dejar el anillo a media carga."],
		["cam_free"],
	], func() -> void:
		hal.cost_mul = 1.35
		hal.regen_mul = 0.45
		hal.will = 50.0
		ally_fight(kw, 4.0, 8.0)
		_sub = 0
		_energy_wave())


func _energy_wave() -> void:
	_sub += 1
	var w: Array = [["infantry", 2600, 60], ["infantry", 2800, 200], ["drone", 2400, 120, 320]]
	if _sub >= 2:
		w.append(["heavy", 2900, 120])
	if _sub >= 3:
		w.append_array([["drone", 300, 80, 300], ["infantry", 3100, 150]])
	spawn_wave(w)
	goal("Encuentro largo · oleada %d/3 · recarga en la Batería" % _sub, func() -> bool: return enemies_alive() == 0, func() -> void:
		if _sub < 3:
			_energy_wave()
		else:
			add_score("objectives", 500)
			cine.play([
				["line", "KILOWOG", "¿Ves? No es cuánto aguantas. Es cuánto te dura."],
				["line", "HAL", "¿Y los Guardianes? ¿También se recargan aquí?"],
				["line", "KILOWOG", "Los Guardianes te esperan en la Cámara. Pregúntaselo tú, si te atreves."],
			], leave.bind("fly", "CÁMARA DE LOS GUARDIANES")))


func _ph_guardianes() -> void:
	stage("night", 2000, 420.0, 190.0)
	var ch: Node2D = C2.Chamber.new()
	decor(ch, 0.0, -60)
	ch.position = Vector2.ZERO
	guardians_row(660.0, 5, 300.0)
	cine.play([
		["cam", 1000.0, 400.0, 0.8, 1.0],
		["walk", 860.0],
		["line", "GUARDIANES", "Hal Jordan. Tus instructores informan de progresos."],
		["line", "GUARDIANES", "Recuerda: el Cuerpo existe porque cada Linterna respeta la disciplina, la coordinación y los procedimientos."],
		["line", "GUARDIANES", "Un anillo sin orden es un peligro. Mil anillos sin orden, una catástrofe."],
		["line", "HAL", "Una pregunta. Si un Linterna cree que una orden es incorrecta... ¿puede cuestionarla?"],
		["wait", 1.0],
		["line", "GUARDIANES", "Puede expresar su desacuerdo por los cauces adecuados."],
		["line", "HAL", "¿Y si no hay tiempo para cauces?"],
		["line", "GUARDIANES", "Retírate, Hal Jordan. Tu formación continúa."],
		["call", func() -> void: hal.facing = -1],
	], leave.bind("walk", "PRUEBA CONJUNTA · ESPACIO DE OA"))


# ---------------------------------------------------------------- IV. el primer sentido de pertenencia

## Prueba conjunta: 1 vuelo, 2 obstáculos, 3 sostener, 4 liberar, 5 defender,
## 6 evacuar. Kilowog supervisa desde el aire y Sinestro evalúa.
func _ph_conjunta() -> void:
	stage("space", 3000, 300.0, 150.0)
	guided_speed = 1000.0
	rings_total = 0
	rings_taken = 0
	var events: Array = []
	var ev := func(t: float, f: Callable) -> void: events.append([t, f])
	ev.call(0.5, func() -> void: say("KILOWOG", "Objetivo 1: llega a la estación. Objetivo 2: no te estampes por el camino.", 3.0))
	var alts: Array = [360.0, 460.0, 300.0, 420.0, 340.0]
	for i in alts.size():
		ev.call(1.5 + i * 2.4, spawn_ring.bind(float(alts[i])))
	ev.call(13.0, func() -> void: say("SINESTRO", "Campo de restos. Precisión, Jordan.", 2.4))
	for i in 6:
		ev.call(14.0 + i * 1.6, spawn_mine.bind(280.0 + float((i * 97) % 260)))
	ev.call(25.0, func() -> void:
		if phase == "conjunta" and hal.guided:
			blackout(_station_inside, "ESTACIÓN DE PRUEBAS · INTERIOR"))
	begin_guided(26000.0, events, 400.0)
	hud.objective = "Prueba conjunta · 1-2 · Llega a la estación"
	hud.hint("guided")
	Sfx.music("musica_combate")


func _station_inside() -> void:
	if phase != "conjunta":
		return
	clear_stage()
	sky("inside")
	bounds = Vector2(0, 4200)
	place_hal(500.0, 150.0)
	var st: Node2D = StationInterior.new()
	st.set("length", 4200.0)
	decor(st, 0.0, -70)
	var kw: Node2D = npc("kilowog", 300.0, 40.0, 1)
	watch_over(kw, 360.0, 330.0)
	npc_fly("sinestro", 700.0, 20.0, 380.0, 1)
	safe_x = 420.0
	safe_left = true
	var s1: Strut = add_strut(1500.0, 120.0, 30.0)
	goal("3 · Sostén la sección central", func() -> bool: return s1.braced or s1.fallen, func() -> void:
		_remark(kw, "kw_c3", "KILOWOG", "¡Buen soporte! Ahora, los de dentro.")
		add_civ(2300.0, 90.0, true, true)
		add_civ(2500.0, 200.0, true, true)
		add_civ(2700.0, 140.0, true, true)
		goal("4 · Libera a los atrapados", func() -> bool: return trapped_left() == 0, func() -> void:
			spawn_wave([["infantry", 3400, 60], ["infantry", 3500, 200], ["drone", 3300, 120, 330], ["heavy", 3600, 130]])
			ally_fight(kw, 3.5, 10.0)
			goal("5 · Defiende la estación", func() -> bool: return enemies_alive() == 0, func() -> void:
				goal("6 · Evacua a los supervivientes", func() -> bool: return civs_left() == 0, func() -> void:
					cine.play([
						["call", _land.bind(kw)],
						["line", "KILOWOG", "¡Escuchad todos! ¡El poozer ha sacado la estación entera!"],
						["line", "SINESTRO", "No ha estado mal. Empiezas a entender lo que significa ser un Green Lantern."],
						["line", "HAL", "¿Eso es un elogio?"],
						["line", "SINESTRO", "Es una evaluación. Tómala como quieras."],
					], leave.bind("fly", "OA · ATARDECER"))))))


func _ph_companeros() -> void:
	stage("dusk", 2400, 900.0, 150.0)
	oa_decor(1600.0, true)
	npc("kilowog", 700.0, 80.0, 1)
	npc("sinestro", 1150.0, 60.0, -1)
	hal.state = "cutscene"
	cine.play([
		["cam", 950.0, 470.0, 1.05, 1.2],
		["line", "KILOWOG", "¿Visteis cuando se estampó contra la tercera mina? ¡Pum! Como un meteorito con antifaz."],
		["line", "HAL", "Era una maniobra de distracción."],
		["line", "KILOWOG", "¿Para distraer a quién? ¿A la mina?"],
		["line", "SINESTRO", "Funcionó. La mina no se lo esperaba."],
		["line", "KILOWOG", "¡Ja! ¿Sinestro haciendo chistes? Hoy sí que es un día raro."],
		["line", "SINESTRO", "No te acostumbres, Kilowog."],
		["call", func() -> void: hal.state = "free"],
	], leave.bind("walk", "ÚLTIMO RECORRIDO"))


# ---------------------------------------------------------------- V. el universo es mucho más grande

func _ph_visita() -> void:
	stage("dusk", 4200, 400.0, 150.0)
	oa_decor(2600.0)
	npc("alien", 1200.0, 60.0, -1, {"skin": Color("#d07a3a"), "skin_dk": Color("#7a4020"), "crest": true})
	npc("alien", 2100.0, 180.0, 1, {"skin": Color("#9a8fc8"), "skin_dk": Color("#564c86")})
	npc("alien", 3000.0, 80.0, -1, {"skin": Color("#c8a0b0"), "skin_dk": Color("#7a4a5a"), "masked": false})
	talk_poi("l1", 1150.0, 90.0, "Hablar con el Linterna", [["line", "LINTERNA", "Mi sector tiene doce soles. Tardé un siglo en conocerlos todos."]])
	talk_poi("l2", 2050.0, 200.0, "Hablar con el Linterna", [["line", "LINTERNA", "Dicen que el humano aguantó la prueba conjunta. Bienvenido, Jordan."]])
	talk_poi("l3", 2950.0, 110.0, "Hablar con el Linterna", [["line", "LINTERNA", "Hay Linternas que no ven Oa en décadas. Aprovecha mientras estés aquí."]])
	add_poi("plataforma", 4000.0, 150.0, "Subir a la plataforma").set_meta("look", "glow")
	goal("Último recorrido · después, la plataforma elevada", func() -> bool: return false, Callable())


func _ph_final() -> void:
	stage("night", 4800, 4200.0, 200.0)
	oa_decor(4900.0, true)
	var kw: Node2D = npc("kilowog", 4000.0, 180.0, 1)
	hal.state = "cutscene"
	cine.play([
		["cam", 4300.0, 460.0, 1.15, 1.0],
		["line", "KILOWOG", "¿Qué tal se lleva eso de vivir al otro lado del universo, poozer?"],
		["line", "HAL", "Hace tres días no sabía que había otro lado."],
		["line", "KILOWOG", "Se acostumbra uno. Lo difícil no es la distancia. Es aprender a ser parte de algo."],
		["call", func() -> void: npc("sinestro", 3700.0, 100.0, 1).call("walk_to", 3950.0, 200.0)],
		["wait", 1.4],
		["line", "SINESTRO", "Mañana seguimos, Jordan. Tu formación no ha hecho más que empezar."],
		["line", "SINESTRO", "No habría aceptado entrenarte si no creyera que tienes potencial."],
		["call", func() -> void: kw.set("facing", 1)],
		["wait", 1.0],
		["cam", 4700.0, 330.0, 0.7, 0.45],
		["wait", 2.4],
	], _end_chapter)


## Pruebas: además de las fases, salta a cada ejercicio del entrenamiento
## (puente, nucleo, desvio, anclaje) o a una parada del archivo (parada).
func debug_phase(p: String) -> void:
	var sub := {"puente": ["rescate", _rescate_puente], "nucleo": ["rescate", _rescate_nucleo],
		"desvio": ["sinestro", _desvio], "anclaje": ["sinestro", _anclaje]}
	if sub.has(p):
		if cine.active:
			cine.skip()
		phase = String(sub[p][0])
		(sub[p][1] as Callable).call()
		return
	if p == "parada":
		_start_phase("historia")
		cine.skip()
		_goal_check = Callable()
		_goal_done = Callable()
		_talked["guia"] = true
		_tour_i = int(Game.get_meta("gl_parada", 1)) - 1
		var x: float = float(_tour[_tour_i + 1][0])
		guide.wx = x - 20.0
		hal.wx = x - 300.0
		_tour_next()
		return
	super.debug_phase(p)


func on_interact(id: String, p: Prop) -> void:
	if id == "plataforma":
		leave("fly", "PLATAFORMA ELEVADA")
		return
	super.on_interact(id, p)


# ---------------------------------------------------------------- clases

## Construcción sostenida del ejercicio de Sinestro: se debilita con el tiempo
## (y más rápido si hay drones cerca); Hal la refuerza con voluntad.
class Anchor extends Actor:
	var charge: float = 1.0
	var rate: float = 1.0
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		if not level.cine.active:
			var near: int = 0
			for e in level.enemies:
				if is_instance_valid(e) and not e.dead and absf(e.wx - wx) < 400.0:
					near += 1
			charge = maxf(0.0, charge - delta * rate * (0.045 + near * 0.05))
		sync_pos()
		queue_redraw()

	func _draw() -> void:
		var c := Color(0.4, 1.0, 0.6, 0.35 + 0.4 * charge)
		var y: float = -260.0
		draw_rect(Rect2(-70, y, 140, 140), Color(c, 0.18 * charge + 0.05))
		draw_rect(Rect2(-70, y, 140, 140), c, false, 5.0)
		draw_circle(Vector2(0, y + 70), 30.0 * charge + 4.0, Color(0.8, 1.0, 0.85, 0.5 * charge))
		draw_arc(Vector2(0, y - 40), 22.0, -PI * 0.5, -PI * 0.5 + TAU * charge, 28, Color(1.0, 0.6, 0.3) if charge < 0.3 else c, 6.0, true)
		draw_line(Vector2(0, 0), Vector2(0, y + 140), Color(c, 0.4), 3.0)


## Cápsula civil (simulada) del ejercicio de desvío.
class Pod extends Actor:
	var hp: float = 100.0
	var flash: float = 0.0
	var _t: float = 0.0

	func _ready() -> void:
		shadow_r = 90.0
		sync_pos()

	func box() -> Array:
		return [wx - 110.0, wx + 110.0, wz, 70.0, 0.0, 150.0]

	func hit(dmg: float) -> void:
		hp = maxf(0.0, hp - dmg)
		flash = 1.0
		Sfx.play("hurt", -10.0, 0.1, 1.4)

	func _process(delta: float) -> void:
		_t += delta
		flash = maxf(0.0, flash - delta * 3.0)
		sync_pos()
		queue_redraw()

	func _draw() -> void:
		super()
		var body := PackedVector2Array([Vector2(-120, -20), Vector2(-90, -110), Vector2(70, -120), Vector2(125, -60), Vector2(110, -20)])
		draw_colored_polygon(body, Color(0.55, 0.6, 0.66).lerp(Color(1, 0.6, 0.5), flash))
		var outl: PackedVector2Array = body.duplicate()
		outl.append(body[0])
		draw_polyline(outl, Color(0.9, 0.95, 1.0, 0.7), 3.0)
		for i in 4:
			draw_rect(Rect2(-70 + i * 40, -95, 24, 18), Color(1.0, 0.9, 0.6, 0.75))
		draw_rect(Rect2(-130, -20, 250, 14), Color(0.25, 0.27, 0.3))
		# marco de holograma de entrenamiento
		draw_rect(Rect2(-140, -140, 280, 150), Color(0.4, 1.0, 0.7, 0.12 + 0.05 * sin(_t * 3.0)), false, 2.0)
		draw_rect(Rect2(-100, -170, 200, 12), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-98, -168, 196.0 * hp / 100.0, 8), Color(0.4, 1.0, 0.6) if hp > 35.0 else Color(1.0, 0.5, 0.3))


## Grieta espacial al fondo del ejercicio de anclaje: un remolino que se traga
## lo que se le acerca.
class Rift extends Node2D:
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var c := Vector2(0, -360)
		for i in 7:
			var r: float = 260.0 - i * 34.0
			var a0: float = t * (0.6 + i * 0.25)
			draw_arc(c, r, a0, a0 + PI * 1.3, 40, Color(0.45, 0.7, 1.0, 0.1 + i * 0.07), 10.0 - i, true)
		draw_circle(c, 70.0, Color(0.02, 0.02, 0.06, 0.95))
		draw_arc(c, 72.0, 0, TAU, 40, Color(0.7, 0.85, 1.0, 0.7), 4.0, true)
		for k in 14:
			var a: float = k * 2.3 + t * 1.8
			var rr: float = 90.0 + fposmod(k * 37.0 - t * 80.0, 200.0)
			draw_circle(c + Vector2(cos(a), sin(a)) * rr, 3.0, Color(0.8, 0.9, 1.0, 0.6))


## El Gran Archivo de Oa: biblioteca monumental de cristales de memoria.
## Alterna paños de estanterías (dos pisos, con galería y barandilla) y arcos
## abiertos a pasillos que se pierden en perspectiva hasta un foco de luz, con
## un rosetón del Cuerpo en lo alto. Entre paño y paño, columnas con lámpara y
## estatuas encapuchadas de Linternas sobre pedestales (siluetas sin rasgos).
## Tablillas de memoria flotan entre las galerías; en el suelo, un pasillo
## ceremonial con sellos.
class Library extends Node2D:
	const BAY := 700.0
	const TOP := -1400.0
	var length: float = 6000.0
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var cam := get_viewport().get_camera_2d()
		var cx: float = cam.get_screen_center_position().x if cam != null else 0.0
		var x0: float = cx - 1500.0
		var x1: float = cx + 1500.0
		var low: bool = Game.perf() >= 2
		draw_rect(Rect2(x0, TOP, x1 - x0, -TOP + 20.0), Color(0.016, 0.04, 0.036))
		var i0: int = int(floorf(x0 / BAY))
		var i1: int = int(ceilf(x1 / BAY))
		for i in range(i0, i1 + 1):
			var bx: float = i * BAY
			if posmod(i, 2) == 1:
				_aisle(bx, i, low)
			else:
				_shelves(bx, i, low)
		for i in range(i0, i1 + 2):
			_column(i * BAY, i, low)
		if not low:
			_floaters(cx)
		_runner(x0, x1)

	## Paño de estanterías: piso bajo, galería con barandilla y piso alto.
	func _shelves(bx: float, i: int, low: bool) -> void:
		draw_rect(Rect2(bx, TOP, BAY, -TOP), Color(0.03, 0.07, 0.06))
		_rack(bx + 60.0, bx + BAY - 60.0, -40.0, 4, 92.0, i, 1.0, low)
		# galería: losa, barandilla con balaustres y cornisa
		draw_rect(Rect2(bx, -440, BAY, 26), Color(0.07, 0.14, 0.115))
		draw_line(Vector2(bx, -414), Vector2(bx + BAY, -414), Color(0.85, 0.75, 0.4, 0.3), 3.0)
		draw_line(Vector2(bx, -500), Vector2(bx + BAY, -500), Color(0.1, 0.2, 0.16), 8.0)
		var x: float = bx + 20.0
		while x < bx + BAY:
			draw_line(Vector2(x, -440), Vector2(x, -500), Color(0.09, 0.18, 0.15), 6.0)
			x += 38.0
		_rack(bx + 80.0, bx + BAY - 80.0, -520.0, 6, 84.0, i + 7, 0.6, low)

	## Hilera de estantes con cristales de memoria (algunos laten).
	func _rack(xa: float, xb: float, y0: float, rows: int, step: float, seed: int, dim: float, low: bool) -> void:
		var box := Rect2(xa - 12, y0 - rows * step - 10, xb - xa + 24, rows * step + 10)
		draw_rect(box, Color(0.04, 0.09, 0.075))
		draw_rect(box, Color(0.3, 0.75, 0.5, 0.22 * dim), false, 3.0)
		for r in rows:
			var sy: float = y0 - r * step
			draw_rect(Rect2(xa, sy - 6, xb - xa, 6), Color(0.07, 0.15, 0.12))
			var x: float = xa + 8.0
			var n: int = 0
			while x < xb - 14.0:
				var hsh: int = absi(seed * 131 + r * 37 + n * 17 + 7) & 0xffff
				var w: float = 9.0 + float(hsh % 7)
				var h: float = step * 0.45 + float((hsh >> 3) % int(step * 0.35))
				var tone: int = (hsh >> 5) % 11
				var c: Color = Color(0.35, 1.0, 0.6)
				if tone == 0:
					c = Color(1.0, 0.85, 0.45)
				elif tone == 1:
					c = Color(0.85, 1.0, 0.95)
				elif tone < 5:
					c = Color(0.25, 0.75, 0.55)
				var a: float = (0.22 + 0.08 * float(hsh % 3)) * dim
				if not low and hsh % 9 == 0:
					a += 0.4 * dim * (0.5 + 0.5 * sin(t * 1.6 + hsh))
				draw_rect(Rect2(x, sy - 6 - h, w, h), Color(c, a))
				draw_rect(Rect2(x, sy - 6 - h, w, 3), Color(c, a + 0.25))
				x += w + 4.0 + float((hsh >> 7) % 4)
				n += 1

	## Arco abierto a un pasillo de estanterías que se pierde en perspectiva
	## hasta un foco de luz; en lo alto del arco, un rosetón con el emblema.
	func _aisle(bx: float, i: int, low: bool) -> void:
		var cx: float = bx + BAY * 0.5
		var l: float = bx + 40.0
		var r: float = bx + BAY - 40.0
		var vp := Vector2(cx, -300.0)       # fondo del pasillo
		var hw: float = 70.0
		var hh: float = 110.0
		draw_rect(Rect2(bx, TOP, BAY, -TOP), Color(0.03, 0.07, 0.06))
		draw_colored_polygon(PackedVector2Array([Vector2(l, 0), Vector2(l, -560), Vector2(cx, -760), Vector2(r, -560), Vector2(r, 0)]), Color(0.012, 0.03, 0.028))
		# paredes laterales del pasillo: estanterías en fuga
		for side in [-1.0, 1.0]:
			var ex: float = l if side < 0.0 else r
			var ix: float = vp.x + side * hw
			draw_colored_polygon(PackedVector2Array([Vector2(ex, 0), Vector2(ex, -560), Vector2(ix, vp.y - hh), Vector2(ix, vp.y + hh)]), Color(0.035, 0.085, 0.07))
			for k in 8:
				var f: float = float(k + 1) / 9.0
				var top := Vector2(ex, -560.0).lerp(Vector2(ix, vp.y - hh), f)
				var bot := Vector2(ex, 0.0).lerp(Vector2(ix, vp.y + hh), f)
				draw_line(top, bot, Color(0.08, 0.17, 0.14), 3.0)
			# baldas: líneas que convergen al fondo, con cristales que brillan
			for row in 6:
				var v: float = float(row) / 5.0
				var p0 := Vector2(ex, lerpf(-60.0, -520.0, v))
				var p1 := Vector2(ix, lerpf(vp.y + hh * 0.9, vp.y - hh * 0.9, v))
				draw_line(p0, p1, Color(0.08, 0.18, 0.14), 4.0)
				for k2 in 7:
					var f2: float = float(k2) / 7.0
					var hsh: int = absi(i * 53 + row * 11 + k2 * 7 + int(side) * 3) & 0xff
					var a: float = 0.15 + 0.1 * float(hsh % 3)
					if not low and hsh % 5 == 0:
						a += 0.25 * (0.5 + 0.5 * sin(t * 1.3 + hsh))
					var q0: Vector2 = p0.lerp(p1, f2)
					var q1: Vector2 = p0.lerp(p1, f2 + 0.08)
					var tall: float = lerpf(40.0, 9.0, f2)
					draw_colored_polygon(PackedVector2Array([q0, q1, q1 + Vector2(0, -tall * 0.85), q0 + Vector2(0, -tall)]), Color(0.4, 1.0, 0.65, a))
		# suelo del pasillo y luz del fondo
		draw_colored_polygon(PackedVector2Array([Vector2(l, 0), Vector2(r, 0), Vector2(vp.x + hw, vp.y + hh), Vector2(vp.x - hw, vp.y + hh)]), Color(0.02, 0.06, 0.045))
		draw_line(Vector2(cx, 0), Vector2(cx, vp.y + hh), Color(0.85, 0.75, 0.4, 0.2), 4.0)
		var glow: float = 0.85 + 0.15 * sin(t * 0.9 + i)
		if not low:
			draw_circle(vp, 190.0, Color(0.5, 1.0, 0.7, 0.07 * glow))
			draw_circle(vp, 120.0, Color(0.6, 1.0, 0.8, 0.08 * glow))
		draw_rect(Rect2(vp.x - hw, vp.y - hh, hw * 2.0, hh * 2.0), Color(0.75, 1.0, 0.85, 0.5 * glow))
		draw_rect(Rect2(vp.x - hw * 0.45, vp.y - hh * 0.8, hw * 0.9, hh * 1.6), Color(1.0, 1.0, 0.92, 0.55 * glow))
		# haz de luz desde el rosetón hasta el suelo, con motas
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 60, -620), Vector2(cx + 60, -620), Vector2(cx + 220, 0), Vector2(cx - 120, 0)]), Color(0.55, 1.0, 0.75, 0.05))
		if not low:
			for k3 in 10:
				var my: float = fmod(t * (10.0 + k3) + k3 * 61.0, 600.0)
				draw_circle(Vector2(cx - 40.0 + my * 0.25 + float((k3 * 37) % 90), -600.0 + my), 2.2, Color(0.85, 1.0, 0.9, 0.35))
		# marco del arco y rosetón con el emblema del Cuerpo
		draw_polyline(PackedVector2Array([Vector2(l, 0), Vector2(l, -560), Vector2(cx, -760), Vector2(r, -560), Vector2(r, 0)]), Color(0.3, 0.75, 0.5, 0.35), 6.0)
		var rc := Vector2(cx, -640)
		draw_circle(rc, 86.0, Color(0.03, 0.08, 0.065))
		for k4 in 12:
			var aa: float = k4 * TAU / 12.0 + t * 0.05
			draw_line(rc + Vector2(cos(aa), sin(aa)) * 34.0, rc + Vector2(cos(aa), sin(aa)) * 82.0, Color(0.4, 1.0, 0.65, 0.3), 3.0)
		draw_arc(rc, 84.0, 0, TAU, 40, Color(0.4, 1.0, 0.65, 0.5), 5.0, true)
		draw_arc(rc, 26.0, 0, TAU, 28, Color(0.7, 1.0, 0.8, 0.85), 7.0, true)
		draw_rect(Rect2(rc.x - 34, rc.y - 32, 68, 9), Color(0.7, 1.0, 0.8, 0.75))
		draw_rect(Rect2(rc.x - 34, rc.y + 23, 68, 9), Color(0.7, 1.0, 0.8, 0.75))

	## Columna con capitel y lámpara, y estatua encapuchada sobre pedestal.
	func _column(px: float, i: int, low: bool) -> void:
		draw_rect(Rect2(px - 40, TOP, 80, -TOP), Color(0.055, 0.115, 0.095))
		draw_rect(Rect2(px - 54, -800, 108, 34), Color(0.075, 0.15, 0.125))
		draw_rect(Rect2(px - 54, -40, 108, 40), Color(0.075, 0.15, 0.125))
		draw_line(Vector2(px - 24, -770), Vector2(px - 24, -40), Color(0.3, 0.75, 0.5, 0.16), 3.0)
		draw_line(Vector2(px + 24, -770), Vector2(px + 24, -40), Color(0, 0, 0, 0.25), 3.0)
		var lamp := Vector2(px, -600)
		var fl: float = 0.75 + 0.25 * sin(t * 3.1 + i * 1.7)
		if not low:
			draw_circle(lamp, 70.0, Color(0.4, 1.0, 0.6, 0.07 * fl))
		draw_rect(Rect2(lamp.x - 14, lamp.y - 24, 28, 40), Color(0.1, 0.2, 0.16))
		draw_circle(lamp, 11.0, Color(0.6, 1.0, 0.75, 0.85 * fl))
		# pedestal y estatua: piedra oscura con el canto iluminado
		var bx: float = px
		var by: float = -18.0
		var stone := Color(0.09, 0.16, 0.14)
		draw_rect(Rect2(bx - 62, by - 100, 124, 100), Color(0.07, 0.14, 0.12))
		draw_rect(Rect2(bx - 70, by - 112, 140, 16), Color(0.09, 0.17, 0.14))
		draw_line(Vector2(bx - 46, by - 60), Vector2(bx + 46, by - 60), Color(0.85, 0.75, 0.4, 0.3), 3.0)
		var fy: float = by - 112.0
		draw_colored_polygon(PackedVector2Array([Vector2(bx - 48, fy), Vector2(bx + 48, fy), Vector2(bx + 30, fy - 150), Vector2(bx + 36, fy - 200), Vector2(bx - 36, fy - 200), Vector2(bx - 30, fy - 150)]), stone)
		draw_circle(Vector2(bx, fy - 222), 28.0, stone)
		draw_colored_polygon(PackedVector2Array([Vector2(bx - 30, fy - 214), Vector2(bx, fy - 262), Vector2(bx + 30, fy - 214)]), stone)
		# manos juntas con una linterna de luz
		draw_circle(Vector2(bx, fy - 120), 12.0, Color(0.5, 1.0, 0.7, 0.55 * fl))
		draw_polyline(PackedVector2Array([Vector2(bx - 46, fy), Vector2(bx - 29, fy - 150), Vector2(bx - 35, fy - 200)]), Color(0.4, 1.0, 0.65, 0.25), 3.0)

	## Tablillas de memoria que flotan entre las galerías.
	func _floaters(cx: float) -> void:
		for k in 12:
			var fx: float = cx - 1300.0 + fmod(k * 241.0 + t * (8.0 + k % 4 * 3.0), 2600.0)
			var fy: float = -560.0 - float((k * 157) % 260) + sin(t * 0.7 + k) * 24.0
			var rot: float = sin(t * 0.5 + k) * 0.4
			var d := Vector2(cos(rot), sin(rot))
			var nn := Vector2(-d.y, d.x)
			var p := Vector2(fx, fy)
			draw_colored_polygon(PackedVector2Array([p - d * 12 - nn * 18, p + d * 12 - nn * 18, p + d * 12 + nn * 18, p - d * 12 + nn * 18]), Color(0.45, 1.0, 0.7, 0.35))
			draw_circle(p, 24.0, Color(0.45, 1.0, 0.7, 0.05))

	## Pasillo ceremonial del suelo con sellos del Cuerpo frente a cada arco.
	func _runner(x0: float, x1: float) -> void:
		draw_rect(Rect2(x0, 70, x1 - x0, 110), Color(0.02, 0.09, 0.06, 0.55))
		draw_line(Vector2(x0, 70), Vector2(x1, 70), Color(0.85, 0.75, 0.4, 0.25), 3.0)
		draw_line(Vector2(x0, 180), Vector2(x1, 180), Color(0.85, 0.75, 0.4, 0.25), 3.0)
		var x: float = floorf(x0 / (BAY * 2.0)) * BAY * 2.0 + BAY * 1.5
		while x < x1:
			draw_set_transform(Vector2(x, 125), 0.0, Vector2(1.0, 0.3))
			draw_arc(Vector2.ZERO, 130.0, 0, TAU, 40, Color(0.4, 1.0, 0.6, 0.22), 8.0, true)
			draw_arc(Vector2.ZERO, 60.0, 0, TAU, 32, Color(0.4, 1.0, 0.6, 0.3), 10.0, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			x += BAY * 2.0


## Recuerdo del archivo proyectado sobre un pedestal: un cono de luz sube del
## pedestal y, dentro de un círculo, se ve la escena (siluetas sin rasgos).
##   fundadores · centinelas · forja · bateria · sectores · legado · registro
class MemoryHolo extends Node2D:
	var kind: String = "registro"
	var size: float = 1.0
	var k: float = 0.0
	var t: float = 0.0
	var _out: bool = false

	func fade_out() -> void:
		_out = true

	func _process(delta: float) -> void:
		t += delta
		k = move_toward(k, 0.0 if _out else 1.0, delta * (2.5 if _out else 1.4))
		if _out and k <= 0.0:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var hc := Color(0.45, 1.0, 0.72)
		# pedestal
		draw_set_transform(Vector2(0, -6), 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, 70.0 * size, Color(0.05, 0.12, 0.1))
		draw_arc(Vector2.ZERO, 70.0 * size, 0, TAU, 32, Color(hc, 0.6 * k + 0.2), 5.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_rect(Rect2(-36 * size, -46 * size, 72 * size, 40 * size), Color(0.06, 0.13, 0.11))
		if k <= 0.01:
			return
		var c := Vector2(0, -400.0 * size)
		var r: float = 190.0 * size * (0.6 + 0.4 * k)
		# cono de proyección y círculo del recuerdo
		draw_colored_polygon(PackedVector2Array([Vector2(-30 * size, -46 * size), Vector2(30 * size, -46 * size), c + Vector2(r, r * 0.5), c + Vector2(-r, r * 0.5)]), Color(hc, 0.07 * k))
		draw_circle(c, r, Color(hc, 0.06 * k))
		draw_arc(c, r, 0, TAU, 48, Color(hc, 0.55 * k), 3.0, true)
		var sc: float = size * (0.6 + 0.4 * k)
		draw_set_transform(c, 0.0, Vector2(sc, sc))
		var a: float = k
		match kind:
			"fundadores":
				# siluetas encapuchadas en semicírculo y un anillo de luz
				for i in 5:
					var px: float = -120.0 + i * 60.0
					var py: float = 40.0 + absf(i - 2) * 8.0
					draw_colored_polygon(PackedVector2Array([Vector2(px - 22, py + 50), Vector2(px + 22, py + 50), Vector2(px + 12, py - 10), Vector2(px - 12, py - 10)]), Color(hc, 0.55 * a))
					draw_circle(Vector2(px, py - 24), 15.0, Color(hc, 0.6 * a))
				draw_arc(Vector2(0, -70), 50.0, 0, TAU, 32, Color(0.85, 1.0, 0.9, 0.8 * a), 6.0, true)
			"centinelas":
				# autómatas angulosos en rojo; el del centro, agrietado
				for i in 3:
					var px: float = -90.0 + i * 90.0
					var fl: float = 0.6 + 0.4 * sin(t * 9.0 + i * 2.0)
					var cc := Color(1.0, 0.45, 0.35, 0.6 * a * fl)
					draw_colored_polygon(PackedVector2Array([Vector2(px - 24, 80), Vector2(px + 24, 80), Vector2(px + 30, -10), Vector2(px + 16, -40), Vector2(px - 16, -40), Vector2(px - 30, -10)]), cc)
					draw_rect(Rect2(px - 14, -76, 28, 30), cc)
					if i == 1:
						draw_polyline(PackedVector2Array([Vector2(px - 18, -30), Vector2(px + 4, 0), Vector2(px - 6, 30), Vector2(px + 14, 70)]), Color(1, 1, 1, 0.8 * a), 3.0)
			"forja":
				# anillo girando en perspectiva con chispas en órbita
				draw_set_transform(c, t * 0.6, Vector2(sc, sc * 0.45))
				draw_arc(Vector2.ZERO, 70.0, 0, TAU, 40, Color(hc, 0.9 * a), 16.0, true)
				draw_set_transform(c, 0.0, Vector2(sc, sc))
				for i in 10:
					var aa: float = t * 2.0 + i * TAU / 10.0
					draw_circle(Vector2(cos(aa) * 120.0, sin(aa) * 50.0), 4.0, Color(0.9, 1.0, 0.9, 0.7 * a))
			"bateria":
				var p: float = 0.8 + 0.2 * sin(t * 2.4)
				draw_circle(Vector2(0, -10), 110.0 * p, Color(hc, 0.12 * a))
				draw_colored_polygon(PackedVector2Array([Vector2(-60, 90), Vector2(60, 90), Vector2(46, 60), Vector2(46, -60), Vector2(70, -90), Vector2(-70, -90), Vector2(-46, -60), Vector2(-46, 60)]), Color(hc, 0.45 * a))
				draw_rect(Rect2(-46, -40, 92, 80), Color(0.9, 1.0, 0.92, 0.5 * a * p))
			"sectores":
				# galaxia en espiral con la rejilla de sectores; parpadea el 2814
				for i in 70:
					var aa: float = i * 0.42 + t * 0.15
					var rr: float = 12.0 + i * 2.2
					draw_circle(Vector2(cos(aa) * rr, sin(aa) * rr * 0.75), 2.6, Color(hc, 0.6 * a))
				for i in 8:
					var aa2: float = i * TAU / 8.0
					draw_line(Vector2.ZERO, Vector2(cos(aa2), sin(aa2) * 0.75) * 165.0, Color(hc, 0.2 * a), 1.5)
				var blink: float = 0.5 + 0.5 * sin(t * 6.0)
				draw_circle(Vector2(96, 40), 10.0, Color(1.0, 1.0, 0.8, a * blink))
				draw_arc(Vector2(96, 40), 20.0, 0, TAU, 24, Color(1.0, 1.0, 0.8, 0.6 * a), 2.0, true)
			"legado":
				# muro de nombres grabados en luz que sube despacio; uno brilla más
				for row in 11:
					var ry: float = fposmod(row * 28.0 - t * 14.0, 308.0) - 154.0
					var fade: float = clampf(1.0 - absf(ry) / 160.0, 0.0, 1.0)
					for col in 4:
						var w: float = 40.0 + float((row * 7 + col * 13) % 30)
						var hi: bool = row == 5 and col == 1
						draw_rect(Rect2(-150 + col * 78, ry, w, 6), Color(1.0, 1.0, 0.85, a * fade) if hi else Color(hc, 0.4 * a * fade))
			_:
				# registro: cristal girando con datos en órbita
				var rot: float = t * 0.8
				var pts := PackedVector2Array()
				for i in 6:
					var aa3: float = rot + i * TAU / 6.0
					pts.append(Vector2(cos(aa3) * 60.0, sin(aa3) * 90.0))
				draw_colored_polygon(pts, Color(hc, 0.35 * a))
				pts.append(pts[0])
				draw_polyline(pts, Color(0.85, 1.0, 0.9, 0.8 * a), 3.0, true)
				for i in 6:
					var aa4: float = -t * 1.5 + i * TAU / 6.0
					draw_rect(Rect2(cos(aa4) * 130.0 - 12, sin(aa4) * 40.0 - 3, 24, 6), Color(hc, 0.6 * a))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# líneas de barrido del holograma
		for i in 8:
			var ly: float = c.y - r + fmod(t * 60.0 + i * r * 0.25, r * 2.0)
			var hw: float = sqrt(maxf(0.0, r * r - (ly - c.y) * (ly - c.y)))
			draw_line(Vector2(-hw, ly), Vector2(hw, ly), Color(hc, 0.08 * k), 2.0)
