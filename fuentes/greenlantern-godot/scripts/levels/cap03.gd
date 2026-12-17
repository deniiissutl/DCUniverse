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
	# Kilowog ya está en el aire al abrir cada sección y no baja hasta salir
	var kw: Node2D = npc_fly("kilowog", 160.0, 40.0, 320.0, 1)
	watch_over(kw, 340.0, 320.0)
	return kw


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
				["call", land_hal],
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
				["call", land_hal],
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
	cine.play([
		["call", land_hal],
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
			["call", land_hal],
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
		["call", land_hal],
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
	var near_d: float = INF
	var near_side: int = 0
	for o in _orbs.duplicate():
		if not is_instance_valid(o):
			# derribado con el cañón (o perdido sin tocar la cápsula)
			_orbs.erase(o)
			_stopped += 1
			pod.call("guarded")
			continue
		var p: Projectile = o
		if p.team == 0:
			# devuelto con el escudo: ya no amenaza a la cápsula
			_orbs.erase(o)
			_stopped += 1
			pod.call("guarded")
			_remark(_sn, "sn_refl", "SINESTRO", "Bien desviado. El escudo no es una pared: es una respuesta.")
			continue
		if Actor.overlap(p.my_box(), pod.call("box")):
			_orbs.erase(o)
			pod.call("hit", 14.0)
			burst("spark", p.wx, p.wz, p.alt, p.color(), 0.9)
			shake(4.0)
			p.queue_free()
			continue
		var d: float = absf(p.wx - pod.wx)
		if d < near_d:
			near_d = d
			near_side = 1 if p.wx > pod.wx else -1
	pod.set("threat_dir", near_side)
	pod.set("threat_k", clampf(1.0 - (near_d - 140.0) / 760.0, 0.0, 1.0) if near_side != 0 else 0.0)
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
		["call", land_hal],
		["line", "SINESTRO", "Doce de doce. La cápsula ni se ha enterado."],
		["line", "SINESTRO", "Último ejercicio. Golpear es fácil. Retener es lo difícil."],
	], blackout.bind(_anclaje, "SINESTRO · EJERCICIO 3"))


## Ejercicio 3 · Anclaje: restos de una estación derivan hacia una grieta.
## Golpearlos solo los empuja más deprisa hacia ella; hay que engancharlos con
## el GANCHO (PLATAFORMA, golpe fuerte) para que queden anclados a la orilla.
const SHARDS_NEEDED := 5
const RIFT_X := 2450.0
const SHARD_SPEED := 150.0        # px/s de deriva (la grieta lo dobla al acercarse)
const SHARDS_LOST_MAX := 3        # perder tantos reinicia el ejercicio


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
	if free_n < 3 and _shard_t <= 0.0 and _anchored + free_n < SHARDS_NEEDED:
		_shard_t = 1.4
		_spawn_shard()


func _spawn_shard() -> void:
	var x: float = clampf(hal.wx + randf_range(-450.0, 250.0), 450.0, 1500.0)
	var s := Construcciones.ancla(self, x, randf_range(40.0, 220.0), randf_range(160.0, 420.0), RIFT_X, SHARD_SPEED + Game.diff() * 18.0 + _anchored * 14.0)
	s.on_anchor = on_shard_anchored
	s.on_push = on_shard_pushed
	s.on_lost = _shard_lost
	shards.append(s)


func _shard_lost(_s: Node2D) -> void:
	_drifted += 1
	if _drifted >= SHARDS_LOST_MAX:
		# demasiadas pruebas perdidas: Sinestro repite el ejercicio desde cero
		for s in shards:
			if is_instance_valid(s) and s != _s:
				s.queue_free()
		shards.clear()
		_anchored = 0
		_drifted = 0
		_shard_t = 1.8
		say("SINESTRO", "Tres pruebas perdidas. La investigación no sirve así. Otra vez, Jordan.", 3.0)
		return
	say("SINESTRO", "Perdido. Una prueba menos para la investigación. (%d/%d)" % [_drifted, SHARDS_LOST_MAX], 2.2)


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
		["call", land_hal],
		["wait", 0.8],
		["line", "SINESTRO", "Mejor. Mucho mejor."],
		["line", "SINESTRO", "Llevo más años en el Cuerpo de los que tu especie lleva escribiendo. He protegido a millones que nunca sabrán mi nombre."],
		["line", "SINESTRO", "No se hace por gloria. Se hace porque alguien tiene que mantener el orden donde nadie mira."],
		["line", "HAL", "¿Y nunca te has saltado una norma para hacerlo?"],
		["line", "SINESTRO", "...Haces preguntas incómodas. Bien. Un Linterna que no se cuestiona nada es solo un arma."],
	], leave.bind("fly", "CENTRO DE COORDINACIÓN"))


# ---------------------------------------------------------------- III. el funcionamiento del Cuerpo

func _ph_sectores() -> void:
	stage("inside", 3400, 400.0, 160.0)
	decor(CoordCenter.new(), 0.0, -70)
	# operadores de sala junto a las consolas (siluetas del Cuerpo, sin diálogo)
	npc("alien", 900.0, 40.0, -1, {"skin": Color("#c8b87a"), "skin_dk": Color("#7a6a3a")})
	npc("alien", 2200.0, 60.0, 1, {"skin": Color("#7aa8c8"), "skin_dk": Color("#3a5a7a"), "crest": true})
	npc("alien", 1560.0, 30.0, 1, {"skin": Color("#a07ac8"), "skin_dk": Color("#5a3a7a")})
	npc("alien", 3050.0, 50.0, -1, {"skin": Color("#7ac8a0"), "skin_dk": Color("#3a7a5a"), "crest": true})
	npc_fly("alien", 2050.0, 20.0, 380.0, -1)
	look_poi("conflicto", 1000.0, 120.0, "Consola: conflicto entre mundos", [["line", "OPERADOR", "Sector 3009: dos colonias al borde de la guerra. Se envía un mediador, no un ejército."]])
	look_poi("desastre", 1700.0, 180.0, "Consola: desastre natural", [["line", "OPERADOR", "Sector 77: tormenta solar. Evacuación civil con tres Linternas."]])
	look_poi("crimen", 2300.0, 100.0, "Consola: crimen interplanetario", [["line", "OPERADOR", "Sector 1103: red de contrabando. Investigación abierta, sin detenciones aún."]])
	look_poi("tecno", 2900.0, 160.0, "Consola: tecnología peligrosa", [["line", "OPERADOR", "Sector 616: arma abandonada. Contención y estudio."]])
	cine.play([
		["cam", 1700.0, 330.0, 0.62, 2.2],
		["line", "ANILLO", "Centro de coordinación espacial. Aquí se reparten las solicitudes de apoyo entre sectores."],
		["line", "ANILLO", "El punto que parpadea es el sector 2814. El tuyo."],
		["cam", 900.0, 470.0, 0.95, 1.6],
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
		["line", "PRAGMATICO", "Hal Jordan. Tus instructores informan de progresos."],
		["line", "ANCIANO", "Recuerda: el Cuerpo existe porque cada Linterna respeta la disciplina, la coordinación y los procedimientos."],
		["line", "TRADICIONALISTA", "Un anillo sin orden es un peligro. Mil anillos sin orden, una catástrofe."],
		["line", "HAL", "Una pregunta. Si un Linterna cree que una orden es incorrecta... ¿puede cuestionarla?"],
		["wait", 1.0],
		["line", "MEDIADOR", "Puede expresar su desacuerdo por los cauces adecuados."],
		["line", "HAL", "¿Y si no hay tiempo para cauces?"],
		["line", "REFORMISTA", "Es una pregunta que este consejo debería hacerse más a menudo."],
		["line", "ANCIANO", "Retírate, Hal Jordan. Tu formación continúa."],
		["call", func() -> void: hal.facing = -1],
	], leave.bind("walk", "PRUEBA CONJUNTA · ESPACIO DE OA"))


# ---------------------------------------------------------------- IV. el primer sentido de pertenencia

## Prueba conjunta: 1 vuelo, 2 obstáculos, 3 sostener, 4 liberar, 5 defender,
## 6 evacuar. En el vuelo Kilowog y Sinestro solo hablan por el anillo; en la
## estación esperan a Hal, Kilowog supervisa desde el aire y Sinestro evalúa.
## El vuelo va por tramos: aros en ola, ritmo (ámbar a toda velocidad, azul
## frenando), eslalon entre asteroides, drones de práctica, pasillo de minas y
## aproximación a la estación. → acelera, ← frena.
const FLY_BASE := 1000.0
const FAST_SPEED := 1300.0
const SLOW_SPEED := 800.0


func _ph_conjunta() -> void:
	stage("space", 3000, 300.0, 150.0)
	guided_speed = FLY_BASE
	rings_total = 0
	rings_taken = 0
	var events: Array = []
	var ev := func(t: float, f: Callable) -> void: events.append([t, f])
	# 1 · salida en formación: aros en ola
	ev.call(0.5, func() -> void: say("KILOWOG", "Objetivo 1: llega a la estación. Objetivo 2: no te estampes por el camino. Te esperamos dentro.", 3.2))
	var wave: Array = [320.0, 420.0, 520.0, 600.0, 520.0, 420.0, 320.0]
	for i in wave.size():
		ev.call(1.6 + i * 0.75, spawn_ring.bind(float(wave[i])))
	# 2 · ritmo: el anillo responde a la voluntad
	ev.call(7.4, func() -> void:
		say("SINESTRO", "Ámbar, a toda velocidad. Azul, frenando. Controla el ritmo, Jordan.", 3.0)
		hud.hint("speed"))
	for i in 3:
		ev.call(9.0 + i * 1.3, _speed_ring.bind([360.0, 520.0, 300.0][i], "fast"))
	for i in 3:
		ev.call(13.6 + i * 1.9, _speed_ring.bind([480.0, 280.0, 440.0][i], "slow"))
	# 3 · campo de asteroides: eslalon arriba y abajo con un aro en cada hueco
	ev.call(19.4, func() -> void: say("SINESTRO", "Campo de restos. Precisión, no velocidad.", 2.4))
	for i in 5:
		var low_gap: bool = i % 2 == 0
		ev.call(20.6 + i * 1.5, _rock.bind(620.0 if low_gap else 360.0, not low_gap))
		ev.call(20.6 + i * 1.5, spawn_ring.bind(300.0 if low_gap else 580.0))
	for i in 4:
		ev.call(21.3 + i * 1.5, spawn_mine.bind(200.0 + float((i * 173) % 420)))
	# 4 · drones de práctica que persiguen: derribarlos sin perder el rumbo
	ev.call(28.6, func() -> void: say("KILOWOG", "¡Drones de práctica a las seis! ¡Derríbalos sin soltar el rumbo!", 2.8))
	ev.call(29.4, func() -> void: spawn_formation("persecucion", 3))
	ev.call(33.0, func() -> void: spawn_formation("cerco", 4))
	# 5 · pasillo de minas: arriba y abajo, solo el centro está limpio
	ev.call(37.0, func() -> void: say("KILOWOG", "¡Pasillo de minas! Por el centro y sin pestañear.", 2.6))
	for i in 6:
		ev.call(38.0 + i * 0.9, spawn_mine.bind(180.0 + sin(i * 0.9) * 60.0))
		ev.call(38.0 + i * 0.9, spawn_mine.bind(660.0 + sin(i * 0.9) * 60.0))
		if i % 2 == 1:
			ev.call(38.0 + i * 0.9, spawn_ring.bind(420.0 + sin(i * 0.9) * 60.0))
	# 6 · aproximación: frenar y entrar por la compuerta
	ev.call(44.0, func() -> void: say("SINESTRO", "La estación. Reduce y entra por la compuerta.", 2.6))
	for i in 3:
		ev.call(45.0 + i * 1.6, _speed_ring.bind(400.0, "slow"))
	ev.call(50.4, func() -> void:
		if phase == "conjunta" and hal.guided:
			blackout(_station_inside, "ESTACIÓN DE PRUEBAS · INTERIOR"))
	begin_guided(26000.0, events, 400.0)
	hud.objective = "Prueba conjunta · 1-2 · Llega a la estación"
	hud.hint("guided")
	Sfx.music("musica_combate")


## Vuelo de la prueba: → acelera, ← frena. Kilowog y Sinestro no vuelan con
## Hal en este tramo: solo le hablan por el anillo; esperan en la estación.
func _tk_conjunta(delta: float) -> void:
	if not hal.guided:
		return
	var ix: float = Input.get_axis("move_left", "move_right") if input_enabled() and not cine.active else 0.0
	guided_speed = move_toward(guided_speed, FLY_BASE + ix * 420.0, 900.0 * delta)


func _speed_ring(a: float, need: String) -> void:
	var r: Prop = spawn_ring(a)
	r.set_meta("need", need)
	r.modulate = Color(1.0, 0.78, 0.35) if need == "fast" else Color(0.5, 0.75, 1.0)


## Los aros ámbar y azules exigen además la velocidad correcta.
func ring_aligned(pr: Prop) -> bool:
	if not super.ring_aligned(pr):
		return false
	match String(pr.get_meta("need", "")):
		"fast":
			return guided_speed >= FAST_SPEED
		"slow":
			return guided_speed <= SLOW_SPEED
	return true


## Asteroide del eslalon: desde abajo (`ground`) hasta `a`, o desde arriba hasta `a`.
func _rock(a: float, ground: bool) -> void:
	var r := add_prop("rock", hal.guided_cam_x + 1500.0, 130.0, a)
	r.radius = 120.0
	r.set_meta("ground", ground)
	r.z_index = 150
	r.modulate = Color(0.62, 0.7, 0.82)   # roca fría del espacio, no del desierto


func _station_inside() -> void:
	if phase != "conjunta":
		return
	guided_speed = FLY_BASE
	clear_stage()
	sky("inside")
	bounds = Vector2(0, 4200)
	place_hal(500.0, 150.0)
	var st: Node2D = StationInterior.new()
	st.set("length", 4200.0)
	decor(st, 0.0, -70)
	var kw: Node2D = npc_fly("kilowog", 260.0, 40.0, 330.0, 1)
	watch_over(kw, 360.0, 330.0)
	var sn: Node2D = npc_fly("sinestro", 760.0, 20.0, 380.0, -1)
	safe_x = 420.0
	safe_left = true
	cine.play([
		["cam", 700.0, 440.0, 0.9, 1.2],
		["line", "KILOWOG", "¡Ja! Llegaste entero, poozer. Y la estación también, que ya es decir."],
		["line", "SINESTRO", "No celebres aún. La sección central está cediendo y hay tripulantes atrapados al fondo."],
		["line", "KILOWOG", "Primero sostén lo que se cae. Luego sácalos de ahí. Yo te cubro desde aquí arriba."],
		["line", "SINESTRO", "Y yo evalúo. Cada decisión cuenta, Jordan."],
		["line", "HAL", "Sin presión, entonces."],
		["call", watch_over.bind(sn, 560.0, 420.0)],
		["cam_free"],
	], _station_goals.bind(kw))


func _station_goals(kw: Node2D) -> void:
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
						["call", land_hal],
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


## Cápsula civil (simulada) del ejercicio de desvío: transporte de pasajeros
## de Oa que flota sobre una plataforma holográfica de entrenamiento.
## Lecturas para el jugador: el lado amenazado se ilumina en ámbar según se
## acerca un orbe (`threat_dir`, `threat_k`, los pone el nivel); cada orbe
## parado enciende la burbuja verde (`guarded`); los impactos la sacuden, la
## tiñen y le dejan quemaduras, chispas y humo que delatan la integridad.
class Pod extends Actor:
	const HULL := Color(0.78, 0.82, 0.86)
	const HULL_DARK := Color(0.36, 0.4, 0.46)
	const TRIM := Color(0.2, 0.85, 0.48)
	const WARN := Color(1.0, 0.62, 0.22)
	const SCORCH: Array[Vector2] = [Vector2(-60, -18), Vector2(40, -26), Vector2(-10, 12), Vector2(110, -4), Vector2(-120, 4)]
	## Casco del transporte (sprite generado con SpriteCook, recortado a 640 px).
	const SPRITE: Texture2D = preload("res://assets/art/capsula_civil.png")
	const SPRITE_K := 0.56
	var hp: float = 100.0
	var flash: float = 0.0
	var threat_dir: int = 0        # -1 / 1: lado por el que llega el orbe más cercano
	var threat_k: float = 0.0      # 0..1: lo cerca que está
	var _guard: float = 0.0
	var _shake: float = 0.0
	var _t: float = 0.0

	func _ready() -> void:
		shadow_r = 150.0
		shadow_alpha = 0.3
		sync_pos()

	func box() -> Array:
		return [wx - 175.0, wx + 175.0, wz, 70.0, 40.0, 170.0]

	func hit(dmg: float) -> void:
		hp = maxf(0.0, hp - dmg)
		flash = 1.0
		_shake = 1.0
		Sfx.play("hurt", -10.0, 0.1, 1.4)

	## Un orbe parado: la burbuja de protección se enciende un instante.
	func guarded() -> void:
		_guard = 1.0

	func _process(delta: float) -> void:
		_t += delta
		flash = maxf(0.0, flash - delta * 3.0)
		_shake = maxf(0.0, _shake - delta * 4.0)
		_guard = maxf(0.0, _guard - delta * 2.2)
		sync_pos()
		queue_redraw()

	func _draw() -> void:
		super()
		var bob: float = sin(_t * 1.7) * 5.0
		var shk := Vector2(sin(_t * 70.0), cos(_t * 53.0)) * 7.0 * _shake
		var low: bool = Game.perf() >= 2
		var dmg: float = 1.0 - hp / 100.0
		_pad(low)
		var o := Vector2(0, -110.0 + bob) + shk
		# haz de sustentación entre la plataforma y el casco
		if not low:
			draw_colored_polygon(PackedVector2Array([o + Vector2(-120, 40), o + Vector2(120, 40), Vector2(150, 0), Vector2(-150, 0)]), Color(TRIM, 0.07 + 0.03 * sin(_t * 4.0)))
		# casco: sprite del transporte (morro a la izquierda), teñido por golpes y daño
		var sz: Vector2 = SPRITE.get_size() * SPRITE_K
		var tint: Color = Color.WHITE.lerp(Color(1.0, 0.45, 0.35), flash * 0.7).darkened(dmg * 0.3)
		draw_texture_rect(SPRITE, Rect2(o - sz * 0.5, sz), false, tint)
		# motor trasero (derecha) y contorno ámbar cuando amenaza un orbe
		var eng: float = 0.55 + 0.45 * sin(_t * 9.0)
		if hp > 0.0 and not low:
			draw_circle(o + Vector2(sz.x * 0.5 + 6.0, 6), 20.0 * eng, Color(0.4, 1.0, 0.6, 0.22))
		if threat_k > 0.02:
			draw_set_transform(o, 0.0, Vector2(1.0, 0.36))
			draw_arc(Vector2.ZERO, sz.x * 0.52, 0.0, TAU, 40, Color(WARN, threat_k * 0.7), 5.0, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# daño: quemaduras, chispas y humo
		var marks: int = mini(SCORCH.size(), int(dmg * 6.0))
		for i in marks:
			var sp: Vector2 = o + SCORCH[i]
			draw_circle(sp, 13.0, Color(0.12, 0.1, 0.1, 0.55))
			draw_circle(sp + Vector2(3, -2), 7.0, Color(0.05, 0.04, 0.04, 0.7))
		if hp < 45.0 and not low:
			for k in 4:
				var ph: float = fposmod(_t * 0.7 + k * 0.25, 1.0)
				draw_circle(o + Vector2(-40 + k * 26 + sin(_t + k) * 10.0, -30 - ph * 120.0), 10.0 + ph * 22.0, Color(0.25, 0.25, 0.28, 0.35 * (1.0 - ph)))
			if int(_t * 14.0) % 5 == 0:
				var c0: Vector2 = o + SCORCH[int(_t * 3.0) % SCORCH.size()]
				var rng := RandomNumberGenerator.new()
				rng.seed = int(_t * 14.0)
				for j in 3:
					draw_line(c0, c0 + Vector2(rng.randf_range(-22, 22), rng.randf_range(-26, 4)), Color(1.0, 0.85, 0.4), 2.0)
		_threat(o)
		_bubble(o, low)
		_integrity(o)

	## Plataforma holográfica de entrenamiento bajo la cápsula.
	func _pad(low: bool) -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, 205.0, Color(TRIM, 0.07))
		draw_arc(Vector2.ZERO, 205.0, 0.0, TAU, 56, Color(TRIM, 0.55), 4.0, true)
		draw_arc(Vector2.ZERO, 160.0, 0.0, TAU, 48, Color(TRIM, 0.22), 2.0, true)
		if not low:
			for i in 12:
				var a: float = _t * 0.6 + i * TAU / 12.0
				draw_arc(Vector2.ZERO, 184.0, a, a + 0.22, 6, Color(TRIM, 0.6), 5.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	## Aviso direccional: chevrones ámbar en el lado por el que llega el orbe.
	func _threat(o: Vector2) -> void:
		if threat_dir == 0 or threat_k <= 0.02:
			return
		var pulse: float = 0.55 + 0.45 * sin(_t * (8.0 + threat_k * 10.0))
		var c := Color(WARN, (0.35 + 0.65 * threat_k) * pulse)
		var d: float = float(threat_dir)
		draw_arc(o, 198.0, PI * (0.5 - 0.5 * d) - 0.75, PI * (0.5 - 0.5 * d) + 0.75, 20, c, 6.0, true)
		for k in 3:
			var x: float = d * (222.0 + k * 26.0 - threat_k * 14.0)
			draw_polyline(PackedVector2Array([o + Vector2(x + d * 12.0, -20), o + Vector2(x, 0), o + Vector2(x + d * 12.0, 20)]), Color(c, c.a * (1.0 - k * 0.28)), 5.0, true)

	## Burbuja verde de protección: se enciende al parar cada orbe.
	func _bubble(o: Vector2, low: bool) -> void:
		if _guard <= 0.0:
			return
		var r: float = 192.0 + (1.0 - _guard) * 18.0
		if not low:
			draw_circle(o, r, Color(0.35, 1.0, 0.55, 0.12 * _guard))
		draw_arc(o, r, 0.0, TAU, 48, Color(0.65, 1.0, 0.75, 0.85 * _guard), 4.0, true)
		draw_arc(o, r - 12.0, PI * 1.1, PI * 1.9, 20, Color(1, 1, 1, 0.5 * _guard), 2.0, true)

	## Integridad: diez segmentos sobre la cápsula, de verde a ámbar y rojo.
	func _integrity(o: Vector2) -> void:
		var y: float = o.y - 86.0
		var on: int = int(ceilf(hp / 10.0))
		var col: Color = TRIM if hp > 60.0 else (WARN if hp > 30.0 else Color(1.0, 0.3, 0.25))
		draw_rect(Rect2(o.x - 92, y - 4, 184, 18), Color(0, 0.04, 0.02, 0.6))
		for i in 10:
			var lit: bool = i < on
			var a: float = 1.0 if lit else 0.18
			if lit and hp <= 30.0:
				a = 0.6 + 0.4 * sin(_t * 10.0)
			draw_rect(Rect2(o.x - 88 + i * 18, y, 14, 10), Color(col if lit else Color(0.5, 0.6, 0.55), a))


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


## Centro de coordinación de Oa: sala de operaciones a varias alturas. Al fondo, un
## ventanal al espacio por el que salen Linternas; galerías de operadores con
## consolas y tableros de actividad; en el centro, el mapa holográfico de sectores
## proyectado desde un estrado, con haces de datos que bajan a las cuatro consolas
## de la sala (conflicto, desastre, crimen, tecnología). Siluetas sin rasgos.
class CoordCenter extends Node2D:
	const TOP := -1400.0
	const MAP := Vector2(1700.0, -560.0)
	const MAP_R := 330.0
	const BAY := 350.0
	## Consolas de la sala: x, tipo, color del aviso y posición en el mapa (ángulo, radio).
	const DESKS := [
		[1000.0, 0, Color(1.0, 0.72, 0.3), 2.1, 0.45],
		[1700.0, 1, Color(1.0, 0.5, 0.25), 3.6, 0.8],
		[2300.0, 2, Color(1.0, 0.35, 0.35), 4.7, 0.35],
		[2900.0, 3, Color(0.75, 0.55, 1.0), 5.6, 0.7],
	]
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		# solo lo que cabe en pantalla, con el zoom real (el plano general abre a 0,62)
		var cam := get_viewport().get_camera_2d()
		var cx: float = cam.get_screen_center_position().x if cam != null else 1200.0
		var half: float = 1500.0
		if cam != null:
			half = get_viewport_rect().size.x * 0.5 / maxf(cam.zoom.x, 0.1) + 200.0
		var x0: float = cx - half
		var x1: float = cx + half
		var low: bool = Game.perf() >= 2
		draw_rect(Rect2(x0, TOP, x1 - x0, -TOP + 20.0), Color(0.014, 0.035, 0.034))
		_window(x0, x1, low)
		_boards(x0, x1, low)
		if not low:
			_tier(x0, x1, -620.0, 0.55, low)
		_tier(x0, x1, -300.0, 1.0, low)
		_lower_wall(x0, x1, low)
		_pillars(x0, x1, low)
		_map(low)
		for d: Array in DESKS:
			_desk(d, low)
		_floor(x0, x1, low)

	## Ventanal alto al espacio: estrellas, un planeta, torres de Oa y Linternas que salen.
	func _window(x0: float, x1: float, low: bool) -> void:
		var y0: float = -1320.0
		var y1: float = -900.0
		draw_rect(Rect2(x0, y0, x1 - x0, y1 - y0), Color(0.01, 0.02, 0.05))
		draw_rect(Rect2(x0, y1 - 120.0, x1 - x0, 120.0), Color(0.05, 0.2, 0.14, 0.35))
		var sx: float = floorf(x0 / 60.0) * 60.0
		while sx < x1:
			var h: int = absi(int(sx) * 7919) % 997
			var sy: float = y0 + 20.0 + float(h % 380)
			var tw: float = 0.5 + 0.5 * sin(t * (1.0 + float(h % 5)) + h)
			draw_rect(Rect2(sx + float(h % 50), sy, 3, 3), Color(0.8, 0.95, 1.0, 0.35 + 0.4 * tw))
			sx += 60.0
		var pl := Vector2(2600.0, -1180.0)
		draw_circle(pl, 150.0, Color(0.06, 0.12, 0.2))
		draw_arc(pl, 150.0, -2.4, 0.4, 32, Color(0.5, 0.85, 1.0, 0.45), 6.0, true)
		# torres de Oa a contraluz
		var k: int = int(floorf(x0 / 180.0))
		while k * 180.0 < x1:
			var h2: int = absi(k * 2654435) % 1000
			var tx: float = k * 180.0 + float(h2 % 90)
			var th: float = 80.0 + float(h2 % 220)
			draw_rect(Rect2(tx, y1 - th, 40.0 + float(h2 % 30), th), Color(0.02, 0.06, 0.05))
			draw_rect(Rect2(tx + 14.0, y1 - th - 10.0, 6, 10), Color(0.4, 1.0, 0.6, 0.5))
			k += 1
		# Linternas que despegan: estelas verdes que cruzan el ventanal
		if not low:
			for i in 5:
				var ph: float = fmod(t * 0.12 + i * 0.37, 1.0)
				var a: Vector2 = Vector2(lerpf(x0, x1, fmod(i * 0.29 + 0.1, 1.0)), y1 - 40.0)
				var b: Vector2 = a + Vector2(600.0 * (1.0 if i % 2 == 0 else -1.0), -380.0)
				var p: Vector2 = a.lerp(b, ph)
				var q: Vector2 = a.lerp(b, maxf(0.0, ph - 0.12))
				draw_line(q, p, Color(0.4, 1.0, 0.6, 0.5 * (1.0 - ph)), 4.0)
				draw_circle(p, 5.0, Color(0.8, 1.0, 0.85, 0.9 * (1.0 - ph)))
		# marcos del ventanal
		draw_rect(Rect2(x0, y1, x1 - x0, 30), Color(0.06, 0.13, 0.11))
		draw_rect(Rect2(x0, y0 - 30.0, x1 - x0, 30), Color(0.06, 0.13, 0.11))
		var fx: float = floorf(x0 / BAY) * BAY
		while fx < x1:
			draw_rect(Rect2(fx - 10.0, y0, 20, y1 - y0), Color(0.05, 0.11, 0.095))
			draw_line(Vector2(fx + 10.0, y0), Vector2(fx + 10.0, y1), Color(0.3, 0.75, 0.5, 0.15), 2.0)
			fx += BAY

	## Tableros de actividad en la pared: filas de sectores con luces y una gráfica viva.
	func _boards(x0: float, x1: float, low: bool) -> void:
		var bx: float = floorf(x0 / 700.0) * 700.0 + 120.0
		while bx < x1:
			if absf(bx + 230.0 - MAP.x) > MAP_R + 260.0:
				var r := Rect2(bx, -860.0, 460.0, 200.0)
				draw_rect(r, Color(0.02, 0.06, 0.05))
				draw_rect(r, Color(0.3, 0.8, 0.55, 0.35), false, 3.0)
				for row in (3 if low else 6):
					for col in 14:
						var h: int = absi(int(bx) * 31 + row * 97 + col * 13) % 1000
						var on: bool = fmod(t * (0.3 + float(h % 7) * 0.1) + float(h) * 0.01, 1.0) < 0.55
						var c := Color(0.35, 1.0, 0.6) if h % 11 != 0 else Color(1.0, 0.7, 0.3)
						draw_rect(Rect2(bx + 16.0 + col * 18.0, -840.0 + row * 20.0, 12, 10), Color(c, 0.75 if on else 0.15))
				var pts := PackedVector2Array()
				for i in 24:
					var v: float = sin(t * 2.0 + i * 0.6 + bx) * 0.5 + sin(t * 3.3 + i * 1.7) * 0.3
					pts.append(Vector2(bx + 280.0 + i * 7.0, -760.0 + v * (30.0 if not low else 10.0)))
				draw_polyline(pts, Color(0.5, 1.0, 0.75, 0.8), 2.0)
				draw_rect(Rect2(bx + 280.0, -840.0, 165.0, 24.0), Color(0.3, 0.9, 0.55, 0.25))
			bx += 700.0

	## Galería de operadores: losa, barandilla, consolas con pantalla y siluetas.
	func _tier(x0: float, x1: float, y: float, dim: float, low: bool) -> void:
		var floor_c := Color(0.06, 0.13, 0.11).lerp(Color(0.02, 0.05, 0.045), 1.0 - dim)
		draw_rect(Rect2(x0, y - 26.0, x1 - x0, 26.0), floor_c)
		draw_rect(Rect2(x0, y, x1 - x0, 40.0), Color(0.03, 0.07, 0.06))
		draw_line(Vector2(x0, y - 26.0), Vector2(x1, y - 26.0), Color(0.85, 0.75, 0.4, 0.3 * dim), 3.0)
		draw_line(Vector2(x0, y + 4.0), Vector2(x1, y + 4.0), Color(0.4, 1.0, 0.6, 0.35 * dim), 2.0)
		var step: float = 230.0
		var i: int = int(floorf(x0 / step))
		while i * step < x1:
			var px: float = i * step + 40.0
			var h: int = absi(i * 7349 + int(y)) % 1000
			var scr := Color(0.35, 1.0, 0.6)
			if h % 7 == 0:
				scr = Color(1.0, 0.72, 0.3)
			elif h % 5 == 0:
				scr = Color(0.5, 0.85, 1.0)
			var flick: float = 0.75 + 0.25 * sin(t * (2.0 + float(h % 3)) + h)
			# consola inclinada con pantalla
			draw_colored_polygon(PackedVector2Array([Vector2(px, y - 26.0), Vector2(px + 120.0, y - 26.0), Vector2(px + 110.0, y - 96.0), Vector2(px + 10.0, y - 96.0)]), Color(0.05, 0.1, 0.09))
			draw_rect(Rect2(px + 18.0, y - 90.0, 84.0, 50.0), Color(scr, 0.5 * dim * flick))
			if not low:
				draw_circle(Vector2(px + 60.0, y - 66.0), 70.0, Color(scr, 0.05 * dim))
				for ln in 3:
					var w: float = 20.0 + fmod(t * 30.0 + h + ln * 17.0, 50.0)
					draw_rect(Rect2(px + 24.0, y - 84.0 + ln * 14.0, w, 4.0), Color(1, 1, 1, 0.35 * dim))
			# operador sentado de espaldas (silueta encapuchada, sin rasgos)
			if h % 3 != 0:
				var ox: float = px + 60.0
				var oy: float = y - 26.0
				var body := Color(0.03, 0.06, 0.055)
				draw_colored_polygon(PackedVector2Array([Vector2(ox - 26.0, oy), Vector2(ox + 26.0, oy), Vector2(ox + 18.0, oy - 58.0), Vector2(ox - 18.0, oy - 58.0)]), body)
				draw_circle(Vector2(ox, oy - 72.0), 17.0, body)
				draw_arc(Vector2(ox, oy - 72.0), 17.0, -2.6, -0.5, 10, Color(scr, 0.55 * dim * flick), 2.5)
				draw_line(Vector2(ox - 18.0, oy - 58.0), Vector2(ox - 26.0, oy), Color(scr, 0.3 * dim), 2.0)
			# luz de estado en la barandilla
			var blink: bool = fmod(t * 0.8 + float(h) * 0.013, 1.0) < 0.5
			draw_rect(Rect2(px + 176.0, y + 14.0, 8.0, 8.0), Color(scr, (0.9 if blink else 0.2) * dim))
			i += 1

	## Pared baja tras la sala: paneles con juntas, una banda de luz con códigos de
	## sector que corren y bruma verde a ras de suelo.
	func _lower_wall(x0: float, x1: float, low: bool) -> void:
		draw_rect(Rect2(x0, -260.0, x1 - x0, 260.0), Color(0.022, 0.05, 0.045))
		var px: float = floorf(x0 / 175.0) * 175.0
		while px < x1:
			draw_line(Vector2(px, -258.0), Vector2(px, 0.0), Color(0.0, 0.0, 0.0, 0.35), 3.0)
			draw_line(Vector2(px + 3.0, -258.0), Vector2(px + 3.0, 0.0), Color(0.3, 0.75, 0.5, 0.08), 1.0)
			draw_rect(Rect2(px + 22.0, -230.0, 130.0, 60.0), Color(0.035, 0.075, 0.065))
			px += 175.0
		draw_rect(Rect2(x0, -150.0, x1 - x0, 22.0), Color(0.05, 0.16, 0.11))
		draw_line(Vector2(x0, -150.0), Vector2(x1, -150.0), Color(0.5, 1.0, 0.7, 0.45), 2.0)
		draw_line(Vector2(x0, -128.0), Vector2(x1, -128.0), Color(0.5, 1.0, 0.7, 0.25), 2.0)
		# códigos de sector: bloques que se desplazan por la banda
		var off: float = fmod(t * 60.0, 90.0)
		var k0: int = int(floorf(x0 / 90.0))
		var k1: int = int(ceilf(x1 / 90.0)) + 1
		for k in range(k0, k1):
			var h: int = absi(k * 131) % 100
			var w: float = 14.0 + float(h % 40)
			var c := Color(0.5, 1.0, 0.7, 0.55) if h % 9 != 0 else Color(1.0, 0.75, 0.35, 0.7)
			draw_rect(Rect2(k * 90.0 - off, -144.0, w, 10.0), c)
		if not low:
			for k in 3:
				draw_rect(Rect2(x0, -60.0 + k * 20.0, x1 - x0, 80.0 - k * 20.0), Color(0.3, 0.9, 0.55, 0.025))

	## Pilares con franjas de luz que ordenan la sala en crujías.
	func _pillars(x0: float, x1: float, low: bool) -> void:
		var px: float = floorf(x0 / 700.0) * 700.0 - 40.0
		while px < x1:
			if absf(px - MAP.x) > MAP_R + 80.0:
				draw_rect(Rect2(px - 34.0, TOP, 68.0, -TOP), Color(0.045, 0.1, 0.085))
				draw_line(Vector2(px - 14.0, -1300.0), Vector2(px - 14.0, -20.0), Color(0.3, 0.8, 0.55, 0.2), 3.0)
				var pulse: float = fmod(t * 0.35 + px * 0.001, 1.0)
				draw_rect(Rect2(px - 18.0, lerpf(-40.0, -1280.0, pulse), 8.0, 60.0), Color(0.6, 1.0, 0.75, 0.6))
				if not low:
					draw_circle(Vector2(px, -880.0), 60.0, Color(0.4, 1.0, 0.6, 0.06))
			px += 700.0

	## Mapa holográfico de sectores: espiral que gira, retícula, sectores en alerta y el 2814.
	func _map(low: bool) -> void:
		var c := MAP
		var base := Vector2(c.x, -10.0)
		# cono de proyección desde el estrado
		draw_colored_polygon(PackedVector2Array([base + Vector2(-90, 0), base + Vector2(90, 0), c + Vector2(MAP_R * 0.9, 60), c + Vector2(-MAP_R * 0.9, 60)]), Color(0.4, 1.0, 0.65, 0.06))
		if not low:
			for k in 4:
				draw_circle(c, MAP_R * (1.25 - k * 0.12), Color(0.35, 1.0, 0.6, 0.025))
		draw_circle(c, MAP_R, Color(0.03, 0.12, 0.09, 0.55))
		for r in 4:
			draw_arc(c, MAP_R * (0.25 + r * 0.25), 0, TAU, 64, Color(0.4, 1.0, 0.65, 0.18 + 0.1 * float(r == 3)), 2.0, true)
		for k in 12:
			var a: float = k * TAU / 12.0 + t * 0.03
			draw_line(c, c + Vector2(cos(a), sin(a)) * MAP_R, Color(0.4, 1.0, 0.65, 0.1), 1.5)
		# brazos de la galaxia (puntos en espiral que giran despacio)
		var n: int = 90 if low else 240
		for i in n:
			var f: float = float(i) / float(n)
			var arm: int = i % 3
			var ang: float = f * 9.0 + arm * TAU / 3.0 + t * 0.06
			var rad: float = MAP_R * (0.08 + 0.88 * f)
			var j: float = sin(i * 12.9898) * 14.0
			var p: Vector2 = c + Vector2(cos(ang), sin(ang)) * (rad + j)
			var sz: float = 4.0 + 3.0 * (1.0 - f)  # puntos diminutos: un rectángulo basta
			draw_rect(Rect2(p.x - sz * 0.5, p.y - sz * 0.5, sz, sz), Color(0.6, 1.0, 0.8, 0.25 + 0.45 * (1.0 - f)))
		draw_circle(c, 26.0, Color(0.85, 1.0, 0.9, 0.55))
		draw_circle(c, 12.0, Color(1, 1, 1, 0.9))
		# sector 2814 (el de Hal): parpadea en blanco verdoso
		var s2814: Vector2 = c + Vector2(cos(0.3 + t * 0.06), sin(0.3 + t * 0.06)) * MAP_R * 0.62
		var b: float = 0.5 + 0.5 * sin(t * 4.0)
		draw_circle(s2814, 9.0 + 5.0 * b, Color(0.8, 1.0, 0.85, 0.4 + 0.5 * b))
		draw_arc(s2814, 22.0 + 10.0 * b, 0, TAU, 24, Color(0.8, 1.0, 0.85, 0.6 * (1.0 - b)), 2.0, true)
		# sectores con aviso: pulso de color y haz de datos hasta su consola
		for d: Array in DESKS:
			var col: Color = d[2]
			var sp: Vector2 = c + Vector2(cos(float(d[3]) + t * 0.06), sin(float(d[3]) + t * 0.06)) * MAP_R * float(d[4])
			var pr: float = fmod(t * 0.9 + float(d[1]) * 0.25, 1.0)
			draw_circle(sp, 7.0, Color(col, 0.95))
			draw_arc(sp, 8.0 + 30.0 * pr, 0, TAU, 24, Color(col, 0.8 * (1.0 - pr)), 2.0, true)
			var dst := Vector2(float(d[0]), -250.0)
			var mid: Vector2 = (sp + dst) * 0.5 + Vector2(0, -60.0)
			var pts := PackedVector2Array()
			for k in 13:
				var u: float = k / 12.0
				pts.append(sp.lerp(mid, u).lerp(mid.lerp(dst, u), u))
			draw_polyline(pts, Color(col, 0.25), 2.0, true)
			if not low:
				for k2 in 3:
					var u2: float = fmod(t * 0.5 + k2 / 3.0 + float(d[1]) * 0.1, 1.0)
					var q: Vector2 = sp.lerp(mid, u2).lerp(mid.lerp(dst, u2), u2)
					draw_circle(q, 4.0, Color(col, 0.85))
		draw_arc(c, MAP_R, 0, TAU, 80, Color(0.5, 1.0, 0.7, 0.7), 4.0, true)
		draw_arc(c, MAP_R + 14.0, t * 0.2, t * 0.2 + 2.0, 24, Color(0.5, 1.0, 0.7, 0.5), 3.0, true)
		draw_arc(c, MAP_R + 14.0, t * 0.2 + PI, t * 0.2 + PI + 2.0, 24, Color(0.5, 1.0, 0.7, 0.5), 3.0, true)

	## Consola de sala junto a cada punto de consulta, con su pantalla holográfica.
	func _desk(d: Array, low: bool) -> void:
		var x: float = d[0]
		var col: Color = d[2]
		var y: float = -20.0
		draw_colored_polygon(PackedVector2Array([Vector2(x - 110, y), Vector2(x + 110, y), Vector2(x + 90, y - 70), Vector2(x - 90, y - 70)]), Color(0.05, 0.11, 0.095))
		draw_line(Vector2(x - 90, y - 70), Vector2(x + 90, y - 70), Color(col, 0.6), 3.0)
		for k in 6:
			var on: bool = fmod(t * 1.5 + k * 0.4 + x * 0.01, 1.0) < 0.6
			draw_rect(Rect2(x - 80.0 + k * 28.0, y - 40.0, 14, 8), Color(col if k % 2 == 0 else Color(0.4, 1.0, 0.6), 0.85 if on else 0.2))
		# pantalla flotante con el icono del tipo de aviso
		var sc := Vector2(x, y - 190.0 + sin(t * 1.2 + x) * 4.0)
		if not low:
			draw_circle(sc, 110.0, Color(col, 0.05))
		draw_rect(Rect2(sc.x - 85.0, sc.y - 60.0, 170.0, 120.0), Color(col, 0.12))
		draw_rect(Rect2(sc.x - 85.0, sc.y - 60.0, 170.0, 120.0), Color(col, 0.7), false, 2.0)
		draw_line(Vector2(x - 40.0, y - 70.0), sc + Vector2(-50.0, 60.0), Color(col, 0.2), 2.0)
		draw_line(Vector2(x + 40.0, y - 70.0), sc + Vector2(50.0, 60.0), Color(col, 0.2), 2.0)
		var a: float = 0.85
		match int(d[1]):
			0:  # conflicto entre dos mundos
				draw_circle(sc + Vector2(-38, 0), 18.0, Color(col, a))
				draw_circle(sc + Vector2(38, 0), 18.0, Color(col, a))
				var off: float = sin(t * 3.0) * 6.0
				draw_line(sc + Vector2(-14, -12 + off), sc + Vector2(14, 12 - off), Color(1, 1, 1, a), 3.0)
				draw_line(sc + Vector2(-14, 12 - off), sc + Vector2(14, -12 + off), Color(1, 1, 1, a), 3.0)
			1:  # desastre: estrella con llamaradas
				draw_circle(sc, 22.0, Color(col, a))
				for k in 8:
					var an: float = k * TAU / 8.0 + t * 0.8
					var ln: float = 34.0 + 10.0 * sin(t * 4.0 + k)
					draw_line(sc + Vector2(cos(an), sin(an)) * 26.0, sc + Vector2(cos(an), sin(an)) * ln, Color(col, a), 3.0)
			2:  # crimen: red de nodos
				var nodes := [Vector2(-50, -25), Vector2(-10, 20), Vector2(30, -30), Vector2(55, 15), Vector2(0, -10)]
				for k in nodes.size():
					for k2 in range(k + 1, nodes.size()):
						if (k + k2) % 2 == 1:
							draw_line(sc + nodes[k], sc + nodes[k2], Color(col, 0.5), 2.0)
				for k in nodes.size():
					var hot: bool = int(t * 2.0) % nodes.size() == k
					draw_circle(sc + nodes[k], 7.0 if hot else 5.0, Color(1, 1, 1, a) if hot else Color(col, a))
			3:  # tecnología peligrosa: hexágono con aviso
				var hex := PackedVector2Array()
				for k in 7:
					var an2: float = k * TAU / 6.0 + PI / 6.0
					hex.append(sc + Vector2(cos(an2), sin(an2)) * 34.0)
				draw_polyline(hex, Color(col, a), 3.0)
				var bl: float = 0.5 + 0.5 * sin(t * 5.0)
				draw_rect(Rect2(sc.x - 3, sc.y - 18, 6, 22), Color(1, 1, 1, 0.5 + 0.5 * bl))
				draw_circle(sc + Vector2(0, 14), 4.0, Color(1, 1, 1, 0.5 + 0.5 * bl))
		# barra de progreso de la operación
		var prog: float = fmod(t * 0.08 + float(d[1]) * 0.3, 1.0)
		draw_rect(Rect2(sc.x - 70.0, sc.y + 44.0, 140.0 * prog, 6.0), Color(1, 1, 1, 0.6))

	## Suelo: pasillo luminoso, estrado del proyector y reflejo del mapa.
	func _floor(x0: float, x1: float, low: bool) -> void:
		draw_rect(Rect2(x0, 70, x1 - x0, 110), Color(0.02, 0.09, 0.06, 0.5))
		draw_line(Vector2(x0, 70), Vector2(x1, 70), Color(0.85, 0.75, 0.4, 0.22), 3.0)
		draw_line(Vector2(x0, 180), Vector2(x1, 180), Color(0.85, 0.75, 0.4, 0.22), 3.0)
		# pulsos de datos que recorren el suelo hacia el estrado
		if not low:
			for k in 8:
				var u: float = fmod(t * 0.25 + k / 8.0, 1.0)
				var side: float = -1.0 if k % 2 == 0 else 1.0
				var px: float = MAP.x + side * (1.0 - u) * 1400.0
				draw_rect(Rect2(px - 30.0, 122.0, 60.0, 6.0), Color(0.5, 1.0, 0.7, 0.45 * u))
		draw_set_transform(Vector2(MAP.x, 40.0), 0.0, Vector2(1.0, 0.28))
		draw_circle(Vector2.ZERO, 230.0, Color(0.05, 0.15, 0.11))
		draw_arc(Vector2.ZERO, 230.0, 0, TAU, 48, Color(0.85, 0.75, 0.4, 0.4), 8.0, true)
		draw_arc(Vector2.ZERO, 150.0, 0, TAU, 48, Color(0.4, 1.0, 0.6, 0.55 + 0.2 * sin(t * 2.0)), 10.0, true)
		draw_arc(Vector2.ZERO, 70.0, 0, TAU, 32, Color(0.7, 1.0, 0.8, 0.8), 12.0, true)
		draw_set_transform(Vector2(MAP.x, 150.0), 0.0, Vector2(1.0, 0.22))
		draw_circle(Vector2.ZERO, MAP_R, Color(0.4, 1.0, 0.65, 0.05))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
