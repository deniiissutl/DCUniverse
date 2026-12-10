extends ChapterLevel
## MODO LIBRE · MANSIÓN WAYNE Y BATCUEVA (se desbloquea al completar el
## Capítulo 8). Exploración tranquila, sin objetivos:
##   Mansión Wayne: terraza bajo la lluvia, biblioteca y Salón Galería, vestíbulo
##   con la Gran Escalinata y el retrato de Thomas y Martha Wayne, y el estudio
##   de Bruce con el reloj de pie que baja a la Batcueva. Alfred Pennyworth en
##   el vestíbulo, con conversaciones que van rotando.
##   Batcueva evolucionada: el Bat-Ordenador (rejugar capítulos, fichas de
##   personajes y casos), la armería (ponerse o quitarse el traje), la vitrina de
##   trofeos, el simulador holográfico y el Batmóvil.
## Las dos zonas viven en la misma escena: el reloj/ascensor las conecta con un
## fundido corto, sin pantallas de carga.

const GOLD := Color("#C9A24B")
const MANOR_X := 0.0
const CAVE_X := 12000.0
const MANOR_TINT := Color(0.66, 0.6, 0.56)
const CAVE_TINT := Color(0.56, 0.6, 0.7)

var free_roam: bool = true
## "manor" o "cave": dónde empieza esta visita al Modo Libre.
var start_zone: String = "manor"
var manor: Dictionary = {}
var cave: Dictionary = {}
var alfred: StoryActor
var points: Dictionary = {}
var zone: String = "manor"
var identity: String = "bruce"   # "bruce" (traje civil) o "batman"
var terminal: BatTerminal
var rain: CPUParticles2D
var sim: CombatSimulator
var _alfred_i: int = 0
var _portrait_i: int = 0
var _vista_i: int = 0
var _moving: bool = false
var _rain_state: int = -1


func _ready() -> void:
	area_name = "MODO LIBRE · MANSIÓN WAYNE"
	setup_base(MANOR_X + ManorKit.LEFT, CAVE_X + BatcaveKit.RIGHT, MANOR_TINT)
	manor = ManorKit.build(self, MANOR_X, 0.0, true)
	cave = BatcaveKit.build(self, CAVE_X)
	build_ground(Color("#2a2320"), Color("#0b0908"), false)
	# muros entre la mansión y la cueva (se pasa por el reloj)
	WorldPieces.block(world, MANOR_X + ManorKit.RIGHT + 60.0, 0, Vector2(120, 2600), "wall", false).visible = false
	WorldPieces.block(world, CAVE_X + BatcaveKit.LEFT - 60.0, 0, Vector2(120, 2600), "wall", false).visible = false
	# tras los créditos del Capítulo 8 se entra por el ascensor de la Batcueva
	start_zone = CampaignManager.free_roam_start
	CampaignManager.free_roam_start = "manor"
	if start_zone == "cave":
		_spawn_player("bruce", Vector2(CAVE_X + BatcaveKit.LIFT_X - 40.0, 0))
		player.facing = -1
	else:
		_spawn_player("bruce", Vector2(MANOR_X + ManorKit.FIRE_X - 300.0, 0))
	build_ui()
	rain = add_rain(500 if not GameState.low_gfx() else 220, Color(0.68, 0.76, 0.86, 0.3), 16, 1.0)
	sim = cave["sim"]
	sim.finished.connect(_on_sim_finished)
	(cave["armory"] as BatcaveKit.ArmoryCase).set_suit(true)
	alfred = actor("alfred", Vector2(MANOR_X + ManorKit.ALFRED_X, 0), -1)
	alfred.set_pose("upright")
	_build_points()
	# el archivo está completo: la historia ya se ha jugado entera
	for id in GameState.DOCUMENTS.keys():
		if not id in GameState.documents:
			GameState.documents.append(id)
	MissionManager.set_objective("Modo Libre", "Mansión Wayne y Batcueva")
	AudioManager.set_music_state("explore")
	_set_zone(start_zone, true)
	_intro_caption()


func _intro_caption() -> void:
	var C = CinematicManager
	busy = true
	await C.begin(camera, player, {"black": true})
	if start_zone == "cave":
		C.caption("LA BATCUEVA", "Modo Libre · El ascensor sube a la Mansión Wayne")
	else:
		C.caption("MANSIÓN WAYNE", "Modo Libre · El reloj del estudio baja a la Batcueva")
	await C.fade_in(1.0)
	await C.wait(0.8)
	await C.end()
	busy = false
	if start_zone == "cave":
		hud.hint("%s  interactuar · el Bat-Ordenador rejuega capítulos" % InputSetup.label_for("interact"))
	else:
		hud.hint("%s  interactuar · el reloj del estudio baja a la Batcueva" % InputSetup.label_for("interact"))


# =================================================================== jugador

func _spawn_player(who: String, pos: Vector2) -> void:
	var old: PlayerController = player
	identity = who
	if old != null:
		old.queue_free()
		player = null
	if camera == null:
		build_player("batman" if who == "batman" else "civilian", pos)
	else:
		player = PlayerController.new()
		player.profile = "batman" if who == "batman" else "civilian"
		player.position = pos
		world.add_child(player)
		camera.target = player
		camera.snap_to_target()
		if hud != null:
			hud.bind_player(player)
		for e in get_tree().get_nodes_in_group("enemies"):
			(e as Thug).setup_refs(player, director)
	if who == "bruce":
		(player.rig as HumanRig).apply_look("bruce_suit")
	player.armor_mul = 0.4
	player.died.connect(_on_player_died)
	frame_street_camera()
	camera.limit_top = -1300
	_apply_zone_limits()


## Cambio de identidad (vestidor del estudio o armería de la cueva).
func _change_identity() -> void:
	if _moving or sim.active:
		return
	_moving = true
	busy = true
	var to: String = "batman" if identity == "bruce" else "bruce"
	await hud.fade_to_black(0.3)
	AudioManager.play("armor" if to == "batman" else "keys", Vector2.INF, -6.0)
	var pos: Vector2 = player.global_position
	var face: int = player.facing
	_spawn_player(to, pos)
	player.facing = face
	(cave["armory"] as BatcaveKit.ArmoryCase).set_suit(to != "batman")
	_refresh_labels()
	_apply_gadgets()
	hud.fade_from_black(0.3)
	busy = false
	_moving = false


func _apply_gadgets() -> void:
	if identity == "batman" and zone == "cave":
		GameState.usable_gadgets = ["disco", "humo"]
	else:
		GameState.usable_gadgets = []
	GameState.gadget_index = 0


# =================================================================== zonas

func _apply_zone_limits() -> void:
	if camera == null:
		return
	if zone == "manor":
		camera.limit_left = int(MANOR_X + ManorKit.LEFT - 20.0)
		camera.limit_right = int(MANOR_X + ManorKit.RIGHT + 20.0)
	else:
		camera.limit_left = int(CAVE_X + BatcaveKit.LEFT - 20.0)
		camera.limit_right = int(CAVE_X + BatcaveKit.RIGHT + 20.0)


func _set_zone(z: String, instant: bool = false) -> void:
	zone = z
	area_name = "MODO LIBRE · MANSIÓN WAYNE" if z == "manor" else "MODO LIBRE · LA BATCUEVA"
	_apply_zone_limits()
	base_modulate = MANOR_TINT if z == "manor" else CAVE_TINT
	if instant:
		canvas_mod.color = base_modulate
	else:
		create_tween().tween_property(canvas_mod, "color", base_modulate, 0.4)
	_apply_gadgets()
	camera.snap_to_target()


## Reloj del estudio ↔ ascensor de la cueva: fundido corto, sin carga.
func _travel(to: String) -> void:
	if _moving or sim.active:
		return
	_moving = true
	busy = true
	player.lock(true)
	var clock: ManorKit.GrandClock = manor["clock"]
	if to == "cave":
		AudioManager.play("elevator", Vector2.INF, -6.0)
		var t := create_tween()
		t.tween_property(clock, "open", 1.0, 0.5)
		await t.finished
	else:
		AudioManager.play("elevator", Vector2.INF, -6.0)
	await hud.fade_to_black(0.35)
	if to == "cave":
		player.global_position = Vector2(CAVE_X + BatcaveKit.LIFT_X - 40.0, 0)
		player.facing = -1
		clock.open = 0.0
	else:
		player.global_position = Vector2(MANOR_X + ManorKit.CLOCK_X - 170.0, 0)
		player.facing = -1
		clock.open = 1.0
		create_tween().tween_property(clock, "open", 0.0, 0.9).set_delay(0.3)
	_set_zone(to)
	await get_tree().process_frame
	hud.fade_from_black(0.35)
	player.lock(false)
	busy = false
	_moving = false


func level_process(_delta: float) -> void:
	# la lluvia solo se ve y se oye en la terraza
	var outside: bool = zone == "manor" and player != null and player.global_position.x < MANOR_X + ManorKit.TERRACE_END + 200.0
	if rain != null:
		rain.visible = outside
	var rain_state: int = 0 if zone != "manor" else (2 if outside else 1)
	if rain_state != _rain_state:
		_rain_state = rain_state
		AudioManager.set_rain(rain_state > 0, -6.0 if rain_state == 2 else -22.0)
	if is_instance_valid(alfred) and not CinematicManager.active and player != null and absf(alfred.global_position.x - player.global_position.x) < 500.0:
		alfred.look_at_x(player.global_position.x)


# =================================================================== puntos

func _build_points() -> void:
	var M := MANOR_X
	var K := CAVE_X
	_add("vista", M + ManorKit.VISTA_X, "Contemplar Gotham", _on_vista)
	_add("familia", M + ManorKit.FAMILY_CASE_X, "Vitrina de la familia Wayne", func() -> void: _reflect("familia"))
	_add("viaje", M + ManorKit.TRAVEL_CASE_X, "Recuerdos del viaje", func() -> void: _reflect("viaje"))
	_add("galeria", M + ManorKit.GALLERY_X, "Salón Galería", func() -> void: _reflect("galeria"))
	_add("retrato", M + ManorKit.PORTRAIT_X, "Retrato de Thomas y Martha Wayne", _on_portrait)
	_add("alfred", M + ManorKit.ALFRED_X, "Hablar con Alfred", _on_alfred)
	_add("vestidor", M + ManorKit.WARDROBE_X, "Cambiar de identidad", _change_identity)
	_add("escritorio", M + ManorKit.DESK_X, "Escritorio de Bruce", func() -> void: _reflect("escritorio"))
	_add("reloj", M + ManorKit.CLOCK_X, "Bajar a la Batcueva", func() -> void: _travel("cave"))
	_add("ascensor", K + BatcaveKit.LIFT_X, "Subir a la Mansión Wayne", func() -> void: _travel("manor"))
	_add("ordenador", K + BatcaveKit.COMPUTER_X, "Bat-Ordenador", _open_terminal)
	_add("armeria", K + BatcaveKit.ARMORY_X, "Ponerse el traje", _change_identity)
	_add("simulador", K + BatcaveKit.SIM_X, "Simulador de combate", _start_sim)
	_add("vitrina", K + BatcaveKit.TROPHY_X, "Vitrina de trofeos", func() -> void: _reflect("trofeos"))
	_add("batmovil", K + BatcaveKit.CAR_X, "Batmóvil", func() -> void: _reflect("batmovil"))
	_refresh_labels()


func _add(key: String, x: float, lbl: String, cb: Callable) -> void:
	var p := FreePoint.new()
	p.position = Vector2(x, 0)
	p.label = lbl
	p.reach = 150.0
	p.used.connect(cb)
	world.add_child(p)
	points[key] = p


func _refresh_labels() -> void:
	(points["armeria"] as FreePoint).label = "Quitarse el traje" if identity == "batman" else "Ponerse el traje"
	(points["vestidor"] as FreePoint).label = "Vestirse de Bruce Wayne" if identity == "batman" else "Vestirse de Batman"


func _speaker() -> String:
	return "BATMAN_TRAJE" if identity == "batman" else "BRUCE_MANSIÓN"


## Reflexión breve (subtítulo con retrato, sin cortar el control).
func _reflect(key: String) -> void:
	var lines := {
		"familia": "El maletín de papá. Todavía huele a hospital. Y la última foto de los tres, antes del cine.",
		"viaje": "La espada de entrenamiento del santuario. Ducard me enseñó a no tener miedo. No me enseñó qué hacer después.",
		"galeria": "Gotham antes de los rascacielos. Mamá decía que la ciudad siempre había tenido arreglo.",
		"escritorio": "Informes de la junta, un presupuesto de «ascensores» y una nota de Lucius: «Placas nuevas, más ligeras. De nada».",
		"trofeos": "El paraguas de Cobblepot, el módulo de Nygma y la bala del .38. Para no olvidar cómo piensan.",
		"batmovil": "Lucius lo llamó prototipo de puente militar. En Gotham es lo único que llega antes que la policía.",
	}
	DialogueManager.clear()
	DialogueManager.say("BATMAN" if identity == "batman" else "BRUCE", String(lines.get(key, "")))


func _on_vista() -> void:
	var lines := [
		"Diez millones de personas y una sola noche cada vez.",
		"Desde aquí parece tranquila. Desde aquí siempre lo parece.",
		"La Torre Wayne, las grúas del Muelle 14 y, al fondo, las chimeneas de Ace Chemicals. Todo mi mapa en una ventana.",
	]
	DialogueManager.clear()
	DialogueManager.say("BATMAN" if identity == "batman" else "BRUCE", String(lines[_vista_i % lines.size()]))
	_vista_i += 1


func _on_portrait() -> void:
	busy = true
	var C = CinematicManager
	await C.begin(camera, player)
	await C.camera_to(Vector2(MANOR_X + ManorKit.PORTRAIT_X, -520.0), 1.3, 1.0)
	var lines := [
		["Thomas y Martha Wayne. Él curaba a cualquiera que cruzara la puerta del hospital. Ella pagaba los comedores del East End.", "serio"],
		["Papá decía que Gotham merecía que alguien creyera en ella. Empiezo a entenderle.", "neutral"],
		["Joe Chill les quitó una noche. Yo voy a devolverle a esta ciudad todas las demás.", "serio"],
	]
	var l: Array = lines[_portrait_i % lines.size()]
	_portrait_i += 1
	await C.line(_speaker(), String(l[0]), String(l[1]))
	await C.end()
	busy = false


func _on_alfred() -> void:
	busy = true
	var C = CinematicManager
	await C.begin(camera, player)
	alfred.look_at_x(player.global_position.x)
	await C.camera_to((alfred.global_position + player.global_position) * 0.5 + Vector2(0, -260), 1.25, 0.8)
	var general := [
		"¿Desea algo, señor? ¿Té, una cena a una hora civilizada, la lista de llamadas de la junta que lleva una semana ignorando?",
		"He mandado limpiar la alfombra del estudio. Por tercera vez. El barro de la cueva tiene una vocación admirable.",
		"El señor Fox ha llamado. Dice que la partida de «ascensores» empieza a llamar la atención de los auditores. Le he sugerido que instale uno.",
		"La prensa le ha visto entrar en tres galas esta semana y salir de ninguna. Empiezan a sospechar que se aburre. Yo empiezo a sospechar que no.",
		"El teniente Gordon ha dejado un mensaje en la centralita de Empresas Wayne. Pregunta por un donativo para el GCPD. Creo que es su manera de decir hola.",
		"Su padre plantó ese roble de la terraza el año que usted nació. Sigue en pie. Hay cosas en esta casa que resisten, señor.",
	]
	var suited := [
		"Señor, le recuerdo que el traje gotea sobre el parqué. Hay una cueva entera diseñada para eso.",
		"Si alguna visita le ve así por el vestíbulo, diré que es usted muy aficionado a los disfraces. No me lo ponga difícil.",
	]
	var pool: Array = suited + general if identity == "batman" and _alfred_i % 2 == 0 else general
	var line: String = String(pool[_alfred_i % pool.size()])
	_alfred_i += 1
	await C.line("ALFRED_M", line, "sarcastico" if _alfred_i % 3 != 0 else "neutral")
	await C.end()
	busy = false


# ------------------------------------------------------------------ cueva

func _open_terminal() -> void:
	if terminal != null:
		return
	busy = true
	player.lock(true)
	(cave["computer"] as BatcaveKit.Batcomputer).mode = "menu"
	var layer := CanvasLayer.new()
	layer.layer = 45
	add_ui(layer)
	terminal = BatTerminal.new()
	layer.add_child(terminal)
	terminal.closed.connect(_close_terminal)
	terminal.chapter_chosen.connect(func(n: int) -> void:
		_close_terminal()
		busy = true
		CampaignManager.cover()
		CampaignManager.start_chapter(n, 0))
	AudioManager.play("scan_done", Vector2.INF, -6.0)


func _close_terminal() -> void:
	if terminal == null:
		return
	terminal.get_parent().queue_free()
	terminal = null
	(cave["computer"] as BatcaveKit.Batcomputer).mode = "idle"
	player.lock(false)
	busy = false


func _start_sim() -> void:
	if sim.active:
		return
	(points["simulador"] as FreePoint).enabled = false
	player.global_position = Vector2(CAVE_X + BatcaveKit.SIM_X, 0)
	DialogueManager.say("SISTEMA", "SIMULADOR · TRES RONDAS · SPARRING HOLOGRÁFICO")
	sim.start(3)


func _on_sim_finished(completed: bool) -> void:
	(points["simulador"] as FreePoint).enabled = true
	if completed:
		DialogueManager.say("SISTEMA", "SIMULACIÓN COMPLETADA")
	else:
		DialogueManager.say("ALFRED", "Simulación abortada, señor. Incluso la luz pega fuerte cuando uno no duerme.")


func _on_player_died() -> void:
	sim.stop(false)
	await get_tree().create_timer(0.8).timeout
	GameState.heal_full()
	if is_instance_valid(player):
		player.revive_at(Vector2(CAVE_X + BatcaveKit.SIM_X - 600.0, 0))


## Punto interactivo sin marcador (Modo Libre: la interfaz se queda limpia; el
## aviso de la tecla aparece al acercarse).
class FreePoint:
	extends StoryPoint

	func _init() -> void:
		one_shot = false

	func _draw() -> void:
		pass

	func _process(_delta: float) -> void:
		pass
