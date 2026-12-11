extends ChapterLevel
## CAPÍTULO 3 · ACTO 3B — CIENCIAS APLICADAS, SUBNIVEL 3 DE LA TORRE WAYNE.
## Lucius Fox entrega a Bruce Wayne el traje blindado de Kevlar y fibra de
## carbono y el cinturón táctico. Desde aquí el jugador es Batman con el traje
## completo (capa con física, orejas puntiagudas y resistencia real al daño).
## Campo de pruebas subterráneo en cinco tramos: Batgarra, Batarangs contra
## drones, Cápsulas de humo frente a maniquíes armados, Visión Detective y un
## combate final contra los maniquíes tácticos de WayneTech.

const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")
const VAULT_X := 640.0
const GATE_A := 1020.0
const PANEL_X := 1600.0
const GATE_B := 2360.0
const GATE_C := 3620.0
const GATE_D := 5060.0
const WEAK_X := 5760.0
const END_X := 7150.0

const DROID_BARKS := {
	"idle": ["CALIBRACIÓN EN CURSO.", "PROTOCOLO DE PRUEBA 7-B.", "ESPERANDO SUJETO.", "SENSORES NOMINALES."],
	"suspicious": ["¿MOVIMIENTO?", "ANOMALÍA ÓPTICA.", "REVISANDO SECTOR."],
	"alert": ["SUJETO DETECTADO.", "INICIANDO COMBATE.", "OBJETIVO ADQUIRIDO."],
	"body": ["UNIDAD CAÍDA.", "PÉRDIDA DE SEÑAL EN UNIDAD 4."],
	"nervous": ["RECALCULANDO.", "PROBABILIDAD DE ÉXITO: BAJA."],
	"terrified": ["ERROR. ERROR.", "AMENAZA FUERA DE PARÁMETROS."],
	"search": ["RASTREO TÉRMICO.", "BARRIDO DE SECTOR."],
	"lost": ["SUJETO PERDIDO. VOLVIENDO A POSICIÓN."],
	"noise": ["SEÑAL ACÚSTICA.", "INVESTIGANDO RUIDO."],
	"power": ["FALLO DE ALIMENTACIÓN."],
	"blast": ["IMPACTO ESTRUCTURAL DETECTADO."],
}

var lucius: StoryActor
var lab: LabArt
var vault: SuitVault
var gates: Dictionary = {}
var drones: Array = []
var turret_droids: Array = []
var wave1: Array = []
var wave2: Array = []
var stage: int = 0
var _checkpoint: Vector2 = Vector2(300, 0)
var _failing: bool = false
var _panel: StoryPoint
var _charge: InteractableTypes.WeakWallCharge
var _weak: SolidBlock


func _ready() -> void:
	area_name = "CIENCIAS APLICADAS · SUBNIVEL 3 · TORRE WAYNE"
	setup_base(0.0, END_X + 250.0, Color(0.5, 0.54, 0.6))
	lab = LabArt.new()
	lab.width = END_X + 400.0
	world.add_child(lab)
	build_ground(Color("#25282d"), Color("#0a0b0d"), false)
	_build_course()
	build_player("civilian", Vector2(260, 0))
	(player.rig as HumanRig).apply_look("bruce_suit")
	player.locked = ["attack", "takedown", "counter", "dodge"]
	camera.y_offset = -240.0
	lucius = actor("lucius", Vector2(430, 0), -1)
	lucius.set_pose("upright")
	build_ui()
	AudioManager.set_music_state("explore")
	AudioManager.set_rain(false)
	GameState.usable_gadgets = ["disco"]
	GameState.gadget_index = 0
	_play_intro()


# =================================================================== escenario

func _build_course() -> void:
	for x in range(300, int(END_X), 560):
		var l := LabLight.new()
		l.position = Vector2(float(x), -820)
		world.add_child(l)
	vault = SuitVault.new()
	vault.position = Vector2(VAULT_X, 0)
	world.add_child(vault)
	gates["a"] = _gate(GATE_A)
	gates["b"] = _gate(GATE_B)
	gates["c"] = _gate(GATE_C)
	gates["d"] = _gate(GATE_D)
	# TRAMO 1 · BATGARRA: plataforma de calibración a 560 de altura
	WorldPieces.platform(world, PANEL_X - 200.0, -560.0, 420.0, "catwalk")
	WorldPieces.hook(world, PANEL_X - 160.0, -560.0)
	WorldPieces.hook(world, PANEL_X + 180.0, -560.0)
	WorldPieces.block(world, PANEL_X + 420.0, 0, Vector2(160, 300), "crate")
	WorldPieces.hook(world, PANEL_X + 420.0, -300.0)
	_panel = StoryPoint.new()
	_panel.position = Vector2(PANEL_X, -560)
	_panel.label = "Panel de calibración · abrir compuerta B"
	_panel.reach = 120.0
	_panel.marker_offset = Vector2(0, -170)
	_panel.enabled = false
	world.add_child(_panel)
	_panel.used.connect(_on_panel)
	# TRAMO 2 · BATARANGS: tres drones de pruebas
	for i in 3:
		var d := TestDrone.new()
		d.home = Vector2(2780.0 + i * 300.0, -420.0 - (i % 2) * 120.0)
		d.position = d.home
		d.level = self
		world.add_child(d)
		d.destroyed.connect(_on_drone_down)
		drones.append(d)
	# TRAMO 3 · HUMO: maniquíes armados tras barricadas, con focos
	for x in [4250.0, 4650.0]:
		WorldPieces.block(world, x - 90.0, 0, Vector2(70, 110), "crate")
		WorldPieces.lamp(world, x - 260.0, 0, 380.0, false, 420.0)
	turret_droids.append(_droid("t1", 4300.0, 4300.0, 4300.0, true, -1, Thug.Kind.ARMED))
	turret_droids.append(_droid("t2", 4700.0, 4700.0, 4700.0, true, -1, Thug.Kind.ARMED))
	# TRAMO 4 · VISIÓN DETECTIVE: muro con un punto débil invisible a simple vista
	_weak = WorldPieces.block(world, WEAK_X, 0, Vector2(120, 900), "weak")
	_charge = InteractableTypes.WeakWallCharge.new()
	_charge.position = Vector2(WEAK_X - 90.0, 0)
	_charge.needs_detective = true
	_charge.label = "Punto débil estructural · aplicar gel explosivo"
	_charge.enabled = false
	_charge.wall = _weak
	world.add_child(_charge)
	_charge.used.connect(_on_charge)
	# TRAMO 5 · ARENA: maniquíes tácticos al otro lado del muro
	wave1.append(_droid("w1", 6200.0, 6050.0, 6400.0, false, -1, Thug.Kind.THUG))
	wave1.append(_droid("w2", 6600.0, 6450.0, 6800.0, false, -1, Thug.Kind.THUG))
	wave1.append(_droid("w3", 6900.0, 6800.0, 7000.0, true, -1, Thug.Kind.THUG))
	for e in wave1 + turret_droids:
		(e as Thug).set_physics_process(false)
		(e as Thug).visible = false
	for e in turret_droids:
		(e as Thug).visible = true


func _gate(x: float) -> SolidBlock:
	var g: SolidBlock = WorldPieces.block(world, x, 0, Vector2(70, 900), "gate")
	return g


func _droid(id: String, x: float, pmin: float, pmax: float, post: bool, face: int, kind: int) -> Thug:
	var e := Thug.new()
	e.enemy_id = id
	e.look = "droid"
	e.kind = kind
	e.patrol_min = pmin
	e.patrol_max = pmax
	e.post = post
	e.post_facing = face
	e.display_name = "Maniquí táctico WayneTech"
	e.position = Vector2(x, 0)
	world.add_child(e)
	e.barks = DROID_BARKS
	e.setup_refs(player, director)
	return e


# =================================================================== guion

func _play_intro() -> void:
	var C = CinematicManager
	busy = true
	await C.begin(camera, player, {"black": true})
	await C.camera_cut(Vector2(VAULT_X, -420), 0.85)
	C.caption("CIENCIAS APLICADAS · SUBNIVEL 3", "Torre Wayne · Un departamento que no figura en los planos")
	await C.fade_in(2.2)
	C.sfx("elevator", -8.0)
	await C.camera_to(Vector2(420, -260), 1.2, 2.0)
	await C.line("LUCIUS", "Ciencias Aplicadas. Cuando cancelaron el programa militar, la junta mandó cerrarlo. Yo me limité a apagar la luz del pasillo.", "neutral")
	await C.line("BRUCE_HERIDO", "Y lo que había dentro siguió aquí.", "neutral")
	await C.line("LUCIUS", "Lo que había dentro siguió mejorando. Por las noches. Con presupuestos que, oficialmente, se gastaban en ascensores.", "sarcastico")
	C.hide_dialogue()
	await C.camera_to(Vector2(VAULT_X, -320), 1.3, 1.6)
	C.mark(vault, "CÁMARA ACORAZADA · PROTOTIPO NS-9", GOLD, 0, Vector2(90, 320))
	await C.wait(1.8)
	C.clear_marks()
	await C.camera_to(Vector2(420, -240), 1.0, 1.2)
	await C.end()
	busy = false
	lucius.follow_target = player
	lucius.follow_offset = -140.0
	MissionManager.set_objective("Ciencias Aplicadas", "Acércate a la cámara acorazada")
	var p := StoryPoint.new()
	p.position = Vector2(VAULT_X - 80.0, 0)
	p.label = "Cámara acorazada · Prototipo NS-9"
	p.reach = 140.0
	# marcador sobre el maniquí, a la derecha de los planos del traje
	p.marker_offset = Vector2(110, -470)
	world.add_child(p)
	p.used.connect(_play_suit)


func _play_suit() -> void:
	busy = true
	var C = CinematicManager
	await C.begin(camera, player)
	lucius.follow_target = null
	if C.skipping:
		lucius.teleport(VAULT_X + 170.0)
	else:
		lucius.walk_to(VAULT_X + 170.0, 130.0)
	player.facing = 1
	await C.camera_to(Vector2(VAULT_X, -300), 1.45, 1.4)
	vault.open = true
	C.sfx("hack", -4.0)
	await C.wait(0.8)
	lucius.look_at_x(player.global_position.x)
	await C.line("LUCIUS", "Blindaje NS-9. Kevlar de doble trama sobre un tejido balístico, placas articuladas de fibra de carbono y refuerzo de titanio en las juntas.", "neutral")
	await C.line("BRUCE_HERIDO", "Parece un arnés de artificiero.", "analiza")
	await C.line("LUCIUS", "Es lo que la junta pagó: un prototipo militar sin pintar, sin capucha y sin capa. Lo demás lo he ido fabricando por mi cuenta.", "sarcastico")
	await C.line("LUCIUS", "Detiene un cuchillo y una bala de pequeño calibre. Una bala del .38, por ejemplo.", "neutral")
	await C.line("BRUCE_HERIDO", "Llega con un día de retraso.", "serio")
	await C.line("LUCIUS", "Lo he notado. No lo vuelva a probar sin él puesto.", "sarcastico")
	var pick: int = await C.choice("BRUCE_HERIDO", "¿Qué le pides a Lucius Fox?", PackedStringArray([
		"«En negro. Y que la máscara oculte la parte superior del rostro.»",
		"«Quiero que el miedo trabaje antes que los puños. Las orejas se quedan.»",
	]))
	if pick == 0:
		GameState.add_intelligence(1)
		GameState.flags["ch3_traje"] = "negro"
		await C.line("LUCIUS", "Negro mate. Absorbe la luz de las farolas. Una elección muy… práctica.", "neutral")
	else:
		GameState.add_fear(8.0)
		GameState.flags["ch3_traje"] = "orejas"
		await C.line("LUCIUS", "Un murciélago del tamaño de una puerta. Los delincuentes de Gotham van a dormir muy mal.", "sarcastico")
	C.hide_dialogue()
	await _assemble_suit()
	await C.fade_out(0.8)
	C.sfx("armor", -2.0)
	vault.empty = true
	_suit_up()
	C.player = player
	player.lock(true)
	await C.wait(0.9)
	await C.camera_cut(Vector2(player.global_position.x + 40.0, -260), 1.55)
	await C.fade_in(1.4)
	C.shake(3.0, 0.4)
	await C.line("BATMAN_TRAJE", "…", "serio")
	await C.line("LUCIUS", "Le queda como un guante. Literalmente: los guanteletes llevan tres cuchillas para bloquear golpes.", "neutral")
	await C.line("LUCIUS", "Antes de llevárselo a la calle, el campo de pruebas. Drones, maniquíes tácticos y un muro que se resiste. Calibraremos cada sistema por separado.", "neutral")
	await C.line("BATMAN_TRAJE", "Empecemos.", "serio")
	C.hide_dialogue()
	await C.camera_to(Vector2(player.global_position.x + 200.0, -260), 1.0, 1.0)
	await C.end()
	busy = false
	gates["a"].open()
	lucius.teleport(GATE_A - 140.0)
	lucius.face(1)
	stage = 1
	_checkpoint = Vector2(GATE_A + 120.0, 0)
	MissionManager.complete_current()
	MissionManager.set_objective("Calibración 1/5 · Batgarra", "Sube a la plataforma de calibración y abre la compuerta B")
	_panel.enabled = true
	hud.toast_msg("TRAJE NS-9 · KEVLAR + FIBRA DE CARBONO · DAÑO RECIBIDO −40 %")
	DialogueManager.say("LUCIUS FOX", "Batgarra: apunte a los anclajes de la pasarela. El cable aguanta tres veces su peso.")
	hud.hint("%s  Batgarra hacia el anclaje · %s mantenido en el aire  planear con la capa" % [InputSetup.label_for("grapple"), InputSetup.label_for("jump")])


## Banco de ensamblaje: Lucius trabaja en el terminal mientras el brazo de
## soldadura acopla la capucha, la capa y, por último, pinta el traje y
## estampa el emblema. Bruce lo ve nacer pieza a pieza.
func _assemble_suit() -> void:
	var C = CinematicManager
	if C.skipping:
		vault.set_build(3)
		return
	lucius.teleport(VAULT_X + 250.0)
	lucius.face(-1)
	lucius.set_pose("tend")
	await C.camera_to(Vector2(VAULT_X + 60.0, -330), 1.35, 1.0)
	C.sfx("keys", -6.0)
	await C.line("LUCIUS", "Terminal de ensamblaje en línea. Primero, la capucha: grafito moldeado, comunicaciones y lentes con amplificación de luz.", "neutral")
	await vault.weld("head", 1.6)
	vault.set_build(1)
	C.sfx("armor", -4.0)
	C.shake(2.0, 0.2)
	await C.wait(0.6)
	await C.line("LUCIUS", "La capa es nailon con memoria: le paso una corriente y se vuelve rígida para planear.", "neutral")
	await vault.weld("chest", 1.0)
	vault.set_build(2)
	C.sfx("whoosh", -2.0)
	await C.wait(0.8)
	C.sfx("keys", -6.0)
	await C.line("LUCIUS", "Y por último la pintura. Negro mate, anti-reflectante. Y el símbolo en el pecho.", "neutral")
	await C.line("BRUCE_HERIDO", "El blindaje más grueso, justo detrás del emblema.", "analiza")
	await C.line("LUCIUS", "Quiere que le disparen ahí. Entendido. No me pida que lo apruebe.", "sarcastico")
	await vault.paint(1.6)
	vault.set_build(3)
	C.sfx("scan_done", -4.0)
	FX.flash(world, vault.part_pos("chest"), 1.6, Color(0.85, 0.92, 1.0))
	C.shake(3.0, 0.3)
	lucius.set_pose("upright")
	lucius.look_at_x(player.global_position.x)
	await C.wait(1.0)
	await C.line("LUCIUS", "El cinturón táctico va aparte: batarangs de carbono, cápsulas de humo y un lanzagarfios con microcable de grafeno.", "neutral")
	C.hide_dialogue()


## Sustituye a Bruce Wayne de traje por Batman con el blindaje NS-9.
func _suit_up() -> void:
	var pos: Vector2 = player.global_position
	var old: PlayerController = player
	player = PlayerController.new()
	player.profile = "batman"
	player.position = pos
	player.armor_mul = 0.6
	player.locked = ["gadget", "detective"]
	world.add_child(player)
	player.facing = 1
	old.queue_free()
	camera.target = player
	hud.bind_player(player)
	player.died.connect(_on_player_died)
	for e in turret_droids + wave1:
		(e as Thug).setup_refs(player, director)
	for d in drones:
		(d as TestDrone).target = player
	GameState.flags["traje_ns9"] = true
	GameState.suit_level = 2


func _on_panel() -> void:
	AudioManager.play("scan_done", Vector2.INF, -4.0)
	gates["b"].open()
	stage = 2
	_checkpoint = Vector2(GATE_B + 120.0, 0)
	player.locked = ["detective"]
	GameState.usable_gadgets = ["disco"]
	GameState.gadget_index = 0
	GameState.gadget_changed.emit("disco")
	MissionManager.complete_current()
	MissionManager.set_objective("Calibración 2/5 · Batarangs", "Derriba los drones de prueba (0/3)")
	DialogueManager.say("LUCIUS FOX", "Batarangs de fibra de carbono, filo romo. Tres drones de prueba: disparan pulsos aturdidores, nada personal.")
	hud.toast_msg("GADGET DESBLOQUEADO · BATARANG")
	hud.hint("%s  lanzar batarang (apunta solo al dron más cercano) · %s  esquivar los pulsos" % [InputSetup.label_for("gadget_use"), InputSetup.label_for("dodge")])
	for d in drones:
		(d as TestDrone).active = true


func _on_drone_down() -> void:
	var n: int = 0
	for d in drones:
		if (d as TestDrone).down:
			n += 1
	MissionManager.update_detail("Derriba los drones de prueba (%d/3)" % n)
	if n < 3:
		return
	DialogueManager.say("LUCIUS FOX", "Tres de tres. El departamento de contabilidad me va a odiar: cada uno cuesta lo que un coche.")
	gates["c"].open()
	stage = 3
	_checkpoint = Vector2(GATE_C + 120.0, 0)
	GameState.usable_gadgets = ["disco", "humo"]
	GameState.smoke_charges = 3
	GameState.gadget_changed.emit("disco")
	MissionManager.complete_current()
	MissionManager.set_objective("Calibración 3/5 · Cápsulas de humo", "Neutraliza los maniquíes armados del pasillo iluminado")
	hud.toast_msg("GADGET DESBLOQUEADO · CÁPSULAS DE HUMO ×3")
	hud.hint("%s  cambiar gadget · %s  lanzar humo · dentro del humo los sensores no te ven ni te alcanzan sus pulsos · %s  derribo" % [InputSetup.label_for("gadget_next"), InputSetup.label_for("gadget_use"), InputSetup.label_for("takedown")])
	await get_tree().create_timer(2.5).timeout
	DialogueManager.say("LUCIUS FOX", "Esos dos llevan emisores de pulsos con puntería automática. Dentro del humo, sus sensores ópticos son inútiles.")
	for e in turret_droids:
		(e as Thug).set_physics_process(true)
	MissionManager.track_enemies(turret_droids, "Maniquíes armados neutralizados", _on_turrets_done)


func _on_turrets_done() -> void:
	gates["d"].open()
	stage = 4
	_checkpoint = Vector2(GATE_D + 120.0, 0)
	player.locked = []
	MissionManager.complete_current()
	MissionManager.set_objective("Calibración 4/5 · Visión Detective", "Encuentra el punto débil del muro de hormigón")
	DialogueManager.say("LUCIUS FOX", "Visión Detective: el visor cruza sonar, térmica y análisis estructural. Busque el punto débil de ese muro.")
	hud.toast_msg("VISIÓN DETECTIVE ACTIVADA")
	hud.hint("%s  Visión Detective · revela enemigos tras los muros y puntos débiles" % InputSetup.label_for("detective"))
	_charge.enabled = true
	for e in wave1:
		(e as Thug).visible = true
		(e as Thug).set_physics_process(true)


func _on_charge() -> void:
	DialogueManager.say("LUCIUS FOX", "Gel explosivo de expansión controlada. Yo que usted me apartaría.")
	await get_tree().create_timer(1.9).timeout
	FX.explosion(world, Vector2(WEAK_X, -200))
	stage = 5
	_checkpoint = Vector2(WEAK_X - 200.0, 0)
	MissionManager.complete_current()
	MissionManager.set_objective("Calibración 5/5 · Combate", "Maniquíes tácticos neutralizados (0/3)")
	DialogueManager.say("LUCIUS FOX", "Última prueba: combate cuerpo a cuerpo. Los he programado con los patrones de ataque de las bandas del East End.")
	hud.hint("%s golpe · %s golpe fuerte · %s contraataque (cuando el maniquí destella) · %s esquivar" % [InputSetup.label_for("attack_light"), InputSetup.label_for("attack_heavy"), InputSetup.label_for("counter"), InputSetup.label_for("dodge")])
	for e in wave1:
		(e as Thug).go_combat(true)
	AudioManager.set_music_state("combat")
	MissionManager.track_enemies(wave1, "Maniquíes tácticos neutralizados", _on_wave1_done)


func _on_wave1_done() -> void:
	DialogueManager.say("LUCIUS FOX", "Segunda oleada. Incluye el modelo acorazado: los golpes rápidos no le hacen nada. Pruebe con fuerza… o con ingenio.")
	stage = 6
	await get_tree().create_timer(1.6).timeout
	wave2.append(_droid("v1", 6300.0, 6200.0, 6500.0, false, 1, Thug.Kind.THUG))
	wave2.append(_droid("v2", 6900.0, 6700.0, 7000.0, false, -1, Thug.Kind.BRUTE))
	wave2.append(_droid("v3", 7050.0, 6900.0, 7100.0, false, -1, Thug.Kind.THUG))
	wave2.append(_droid("v4", 6100.0, 6000.0, 6300.0, true, 1, Thug.Kind.ARMED))
	for e in wave2:
		FX.flash(world, (e as Node2D).global_position + Vector2(0, -100), 1.4, Color(0.4, 0.8, 1.0))
		(e as Thug).go_combat(true)
	AudioManager.play("alarm", Vector2.INF, -8.0)
	MissionManager.complete_current()
	MissionManager.set_objective("Calibración 5/5 · Combate", "Segunda oleada")
	MissionManager.track_enemies(wave2, "Segunda oleada neutralizada", _on_course_done)


func _on_course_done() -> void:
	AudioManager.set_music_state("explore")
	stage = 7
	busy = true
	MissionManager.complete_current()
	var C = CinematicManager
	await C.begin(camera, player)
	lucius.teleport(player.global_position.x - 320.0)
	lucius.face(1)
	await C.camera_to(Vector2(player.global_position.x - 140.0, -260), 1.3, 1.4)
	await C.line("LUCIUS", "Siete maniquíes, tres drones y un muro de carga. El blindaje registra decenas de impactos y ninguna perforación.", "neutral")
	await C.line("BATMAN_TRAJE", "El traje funciona. Ahora necesito llegar a los muelles sin que Gotham me vea venir.", "serio")
	await C.line("LUCIUS", "Para eso tengo otra cosa. Un puente militar móvil que el ejército rechazó por… exceso de entusiasmo.", "neutral")
	await C.line("LUCIUS", "Chasis MV-T. Soporta calibre .50, tiene blindaje reactivo y un propulsor que convierte un túnel de metro en una pista de despegue.", "neutral")
	await C.line("BATMAN_TRAJE", "¿Viene en negro?", "neutral")
	await C.line("LUCIUS", "…Viene en negro.", "sarcastico")
	C.hide_dialogue()
	await C.fade_out(1.4)
	await C.chapter_card("CAPÍTULO 3 · FORJANDO LA LEYENDA", "PRUEBA DEL BATMÓVIL", "Túneles abandonados de Gotham · 23:40 HRS", 3.2)
	CampaignManager.cover()
	await C.end()
	finish_part()


# =================================================================== derrota y reintentos

func _on_player_died() -> void:
	if _failing:
		return
	_failing = true
	busy = true
	DialogueManager.clear()
	DialogueManager.say("LUCIUS FOX", "Constantes vitales en rojo. Reinicio el tramo. Y recuerde: el traje para balas, no para la arrogancia.")
	await get_tree().create_timer(1.4).timeout
	await hud.fade_to_black(0.6)
	director.clear()
	GameState.heal_full()
	GameState.break_combo()
	GameState.smoke_charges = 3
	var group: Array = []
	match stage:
		3:
			group = turret_droids
		5:
			group = wave1
		6:
			group = wave2
	for e in group:
		if is_instance_valid(e):
			(e as Thug).revive_full()
	player.revive_at(_checkpoint)
	camera.snap_to_target()
	hud.fade_from_black(0.8)
	hud.toast_msg("REINICIO DEL TRAMO DE CALIBRACIÓN")
	await get_tree().create_timer(0.8).timeout
	if stage == 3:
		MissionManager.track_enemies(turret_droids, "Maniquíes armados neutralizados", _on_turrets_done)
	elif stage == 5:
		for e in wave1:
			(e as Thug).go_combat(true)
		MissionManager.track_enemies(wave1, "Maniquíes tácticos neutralizados", _on_wave1_done)
	elif stage == 6:
		for e in wave2:
			(e as Thug).go_combat(true)
		MissionManager.track_enemies(wave2, "Segunda oleada neutralizada", _on_course_done)
	_failing = false
	busy = false


func level_process(_delta: float) -> void:
	if stage == 0 and lucius.follow_target != null and absf(lucius.global_position.x - player.global_position.x) > 600.0:
		lucius.teleport(player.global_position.x - 200.0)


# =================================================================== piezas

class TestDrone:
	extends Node2D
	## Dron de pruebas de WayneTech: flota, patrulla y dispara pulsos
	## aturdidores lentos. Un batarang lo derriba (grupo «disc_targets»).
	signal destroyed
	var home: Vector2
	var level: Node
	var target: Node2D = null
	var active: bool = false
	var down: bool = false
	var _t: float = 0.0
	var _fire: float = 2.0
	var _vy: float = 0.0
	var _spr: Sprite2D
	var _hum: AudioStreamPlayer
	var _light: PointLight2D

	func _ready() -> void:
		add_to_group("disc_targets")
		z_index = 6
		_t = randf() * 5.0
		_spr = Sprite2D.new()
		_spr.texture = RigBase.sprite("res://assets/sprites/props/drone.png")
		_spr.scale = Vector2(0.5, 0.5)
		add_child(_spr)
		_light = PointLight2D.new()
		_light.texture = FX.radial_texture()
		_light.texture_scale = 1.2
		_light.color = Color(0.4, 0.8, 1.0)
		_light.energy = 0.8
		add_child(_light)

	func is_hittable() -> bool:
		return active and not down

	func aim_point() -> Vector2:
		return global_position

	func hit_by_disc(a: Vector2, b: Vector2) -> bool:
		if down or not active:
			return false
		if Geometry2D.get_closest_point_to_segment(global_position, a, b).distance_to(global_position) > 55.0:
			return false
		down = true
		FX.sparks(get_parent(), global_position)
		FX.flash(get_parent(), global_position, 1.6, Color(0.5, 0.85, 1.0))
		AudioManager.play("crash", global_position, -8.0)
		_light.energy = 0.0
		destroyed.emit()
		return true

	func _physics_process(delta: float) -> void:
		_t += delta
		if down:
			if global_position.y < -20.0:
				_vy += 1600.0 * delta
				global_position.y = minf(global_position.y + _vy * delta, -20.0)
				rotation += delta * 4.0
				if global_position.y >= -20.0:
					FX.dust(get_parent(), global_position)
					AudioManager.play("debris", global_position, -10.0)
			return
		global_position = home + Vector2(sin(_t * 0.8) * 160.0, sin(_t * 2.1) * 18.0)
		_spr.rotation = cos(_t * 0.8) * 0.12
		if not active or target == null or not is_instance_valid(target):
			return
		_spr.flip_h = target.global_position.x < global_position.x
		if absf(target.global_position.x - global_position.x) < 900.0:
			_fire -= delta
			if _fire <= 0.0:
				_fire = randf_range(2.2, 3.2)
				var s := PulseShot.new()
				s.global_position = global_position + Vector2(0, 10)
				s.vel = ((target as PlayerController).chest_position() - s.global_position).normalized() * 520.0
				s.target = target
				get_parent().add_child(s)
				AudioManager.play("detect", global_position, -6.0)


class PulseShot:
	extends Node2D
	## Pulso aturdidor de baja energía (drones y maniquíes de pruebas).
	var vel: Vector2
	var target: Node2D
	var life: float = 3.0

	func _ready() -> void:
		z_index = 24

	func _physics_process(delta: float) -> void:
		life -= delta
		global_position += vel * delta
		if is_instance_valid(target):
			var pc: PlayerController = target
			if pc.chest_position().distance_to(global_position) < 42.0:
				if pc.receive_attack(8, self, "bullet"):
					FX.flash(get_parent(), global_position, 0.9, Color(0.4, 0.8, 1.0))
				life = 0.0
		if life <= 0.0 or global_position.y > 0.0:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		draw_line(Vector2.ZERO, -vel.normalized() * 40.0, Color(0.4, 0.8, 1.0, 0.35), 8.0, true)
		draw_circle(Vector2.ZERO, 9.0, Color(0.5, 0.85, 1.0, 0.9))
		draw_circle(Vector2.ZERO, 4.0, Color(1, 1, 1, 0.95))


class SuitVault:
	extends Node2D
	## Cámara acorazada con el traje NS-9 expuesto en un maniquí (HeroRig real,
	## con su capa colgando por física) tras un cristal blindado. En la pared del
	## fondo, los planos frontales del traje definitivo (el mismo de la vitrina de
	## la Batcueva): holograma cian que la pintura colorea de arriba abajo.
	const PLANS_TEX := "res://assets/sprites/props/batsuit_display.png"
	const PLANS := Rect2(-166, -486, 106, 212)
	var open: bool = false
	var _plans: Texture2D
	var empty: bool = false
	var _k: float = 0.0
	var _rig: HeroRig
	## brazo robótico de soldadura (punta en coordenadas locales)
	var _tool: Vector2 = Vector2(150, -520)
	var _tool_goal: Vector2 = Vector2(150, -520)
	var _welding: bool = false
	var _spark_t: float = 0.0
	var _scan: float = -1.0
	var _t: float = 0.0

	func _ready() -> void:
		z_index = -2
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_plans = load(PLANS_TEX) as Texture2D
		_rig = HeroRig.new()
		_rig.position = Vector2(0, -60)
		_rig.facing = 1
		_rig.build = 0
		add_child(_rig)
		_rig.set_pose({"lean": 0.0, "head": 0.05, "l_sh": 0.18, "l_el": 0.1, "r_sh": -0.12, "r_el": 0.12, "l_hip": 0.06, "l_knee": 0.02, "r_hip": -0.06, "r_knee": 0.02, "drop": 0.0})
		_rig.snap_pose()
		_rig.tint = Color(0.9, 0.95, 1.05)
		var l := PointLight2D.new()
		l.texture = FX.radial_texture()
		l.texture_scale = 3.0
		l.color = Color(0.75, 0.85, 1.0)
		l.energy = 1.1
		l.position = Vector2(0, -260)
		add_child(l)

	func set_build(b: int) -> void:
		_rig.build = b
		if b >= 2:
			_rig.reset_cape()
		_welding = false
		_tool_goal = Vector2(150, -520)

	## Posición global de una articulación del maniquí ("head", "chest"...).
	func part_pos(joint: String) -> Vector2:
		return to_global(_rig.position + (_rig.J.get(joint, Vector2.ZERO) as Vector2))

	## Lleva el soldador hasta la pieza y suelta chispas durante 'dur' segundos.
	func weld(joint: String, dur: float) -> void:
		_tool_goal = _rig.position + (_rig.J.get(joint, Vector2.ZERO) as Vector2) + Vector2(26, -6)
		await get_tree().create_timer(0.6).timeout
		_welding = true
		AudioManager.play("spark", global_position, -4.0)
		await get_tree().create_timer(dur).timeout
		_welding = false

	## Barrido de pintura de arriba abajo (luz de escaneo sobre el traje).
	func paint(dur: float) -> void:
		_tool_goal = Vector2(150, -520)
		_scan = 0.0
		var tw := create_tween()
		tw.tween_property(self, "_scan", 1.0, dur)
		await tw.finished
		_scan = -1.0

	func _process(delta: float) -> void:
		_t += delta
		_k = move_toward(_k, 1.0 if open else 0.0, delta * 0.8)
		_rig.visible = not empty
		_tool = _tool.lerp(_tool_goal, clampf(delta * 4.0, 0.0, 1.0))
		if _welding:
			_spark_t -= delta
			if _spark_t <= 0.0:
				_spark_t = 0.07
				FX.burst(get_parent(), to_global(_tool), Color(1.0, 0.8, 0.45), 7, 360.0, 0.35, 2.5, 1200.0)
				if randf() < 0.3:
					FX.flash(get_parent(), to_global(_tool), 0.5, Color(0.8, 0.9, 1.0))
		queue_redraw()

	## Planos del traje definitivo: 0 = holograma, 3 = a todo color.
	func _draw_plans() -> void:
		var frame := PLANS.grow_individual(4, 6, 4, 22)
		draw_rect(frame, Color("#06090d"))
		for i in 10:
			var y: float = frame.position.y + 10.0 + i * 24.0
			draw_line(Vector2(frame.position.x, y), Vector2(frame.end.x, y), Color(0.56, 0.7, 0.77, 0.07), 1.0)
		draw_rect(frame, Color(0.56, 0.7, 0.77, 0.4), false, 2.0)
		draw_string(UIKit.mono_font(), Vector2(frame.position.x + 6, frame.end.y - 6), "NS-9", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#8FB3C4"))
		if _plans == null:
			return
		var holo := Color(0.42, 0.8, 1.0, 0.42 + 0.12 * _rig.build)
		var done: bool = _rig.build >= 3 or empty
		if done:
			draw_texture_rect(_plans, PLANS, false)
			return
		draw_texture_rect(_plans, PLANS, false, holo)
		if _scan >= 0.0:
			# la pintura colorea los planos al mismo ritmo que el barrido del maniquí
			var sz: Vector2 = _plans.get_size()
			var r := Rect2(PLANS.position, Vector2(PLANS.size.x, PLANS.size.y * _scan))
			draw_texture_rect_region(_plans, r, Rect2(Vector2.ZERO, Vector2(sz.x, sz.y * _scan)))
			draw_line(Vector2(PLANS.position.x, r.end.y), Vector2(PLANS.end.x, r.end.y), Color(0.85, 0.95, 1.0, 0.8), 1.5)

	func _draw() -> void:
		draw_rect(Rect2(-170, -560, 340, 560), Color("#0d1016"))
		draw_rect(Rect2(-170, -560, 340, 560), Color("#3a404a"), false, 6.0)
		draw_rect(Rect2(-120, -60, 240, 60), Color("#20242b"))
		draw_string(UIKit.mono_font(), Vector2(-150, -580), "PROTOTIPO NS-9 · NO AUTORIZADO", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#C9A24B"))
		_draw_plans()
		# cristal blindado que sube
		var gh: float = 500.0 * (1.0 - _k)
		draw_rect(Rect2(-160, -60 - gh, 320, gh), Color(0.6, 0.75, 0.9, 0.12))
		draw_line(Vector2(-160, -60 - gh), Vector2(160, -60 - gh), Color(0.8, 0.9, 1.0, 0.4), 2.0)
		if empty:
			return
		# brazo robótico de ensamblaje colgado del techo
		var base := Vector2(150, -556)
		var elbow: Vector2 = base.lerp(_tool, 0.5) + Vector2(60, -20)
		draw_rect(Rect2(base - Vector2(26, 6), Vector2(52, 12)), Color("#2a2f37"))
		draw_line(base, elbow, Color("#3a414c"), 14.0, true)
		draw_line(elbow, _tool, Color("#4a525e"), 10.0, true)
		draw_circle(elbow, 9.0, Color("#C9A24B"))
		draw_circle(_tool, 6.0, Color("#1b1f26"))
		if _welding:
			var fl: float = 0.6 + 0.4 * sin(_t * 60.0)
			draw_circle(_tool, 9.0 * fl, Color(0.75, 0.88, 1.0, 0.85))
			draw_circle(_tool, 4.0, Color(1, 1, 1, 1))
		# barrido de pintura: banda luminosa que baja por el traje
		if _scan >= 0.0:
			var y: float = lerpf(-470.0, -70.0, _scan)
			draw_rect(Rect2(-120, y - 6, 240, 12), Color(0.56, 0.7, 0.77, 0.35))
			draw_line(Vector2(-130, y), Vector2(130, y), Color(0.85, 0.95, 1.0, 0.9), 2.0)


class LabLight:
	extends Node2D
	func _ready() -> void:
		z_index = -1
		var l := PointLight2D.new()
		l.texture = FX.radial_texture()
		l.texture_scale = 6.5
		l.energy = 0.95
		l.color = Color(0.8, 0.9, 1.0)
		l.position = Vector2(0, 80)
		add_child(l)

	func _draw() -> void:
		draw_rect(Rect2(-120, -4, 240, 10), Color("#1a1d22"))
		draw_rect(Rect2(-110, 6, 220, 4), Color(0.9, 0.97, 1.0, 0.95))


class LabArt:
	extends Node2D
	## Subnivel de Ciencias Aplicadas: hormigón, franjas de peligro, estanterías
	## de prototipos abandonados del programa militar y la cabina de observación.
	var width: float = 7500.0

	func _ready() -> void:
		z_index = -3

	func _draw() -> void:
		draw_rect(Rect2(0, -1300, width, 1300), Color("#15171b"))
		var x: float = 0.0
		var r := RandomNumberGenerator.new()
		r.seed = 77
		while x < width:
			draw_rect(Rect2(x, -1300, 396, 1300), Color("#181a1f") if int(x / 400.0) % 2 == 0 else Color("#16181c"))
			draw_line(Vector2(x, -1300), Vector2(x, 0), Color("#0e1013"), 4.0)
			for k in 3:
				draw_circle(Vector2(x + 60 + k * 140, -900), 4.0, Color("#2a2d33"))
			x += 400.0
		# franja de peligro amarilla y negra en el zócalo
		x = 0.0
		while x < width:
			draw_colored_polygon(PackedVector2Array([Vector2(x, -40), Vector2(x + 30, -40), Vector2(x + 10, -14), Vector2(x - 20, -14)]), Color("#b8932f"))
			x += 60.0
		draw_rect(Rect2(0, -44, width, 4), Color("#0a0b0d"))
		# estanterías con prototipos y cajas militares
		for sx in [180.0, 2050.0, 3000.0, 5300.0, 6500.0]:
			for k in 3:
				var y: float = -200.0 - k * 180.0
				draw_rect(Rect2(sx, y, 300, 10), Color("#2a2d33"))
				for j in 4:
					var w: float = r.randf_range(40, 70)
					draw_rect(Rect2(sx + 10 + j * 72, y - r.randf_range(40, 90), w, 60), Color("#20242b").lerp(Color("#3a3f2e"), r.randf() * 0.5))
			draw_rect(Rect2(sx, -760, 8, 760), Color("#23262c"))
			draw_rect(Rect2(sx + 292, -760, 8, 760), Color("#23262c"))
		# rótulos de los tramos de calibración
		var labels := [[1100.0, "TRAMO 1 · LANZAGARFIOS"], [2450.0, "TRAMO 2 · PROYECTILES"], [3700.0, "TRAMO 3 · OCULTACIÓN"], [5140.0, "TRAMO 4 · ANÁLISIS"], [5900.0, "TRAMO 5 · COMBATE"]]
		for lb in labels:
			draw_string(UIKit.mono_font(), Vector2(float(lb[0]), -980), String(lb[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color("#C9A24B").darkened(0.2))
		draw_string(UIKit.title_font(), Vector2(260, -1060), "WAYNETECH · CIENCIAS APLICADAS", HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color("#8FB3C4").darkened(0.35))
