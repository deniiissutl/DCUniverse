extends LevelBase
## CAPÍTULO 2 · VOLUNTAD ES PODER (2007, Oa). Ver docs/CAPITULO_02.md.
##
## Continúa justo después del Capítulo 1 (Hal sale de la Tierra rumbo a Oa).
## Canon: los Guardianes explican la muerte de Abin Sur sin revelar amenazas
## futuras; Sinestro es un mentor exigente y respetado (nada de su caída);
## Arisia no está en Oa en 2007; Hal no vuelve a la Tierra.
##
## Fases (5 actos):
##   I   viaje (vuelo guiado por el espacio) → llegada (exploración libre en la
##       plataforma de recepción de Oa)
##   II  camara (Cámara de los Guardianes y presentación de Sinestro)
##   III kilowog (presentación) → construcciones (prueba a) → circuito (prueba b,
##       vuelo guiado con aceleración y frenado) → combate (prueba c)
##   IV  duelo (contra Sinestro, que acaba ganando)
##   V   descanso (instalaciones de Oa) → noche (alojamientos) → fin

const BG_SPACE := 0
const BG_OA := 1
const BG_FAR := 2
const BG_NEAR := 3
const DUSK := Color(0.62, 0.72, 0.86)

## Prueba de construcciones: foso con campo inhibidor y barrera final.
const PIT := Vector2(1500, 1980)
const FIELD := Vector2(1300, 2120)
const WALL_X := 4300.0
## Circuito de vuelo: velocidad base y límites de los anillos ámbar y azules.
const FLY_BASE := 900.0
const FAST_SPEED := 1240.0
const SLOW_SPEED := 760.0

var kilowog: Npc = null
var sinestro_npc: Npc = null
var sinestro: SinestroBoss = null
var guardians: Array = []
var _decor: Array = []          # nodos de decorado de la fase actual
var _npcs: Array = []           # personajes de la fase actual (no golpeables)
var _fliers: Fliers = null
var step: int = 0               # paso de la prueba actual
var _goal: Dictionary = {}      # contadores del paso (esquivas, bloqueos...)
var _reflects: int = 0
var _talked: Dictionary = {}
var pois_total: int = 0
var pois_found: int = 0
var _end_card: CanvasLayer = null
var _year_card: CanvasLayer = null
var _duel_over: bool = false
var _creative: int = -1         # construcción con la que Hal rompe la barrera


func _bg_layers() -> Array:
	return [
		# espacio: 2048x1152 a escala 1.9 cubre de y=-900 a y=1290 (pantalla entera
		# también con la cámara alejada; antes quedaba una franja vacía abajo)
		["res://assets/art/espacio.png", Vector2(0.04, 0.05), Vector2(-400, -900), Vector2(2048, 0), 1.9],
		# Oa a lo lejos: fija en pantalla, crece durante el viaje (ver _approach_oa)
		["res://assets/art/planeta.png", Vector2(0.0, 0.0), Vector2(1300, 160), Vector2(0, 0), 0.4],
		["res://assets/art/oa_ciudad.png", Vector2(0.18, 0.25), Vector2(0, 40), Vector2(2400, 0), 1.0],
		["res://assets/art/oa_cerca.png", Vector2(0.38, 0.45), Vector2(0, 230), Vector2(2400, 0), 1.0, true],
	]


## Hal llega del Capítulo 1: anillo, traje, vuelo, PUÑO, ESCUDO y PROPULSOR.
func _configure_hal(h: Hal) -> void:
	h.has_ring = true
	h.can_fly = true
	h.unlocked = [0, 2, 5]
	h.construct = 0
	h.set_suited(true)
	h.max_alt = 700.0


var _land_tw: Tween = null      # planeo del aterrizaje (se corta si se salta)


func _setup() -> void:
	lines = {
		"guard": ["KILOWOG", "¡Rebota, poozer! Rompe esa guardia con algo PESADO.", 3.0],
		"guard_ok": ["KILOWOG", "¡Eso es!", 1.6],
		"barrier_bounce": ["KILOWOG", "¿Golpecitos? Esa barrera pide algo más grande. Sorpréndeme.", 3.2],
		"will_empty": ["KILOWOG", "Sin voluntad no hay construcción. ¡Respira y concéntrate!", 2.8],
		"dead": ["KILOWOG", "¡Arriba, poozer! Otra vez.", 2.2],
		"platform_ok": ["KILOWOG", "¡Eso es! Constrúyete el camino.", 2.4],
		"reflect": ["KILOWOG", "¡Devuélveselo! Así se usa un escudo.", 2.4],
		"all_constructs": ["KILOWOG", "Las seis construcciones. Empiezas a pensar como un Linterna.", 3.0],
	}
	_cielo = CieloProfundo.new(self, _bg[BG_SPACE], _bg.slice(BG_FAR))   # antes: los Linternas pasan por delante
	_fliers = Fliers.new()
	_fliers.z_index = -99
	add_child(_fliers)
	_start_phase(String(Game.get_meta("gl_cap2_fase", "viaje")))
	if Game.has_meta("gl_cap2_fase"):
		Game.remove_meta("gl_cap2_fase")


func results_info() -> Dictionary:
	return {"title": "CAPÍTULO 2 COMPLETADO", "sub": "Voluntad es poder", "key": "cap2", "replay": "res://scenes/Cap02.tscn", "next": "res://scenes/Cap03.tscn", "next_label": "Capítulo 3", "next_mission": "cap3"}


# ---------------------------------------------------------------- fondo y suelo

## Cielo: el espacio en el viaje; en Oa, el espacio teñido tras las torres.
var _hora: String = ""
var _cielo: CieloProfundo = null


func _sky(which: String) -> void:
	_hora = which
	match which:
		"space":
			set_bg_visible(BG_SPACE, true)
			set_bg_visible(BG_OA, true)
			set_bg_visible(BG_FAR, false)
			set_bg_visible(BG_NEAR, false)
			tint_bg(BG_SPACE, Color.WHITE)
			RenderingServer.set_default_clear_color(Color(0.01, 0.015, 0.03))
		_:
			set_bg_visible(BG_SPACE, true)
			set_bg_visible(BG_OA, false)
			set_bg_visible(BG_FAR, true)
			set_bg_visible(BG_NEAR, true)
			var k: Color = {"oa": Color(0.75, 1.0, 0.85), "dusk": DUSK}.get(which, Color(0.42, 0.52, 0.72))
			tint_bg(BG_SPACE, k)
			tint_bg(BG_FAR, Color.WHITE.lerp(k, 0.5))
			tint_bg(BG_NEAR, Color.WHITE.lerp(k, 0.6).darkened(0.1))
			RenderingServer.set_default_clear_color(Color(0.01, 0.04, 0.03) if which == "oa" else Color(0.01, 0.02, 0.04))
	if _cielo != null:
		_cielo.poner(which)


func perfil_ambiente() -> String:
	if phase == "camara":
		return "oa_sala"
	return {"oa": "oa_dia", "dusk": "oa_ocaso", "night": "oa_noche"}.get(_hora, "")


func _floor_visible() -> bool:
	return not hal.guided


## Suelo: losas de la Cámara de los Guardianes; en el resto, plataformas de Oa.
func _draw_ground(a: float, b: float, back: float, front: float) -> void:
	if phase != "camara":
		super._draw_ground(a, b, back, front)
		return
	_floor.draw_rect(Rect2(a, back, b - a, front - back), Color(0.03, 0.05, 0.06))
	for i in 5:
		var y: float = back + (front - back) * (float(i) / 4.0)
		_floor.draw_line(Vector2(a, y), Vector2(b, y), Color(0.4, 0.8, 1.0, 0.05 + i * 0.01), 2.0)
	# emblema del Cuerpo grabado en el centro de la sala
	_floor.draw_set_transform(Vector2(1000, (back + front) * 0.5), 0.0, Vector2(1.0, 0.22))
	_floor.draw_arc(Vector2.ZERO, 420.0, 0, TAU, 64, Color(0.35, 1.0, 0.6, 0.35), 10.0, true)
	_floor.draw_arc(Vector2.ZERO, 250.0, 0, TAU, 64, Color(0.35, 1.0, 0.6, 0.25), 18.0, true)
	_floor.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_floor.draw_rect(Rect2(a, front, b - a, 26), Color(0.04, 0.1, 0.12))
	_floor.draw_line(Vector2(a, front), Vector2(b, front), Color(0.5, 0.9, 1.0, 0.6), 3.0)


func _draw_bounds(back: float, front: float) -> void:
	if phase in ["construcciones", "combate", "duelo"]:
		super._draw_bounds(back, front)


# ---------------------------------------------------------------- fases

func _start_phase(p: String) -> void:
	phase = p
	phase_t = 0.0
	hud.objective = ""
	hud.prompt = ""
	hud.quita_pista()
	# cada fase empieza con el control libre (el final del duelo bloqueaba con
	# lock_input(99) y el descanso arrancaba sin movimiento)
	unlock_input()
	if _land_tw != null and _land_tw.is_valid():
		_land_tw.kill()
	match p:
		"viaje":
			_phase_viaje()
		"llegada":
			_phase_llegada()
		"camara":
			_phase_camara()
		"kilowog":
			_phase_kilowog()
		"construcciones":
			_phase_construcciones()
		"circuito":
			_phase_circuito()
		"aterrizaje":
			_phase_aterrizaje()
		"combate":
			_phase_combate()
		"duelo":
			_phase_duelo()
		"descanso":
			_phase_descanso()
		"noche":
			_phase_noche()
	_floor.queue_redraw()


func _phase_process(delta: float) -> void:
	match phase:
		"viaje":
			run_guided()
			_approach_oa()
		"llegada":
			if hal.wx > 3880.0 and not cine.active:
				_start_phase("camara")
		"construcciones":
			_constructs_process()
		"circuito":
			# → acelera, ← frena (el anillo responde a la voluntad de Hal)
			var ix: float = Input.get_axis("move_left", "move_right") if input_enabled() else 0.0
			guided_speed = move_toward(guided_speed, FLY_BASE + ix * 480.0, 900.0 * delta)
			run_guided()
		"combate":
			_combat_process(delta)
		"duelo":
			if not _duel_over and sinestro != null and hal.hp < hal.max_hp * 0.2 and not cine.active:
				_end_duel()
		"descanso":
			_rest_process()


## Limpia lo que deja una fase: decorado, personajes, enemigos y objetos.
func _clear_stage() -> void:
	clear_enemies()
	clear_guided_props()
	end_guided()
	for n in _decor + _npcs + guardians:
		if is_instance_valid(n):
			n.queue_free()
	_decor.clear()
	_npcs.clear()
	guardians.clear()
	kilowog = null
	sinestro_npc = null
	if sinestro != null and is_instance_valid(sinestro):
		sinestro.queue_free()
	sinestro = null
	boss = null
	hud.boss = null
	for c in world.get_children():
		if c is Prop:
			interactables.erase(c)
			c.queue_free()
	pits = []
	field = Vector2(-1, -1)
	platforms.clear()
	targets.clear()
	walls.clear()


func _place_hal(x: float, z: float, a: float = 0.0) -> void:
	hal.guided = false
	hal.state = "free"
	hal.rig.visible = true
	hal.rig.root_rot = 0.0
	hal.wx = x
	hal.wz = z
	hal.alt = a
	hal.vx = 0.0
	hal.vz = 0.0
	hal.valt = 0.0
	hal.facing = 1
	hal.auto_x = INF
	cam.position.x = x + 200.0
	cam.reset_smoothing()


# ---------------------------------------------------------------- I. viaje y llegada

## Rumbo a Oa: el anillo informa del sector, del Cuerpo y de Oa mientras Hal
## cruza el espacio. Oa aparece y crece hasta llenar la pantalla.
func _phase_viaje() -> void:
	_clear_stage()
	_sky("space")
	guided_speed = 1100.0
	ring_scale = 1.0
	rings_total = 0
	rings_taken = 0
	var events: Array = []
	var ev := func(t: float, f: Callable) -> void: events.append([t, f])
	ev.call(0.6, func() -> void: say("ANILLO", "Rumbo fijado: Oa. Tiempo estimado: indeterminado para un humano.", 3.0))
	ev.call(4.0, func() -> void: say("HAL", "¿Cuánto es «indeterminado»?", 2.0))
	ev.call(6.6, func() -> void: say("ANILLO", "Sector 2814: tu sector. Uno de los 3600 que protege el Cuerpo de Green Lantern.", 3.6))
	ev.call(10.8, func() -> void: say("ANILLO", "Cada sector tiene sus Linternas. Responden ante los Guardianes del Universo.", 3.4))
	ev.call(14.8, func() -> void: say("HAL", "Una fuerza de paz intergaláctica... Y yo hace un rato pilotaba un caza.", 3.2))
	ev.call(18.6, func() -> void: say("ANILLO", "Oa: centro del universo conocido. Sede del Cuerpo y de la Batería Central de Poder.", 3.6))
	# un aro cada 2.8 s (unos 3100 px): uno en pantalla cada vez, en una franja
	# media que no tapa el diálogo (arriba) ni la ayuda de controles (abajo)
	var alts: Array = [360.0, 460.0, 280.0, 420.0, 320.0, 480.0, 380.0]
	for i in alts.size():
		ev.call(1.6 + i * 2.8, spawn_ring.bind(float(alts[i])))
	ev.call(23.0, func() -> void: say("HAL", "Vaya...", 1.6))
	ev.call(25.0, func() -> void: _land_on_oa())
	begin_guided(30000.0, events, 420.0)
	hud.objective = "Rumbo a Oa"
	hud.hint("guided")
	Sfx.tema("oa_2007", 0.5)
	Sfx.ambient("amb_espacio")
	lock_input(0.4)


## Oa crece en el horizonte durante el viaje.
func _approach_oa() -> void:
	if _bg.size() <= BG_OA:
		return
	var spr: Sprite2D = (_bg[BG_OA] as Node).get_child(0)
	var k: float = clampf(phase_t / 24.0, 0.0, 1.0)
	var e: float = k * k
	var sc: float = lerpf(0.25, 2.4, e)
	spr.scale = Vector2(sc, sc)
	spr.position = Vector2(lerpf(1450.0, 700.0, e), lerpf(220.0, 40.0, e))


## Aterrizaje en la plataforma de recepción: fundido y Hal baja flotando.
func _land_on_oa() -> void:
	if phase != "viaje":
		return
	Game.flash_fade(1.0)
	_start_phase("llegada")


func _phase_llegada() -> void:
	_clear_stage()
	_sky("oa")
	bounds = Vector2(0, 4100)
	_place_hal(600.0, 150.0, 460.0)
	hal.state = "cutscene"
	hal.rig.set_pose(Hal.POSES["hover"], 4.0)
	_build_oa_decor(true)
	# Linternas de servicio en la plataforma (sin diálogo propio)
	_add_npc("alien", 2350.0, 40.0, -1, {"especie": "escamado"})
	_add_npc("alien", 2560.0, 70.0, -1, {"especie": "pez"})
	pois_total = 3
	pois_found = 0
	add_poi("bateria", 1400.0, 120.0, "Contemplar la Batería Central").set_meta("look", "glow")
	add_poi("linternas", 2450.0, 150.0, "Observar a los Linternas").set_meta("look", "none")
	add_poi("torres", 3300.0, 200.0, "Asomarse al borde").set_meta("look", "none")
	_fliers.active = true
	Sfx.tema("oa_2007", 1.0)
	Sfx.ambient("amb_oa")
	var tw := create_tween()
	tw.tween_property(hal, "alt", 0.0, 2.2).set_trans(Tween.TRANS_SINE)
	cine.play([
		["cam", 900.0, 470.0, 0.82, 1.2],
		["call", func() -> void: _show_year_card()],
		["wait", 2.4],
		["call", func() -> void:
			hal.state = "free"
			hal.rig.set_pose(Hal.POSES["idle"], 4.0)],
		["line", "HAL", "Oa...", 1.8],
		["line", "HAL", "Vale. Esto no se parece en nada a la base de Ferris."],
		["line", "ANILLO", "Plataforma de recepción. Preséntate ante los Guardianes en la Cámara Central."],
		["cam_free"],
	], func() -> void:
		hud.objective = "Explora la plataforma · después, la Cámara de los Guardianes"
		hud.hint("walk"))


func on_interact(id: String, p: Prop) -> void:
	match id:
		"bateria", "linternas", "torres":
			pois_found += 1
			add_score("explore", 300)
			burst("ring", p.wx, p.wz, 0.0, Color(0.5, 1.0, 0.7), 0.6)
			match id:
				"bateria":
					say("HAL", "Así que de ahí sale la energía de todos los anillos. Parece... viva.", 3.4)
					say("ANILLO", "Batería Central de Poder. Fuente de la luz verde de la voluntad.", 3.2)
				"linternas":
					say("HAL", "Ninguno se parece a otro. Y todos llevan el mismo anillo.", 3.0)
				"torres":
					say("HAL", "Ciudades enteras de luz... Kilómetros hacia abajo. Mejor no mirar mucho rato.", 3.4)
		"hablar_kilowog":
			_talk_kilowog()
		"hablar_sinestro":
			_talk_sinestro()
		"alojamiento":
			_start_phase("noche")


# ---------------------------------------------------------------- II. Cámara de los Guardianes

func _phase_camara() -> void:
	_clear_stage()
	_sky("night")
	bounds = Vector2(0, 2000)
	_place_hal(420.0, 190.0)
	var ch := Chamber.new()
	ch.z_index = -60
	world.add_child(ch)
	_decor.append(ch)
	# los Guardianes, sobre sus podios al fondo de la sala
	for i in 5:
		var g := Npc.new()
		g.level = self
		var gr := GuardianRig.new()
		gr.elder = i == 2
		g.rig = gr
		g.wx = Chamber.PODIUMS[i]
		g.wz = 4.0
		g.alt = Chamber.PODIUM_H
		g.facing = 1    # vista frontal: miran todos a la cámara
		g.draw_shadow = false
		g.pose = {"lean": -0.05, "head": 0.05, "l_sh": 0.35, "l_el": 1.3, "r_sh": 0.4, "r_el": 1.35, "l_hip": 0.0, "l_knee": 0.0, "r_hip": 0.0, "r_knee": 0.0, "drop": 0.0}
		world.add_child(g)
		guardians.append(g)
	_fliers.active = false
	Sfx.music("", 1.5)
	cine.play([
		["cam", 1000.0, 420.0, 0.78, 1.0],
		["walk", 860.0],
		["wait", 0.6],
		["line", "ANCIANO", "Hal Jordan, de la Tierra. El anillo de Abin Sur te ha traído ante nosotros."],
		["line", "HAL", "Así que vosotros sois los que mandan aquí."],
		["line", "TRADICIONALISTA", "Somos los Guardianes del Universo. Desde Oa velamos por los 3600 sectores."],
		["cam", 1000.0, 360.0, 0.9, 1.2],
		["line", "MEDIADOR", "Abin Sur cayó cumpliendo su misión. Protegió el Sector 2814 hasta su último aliento."],
		["line", "HAL", "Lo vi morir. Me dijo que el anillo me había elegido."],
		["line", "TRADICIONALISTA", "El anillo elige. El Cuerpo forma. Un Green Lantern protege la vida, mantiene el orden y responde ante Oa."],
		["line", "INVESTIGADOR", "Nunca un humano ha portado un anillo. Tu voluntad es grande... pero aún no tiene forma."],
		["line", "REFORMISTA", "Quizá por eso te eligió. El Cuerpo también necesita voluntades que aún no conocemos."],
		["line", "PRAGMATICO", "La voluntad se mide en resultados. Veremos los tuyos."],
		["line", "ANCIANO", "Serás entrenado. Thaal Sinestro supervisará tu formación."],
		["call", func() -> void: _sinestro_enters()],
		["cam", 760.0, 500.0, 1.05, 1.4],
		["wait", 1.6],
		["line", "SINESTRO", "Abin Sur era mi amigo. Y uno de los mejores Linternas que ha tenido este Cuerpo."],
		["line", "SINESTRO", "Su anillo te ha elegido. Eso no te convierte en uno de nosotros. Todavía no."],
		["line", "HAL", "Encantado de conocerte a ti también."],
		["line", "SINESTRO", "Aquí no se viene a caer bien, Jordan. Se viene a estar a la altura del anillo."],
		["line", "SINESTRO", "Kilowog te espera en el centro de entrenamiento. Yo veré los resultados."],
		["line", "ANCIANO", "Ve, Hal Jordan. La voluntad se demuestra."],
		["fade", 1.0],
	], func() -> void: _start_phase("kilowog"))


func _sinestro_enters() -> void:
	var s := _add_npc("sinestro", 120.0, 140.0, 1)
	sinestro_npc = s
	s.walk_to(700.0, 360.0)
	hal.facing = -1


# ---------------------------------------------------------------- III. entrenamiento

func _phase_kilowog() -> void:
	_clear_stage()
	_sky("oa")
	bounds = Vector2(0, 5400)
	_place_hal(700.0, 150.0)
	_build_oa_decor(false)
	kilowog = _add_npc("kilowog", 1050.0, 120.0, -1)
	_fliers.active = true
	Sfx.tema("entrenamiento", 0.4)
	Sfx.ambient("amb_oa")
	cine.play([
		["cam", 900.0, 470.0, 0.95, 1.4],
		["line", "KILOWOG", "¡Así que tú eres el poozer de la Tierra!"],
		["line", "HAL", "¿Poozer?"],
		["line", "KILOWOG", "Significa «el que no sabe nada». Soy Kilowog. Aquí se entrena a los reclutas... y sobreviven los que aprenden."],
		["line", "KILOWOG", "Tres pruebas: construcciones, vuelo y combate. Sinestro quiere un informe de cada una."],
		["line", "HAL", "Sin presión, entonces."],
		["line", "KILOWOG", "¡Ja! Me caes bien. Eso no te va a ayudar."],
		["cam_free"],
	], func() -> void: _start_phase("construcciones"))


## Prueba a) construcciones y energía: plataforma sobre un foso sin vuelo,
## escudo que devuelve disparos, cañón contra drones, ataque y defensa
## alternos y una construcción propia de Hal contra una barrera.
func _phase_construcciones() -> void:
	if kilowog == null:
		_clear_stage()
		_sky("oa")
		_build_oa_decor(false)
		kilowog = _add_npc("kilowog", 1050.0, 120.0, -1)
	bounds = Vector2(0, 5400)
	hud.objective = "Prueba 1 · Construcciones"
	Sfx.tema("entrenamiento", 0.8)
	step = 0
	_next_construct_step()


func _next_construct_step() -> void:
	step += 1
	_goal = {}
	phase_t = 0.0
	match step:
		1:
			hal.unlock(4)
			hal.set_construct(4)
			pits = [PIT]
			field = FIELD
			for w in walls:
				if is_instance_valid(w):
					w.queue_free()
			walls.clear()
			var b := add_prop("barrier", WALL_X, 130.0, 0.0)
			# cae al primer golpe válido (martillo o caza pesado): sin golpes extra
			b.hp = 1.0
			_move_kilowog(1150.0, -1)
			cine.play([
				["line", "KILOWOG", "Construcción nueva: PLATAFORMA. Ahí delante el campo te corta el vuelo. Constrúyete el camino."],
				["call", func() -> void: hud.hint("platform")],
			], Callable(), false)
		2:
			_reflects = 0
			_goal = {"reflect": 3}
			_move_kilowog(2250.0, 1)
			spawn_wave([["infantry", 3150, 60], ["infantry", 3250, 210]])
			cine.play([
				["line", "KILOWOG", "Escudo arriba. Bloquea sus disparos y devuélveselos: tres, poozer."],
				["call", func() -> void: hud.hint("shield")],
			], Callable(), false)
		3:
			hal.unlock(3)
			hal.set_construct(3)
			spawn_wave([["drone", 3300, 80, 360], ["drone", 3500, 180, 300], ["drone", 3700, 120, 420]])
			cine.play([
				["line", "KILOWOG", "CAÑÓN. Disparos de energía. Esos drones no van a quedarse quietos."],
				["call", func() -> void: hud.hint("cannon")],
			], Callable(), false)
		4:
			hal.unlock(1)
			spawn_wave([["heavy", 3600, 130], ["infantry", 3300, 40], ["drone", 3400, 220, 340]])
			cine.play([
				["line", "KILOWOG", "Y la ESPADA. Ahora alterna: rompe la guardia del blindado, bloquea al tirador y corta al dron."],
				["call", func() -> void: hud.hint("switch")],
			], Callable(), false)
		5:
			_move_kilowog(3700.0, 1)
			cine.play([
				["line", "KILOWOG", "Última: esa barrera. Nada de manual. Quiero ver una construcción TUYA."],
				["line", "HAL", "¿Algo mío? ...Creo que tengo una idea."],
			], Callable(), false)
		6:
			add_score("objectives", 600)
			var how: String = "¿Un avión de caza? ¿En serio? ...Funciona. Me gusta." if _creative == 5 else "Un martillo del tamaño de una nave. Sutil no eres, pero funciona."
			cine.play([
				["line", "KILOWOG", how],
				["line", "KILOWOG", "Prueba superada. ¡Al circuito de vuelo!"],
				["fade", 0.9],
			], func() -> void: _start_phase("circuito"))


func _constructs_process() -> void:
	if cine.active:
		return
	match step:
		1:
			if hal.wx > FIELD.y + 40.0:
				field = Vector2(-1, -1)
				add_score("objectives", 300)
				_next_construct_step()
		2:
			if _reflects >= int(_goal.get("reflect", 3)) or (enemies.is_empty() and phase_t > 1.0):
				for e in enemies.duplicate():
					if is_instance_valid(e) and not e.dead:
						e._die({"dir": 1})
				add_score("objectives", 300)
				_next_construct_step()
		3, 4:
			if enemies.is_empty() and phase_t > 1.0:
				add_score("objectives", 300)
				_next_construct_step()
		5:
			if walls.is_empty() and phase_t > 0.5:
				_next_construct_step()


func _move_kilowog(x: float, face: int) -> void:
	if kilowog == null or not is_instance_valid(kilowog):
		return
	kilowog.wz = 20.0
	kilowog.walk_to(x, 380.0, face)


func on_projectile_reflected() -> void:
	super.on_projectile_reflected()
	_reflects += 1
	if phase == "construcciones" and step == 2:
		burst("text", hal.wx, hal.wz, hal.alt + 240.0, Color(0.8, 1.0, 0.85), 0.8, "%d/3" % mini(_reflects, 3))


func on_barrier_broken(b: Prop) -> void:
	super.on_barrier_broken(b)
	# rotura clara al primer golpe: estallido, onda y pausa breve
	burst("boom", b.wx, b.wz, 200.0, Color(0.5, 1.0, 0.7), 1.6)
	burst("ring", b.wx, b.wz, 0.0, Color(0.5, 1.0, 0.7), 1.4)
	shake(14.0)
	hitstop(0.08)
	_creative = hal.construct
	add_score("constructs", 300)


func on_construct_used(c: int, heavy: bool) -> void:
	super.on_construct_used(c, heavy)
	if phase == "construcciones" and step == 5 and heavy and c == 5:
		say_once("jet_idea", "HAL", "Si sé pilotar algo, es esto.", 2.0)


func _on_enemy_spawned(en: Enemy) -> void:
	# simulación de Kilowog: enemigos holográficos
	burst("ring", en.wx, en.wz, 0.0, Color(0.5, 1.0, 0.7), 0.6)
	if en.rig != null:
		en.rig.holo = 1.0


## Prueba b) vuelo y movilidad: circuito con aceleración y frenado (anillos
## ámbar solo a toda velocidad, azules solo frenando), cambios bruscos de
## altura y construcciones en vuelo (blancos y drones).
func _phase_circuito() -> void:
	_clear_stage()
	_sky("oa")
	hal.unlock_all()
	guided_speed = FLY_BASE
	rings_total = 0
	rings_taken = 0
	var events: Array = []
	var ev := func(t: float, f: Callable) -> void: events.append([t, f])
	ev.call(0.6, func() -> void: say("KILOWOG", "Circuito de vuelo. Tú marcas el ritmo: acelera y frena con el anillo.", 3.2))
	for i in 4:
		var a: float = [360.0, 520.0, 300.0, 460.0][i]
		ev.call(2.0 + i * 1.6, spawn_ring.bind(a))
	ev.call(9.0, func() -> void: say("KILOWOG", "¡Ámbar! Esos solo cuentan a toda velocidad.", 2.6))
	for i in 3:
		var a2: float = [420.0, 300.0, 540.0][i]
		ev.call(10.5 + i * 1.6, _speed_ring.bind(a2, "fast"))
	ev.call(16.5, func() -> void: say("KILOWOG", "¡Azul! Frena o te los saltas.", 2.4))
	for i in 3:
		var a3: float = [340.0, 500.0, 380.0][i]
		ev.call(18.0 + i * 2.2, _speed_ring.bind(a3, "slow"))
	ev.call(25.5, func() -> void: say("KILOWOG", "¡Arriba! ¡Abajo! ¡Que no se te duerma el anillo!", 2.6))
	for i in 5:
		var a4: float = 180.0 if i % 2 == 0 else 660.0
		ev.call(27.0 + i * 1.15, spawn_ring.bind(a4))
	ev.call(33.5, func() -> void: say("KILOWOG", "Construcciones en vuelo: ¡derriba los blancos!", 2.6))
	for i in 4:
		var a5: float = 260.0 + float(i % 2) * 260.0
		ev.call(35.0 + i * 0.9, func() -> void: spawn_mine(a5))
	ev.call(39.5, func() -> void: spawn_formation("persecucion", 3))
	ev.call(47.0, func() -> void: say("KILOWOG", "Aterriza, poozer. No ha estado mal.", 2.4))
	ev.call(49.0, func() -> void: _circuit_done())
	begin_guided(40000.0, events, 400.0)
	hud.objective = "Prueba 2 · Circuito de vuelo"
	hud.hint("speed")
	Sfx.tema("entrenamiento", 1.0)
	lock_input(0.4)


func _speed_ring(a: float, need: String) -> void:
	var r: Prop = spawn_ring(a)
	r.set_meta("need", need)
	r.modulate = Color(1.0, 0.78, 0.35) if need == "fast" else Color(0.5, 0.75, 1.0)


## Los anillos ámbar y azules exigen además la velocidad correcta.
func ring_aligned(pr: Prop) -> bool:
	if not super.ring_aligned(pr):
		return false
	match String(pr.get_meta("need", "")):
		"fast":
			return guided_speed >= FAST_SPEED
		"slow":
			return guided_speed <= SLOW_SPEED
	return true


func _circuit_done() -> void:
	if phase != "circuito":
		return
	add_score("objectives", 600)
	Game.flash_fade(0.9)
	_start_phase("aterrizaje")


## Fin del circuito: Hal baja en planeo hasta la plataforma de Kilowog,
## frena, toca suelo con una onda del anillo y se incorpora.
func _phase_aterrizaje() -> void:
	_clear_stage()
	_sky("oa")
	bounds = Vector2(0, 2700)
	_build_oa_decor(false)
	kilowog = _add_npc("kilowog", 1250.0, 40.0, -1)
	_place_hal(150.0, 150.0, 560.0)
	hal.state = "cutscene"
	hal.facing = 1
	hal.rig.set_pose(Hal.POSES["hover"], 100.0)
	hal.rig.snap_pose()
	Sfx.music("musica_combate")
	var tw := create_tween()
	_land_tw = tw
	# planeo: avanza y desciende; al final frena y se pone de pie
	tw.tween_property(hal, "wx", 760.0, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(hal, "alt", 70.0, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(hal, "alt", 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(_hal_touchdown)
	cine.play([
		["cam", 700.0, 470.0, 0.9, 1.4],
		["wait", 3.2],
		["line", "KILOWOG", "Aterrizaje limpio. Para ser un poozer."],
		["line", "HAL", "Te lo dije: si sé hacer algo, es volar."],
		["line", "KILOWOG", "Volar sabe cualquiera con un anillo. Ahora veamos si sabes pelear."],
		["fade", 0.8],
	], func() -> void: _start_phase("combate"))


func _hal_touchdown() -> void:
	if phase != "aterrizaje":
		return
	hal.rig.set_pose(Hal.POSES["slam"], 14.0)
	burst("ring", hal.wx, hal.wz, 0.0, Color(0.5, 1.0, 0.7), 1.0)
	burst("spark", hal.wx, hal.wz, 10.0, Color(0.6, 1.0, 0.75), 1.0)
	shake(5.0)
	Sfx.play("stomp", -4.0, 0.05, 1.1)
	get_tree().create_timer(0.35).timeout.connect(func() -> void:
		if phase == "aterrizaje":
			hal.rig.set_pose(Hal.POSES["idle"], 5.0)
			if kilowog != null and is_instance_valid(kilowog):
				kilowog.facing = -1)


## Prueba c) combate: esquivas, bloqueos, contraataques, gestión de la
## voluntad y cambio rápido de construcción.
func _phase_combate() -> void:
	_clear_stage()
	_sky("oa")
	hal.unlock_all()
	bounds = Vector2(0, 2700)
	_place_hal(700.0, 150.0)
	_build_oa_decor(false)
	kilowog = _add_npc("kilowog", 260.0, 20.0, 1)
	hud.objective = "Prueba 3 · Combate"
	Sfx.music("musica_combate")
	step = 0
	_next_combat_step()


func _next_combat_step() -> void:
	step += 1
	phase_t = 0.0
	var st: Dictionary = hal.stats
	_goal = {"dodges0": int(st["dodges"]), "blocks0": int(st["blocks"]), "counters0": int(st.get("counters", 0)), "strike_t": 0.0}
	match step:
		1:
			cine.play([
				["call", _kw_takeoff],
				["line", "KILOWOG", "Primero, esquivar. Mis cañones van a por ti. Rueda a tiempo... tres veces."],
				["call", func() -> void: hud.hint("dodge")],
			], Callable(), false)
		2:
			_kw_land()
			spawn_wave([["infantry", 2100, 60], ["infantry", 2250, 200], ["infantry", 1900, 130]])
			cine.play([
				["line", "KILOWOG", "Ahora bloquea. Un buen escudo vale más que diez puñetazos."],
				["call", func() -> void: hud.hint("shield")],
			], Callable(), false)
		3:
			spawn_wave([["heavy", 2000, 90], ["heavy", 2200, 200]])
			cine.play([
				["line", "KILOWOG", "Blindados. Aguanta su golpe con el escudo y suéltalo justo después: contraataque."],
				["call", func() -> void: hud.hint("counter")],
			], Callable(), false)
		4:
			var w: Array = [["heavy", 2100, 130], ["infantry", 1900, 40], ["drone", 1800, 200, 360], ["drone", 2300, 90, 300]]
			if Game.diff() >= 2:
				w.append(["infantry", 400, 220])
			spawn_wave(w)
			cine.play([
				["line", "KILOWOG", "Todo junto. Vigila tu voluntad y cambia de construcción sin pensarlo."],
				["call", func() -> void: hud.hint("switch")],
			], Callable(), false)
		5:
			add_score("objectives", 600)
			hud.objective = ""
			cine.play([
				["line", "KILOWOG", "¡Ja! Tres de tres. Puede que al final sirvas para algo, Jordan."],
				["line", "SINESTRO", "Eso lo decidiré yo, Kilowog."],
			], func() -> void: _start_phase("duelo"))


func _combat_process(delta: float) -> void:
	if cine.active:
		return
	var st: Dictionary = hal.stats
	match step:
		1:
			# Kilowog vuela con su cañón de luz y dispara a Hal; cada disparo
			# se anuncia en el suelo y estalla cuando llega el proyectil
			_kw_aim(delta)
			_goal["strike_t"] = float(_goal["strike_t"]) - delta
			if float(_goal["strike_t"]) <= 0.0:
				_goal["strike_t"] = 1.5 - Game.diff() * 0.1
				_kw_fire()
			var n: int = int(st["dodges"]) - int(_goal["dodges0"])
			hud.objective = "Prueba 3 · Esquiva  %d/3" % mini(n, 3)
			if n >= 3 or phase_t > 16.0:
				_next_combat_step()
		2:
			var b: int = int(st["blocks"]) - int(_goal["blocks0"])
			hud.objective = "Prueba 3 · Bloquea  %d/3" % mini(b, 3)
			if enemies.is_empty() and phase_t > 1.0:
				_next_combat_step()
		3:
			var c: int = int(st.get("counters", 0)) - int(_goal["counters0"])
			hud.objective = "Prueba 3 · Contraataca  %d/2" % mini(c, 2)
			if enemies.is_empty() and phase_t > 1.0:
				_next_combat_step()
		4:
			hud.objective = "Prueba 3 · Combate libre"
			if enemies.is_empty() and phase_t > 1.0:
				_next_combat_step()


## Prueba de esquiva: Kilowog despega, forma un cañón de luz con las dos manos
## y dispara desde el aire; al terminar la prueba aterriza y lo disuelve.
const KW_FLY_ALT := 280.0
const KW_AIM_POSE := {"lean": 0.14, "head": -0.04, "l_sh": 1.0, "l_el": 0.3, "r_sh": 1.1, "r_el": 0.12,
	"l_hip": -0.3, "l_knee": 0.75, "r_hip": 0.12, "r_knee": 0.5, "drop": 0.0}


func _kw_ok() -> bool:
	return kilowog != null and is_instance_valid(kilowog)


func _kw_takeoff() -> void:
	if not _kw_ok():
		return
	var r := kilowog.rig as LanternRig
	kilowog.hover = true
	kilowog.facing = 1 if hal.wx > kilowog.wx else -1
	r.set_pose(KW_AIM_POSE, 6.0)
	var tw := kilowog.create_tween().set_parallel(true)
	tw.tween_property(kilowog, "alt", KW_FLY_ALT, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(r, "cannon_k", 1.0, 0.45).set_delay(0.35)
	Sfx.play("whoosh", -6.0, 0.05, 0.8)
	get_tree().create_timer(0.35).timeout.connect(func() -> void: Sfx.play("construct", -6.0, 0.05, 0.7))


func _kw_land() -> void:
	if not _kw_ok() or not kilowog.hover:
		return
	var r := kilowog.rig as LanternRig
	kilowog.hover = false
	r.set_pose(Hal.POSES["idle"], 6.0)
	var tw := kilowog.create_tween().set_parallel(true)
	tw.tween_property(r, "cannon_k", 0.0, 0.3)
	tw.tween_property(kilowog, "alt", 0.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


## En el aire, a distancia de tiro a un lado de Hal y con el cañón hacia él.
func _kw_aim(delta: float) -> void:
	if not _kw_ok() or not kilowog.hover:
		return
	var side: float = -1.0 if hal.wx >= kilowog.wx else 1.0
	var tx: float = clampf(hal.wx + side * 520.0, bounds.x + 140.0, bounds.y - 140.0)
	kilowog.wx = lerpf(kilowog.wx, tx, clampf(delta * 0.8, 0.0, 1.0))
	kilowog.facing = 1 if hal.wx > kilowog.wx else -1
	var from: Vector2 = kilowog.position + Vector2(0.0, -150.0 * kilowog.scale.y)
	var dv: Vector2 = hal.position + Vector2(0.0, -60.0) - from
	var ang: float = atan2(absf(dv.x), dv.y)
	var p: Dictionary = KW_AIM_POSE.duplicate()
	p["r_sh"] = ang - float(p["lean"])
	p["l_sh"] = ang - float(p["lean"]) - 0.12
	kilowog.rig.set_pose(p, 10.0)


## Disparo: fogonazo en la boca del cañón, proyectil hasta el aviso del suelo
## y estallido (el daño lo hace strike_at al llegar).
func _kw_fire() -> void:
	var x: float = hal.wx + hal.vx * 0.3
	var z: float = hal.wz
	var delay: float = 0.75
	if _kw_ok() and kilowog.hover:
		var r := kilowog.rig as LanternRig
		r.cannon_flash = 1.0
		var b := KwBolt.new()
		b.from = world.to_local(r.muzzle_global())
		b.to = Vector2(x, Actor.screen_y(z, 0.0))
		b.dur = delay
		add_world(b)
		Sfx.play("shot", -6.0, 0.08, 0.8)
	strike_at(x, z, delay, 90.0, 7.0, Color(0.5, 1.0, 0.7))


# ---------------------------------------------------------------- IV. duelo contra Sinestro

func _phase_duelo() -> void:
	clear_enemies()
	_duel_over = false
	if kilowog == null:
		_clear_stage()
		_sky("oa")
		_build_oa_decor(false)
		kilowog = _add_npc("kilowog", 260.0, 20.0, 1)
		_place_hal(900.0, 150.0)
	bounds = Vector2(0, 2700)
	hal.unlock_all()
	hal.heal_full()
	_kw_land()
	_move_kilowog(260.0, 1)
	sinestro = SinestroBoss.new()
	sinestro.level = self
	sinestro.wx = 2400.0
	sinestro.wz = 130.0
	sinestro.alt = 520.0
	world.add_child(sinestro)
	enemies.append(sinestro)
	boss = sinestro
	hud.boss = sinestro
	hud.boss_name = "SINESTRO"
	hud.objective = ""
	Sfx.tema("crisis", 0.9)
	var tw := create_tween()
	tw.tween_property(sinestro, "alt", 0.0, 1.4).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(sinestro, "wx", 1700.0, 1.4).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(_sinestro_lands)
	cine.play([
		["cam", 1350.0, 470.0, 0.9, 1.6],
		["wait", 1.4],
		["line", "SINESTRO", "Kilowog dice que tienes talento. Veamos si tienes disciplina."],
		["line", "HAL", "¿Un combate? ¿Contigo?"],
		["line", "SINESTRO", "Puños, proyectiles, barreras: lo que tu voluntad sea capaz de construir. Ataca."],
		["cam_free"],
		["call", func() -> void:
			if sinestro != null and not sinestro.yielded:
				sinestro.state = "idle"],
	], func() -> void: hud.hint("move"))


## Entrada del duelo: Sinestro aterriza con un impacto de luz y despliega
## un cerco de hojas que gira a su alrededor.
func _sinestro_lands() -> void:
	if sinestro == null or not is_instance_valid(sinestro):
		return
	var g := Color(0.45, 1.0, 0.6)
	burst("boom", sinestro.wx, sinestro.wz, 10.0, g, 1.0)
	burst("ring", sinestro.wx, sinestro.wz, 0.0, g, 1.6)
	burst("ring", sinestro.wx, sinestro.wz, 0.0, Color(0.88, 1.0, 0.92), 0.9)
	sinestro.rig.ring_glow = 1.0
	sinestro._aura = 1.0
	shake(11.0)
	Sfx.play("stomp", -1.0, 0.0, 0.8)
	Sfx.play("construct", -6.0, 0.0, 0.7)


## Segunda fase del duelo: Sinestro deja de medir y muestra su dominio.
func on_sinestro_dominio() -> void:
	for pr in projectiles.duplicate():
		if is_instance_valid(pr) and pr.team == 1:
			pr.queue_free()
	say("SINESTRO", "Basta de tantear. Esto es control.", 2.6)
	hitstop(0.12)


func on_sinestro_parry() -> void:
	say_once("parry1", "SINESTRO", "Predecible. Golpeas siempre igual.", 2.4)


## Sinestro ha medido lo suficiente: cierra el duelo y gana.
func on_sinestro_yield() -> void:
	_end_duel()


func _end_duel() -> void:
	if _duel_over or sinestro == null:
		return
	_duel_over = true
	add_score("objectives", 1200)
	lock_input(99.0)
	for pr in projectiles.duplicate():
		if is_instance_valid(pr):
			pr.queue_free()
	sinestro.yielded = true
	sinestro.state = "won"
	hud.boss = null
	var sx: float = hal.wx - 230.0 if hal.wx > bounds.x + 400.0 else hal.wx + 230.0
	cine.play([
		["call", func() -> void: _sinestro_strikes(sx)],
		["cam", hal.wx, 520.0, 1.2, 2.2],
		["wait", 1.6],
		["line", "SINESTRO", "Tu voluntad es fuerte, Jordan. Pero indisciplinada. Golpeas con rabia, no con propósito."],
		["line", "HAL", "Y tú peleas como si llevaras haciéndolo mil años."],
		["line", "SINESTRO", "Casi. El anillo no premia la fuerza: premia el control."],
		["call", func() -> void: _sinestro_offers_hand()],
		["wait", 1.0],
		["line", "SINESTRO", "Te levantas rápido. Eso es algo. Abin Sur no elegía por capricho."],
		["line", "HAL", "...Gracias. Supongo."],
		["line", "SINESTRO", "Mañana, al amanecer. Otra vez."],
		["line", "KILOWOG", "Nadie le aguanta tanto el primer día, poozer. Ni yo."],
		["fade", 1.0],
	], func() -> void: _start_phase("descanso"))


## La escena: Sinestro lo inmoviliza con sus constructos.
func _sinestro_strikes(sx: float) -> void:
	for c in world.get_children():
		if c is SinestroFx:
			c.queue_free()
	# Sinestro sigue en escena: se saca de la lista antes de limpiar enemigos
	# (antes clear_enemies lo borraba y desaparecía en plena conversación)
	enemies.erase(sinestro)
	boss = null
	clear_enemies()
	hal.state = "cutscene"
	hal.invuln = 9.0
	hal.shielding = false
	hal.rig.set_pose(Hal.POSES["down"], 6.0)
	var tw := create_tween()
	tw.tween_property(hal, "alt", 0.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if sinestro != null and is_instance_valid(sinestro):
		sinestro.vx = 0.0
		sinestro.facing = 1 if hal.wx > sx else -1
		var ts := create_tween()
		ts.tween_property(sinestro, "wx", sx, 0.35)
		ts.parallel().tween_property(sinestro, "alt", 0.0, 0.35)
		ts.parallel().tween_property(sinestro, "wz", hal.wz, 0.35)
		sinestro.rig.set_pose(Hal.POSES["cast"], 10.0)
		sinestro.rig.ring_glow = 1.0
	for i in 4:
		burst("ring", hal.wx + (i - 1.5) * 40.0, hal.wz, 20.0 + i * 10.0, Color(0.45, 1.0, 0.6), 1.0 + i * 0.2)
	# jaula de luz que lo encierra mientras Sinestro habla
	var cage := SinestroFx.new()
	cage.kind = "jaula"
	cage.level = self
	cage.wx = hal.wx
	cage.wz = hal.wz
	cage.delay = 0.35
	cage.life = 5.0
	cage.dmg = 0.0
	cage.radius = 95.0
	world.add_child(cage)
	burst("guard", hal.wx, hal.wz, 60.0, Color(0.5, 1.0, 0.65), 1.6)
	Sfx.play("hammer", -2.0, 0.0, 0.8)
	shake(12.0)


func _sinestro_offers_hand() -> void:
	hal.rig.set_pose(Hal.POSES["idle"], 3.0)
	if sinestro != null and is_instance_valid(sinestro):
		sinestro.rig.set_pose(Hal.POSES["idle"], 4.0)


func on_hal_dead() -> void:
	if phase == "duelo":
		# en el duelo no hay derrota: Sinestro gana la escena
		hal.hp = 1.0
		_end_duel()
		return
	super.on_hal_dead()


# ---------------------------------------------------------------- V. descanso y primera noche

func _phase_descanso() -> void:
	_clear_stage()
	_sky("dusk")
	bounds = Vector2(0, 4700)
	_place_hal(400.0, 150.0)
	hal.heal_full()
	hal.unlock_all()
	_build_oa_decor(true)
	var lodge := Lodge.new()
	lodge.position = Vector2(4380.0, Actor.FLOOR_Y)
	lodge.z_index = -55
	world.add_child(lodge)
	_decor.append(lodge)
	# Kilowog y Sinestro siguen junto a Hal tras el duelo (a la vista desde el
	# primer fotograma); los demás Linternas, más adelante en la plataforma
	kilowog = _add_npc("kilowog", 1000.0, 90.0, -1)
	sinestro_npc = _add_npc("sinestro", 1450.0, 40.0, -1)
	_add_npc("alien", 2150.0, 60.0, -1, {"especie": "escamado"})
	_add_npc("alien", 2700.0, 210.0, 1, {"especie": "insecto"})
	_add_npc("alien", 2820.0, 200.0, -1, {"especie": "pez"})
	_talked = {}
	add_poi("hablar_kilowog", 900.0, 130.0, "Hablar con Kilowog").set_meta("look", "none")
	add_poi("hablar_sinestro", 1350.0, 80.0, "Hablar con Sinestro").set_meta("look", "none")
	_fliers.active = true
	Sfx.tema("cierre", 0.6)
	hud.objective = "Habla con Kilowog y con Sinestro"
	cine.play([
		["wait", 0.5],
		["line", "HAL", "Primer día en Oa: un viaje, tres pruebas y una paliza. No está mal."],
		["call", func() -> void: hud.hint("walk")],
	])


func _rest_process() -> void:
	if cine.active:
		return
	# diálogos ambientales al pasar junto a otros Linternas
	if absf(hal.wx - 2150.0) < 200.0:
		say_once("amb1", "LINTERNA", "¿Ese es el humano? Dicen que el anillo de Abin Sur lo buscó a él.", 3.2)
	if absf(hal.wx - 2760.0) < 220.0:
		say_once("amb2", "LINTERNA", "Ha aguantado a Sinestro más que la mayoría de reclutas.", 3.0)
		say_once("amb3", "LINTERNA", "Más que la mayoría... no es lo mismo que ganar.", 2.8)


func _talk_kilowog() -> void:
	_talked["kilowog"] = true
	if kilowog != null:
		kilowog.facing = -1 if hal.wx < kilowog.wx else 1
	cine.play([
		["line", "KILOWOG", "¡Poozer! Come algo. Mañana Sinestro no va a ser más blando."],
		["line", "HAL", "¿Siempre es así?"],
		["line", "KILOWOG", "Con los que valen la pena, sí. Con los demás ni se molesta. Tómatelo como un cumplido."],
		["line", "KILOWOG", "Y Jordan... lo de Abin Sur. Era de los buenos. Hazle quedar bien."],
	], func() -> void: _rest_check())


func _talk_sinestro() -> void:
	_talked["sinestro"] = true
	if sinestro_npc != null:
		sinestro_npc.facing = -1 if hal.wx < sinestro_npc.wx else 1
	cine.play([
		["line", "SINESTRO", "Jordan. ¿Vienes a pedir la revancha?"],
		["line", "HAL", "Vengo a preguntar qué hice mal."],
		["line", "SINESTRO", "...Esa es la primera pregunta sensata que te oigo."],
		["line", "SINESTRO", "Peleas con el corazón. Aprenderás a pelear también con la cabeza. El Cuerpo necesita las dos cosas."],
		["line", "SINESTRO", "Descansa. La disciplina empieza por ahí."],
	], func() -> void: _rest_check())


func _rest_check() -> void:
	if _talked.has("kilowog") and _talked.has("sinestro"):
		hud.objective = "Ve a los alojamientos"
		add_poi("alojamiento", 4300.0, 150.0, "Entrar en los alojamientos").set_meta("look", "none")
	elif _talked.has("kilowog"):
		hud.objective = "Habla con Sinestro"
	else:
		hud.objective = "Habla con Kilowog"


## Escena final: Hal en el balcón de los alojamientos, de noche, mirando el
## anillo y la Batería Central.
func _phase_noche() -> void:
	_sky("night")
	hud.objective = ""
	for n in _npcs:
		if is_instance_valid(n):
			n.queue_free()
	_npcs.clear()
	kilowog = null
	sinestro_npc = null
	if _decor.is_empty():
		_build_oa_decor(false)
	bounds = Vector2(0, 4700)
	_place_hal(4180.0, 210.0)
	hal.state = "cutscene"
	hal.rig.set_pose({"lean": 0.0, "head": -0.3, "l_sh": 0.15, "l_el": 0.4, "r_sh": 1.2, "r_el": 1.5, "l_hip": -0.1, "l_knee": 0.1, "r_hip": 0.15, "r_knee": 0.1, "drop": 0.0}, 3.0)
	_fliers.active = false
	Sfx.tema("cierre", 1.0)
	cine.play([
		["fade", 0.8],
		["cam", 4260.0, 470.0, 1.25, 1.0],
		["wait", 1.0],
		["call", func() -> void: hal.rig.ring_glow = 1.0],
		["line", "HAL", "Ayer pilotaba un caza en el desierto. Hoy estoy al otro lado del universo.", 3.6],
		["line", "ANILLO", "Voluntad: estable.", 2.0],
		["line", "HAL", "Eso dices tú.", 1.8],
		["cam", 4700.0, 380.0, 0.8, 0.5],
		["wait", 1.8],
		["line", "HAL", "Abin Sur... No sé si soy lo que viste en mí. Pero voy a averiguarlo.", 3.8],
		["wait", 1.4],
	], func() -> void: _end_chapter())


func _end_chapter() -> void:
	if finished:
		return
	lock_input(99.0)
	add_score("objectives", 800)
	Game.progress["cap2_done"] = true
	var seen: Array = Game.progress.get("seen_files", [])
	for k in ["kilowog", "sinestro", "guardianes"]:
		if not seen.has(k):
			seen.append(k)
	Game.progress["seen_files"] = seen
	Game.save_game()
	_end_card = CanvasLayer.new()
	_end_card.layer = 40
	_end_card.add_to_group(&"rotulo")
	add_child(_end_card)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_card.add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.02, 0.01, 0.0)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.position = Vector2(-500, -110)
	v.custom_minimum_size = Vector2(1000, 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(v)
	for spec in [["VOLUNTAD ES PODER", 64, UI.GREEN], ["AÑO 2007", 30, Color(0.85, 1.0, 0.9)], ["Capítulo completado", 26, Color(0.85, 1.0, 0.9)]]:
		var l := UI.label(String(spec[0]), int(spec[1]), spec[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	v.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(dim, "color:a", 0.85, 1.2)
	tw.parallel().tween_property(v, "modulate:a", 1.0, 1.4)
	tw.tween_interval(3.0)
	tw.tween_property(v, "modulate:a", 0.0, 0.6)
	tw.tween_callback(func() -> void:
		_end_card.queue_free()
		finish())


func _show_year_card() -> void:
	if _year_card != null and is_instance_valid(_year_card):
		_year_card.queue_free()
	_year_card = CanvasLayer.new()
	_year_card.layer = 40
	_year_card.add_to_group(&"rotulo")
	_year_card.add_to_group(&"rotulo_titulo")
	add_child(_year_card)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.position = Vector2(-500, -170)
	v.custom_minimum_size = Vector2(1000, 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_year_card.add_child(v)
	for spec in [["OA", 150, UI.GREEN], ["CENTRO DEL UNIVERSO", 40, Color(1.0, 0.97, 0.92)], ["CAPÍTULO 2  ·  VOLUNTAD ES PODER", 26, Color(0.85, 1.0, 0.9)]]:
		var l := UI.label(String(spec[0]), int(spec[1]), spec[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	v.modulate.a = 0.0
	var card: CanvasLayer = _year_card
	var tw := card.create_tween()
	tw.tween_property(v, "modulate:a", 1.0, 0.9)
	tw.tween_interval(2.2)
	tw.tween_property(v, "modulate:a", 0.0, 0.9)
	tw.tween_callback(func() -> void:
		if is_instance_valid(card):
			card.queue_free())


# ---------------------------------------------------------------- decorado y personajes

## La Batería Central al fondo (más grande y cerca en el descanso y la noche)
## y, si `gate`, el arco de la Cámara de los Guardianes o de los alojamientos.
func _build_oa_decor(gate: bool) -> void:
	var late: bool = phase in ["descanso", "noche"]
	var bt := Battery.new()
	# lejos (parallax alto) en la plataforma; más cerca desde los alojamientos
	bt.anchor_x = 4900.0 if late else 2600.0
	bt.par = 0.35 if late else 0.6
	bt.s = 0.9 if late else 0.82
	bt.position = Vector2(bt.anchor_x, Actor.FLOOR_Y)
	bt.z_index = -60
	world.add_child(bt)
	_decor.append(bt)
	if gate and not late:
		var g := Gate.new()
		g.position = Vector2(4000.0, Actor.FLOOR_Y)
		g.z_index = -55
		world.add_child(g)
		_decor.append(g)


func _add_npc(kind: String, x: float, z: float, face: int, opts: Dictionary = {}) -> Npc:
	var n := Npc.new()
	n.level = self
	var r: LanternRig = LanternRig.de(kind)
	for k in opts.keys():
		r.set(k, opts[k])
	n.rig = r
	n.wx = x
	n.wz = z
	n.facing = face
	n.shadow_r = 56.0 if kind == "kilowog" else 40.0
	world.add_child(n)
	_npcs.append(n)
	return n


# ---------------------------------------------------------------- derrota y reintentos

func retry_phase() -> void:
	super.retry_phase()
	match phase:
		"viaje", "circuito":
			_start_phase(phase)
		"construcciones":
			clear_enemies()
			hal.alt = 0.0
			match step:
				1:
					hal.wx = 900.0
				2, 3, 4:
					hal.wx = 2400.0
					step -= 1
					_next_construct_step()
				_:
					hal.wx = 3700.0
		"combate":
			clear_enemies()
			hal.wx = 900.0
			hal.alt = 0.0
			step -= 1
			_next_combat_step()
		_:
			hal.alt = 0.0


## Pruebas automáticas: salta directamente a una fase («matar» derrota a los
## enemigos; «rendir» lleva a Sinestro al final del duelo).
func debug_phase(p: String) -> void:
	if cine.active:
		cine.skip()
	if p == "matar":
		for e in enemies.duplicate():
			if is_instance_valid(e) and e is Enemy and not e.dead:
				e._die({"dir": 1})
		return
	if p == "rendir":
		if sinestro != null and is_instance_valid(sinestro):
			sinestro.state = "idle"
			sinestro.take_hit({"dmg": sinestro.hp, "dir": 1, "heavy": true})
		return
	if p in ["construcciones", "circuito", "aterrizaje", "combate", "duelo", "descanso", "noche"]:
		hal.unlock_all()
	if p == "construcciones":
		_start_phase("kilowog")
		cine.skip()
		return
	_start_phase(p)


# ---------------------------------------------------------------- evaluación

func evaluation() -> Dictionary:
	var st: Dictionary = hal.stats
	var used: int = (st["constructs"] as Dictionary).size()
	var e := {}
	e["Combate"] = float(score["combat"]) / 3000.0 - float(st["dmg_taken"]) / 600.0
	e["Construcciones"] = float(used) / 6.0 * 0.7 + float(score["constructs"]) / 2500.0
	e["Exploración"] = float(pois_found) / maxf(1.0, pois_total)
	e["Vuelo"] = float(rings_taken) / maxf(1.0, rings_total)
	e["Objetivos"] = clampf(1.0 - deaths * 0.2, 0.0, 1.0) * (1.0 if time_total < 1500.0 else 0.85)
	return e


# ---------------------------------------------------------------- clases de escena

## Personaje del mundo sin combate (Linternas, Kilowog, Sinestro, Guardianes).
class Npc extends Actor:
	var rig: RigBase
	var facing: int = 1
	var pose: Dictionary = {}
	var hover: bool = false     # en vuelo: el nivel le pone la pose; aquí solo flota
	var _walk_t: float = 0.0
	var _walk_tw: Tween = null
	var _t: float = 0.0
	var _ph: float = 0.0

	func _ready() -> void:
		add_child(rig)
		rig.set_pose(pose if not pose.is_empty() else Hal.POSES["idle"], 100.0)
		rig.snap_pose()
		_ph = randf() * TAU
		sync_pos()

	## Camina hasta x (velocidad en px/s) y se queda mirando a `face` (0 = igual).
	func walk_to(x: float, speed: float, face: int = 0) -> void:
		stop_walk()   # un paseo a medias no compite con el nuevo
		var d: float = absf(x - wx)
		if d < 10.0:
			if face != 0:
				facing = face
			return
		facing = 1 if x > wx else -1
		_walk_t = d / speed
		_walk_tw = create_tween()
		_walk_tw.tween_property(self, "wx", x, _walk_t)
		if face != 0:
			_walk_tw.tween_callback(func() -> void: facing = face)

	## Se para donde está (antes de moverlo de otra manera).
	func stop_walk() -> void:
		if _walk_tw != null and _walk_tw.is_valid():
			_walk_tw.kill()
		_walk_tw = null
		if _walk_t > 0.0:
			_walk_t = 0.0
			rig.set_pose(pose if not pose.is_empty() else Hal.POSES["idle"], 6.0)

	func _process(delta: float) -> void:
		_t += delta
		rig.facing = facing
		if rig is LanternRig:
			(rig as LanternRig).altura_actor = alt
		if _walk_t > 0.0:
			_walk_t -= delta
			var s: float = sin(_t * 8.0)
			rig.set_pose({"lean": 0.08, "head": -0.04, "l_sh": -s * 0.4, "l_el": 0.4, "r_sh": s * 0.4, "r_el": 0.4,
				"l_hip": s * 0.45, "l_knee": maxf(0.0, -s) * 0.7 + 0.1, "r_hip": -s * 0.45, "r_knee": maxf(0.0, s) * 0.7 + 0.1, "drop": 0.0}, 14.0)
			if _walk_t <= 0.0:
				rig.set_pose(pose if not pose.is_empty() else Hal.POSES["idle"], 6.0)
		elif hover or alt > 1.0:
			# flotando: vaivén suave del cuerpo
			rig.root_offset = Vector2(0.0, sin(_t * 2.2 + _ph) * 5.0)
		else:
			# respiración: el cuerpo sube y baja muy poco
			rig.root_offset = Vector2(0.0, sin(_t * 1.6 + _ph) * 0.8)
		sync_pos()


## Disparo del cañón de Kilowog: bola de energía con estela, de la boca del
## cañón al punto marcado en el suelo; llega justo cuando estalla el aviso.
class KwBolt extends Node2D:
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var dur: float = 0.75
	var t: float = 0.0

	func _ready() -> void:
		z_index = 3500
		position = from

	func _process(delta: float) -> void:
		t += delta
		if t >= dur:
			queue_free()
			return
		position = from.lerp(to, t / dur)
		queue_redraw()

	func _draw() -> void:
		var tail: Vector2 = (from - position).limit_length(130.0)
		draw_line(tail, Vector2.ZERO, Color(0.35, 1.0, 0.55, 0.3), 16.0, true)
		draw_line(tail * 0.6, Vector2.ZERO, Color(0.8, 1.0, 0.86, 0.75), 5.0, true)
		draw_circle(Vector2.ZERO, 17.0, Color(0.35, 1.0, 0.55, 0.4))
		draw_circle(Vector2.ZERO, 8.0, Color(0.94, 1.0, 0.95, 0.95))


## Cámara de los Guardianes: muros curvos, arcos de luz y cinco podios altos.
class Chamber extends Node2D:
	const PODIUMS := [640.0, 820.0, 1000.0, 1180.0, 1360.0]
	const PODIUM_H := 300.0
	const PILARES := [-1295.0, -655.0, -15.0, 305.0, 1785.0, 2105.0, 2745.0, 3385.0]
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	## Para `Ambiente`: el óculo sobre el centro de la sala y la cima de cada podio.
	func luces(_cx: float) -> Array:
		var l: Array = [[1000.0, 330.0, 0.95 + 0.06 * sin(t * 0.9), Color(0.42, 1.0, 0.68), 0.0, 0.0]]
		for px: float in PODIUMS:
			l.append([px, 60.0, 0.5, Color(0.6, 0.84, 1.0), 0.0, 0.0])
		for px2: float in PILARES:
			l.append([px2, 30.0, 0.5, Color(0.42, 1.0, 0.68), 0.0, 0.0])
		return l

	func _draw() -> void:
		var y0: float = Actor.FLOOR_Y
		var c := Vector2(1000, y0 - 720)
		# muro del fondo: piedra que se aclara hacia el óculo y se pierde arriba
		var alto := Color(0.012, 0.022, 0.034)
		var bajo := Color(0.05, 0.085, 0.1)
		draw_rect(Rect2(-1700, y0 - 2300, 5400, 1100), alto)
		draw_primitive(PackedVector2Array([Vector2(-1700, y0 - 1200), Vector2(3700, y0 - 1200), Vector2(3700, y0 + 20), Vector2(-1700, y0 + 20)]), PackedColorArray([alto, alto, bajo, bajo]), PackedVector2Array())
		RigBase.mancha(self, c, 900.0, Color(0.22, 0.75, 0.5, 0.17))
		# bóveda: nervios de piedra con canto iluminado y dovelas
		for i in 6:
			var r: float = 520.0 + i * 140.0
			var k: float = 1.0 - i * 0.11
			draw_arc(Vector2(1000, y0 - 120), r, PI, TAU, 72, Color(0.06 * k, 0.1 * k, 0.12 * k), 34.0, true)
			draw_arc(Vector2(1000, y0 - 120), r - 18.0, PI, TAU, 72, Color(0.36, 0.95, 0.66, (0.2 + 0.05 * sin(t * 0.8 + i)) * k), 2.5, true)
			for j in 13:
				var u: Vector2 = Vector2.from_angle(PI + PI * (j + 0.5) / 13.0)
				draw_line(Vector2(1000, y0 - 120) + u * (r - 17.0), Vector2(1000, y0 - 120) + u * (r + 17.0), Color(0.0, 0.01, 0.015, 0.6), 3.0, true)
		# haz del óculo: cae sobre quien comparece
		draw_polygon(PackedVector2Array([c + Vector2(-150, 60), c + Vector2(150, 60), Vector2(1420, y0), Vector2(580, y0)]),
			PackedColorArray([Color(0.4, 1.0, 0.68, 0.15), Color(0.4, 1.0, 0.68, 0.15), Color(0.4, 1.0, 0.68, 0.0), Color(0.4, 1.0, 0.68, 0.0)]))
		for px: float in PILARES:
			_pilar(px, y0)
		# Batería Central en un óculo, al fondo
		draw_circle(c, 218.0, Color(0.07, 0.11, 0.13))
		draw_circle(c, 200.0, Color(0.012, 0.045, 0.04))
		RigBase.mancha(self, c, 210.0, Color(0.3, 1.0, 0.6, 0.3))
		Battery.paint(self, Vector2(1000, y0 - 545), 0.44, t)
		draw_arc(c, 209.0, 0, TAU, 72, Color(0.1, 0.16, 0.18), 20.0, true)
		draw_arc(c, 199.0, 0, TAU, 72, Color(0.46, 1.0, 0.7, 0.65), 3.0, true)
		draw_arc(c, 219.0, PI * 1.1, PI * 1.9, 48, Color(0.7, 0.9, 1.0, 0.3), 2.0, true)
		# podios de los Guardianes: columnas con cara, canto y luz en la cima
		for px: float in PODIUMS:
			var cima: float = y0 - PODIUM_H
			draw_polygon(PackedVector2Array([Vector2(px - 30, cima), Vector2(px + 10, cima), Vector2(px + 16, y0 - 4), Vector2(px - 46, y0 - 4)]), PackedColorArray([Color(0.2, 0.27, 0.32), Color(0.15, 0.21, 0.25), Color(0.05, 0.08, 0.1), Color(0.06, 0.09, 0.11)]))
			draw_polygon(PackedVector2Array([Vector2(px + 10, cima), Vector2(px + 30, cima), Vector2(px + 46, y0 - 4), Vector2(px + 16, y0 - 4)]), PackedColorArray([Color(0.08, 0.12, 0.15), Color(0.06, 0.1, 0.12), Color(0.02, 0.035, 0.045), Color(0.025, 0.04, 0.05)]))
			RigBase.mancha(self, Vector2(px, cima - 20), 100.0, Color(0.5, 0.85, 1.0, 0.16))
			draw_primitive(PackedVector2Array([Vector2(px - 52, cima - 14), Vector2(px + 52, cima - 14), Vector2(px + 44, cima + 4), Vector2(px - 44, cima + 4)]), PackedColorArray([Color(0.3, 0.39, 0.45), Color(0.18, 0.25, 0.3), Color(0.05, 0.08, 0.1), Color(0.08, 0.12, 0.14)]), PackedVector2Array())
			draw_line(Vector2(px - 50, cima - 14), Vector2(px + 50, cima - 14), Color(0.6, 0.9, 1.0, 0.75), 2.0, true)
			draw_line(Vector2(px - 8, cima + 14), Vector2(px - 12, y0 - 14), Color(0.4, 1.0, 0.65, 0.22), 3.0, true)

	func _pilar(px: float, y0: float) -> void:
		var w := 62.0
		var a := Color(0.13, 0.19, 0.22)
		var b := Color(0.035, 0.055, 0.07)
		draw_primitive(PackedVector2Array([Vector2(px - w, y0 - 1700), Vector2(px, y0 - 1700), Vector2(px, y0), Vector2(px - w, y0)]), PackedColorArray([b, b, a, b]), PackedVector2Array())
		draw_primitive(PackedVector2Array([Vector2(px, y0 - 1700), Vector2(px + w, y0 - 1700), Vector2(px + w, y0), Vector2(px, y0)]), PackedColorArray([b, b.darkened(0.4), b.darkened(0.3), a]), PackedVector2Array())
		draw_rect(Rect2(px - 5, y0 - 1700, 10, 1660), Color(0.3, 1.0, 0.62, 0.26))
		for y: float in [y0 - 900.0, y0 - 40.0]:
			draw_primitive(PackedVector2Array([Vector2(px - w - 14, y), Vector2(px + w + 14, y), Vector2(px + w + 14, y + 40), Vector2(px - w - 14, y + 40)]), PackedColorArray([Color(0.2, 0.28, 0.32), Color(0.1, 0.15, 0.18), Color(0.03, 0.05, 0.06), Color(0.05, 0.08, 0.1)]), PackedVector2Array())
			draw_line(Vector2(px - w - 14, y), Vector2(px + w + 14, y), Color(0.6, 0.95, 0.85, 0.3), 2.0, true)


## Batería Central de Poder: el farol clásico del Cuerpo (mismo perfil que en
## oa_lejos.png) a escala de monumento. Zócalo escalonado, pedestal, cuerpo
## esférico con una gran lente de luz, asas, cuello con bandas y el emblema
## del anillo arriba. Se dibuja lejos: se desplaza con parallax (`par`) tras un
## barrio de torres pequeñas, con un haz hacia el cielo, Linternas diminutos en
## órbita y motas de energía que suben (estas dos se omiten con perf ≥ 2).
class Battery extends Node2D:
	const LENS_Y := -385.0      # centro de la lente (s = 1)
	const TOP_Y := -800.0       # cima del emblema
	var t: float = 0.0
	var anchor_x: float = 0.0   # x del mundo en la que se ve con la cámara centrada en ella
	var par: float = 0.6        # 0 = fija en el mundo · 1 = fija en pantalla
	var s: float = 0.82
	var _towers: Array = []     # [x, w, h, ventanas: PackedVector2Array]
	var _lite: bool = false

	func _ready() -> void:
		_lite = Game.perf() >= 2
		var r := RandomNumberGenerator.new()
		r.seed = 2814
		var x: float = -1250.0
		while x < 1250.0:
			var w: float = r.randf_range(46.0, 110.0)
			var cx: float = x + w * 0.5
			# valle en el centro: el zócalo de la Batería queda a la vista
			var h: float = r.randf_range(90.0, 250.0) * clampf(0.25 + absf(cx) / 700.0, 0.25, 1.0)
			var win := PackedVector2Array()
			for i in int(h / 26.0):
				if r.randf() < 0.45:
					win.append(Vector2(cx + r.randf_range(-w * 0.35, w * 0.35), -h + 14.0 + i * 26.0))
			_towers.append([cx, w, h, win])
			x += w + r.randf_range(-12.0, 18.0)

	## Para `Ambiente`: el resplandor de la lente, donde se ve la Batería.
	func luces(_cx: float) -> Array:
		return [[position.x, 330.0 * s, 0.75 + 0.1 * sin(t * 1.3), Color(0.36, 1.0, 0.6), 0.0, 0.0]]

	func _process(delta: float) -> void:
		t += delta
		var cam := get_viewport().get_camera_2d()
		if cam != null:
			position.x = anchor_x + (cam.get_screen_center_position().x - anchor_x) * par
		queue_redraw()

	func _draw() -> void:
		var p: float = 0.88 + 0.12 * sin(t * 1.3)
		var lens := Vector2(0, LENS_Y * s)
		var g: Texture2D = RigBase.sprite("res://assets/art/glow.png")
		# luz ambiental: halo amplio y charco de luz en la base
		if g != null:
			draw_texture_rect(g, Rect2(lens - Vector2(900, 900) * s, Vector2(1800, 1800) * s), false, Color(0.3, 1.0, 0.55, 0.2 * p))
			draw_texture_rect(g, Rect2(Vector2(-900, -260) * s, Vector2(1800, 420) * s), false, Color(0.35, 1.0, 0.6, 0.28 * p))
		# haz vertical que sale del emblema hacia el cielo
		var top: float = TOP_Y * s
		draw_polygon(PackedVector2Array([Vector2(-34 * s, top), Vector2(34 * s, top), Vector2(170 * s, top - 2200.0), Vector2(-170 * s, top - 2200.0)]),
			PackedColorArray([Color(0.6, 1.0, 0.75, 0.16 * p), Color(0.6, 1.0, 0.75, 0.16 * p), Color(0.4, 1.0, 0.6, 0.0), Color(0.4, 1.0, 0.6, 0.0)]))
		if not _lite:
			_orbiters(false)
		Battery.paint(self, Vector2.ZERO, s, t, not _lite)
		if not _lite:
			_orbiters(true)
			_motes()
		_skyline()

	## Linternas diminutos en órbita alrededor del cuerpo (dan la escala).
	func _orbiters(front: bool) -> void:
		for i in 5:
			var a: float = t * (0.32 + i * 0.05) + i * TAU / 5.0
			if (sin(a) > 0.0) != front:
				continue
			var c := Vector2(0, (LENS_Y - 40.0 + i * 22.0) * s)
			for k in 6:
				var ak: float = a - k * 0.05
				var q: Vector2 = c + Vector2(cos(ak) * 430.0, sin(ak) * 70.0) * s
				draw_circle(q, (3.2 - k * 0.4) * s + 0.6, Color(0.7, 1.0, 0.8, (0.9 if front else 0.45) * (1.0 - k / 6.0)))

	## Motas de energía que suben despacio alrededor de la Batería.
	func _motes() -> void:
		for i in 26:
			var h: float = fposmod(sin(i * 12.9898) * 43758.5453, 1.0)
			var ph: float = fposmod(h * 7.0 + t * (0.05 + h * 0.05), 1.0)
			var x: float = (h - 0.5) * 900.0 + sin(t * 0.7 + i) * 20.0
			var y: float = -120.0 - ph * 900.0
			draw_circle(Vector2(x, y) * s, (1.5 + h * 2.0) * s + 0.5, Color(0.65, 1.0, 0.8, 0.45 * sin(ph * PI)))

	## Barrio de torres pequeñas delante del zócalo (profundidad y escala).
	func _skyline() -> void:
		var dk := Color(0.03, 0.062, 0.07)
		var pie := Color(0.07, 0.17, 0.17)
		for tw in _towers:
			var cx: float = tw[0]
			var w: float = tw[1]
			var h: float = tw[2]
			var luz_i: float = 1.0 if cx > 0.0 else 0.45
			var xi: float = (cx - w * 0.5) * s
			var xd: float = (cx + w * 0.5) * s
			draw_primitive(PackedVector2Array([Vector2(xi, -h * s), Vector2(xd, -h * s), Vector2(xd, 60.0 * s), Vector2(xi, 60.0 * s)]),
				PackedColorArray([dk.lightened(0.1 * luz_i), dk.lightened(0.1 * (1.45 - luz_i)), pie, pie]), PackedVector2Array())
			# filo iluminado en la cara que mira a la Batería
			var side: float = -1.0 if cx > 0.0 else 1.0
			var lx: float = cx + side * w * 0.5
			draw_line(Vector2(lx, -h) * s, Vector2(lx, 0) * s, Color(0.35, 1.0, 0.6, 0.35), 2.0)
			draw_line(Vector2(cx - w * 0.5, -h) * s, Vector2(cx + w * 0.5, -h) * s, Color(0.5, 1.0, 0.7, 0.45), 2.0)
			for wp in tw[3]:
				draw_rect(Rect2(wp * s, Vector2(5, 3) * s), Color(0.6, 1.0, 0.75, 0.55))

	## Dibuja el farol con la base en `o` y escala `sc` (la usa también la Cámara).
	## `rays`: corona de rayos tenues alrededor de la lente.
	static func paint(ci: CanvasItem, o: Vector2, sc: float, t: float, rays: bool = false) -> void:
		var p: float = 0.88 + 0.12 * sin(t * 1.3)
		var dk := Color("#0a2618")
		var md := Color("#17663a")
		var lt := Color("#3fbf6c")
		var hi := Color(0.75, 1.0, 0.82)
		var P := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * sc
		var tone := func(c: Color, k: float) -> Color:
			return c.lerp(Color(1, 1, 1), k - 1.0) if k > 1.0 else Color(c.r * k, c.g * k, c.b * k)
		# volumen cilíndrico: franjas con degradado (luz arriba a la izquierda)
		var taper := func(y0: float, y1: float, hw0: float, hw1: float, c: Color) -> void:
			var xs := [-1.0, -0.62, -0.2, 0.45, 1.0]
			var ks := [0.42, 1.22, 1.0, 0.68, 0.32]
			for i in 4:
				var ca: Color = tone.call(c, ks[i])
				var cb: Color = tone.call(c, ks[i + 1])
				ci.draw_polygon(PackedVector2Array([P.call(xs[i] * hw0, y0), P.call(xs[i + 1] * hw0, y0), P.call(xs[i + 1] * hw1, y1), P.call(xs[i] * hw1, y1)]),
					PackedColorArray([ca, cb, cb, ca]))
			ci.draw_line(P.call(-hw0, y0), P.call(hw0, y0), Color(hi, 0.55), maxf(2.0 * sc, 1.0), true)
		var cy: float = LENS_Y
		var rb: float = 150.0
		var g: Texture2D = RigBase.sprite("res://assets/art/glow.png")
		if g != null:
			ci.draw_texture_rect(g, Rect2(P.call(-430, cy - 430), Vector2(860, 860) * sc), false, Color(0.4, 1.0, 0.6, 0.35 * p))
		if rays:
			for i in 12:
				var a: float = t * 0.06 + i * TAU / 12.0
				var ln: float = 330.0 + 70.0 * sin(t * 0.9 + i * 1.7)
				var dir := Vector2(cos(a), sin(a))
				var nrm := Vector2(-dir.y, dir.x)
				ci.draw_polygon(PackedVector2Array([P.call(0, cy) + nrm * 26.0 * sc, P.call(0, cy) + (dir * ln + nrm * 4.0) * sc, P.call(0, cy) + (dir * ln - nrm * 4.0) * sc, P.call(0, cy) - nrm * 26.0 * sc]),
					PackedColorArray([Color(0.6, 1.0, 0.75, 0.07 * p), Color(0.6, 1.0, 0.75, 0.0), Color(0.6, 1.0, 0.75, 0.0), Color(0.6, 1.0, 0.75, 0.07 * p)]))
		# zócalo escalonado y pedestal
		taper.call(-40.0, 0.0, 300.0, 330.0, dk)
		taper.call(-80.0, -40.0, 250.0, 275.0, dk.lightened(0.04))
		taper.call(-115.0, -80.0, 200.0, 215.0, md.darkened(0.45))
		for yy in [-40.0, -80.0, -115.0]:
			ci.draw_line(P.call(-60, yy + 2.0), P.call(60, yy + 2.0), Color(0.5, 1.0, 0.7, 0.5 * p), maxf(3.0 * sc, 1.0))
		taper.call(-165.0, -115.0, 140.0, 190.0, md.darkened(0.3))
		taper.call(-215.0, -165.0, 110.0, 110.0, md)
		taper.call(-245.0, -215.0, 150.0, 150.0, lt.darkened(0.25))
		# asas laterales (metal con filo de luz): nacen dentro del cuerpo, que
		# se dibuja encima, para que queden unidas a él sin hueco
		for sd in [-1.0, 1.0]:
			var hp := PackedVector2Array([P.call(sd * 100, cy - 100), P.call(sd * 200, cy - 100), P.call(sd * 200, cy + 80), P.call(sd * 100, cy + 80)])
			ci.draw_polyline(hp, dk, 26.0 * sc, true)
			ci.draw_polyline(hp, md if sd < 0.0 else md.darkened(0.35), 17.0 * sc, true)
			ci.draw_polyline(hp, Color(hi, 0.4 if sd < 0.0 else 0.15), 4.0 * sc, true)
		# cuerpo esférico: capas desplazadas hacia la luz
		var C: Vector2 = P.call(0, cy)
		ci.draw_circle(C, (rb + 4.0) * sc, dk)
		for i in 10:
			var k: float = float(i) / 9.0
			var off := Vector2(-0.26, -0.3) * rb * k * 0.6
			ci.draw_circle(C + off * sc, rb * (1.0 - k * 0.8) * sc, md.darkened(0.55).lerp(lt.lightened(0.1), pow(k, 1.3)))
		ci.draw_arc(C, (rb - 3.0) * sc, PI * 0.05, PI * 0.7, 24, Color(0.45, 1.0, 0.65, 0.55), 5.0 * sc, true)
		ci.draw_arc(C, (rb - 2.0) * sc, PI * 1.05, PI * 1.55, 24, Color(hi, 0.6), 4.0 * sc, true)
		# lente: bisel oscuro y disco de luz verde/blanca
		ci.draw_circle(C, 122.0 * sc, dk)
		ci.draw_arc(C, 122.0 * sc, 0, TAU, 64, lt.darkened(0.1), 6.0 * sc, true)
		for i in 9:
			var k2: float = float(i) / 8.0
			var col := Color(0.18, 0.75, 0.42).lerp(Color(0.55, 1.0, 0.7), k2).lerp(Color(1, 1, 1), pow(k2, 3.0) * 0.9)
			ci.draw_circle(C, lerpf(112.0, 22.0, k2) * sc * (1.0 + (p - 0.94) * 0.15 * k2), col.lerp(Color(0.2, 0.8, 0.45), (1.0 - p) * 0.6))
		if g != null:
			ci.draw_texture_rect(g, Rect2(C - Vector2(150, 150) * sc, Vector2(300, 300) * sc), false, Color(0.85, 1.0, 0.9, 0.5 * p))
		ci.draw_arc(C, 96.0 * sc, PI * 1.1, PI * 1.45, 18, Color(1, 1, 1, 0.35), 6.0 * sc, true)
		# cuello, bandas y remate
		taper.call(cy - rb + 20.0, cy - rb - 10.0, 150.0, 150.0, lt.darkened(0.25))
		taper.call(cy - rb - 60.0, cy - rb - 10.0, 105.0, 105.0, md)
		taper.call(cy - rb - 78.0, cy - rb - 60.0, 125.0, 125.0, lt.darkened(0.2))
		var top: float = cy - rb - 78.0
		taper.call(top - 36.0, top, 70.0, 118.0, md.darkened(0.15))
		taper.call(top - 52.0, top - 36.0, 22.0, 22.0, md)
		# emblema del Cuerpo: anillo entre dos barras, con brillo propio
		var ey: float = top - 52.0 - 18.0 - 48.0
		var E: Vector2 = P.call(0, ey)
		if g != null:
			ci.draw_texture_rect(g, Rect2(E - Vector2(170, 170) * sc, Vector2(340, 340) * sc), false, Color(0.45, 1.0, 0.65, 0.45 * p))
		taper.call(top - 70.0, top - 52.0, 82.0, 82.0, lt)
		taper.call(ey - 66.0, ey - 48.0, 82.0, 82.0, lt)
		ci.draw_circle(E, 40.0 * sc, Color(0.3, 1.0, 0.55, 0.16 * p))
		ci.draw_arc(E, 44.0 * sc, 0, TAU, 48, dk, 24.0 * sc, true)
		ci.draw_arc(E, 44.0 * sc, 0, TAU, 48, lt, 16.0 * sc, true)
		ci.draw_arc(E, 44.0 * sc, 0, TAU, 48, Color(0.85, 1.0, 0.9, 0.75 * p), 4.0 * sc, true)
		ci.draw_arc(E, 44.0 * sc, PI * 1.05, PI * 1.6, 16, Color(1, 1, 1, 0.5), 3.0 * sc, true)


## Arco de entrada a la Cámara de los Guardianes.
class Gate extends Node2D:
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var pts := PackedVector2Array([Vector2(-200, 0)])
		for i in 17:
			var a: float = PI + PI * float(i) / 16.0
			pts.append(Vector2(cos(a) * 200.0, -380.0 + sin(a) * 200.0))
		pts.append(Vector2(200, 0))
		draw_colored_polygon(pts, Color(0.04, 0.1, 0.08))
		var inner := PackedVector2Array([Vector2(-130, 0)])
		for i in 17:
			var a2: float = PI + PI * float(i) / 16.0
			inner.append(Vector2(cos(a2) * 130.0, -360.0 + sin(a2) * 130.0))
		inner.append(Vector2(130, 0))
		draw_colored_polygon(inner, Color(0.3, 1.0, 0.55, 0.25 + 0.08 * sin(t * 2.0)))
		draw_polyline(inner, Color(0.6, 1.0, 0.75, 0.7), 4.0, true)


## Alojamientos de los reclutas: torre baja con ventanas y balcón.
class Lodge extends Node2D:
	const W := 400.0
	const H := 380.0
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	## Para `Ambiente`: la luz que sale por el portal.
	func luces(_cx: float) -> Array:
		return [[position.x, 95.0, 0.8, Color(0.62, 1.0, 0.8), 0.0, 0.0]]

	func _draw() -> void:
		var x: float = -W * 0.5
		var cara := Color(0.17, 0.25, 0.27)
		var pie := Color(0.05, 0.085, 0.09)
		var canto := Color(0.06, 0.1, 0.11)
		# cuerpo, costado en sombra y ático retranqueado
		draw_primitive(PackedVector2Array([Vector2(x + W - 40, -H), Vector2(x + W + 30, -H + 26), Vector2(x + W + 30, 0), Vector2(x + W - 40, 0)]), PackedColorArray([canto, canto, pie.darkened(0.5), pie.darkened(0.5)]), PackedVector2Array())
		draw_primitive(PackedVector2Array([Vector2(x + 70, -H - 84), Vector2(x + W - 110, -H - 84), Vector2(x + W - 90, -H), Vector2(x + 50, -H)]), PackedColorArray([cara.lightened(0.05), cara, canto, canto]), PackedVector2Array())
		draw_primitive(PackedVector2Array([Vector2(x, -H), Vector2(x + W - 40, -H), Vector2(x + W - 40, 0), Vector2(x, 0)]), PackedColorArray([cara, cara.darkened(0.12), pie, pie]), PackedVector2Array())
		draw_line(Vector2(x + 70, -H - 84), Vector2(x + W - 110, -H - 84), Color(0.62, 1.0, 0.84, 0.5), 2.0, true)
		draw_rect(Rect2(x - 12, -H - 10, W - 14, 14), Color(0.27, 0.37, 0.38))
		draw_line(Vector2(x - 12, -H - 10), Vector2(x + W - 26, -H - 10), Color(0.62, 1.0, 0.84, 0.6), 2.0, true)
		# pilastras
		for i in 5:
			var px: float = x + i * 90.0 - 6.0 + (6.0 if i == 0 else 0.0)
			draw_primitive(PackedVector2Array([Vector2(px, -H + 4), Vector2(px + 14, -H + 4), Vector2(px + 14, 0), Vector2(px, 0)]), PackedColorArray([cara.lightened(0.12), canto, pie, cara.darkened(0.4)]), PackedVector2Array())
		# ventanas hundidas: unas encendidas y otras no
		for f in 3:
			draw_rect(Rect2(x, -H + 118.0 + f * 100.0, W - 40, 7), Color(0, 0, 0, 0.3))
			for c in 4:
				if f == 2 and (c == 1 or c == 2):
					continue
				var r := Rect2(x + 26.0 + c * 90.0, -H + 32.0 + f * 100.0, 44, 66)
				draw_rect(r.grow(5.0), Color(0.02, 0.035, 0.04))
				if (c * 5 + f * 3) % 4 != 1:
					var luz := Color(0.72, 1.0, 0.86, 0.72 + 0.05 * sin(t * 0.7 + c * 2.0 + f))
					draw_primitive(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([luz, luz, Color(0.2, 0.5, 0.38, 0.8), Color(0.2, 0.5, 0.38, 0.8)]), PackedVector2Array())
				draw_line(Vector2(r.get_center().x, r.position.y), Vector2(r.get_center().x, r.end.y), Color(0.02, 0.035, 0.04), 4.0)
		# portal
		var m: float = x + (W - 40) * 0.5
		draw_colored_polygon(PackedVector2Array([Vector2(m - 62, 0), Vector2(m - 62, -108), Vector2(m - 34, -140), Vector2(m + 34, -140), Vector2(m + 62, -108), Vector2(m + 62, 0)]), Color(0.21, 0.3, 0.31))
		draw_polygon(PackedVector2Array([Vector2(m - 46, 0), Vector2(m - 46, -102), Vector2(m - 26, -124), Vector2(m + 26, -124), Vector2(m + 46, -102), Vector2(m + 46, 0)]), PackedColorArray([Color(0.7, 1.0, 0.85), Color(0.3, 0.7, 0.52), Color(0.2, 0.52, 0.4), Color(0.2, 0.52, 0.4), Color(0.3, 0.7, 0.52), Color(0.7, 1.0, 0.85)]))
		draw_line(Vector2(m, -124), Vector2(m, 0), Color(0.03, 0.08, 0.07, 0.8), 4.0)
		RigBase.mancha(self, Vector2(m, -40), 130.0, Color(0.5, 1.0, 0.76, 0.18))
		draw_rect(Rect2(x - 14, -14, W + 20, 14), Color(0.03, 0.05, 0.055))


## Linternas que cruzan el cielo de Oa: estelas verdes a lo lejos.
class Fliers extends Node2D:
	var active: bool = false
	var _f: Array = []
	var _spawn: float = 0.0

	func _process(delta: float) -> void:
		var cam := get_viewport().get_camera_2d()
		if cam != null:
			position = cam.get_screen_center_position() - get_viewport_rect().size * 0.5 / cam.zoom
		if active:
			_spawn -= delta
			if _spawn <= 0.0:
				_spawn = randf_range(1.2, 3.0)
				var dir: float = 1.0 if randf() < 0.5 else -1.0
				_f.append({"p": Vector2(-100.0 if dir > 0 else 2020.0, randf_range(60.0, 380.0)), "v": Vector2(dir * randf_range(500.0, 900.0), randf_range(-40.0, 40.0))})
		for f in _f:
			f["p"] = (f["p"] as Vector2) + (f["v"] as Vector2) * delta
		_f = _f.filter(func(f: Dictionary) -> bool: return (f["p"] as Vector2).x > -200.0 and (f["p"] as Vector2).x < 2200.0)
		queue_redraw()

	func _draw() -> void:
		for f in _f:
			var p: Vector2 = f["p"]
			var v: Vector2 = (f["v"] as Vector2).normalized()
			draw_line(p - v * 90.0, p, Color(0.4, 1.0, 0.6, 0.3), 6.0, true)
			draw_circle(p, 4.0, Color(0.85, 1.0, 0.9, 0.9))
