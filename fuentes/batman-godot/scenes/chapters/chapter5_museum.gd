extends ChapterLevel
## CAPÍTULO 5 · ACTO 5B — INFILTRACIÓN Y ACERTIJOS EN EL MUSEO DE GOTHAM (02:30 HRS).
## Batman entra por la claraboya del museo, que Enygma ha convertido en un
## tablero de juego: sensores láser, vitrinas iluminadas y mercenarios.
##   1. Vestíbulo: una barrera láser corta el paso. La Visión Detective revela
##      el cable oculto bajo el suelo hasta una caja de fusibles escondida tras
##      una rejilla; un Batarang la revienta (acertijo 1).
##   2. Gran Galería de Historia Natural: sección depredadora bajo el esqueleto
##      del tiranosaurio. Cinco mercenarios, pasarelas, estatuas como atalayas y
##      vitrinas como cobertura. Cada caído dispara el miedo de los demás.
##   3. Sala de Aviación: tres interruptores de «?» en lo alto. Los cables bajo
##      el suelo (Visión Detective) marcan la orientación que pide la cerradura;
##      cada Batarang gira un interruptor (acertijo 2). Al abrirse la compuerta,
##      Enygma manda una oleada corta de mercenarios.
##   4. Puertas de la Sala Central (enlaza con el Acto 5C).
## Punto de control al empezar cada tramo.

const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")
const GREEN := Color("#00FF66")
const RED := Color("#DC2626")

const LASER_X := 1560.0
const GALLERY_X := 1700.0
const AVIATION_X := 5300.0
const VAULT_X := 7350.0
const DOORS_X := 8500.0
const LEVEL_R := 8900.0
const CEIL_Y := -1180.0

var stage: int = 0   # 0 intro · 1 láser · 2 galería · 3 aviación · 4 oleada · 5 puertas · 6 salida
var lasers: LaserGrid
var fuse: HiddenFuse
var switches: Array = []
var vault: SolidBlock
var doors_point: StoryPoint
var gallery: Array = []
var wave: Array = []
var _checkpoint := Vector2(300, 0)
var _failing: bool = false
var _alarm: bool = false
var _zapped: bool = false


func _ready() -> void:
	area_name = "MUSEO DE GOTHAM · DISTRITO CULTURAL"
	setup_base(-100.0, LEVEL_R, Color(0.58, 0.6, 0.7))
	build_storm_sky(Vector2(0.15, 0.08))
	var art := MuseumArt.new()
	art.from_x = -400.0
	art.to_x = LEVEL_R + 400.0
	art.ceil_y = CEIL_Y
	world.add_child(art)
	build_ground(Color("#1c1d22"), Color("#020305"), false)
	_build_hall()
	_build_gallery()
	_build_aviation()
	build_player("batman", _checkpoint)
	player.armor_mul = 0.6
	camera.limit_top = int(CEIL_Y - 40.0)
	_build_guards()
	add_snow(60, Color(0.9, 0.85, 0.7, 0.1), 7, 0.5)   # polvo bajo los focos de las vitrinas
	build_ui()
	GameState.usable_gadgets = ["disco", "humo"]
	GameState.gadget_index = 0
	GameState.smoke_charges = maxi(GameState.smoke_charges, 3)
	player.died.connect(_on_player_died)
	AudioManager.set_rain(true, -22.0)
	AudioManager.set_music_state("tension")
	var cp: int = int(GameState.flags.get("ch5b_cp", 0))
	if cp >= 2:
		_quick_start(cp)
	else:
		_play_intro()


# =================================================================== escenario

func _build_hall() -> void:
	# vestíbulo: vitrinas, pasarela superior y la barrera láser del fondo
	for x in [520.0, 900.0, 1280.0]:
		_vitrina(x)
	WorldPieces.platform(world, 620.0, -560.0, 760.0, "metal")
	WorldPieces.hook(world, 660.0, -560.0)
	WorldPieces.hook(world, 1340.0, -560.0)
	WorldPieces.gargoyle(world, 1000.0, -560.0, 1)
	lasers = LaserGrid.new()
	lasers.position = Vector2(LASER_X, 0)
	lasers.height = -CEIL_Y
	world.add_child(lasers)
	fuse = HiddenFuse.new()
	fuse.position = Vector2(1180.0, -860.0)
	fuse.cable = PackedVector2Array([Vector2(LASER_X - 20.0, -6), Vector2(1430.0, -6), Vector2(1430.0, -560.0), Vector2(1430.0, -860.0), Vector2(1220.0, -860.0)])
	fuse.shorted.connect(_on_fuse)
	world.add_child(fuse)


## Vitrina con su foco cenital (luz cálida sobre la pieza expuesta).
func _vitrina(x: float) -> void:
	WorldPieces.block(world, x, 0, Vector2(150, 200), "vitrina")
	var l := WorldPieces.lamp(world, x, -560.0, 300.0, true, 120.0)
	l.color = Color(1.0, 0.86, 0.62)


func _build_gallery() -> void:
	# Gran Galería de Historia Natural: pasarelas, estatuas y vitrinas
	WorldPieces.platform(world, 2100.0, -540.0, 620.0, "metal")
	WorldPieces.platform(world, 3500.0, -540.0, 620.0, "metal")
	WorldPieces.platform(world, 2900.0, -820.0, 420.0, "metal")
	for x in [2140.0, 2680.0, 3540.0, 4080.0]:
		WorldPieces.hook(world, x, -540.0)
	WorldPieces.hook(world, 3110.0, -820.0)
	for p in [[1900.0, -330.0, 1], [2620.0, -540.0, -1], [3300.0, -820.0, 1], [3620.0, -540.0, 1], [4600.0, -330.0, -1]]:
		WorldPieces.gargoyle(world, float(p[0]), float(p[1]), int(p[2]))
	for x in [1900.0, 4600.0]:
		WorldPieces.block(world, x, 0, Vector2(120, 330), "pedestal")
	for x in [2400.0, 3000.0, 3850.0, 4300.0]:
		_vitrina(x)
	for x in [2250.0, 3700.0, 4450.0]:
		WorldPieces.lamp(world, x, -1100.0, 380.0, true, 260.0)
	var vent := InteractableTypes.VentEntry.new()
	vent.position = Vector2(GALLERY_X + 140.0, 0)
	vent.path = PackedVector2Array([Vector2(GALLERY_X + 140.0, -30), Vector2(GALLERY_X + 140.0, -40), Vector2(3300.0, -40), Vector2(3300.0, -30)])
	world.add_child(vent)


func _build_aviation() -> void:
	# Sala de Aviación: columnas con los interruptores de Enygma y la compuerta
	var orient := [[5700.0, -700.0, 1, 3], [6250.0, -520.0, 2, 0], [6800.0, -760.0, 3, 1]]
	for o in orient:
		WorldPieces.block(world, float(o[0]), 0, Vector2(90, -float(o[1]) - 120.0), "pedestal")
		var sw := RiddleSwitch.new()
		sw.position = Vector2(float(o[0]), float(o[1]) - 120.0)
		sw.target = int(o[2])
		sw.state = int(o[3])
		sw.cable_end = Vector2(VAULT_X - 40.0, -6)
		sw.rotated.connect(_on_switch)
		world.add_child(sw)
		switches.append(sw)
	WorldPieces.platform(world, 5900.0, -420.0, 300.0, "metal")
	WorldPieces.hook(world, 5960.0, -420.0)
	WorldPieces.platform(world, 6450.0, -380.0, 260.0, "metal")
	WorldPieces.hook(world, 6500.0, -380.0)
	vault = WorldPieces.block(world, VAULT_X, 0, Vector2(80, -CEIL_Y), "door", false)
	for x in [7700.0, 8150.0]:
		_vitrina(x)
	doors_point = StoryPoint.new()
	doors_point.label = "Entrar en la Sala Central"
	doors_point.position = Vector2(DOORS_X, 0)
	doors_point.enabled = false
	doors_point.marker_offset = Vector2(0, -330)
	doors_point.used.connect(_play_outro)
	world.add_child(doors_point)
	var doors := RotundaDoors.new()
	doors.position = Vector2(DOORS_X + 120.0, 0)
	world.add_child(doors)
	WorldPieces.block(world, DOORS_X + 300.0, 0, Vector2(80, -CEIL_Y), "wall", false)


func _guard(id: String, x: float, y: float, kind_: Thug.Kind, weapon_: String, pmin: float, pmax: float, post_: bool, face: int) -> Thug:
	var e := Thug.new()
	e.enemy_id = id
	e.kind = kind_
	e.weapon = weapon_
	e.display_name = "Mercenario de Enygma"
	e.patrol_min = pmin - x
	e.patrol_max = pmax - x
	e.post = post_
	e.post_facing = face
	e.position = Vector2(x, y)
	world.add_child(e)
	e.setup_refs(player, director)
	e.enemy_neutralized.connect(_on_guard_down.bind(e))
	return e


func _build_guards() -> void:
	gallery = [
		_guard("ch5_m1", 2300.0, 0.0, Thug.Kind.THUG, "pipe", 2150.0, 2750.0, false, 1),
		_guard("ch5_m2", 2400.0, -540.0, Thug.Kind.ARMED, "", 2150.0, 2680.0, false, 1),
		_guard("ch5_m3", 3200.0, 0.0, Thug.Kind.BRUTE, "", 3200.0, 3200.0, true, -1),
		_guard("ch5_m4", 3800.0, -540.0, Thug.Kind.ARMED, "", 3560.0, 4080.0, false, -1),
		_guard("ch5_m5", 4200.0, 0.0, Thug.Kind.THUG, "knife", 3900.0, 4500.0, false, -1),
	]
	for e in gallery:
		(e as Thug).alerted.connect(_on_alert)
		(e as Thug).set_physics_process(false)


# =================================================================== guion

func _play_intro() -> void:
	var C = CinematicManager
	busy = true
	player.global_position = Vector2(300, 0)
	await C.begin(camera, player, {"black": true})
	await C.camera_cut(Vector2(900, -620), 0.58)
	C.caption("MUSEO DE GOTHAM · DISTRITO CULTURAL", "02:30 HRS · Cerrado al público")
	await C.fade_in(2.4)
	await C.camera_to(Vector2(1300, -520), 0.62, 2.6)
	await C.line("ALFRED", "Dentro. La seguridad del museo está desactivada… o, mejor dicho, reprogramada. Los sensores responden a otra centralita.", "neutral")
	C.sfx("hack", -6.0)
	lasers.flicker = 1.0
	await C.camera_to(Vector2(LASER_X - 100.0, -560), 0.85, 1.4)
	await C.line("ENYGMA_TV", "¡Bienvenido al museo! La entrada es gratuita, la salida… eso ya depende de ti. Primera pregunta: ¿qué corre sin piernas y nadie lo ve?", "sonrisa")
	await C.line("BATMAN_TRAJE", "La corriente.", "serio")
	await C.line("ENYGMA_TV", "¡Bravo! Ahora encuéntrala. Los láseres beben de algún sitio, detective.", "sonrisa")
	C.hide_dialogue()
	await C.camera_to(player.global_position + Vector2(180, -170), 1.05, 1.6)
	await C.end()
	busy = false
	_start_lasers()


func _start_lasers() -> void:
	stage = 1
	_checkpoint = Vector2(300, 0)
	MissionManager.set_objective("Museo de Gotham", "Desactiva la barrera láser del vestíbulo")
	hud.hint("%s Visión Detective · %s Batarang" % [InputSetup.label_for("detective"), InputSetup.label_for("gadget_use")])
	_save_cp(1)


func _on_fuse() -> void:
	if stage != 1:
		return
	lasers.active = false
	AudioManager.play("zap", lasers.global_position, -2.0)
	AudioManager.play("scan_done", Vector2.INF, -6.0)
	MissionManager.complete_current()
	GameState.add_intelligence(1)
	DialogueManager.say("ENYGMA", "Un acertijo resuelto. Qué emoción. Mis amigos de la galería ya saben que vienes… o lo sabrán enseguida.")
	DialogueManager.say("ALFRED", "Cinco mercenarios en la Gran Galería, señor. Dos con fusiles en las pasarelas. Las estatuas le darán buenas atalayas.")
	_start_gallery()


func _start_gallery() -> void:
	stage = 2
	_checkpoint = Vector2(GALLERY_X - 40.0, 0)
	for e in gallery:
		(e as Thug).set_physics_process(true)
	AudioManager.set_music_state("explore")
	MissionManager.set_objective("La Gran Galería", "Neutraliza a los mercenarios de Enygma", "Opcional: que nadie dé la alarma")
	MissionManager.track_enemies(gallery, "Mercenarios neutralizados", _on_gallery_done)
	_save_cp(2)


func _on_alert() -> void:
	if _alarm or stage != 2:
		return
	_alarm = true
	AudioManager.set_music_state("combat")
	DialogueManager.say("ENYGMA", "¡Ahí está! ¡Ese bulto con capa! ¿De verdad hace falta que os lo señale?")


## Cada caído alimenta el miedo de los que quedan (sistema de miedo).
func _on_guard_down(silent: bool, e: Thug) -> void:
	GameState.add_fear(5.0 if silent else 3.0)
	if not e in gallery:
		return
	var alive: Array = []
	for g in gallery:
		if is_instance_valid(g) and not (g as Thug).is_down():
			alive.append(g)
	if alive.size() > 0 and alive.size() <= 2:
		for g in alive:
			var th: Thug = g
			if not th.nervous:
				th.become_nervous(e.global_position)
				th.bark("nervous")
	if alive.size() == 2 and not _alarm:
		DialogueManager.say("MERCENARIO", "Enygma, aquí abajo no queda casi nadie… ¿Enygma? ¿Me oyes?")
		DialogueManager.say("ENYGMA", "Te oigo perfectamente. Es que no me interesa.")


func _on_gallery_done() -> void:
	if stage != 2:
		return
	MissionManager.complete_current()
	AudioManager.set_music_state("tension")
	if not _alarm:
		GameState.add_intelligence(1)
		hud.toast_msg("GALERÍA DESPEJADA SIN DAR LA ALARMA · INT +1")
	_start_aviation()


func _start_aviation() -> void:
	stage = 3
	_checkpoint = Vector2(AVIATION_X - 80.0, 0)
	for sw in switches:
		(sw as RiddleSwitch).enabled = true
	DialogueManager.say("ENYGMA", "Segunda pregunta. Tres guardianes miran al cielo y solo uno sabe hacia dónde. Sigue el hilo, detective… si es que lo ves.")
	DialogueManager.say("ALFRED", "Tres interruptores en lo alto de las columnas y una compuerta blindada. Los cables tienen que ir a algún sitio.")
	MissionManager.set_objective("Sala de Aviación", "Alinea los interruptores de Enygma para abrir la compuerta")
	_save_cp(3)


func _on_switch() -> void:
	if stage != 3:
		return
	for sw in switches:
		if not (sw as RiddleSwitch).aligned():
			return
	stage = 4
	for sw in switches:
		(sw as RiddleSwitch).enabled = false
	MissionManager.complete_current()
	GameState.add_intelligence(1)
	_play_vault()


func _play_vault() -> void:
	var C = CinematicManager
	busy = true
	await C.begin(camera, player)
	await C.camera_to(Vector2(VAULT_X - 200.0, -460), 0.78, 1.4)
	C.sfx("elevator", -4.0)
	vault.open()
	await C.wait(1.0)
	await C.line("ENYGMA_TV", "¡Correcto! ¿Ves? Cuando quieres, piensas. Por desgracia, mis invitados no han venido a pensar.", "sonrisa")
	_spawn_wave()
	await C.wait(0.6)
	await C.line("MERCENARIO", "¡Ahí está el murciélago! ¡El que lo tumbe se lleva el doble!", "ira")
	C.hide_dialogue()
	await C.camera_to(player.global_position + Vector2(160, -170), 1.05, 1.0)
	await C.end()
	busy = false
	AudioManager.set_music_state("combat")
	for e in wave:
		(e as Thug).go_combat(true)
	MissionManager.set_objective("Sala de Aviación", "Reduce a los mercenarios de la compuerta")
	MissionManager.track_enemies(wave, "Mercenarios reducidos", _on_wave_done)


func _spawn_wave() -> void:
	wave = [
		_guard("ch5_w1", VAULT_X + 120.0, 0.0, Thug.Kind.THUG, "bat", VAULT_X + 120.0, VAULT_X + 120.0, true, -1),
		_guard("ch5_w2", VAULT_X + 260.0, 0.0, Thug.Kind.THUG, "", VAULT_X + 260.0, VAULT_X + 260.0, true, -1),
		_guard("ch5_w3", VAULT_X + 400.0, 0.0, Thug.Kind.BRUTE, "", VAULT_X + 400.0, VAULT_X + 400.0, true, -1),
	]


func _on_wave_done() -> void:
	if stage != 4:
		return
	stage = 5
	MissionManager.complete_current()
	AudioManager.set_music_state("tension")
	_checkpoint = Vector2(VAULT_X + 200.0, 0)
	DialogueManager.say("ALFRED", "Las puertas de la Sala Central están al fondo. Y la señal de Enygma sale de ahí dentro, señor: en persona.")
	doors_point.enabled = true
	MissionManager.set_objective("Sala Central", "Entra en la Sala Central del museo")


func _play_outro() -> void:
	if stage != 5:
		return
	stage = 6
	var C = CinematicManager
	busy = true
	await C.begin(camera, player)
	await C.camera_to(Vector2(DOORS_X - 80.0, -400), 0.9, 1.4)
	await C.line("ENYGMA_TV", "Pasa, pasa. La mejor pieza de la colección te está esperando: yo.", "sonrisa")
	await C.line("BATMAN_TRAJE", "Alfred. Si pierdes la señal…", "serio")
	await C.line("ALFRED", "…le espero con el botiquín. Como siempre, señor.", "preocupado")
	C.hide_dialogue()
	await C.fade_out(1.2)
	GameState.flags.erase("ch5b_cp")
	CampaignManager.cover()
	await C.end()
	finish_part()


## Continuar la partida desde un tramo ya alcanzado.
func _quick_start(cp: int) -> void:
	lasers.active = false
	fuse.blown = true
	if cp >= 3:
		for e in gallery:
			(e as Thug).set_ko_immediate()
		player.global_position = Vector2(AVIATION_X - 80.0, 0)
		_start_aviation()
	else:
		player.global_position = Vector2(GALLERY_X - 40.0, 0)
		_start_gallery()
	camera.snap_to_target()
	hud.fade_from_black(0.8)
	hud.toast_msg("PUNTO DE CONTROL")


func _save_cp(n: int) -> void:
	GameState.flags["ch5b_cp"] = n
	CampaignManager.save_checkpoint()


# =================================================================== láser y muerte

func level_process(_delta: float) -> void:
	if CinematicManager.active or busy or _failing:
		return
	# la barrera láser: tocarla dispara una descarga y te devuelve atrás
	if lasers.active and absf(player.global_position.x - LASER_X) < 34.0 and not _zapped:
		_zap()
	elif lasers.active and player.global_position.x > LASER_X + 30.0:
		player.global_position.x = LASER_X - 60.0


func _zap() -> void:
	_zapped = true
	busy = true
	AudioManager.play("zap", player.global_position, 0.0)
	FX.sparks(world, player.chest_position())
	GameState.apply_damage(10)
	GameState.shake(8.0, 0.3)
	lasers.flicker = 1.0
	hud.toast_msg("SENSOR LÁSER")
	await hud.fade_to_black(0.35)
	player.revive_at(Vector2(LASER_X - 260.0, 0))
	camera.snap_to_target()
	hud.fade_from_black(0.5)
	DialogueManager.say("ALFRED", "La barrera no se salta, señor: se desconecta. Busque de dónde saca la corriente.")
	busy = false
	_zapped = false


func _on_player_died() -> void:
	if _failing:
		return
	_failing = true
	busy = true
	DialogueManager.clear()
	DialogueManager.say("ENYGMA", "¿Ya? Qué decepción. Probemos otra vez: me encantan las segundas oportunidades… ajenas.")
	await get_tree().create_timer(1.4).timeout
	await hud.fade_to_black(0.6)
	director.clear()
	GameState.heal_full()
	GameState.break_combo()
	if stage == 2:
		for e in gallery:
			if is_instance_valid(e):
				(e as Thug).reset_to_start()
		_alarm = false
		MissionManager.track_enemies(gallery, "Mercenarios neutralizados", _on_gallery_done)
	elif stage == 4:
		for e in wave:
			if is_instance_valid(e) and not (e as Thug).is_down():
				(e as Thug).reset_to_start()
				(e as Thug).go_combat(true)
	player.revive_at(_checkpoint)
	camera.snap_to_target()
	hud.fade_from_black(0.8)
	hud.toast_msg("REINTENTO · PUNTO DE CONTROL")
	AudioManager.set_music_state("explore" if stage == 2 else "tension")
	await get_tree().create_timer(0.6).timeout
	_failing = false
	busy = false


# =================================================================== piezas

## Interior del museo: columnas, arcos, cuadros, la claraboya del vestíbulo, el
## esqueleto del tiranosaurio y un biplano colgado del techo de la Sala de
## Aviación. Los «?» verdes que Enygma proyecta en las paredes.
class MuseumArt:
	extends Node2D
	var from_x: float = 0.0
	var to_x: float = 1000.0
	var ceil_y: float = -1180.0
	var _t: float = 0.0

	func _ready() -> void:
		z_index = -5

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var top: float = ceil_y - 300.0
		draw_rect(Rect2(from_x, top, to_x - from_x, -top), Color("#0b0d12"))
		# paneles de pared y zócalo
		var x: float = from_x
		while x < to_x:
			draw_rect(Rect2(x + 10, ceil_y + 160, 380, -ceil_y - 340), Color("#0e1117"))
			draw_rect(Rect2(x + 10, ceil_y + 160, 380, -ceil_y - 340), Color(0.79, 0.63, 0.29, 0.07), false, 2.0)
			x += 400.0
		draw_rect(Rect2(from_x, -160, to_x - from_x, 160), Color("#101218"))
		draw_line(Vector2(from_x, -160), Vector2(to_x, -160), Color(0.79, 0.63, 0.29, 0.18), 2.0)
		# columnas con capitel
		x = from_x + 200.0
		while x < to_x:
			draw_rect(Rect2(x - 34, ceil_y + 60, 68, -ceil_y - 60), Color("#13161c"))
			draw_rect(Rect2(x - 48, ceil_y + 40, 96, 30), Color("#191c23"))
			draw_rect(Rect2(x - 48, -30, 96, 30), Color("#191c23"))
			for k in 3:
				draw_line(Vector2(x - 20 + k * 20, ceil_y + 72), Vector2(x - 20 + k * 20, -32), Color(0, 0, 0, 0.25), 2.0)
			draw_line(Vector2(x + 30, ceil_y + 72), Vector2(x + 30, -32), Color(0.56, 0.7, 0.77, 0.08), 2.0)
			x += 800.0
		# techo artesonado
		draw_rect(Rect2(from_x, top, to_x - from_x, ceil_y - top + 40), Color("#07090c"))
		x = from_x
		while x < to_x:
			draw_rect(Rect2(x + 8, ceil_y - 10, 144, 40), Color("#0c0f14"))
			x += 160.0
		# claraboya del vestíbulo con la lluvia y la luna detrás
		var sk := Rect2(160, ceil_y - 6, 520, 46)
		draw_rect(sk, Color(0.22, 0.3, 0.42, 0.55))
		for i in 6:
			draw_line(Vector2(sk.position.x + i * 104, sk.position.y), Vector2(sk.position.x + i * 104, sk.end.y), Color("#0a0c10"), 4.0)
		var beam := PackedVector2Array([Vector2(170, ceil_y + 40), Vector2(670, ceil_y + 40), Vector2(860, 0), Vector2(20, 0)])
		draw_colored_polygon(beam, Color(0.55, 0.68, 0.85, 0.05))
		# cuadros con marco dorado
		for p in [[420.0, -820.0], [2050.0, -900.0], [4900.0, -880.0], [7900.0, -860.0]]:
			var r := Rect2(float(p[0]), float(p[1]), 220, 150)
			draw_rect(r.grow(10), Color(0.5, 0.4, 0.2, 0.6))
			draw_rect(r, Color("#1a1612"))
			draw_rect(Rect2(r.position + Vector2(20, 60), Vector2(180, 70)), Color(0.24, 0.2, 0.16, 0.7))
		# esqueleto del tiranosaurio (Gran Galería)
		_trex(Vector2(3050, -300))
		# biplano colgado (Sala de Aviación)
		_biplane(Vector2(6250, -980))
		# rótulos de las salas
		var tf: Font = UIKit.title_font()
		draw_string(tf, Vector2(1900, ceil_y + 130), "GRAN GALERÍA DE HISTORIA NATURAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(0.79, 0.63, 0.29, 0.35))
		draw_string(tf, Vector2(5500, ceil_y + 130), "SALA DE AVIACIÓN", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(0.79, 0.63, 0.29, 0.35))
		draw_string(tf, Vector2(8000, ceil_y + 130), "SALA CENTRAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(0.79, 0.63, 0.29, 0.35))
		# «?» proyectados por Enygma, con parpadeo
		for i in 7:
			var qx: float = 700.0 + i * 1210.0
			var qy: float = -760.0 + sin(i * 2.3) * 160.0
			var a: float = 0.16 + 0.1 * sin(_t * 2.0 + i)
			if int(_t * 9.0 + i * 3) % 23 == 0:
				a = 0.02
			draw_string(tf, Vector2(qx, qy), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 180, Color(0.0, 1.0, 0.4, a))

	func _trex(o: Vector2) -> void:
		var bone := Color(0.78, 0.72, 0.58, 0.9)
		# columna vertebral y cola
		var spine := PackedVector2Array()
		for i in 24:
			var k: float = float(i) / 23.0
			spine.append(o + Vector2(-520 + k * 980, -260 - sin(k * PI) * 120 + (k * k) * 60))
		draw_polyline(spine, bone, 6.0, true)
		for i in range(2, 20):
			var p: Vector2 = spine[i]
			draw_line(p, p + Vector2(4, 50), bone, 3.0, true)
			draw_line(p, p + Vector2(-2, -22), bone, 2.0, true)
		# cráneo
		var h: Vector2 = spine[23]
		draw_colored_polygon(PackedVector2Array([h + Vector2(-10, -40), h + Vector2(110, -30), h + Vector2(140, 0), h + Vector2(110, 30), h + Vector2(10, 30)]), Color(0.5, 0.45, 0.35, 0.75))
		draw_circle(h + Vector2(60, -14), 10.0, Color("#0b0d12"))
		for k in 6:
			draw_line(h + Vector2(30 + k * 16, 18), h + Vector2(34 + k * 16, 34), bone, 2.0)
		# patas
		for lx in [-40.0, 160.0]:
			var hip: Vector2 = o + Vector2(lx, -230)
			draw_line(hip, hip + Vector2(30, 120), bone, 7.0, true)
			draw_line(hip + Vector2(30, 120), hip + Vector2(-10, 230), bone, 6.0, true)
		# cables de suspensión
		for k in [0.25, 0.55, 0.85]:
			var p2: Vector2 = spine[int(k * 23.0)]
			draw_line(p2, Vector2(p2.x, ceil_y + 30), Color(0.56, 0.7, 0.77, 0.15), 1.0)
		draw_rect(Rect2(o.x - 300, -30, 640, 30), Color("#1b1c22"))

	func _biplane(o: Vector2) -> void:
		var c := Color(0.36, 0.3, 0.22, 0.85)
		draw_rect(Rect2(o.x - 260, o.y - 70, 520, 14), c)
		draw_rect(Rect2(o.x - 260, o.y + 10, 520, 14), c)
		for sx in [-200.0, -60.0, 60.0, 200.0]:
			draw_line(Vector2(o.x + sx, o.y - 56), Vector2(o.x + sx, o.y + 10), Color(0.2, 0.17, 0.12), 3.0)
		draw_colored_polygon(PackedVector2Array([Vector2(o.x - 90, o.y - 20), Vector2(o.x + 220, o.y - 30), Vector2(o.x + 260, o.y - 4), Vector2(o.x + 220, o.y + 22), Vector2(o.x - 90, o.y + 12)]), Color(0.3, 0.26, 0.2, 0.9))
		draw_line(Vector2(o.x + 262, o.y - 60), Vector2(o.x + 262, o.y + 50), Color(0.5, 0.45, 0.35, 0.6), 3.0)
		for sx2 in [-180.0, 180.0]:
			draw_line(Vector2(o.x + sx2, o.y - 70), Vector2(o.x + sx2, ceil_y + 30), Color(0.56, 0.7, 0.77, 0.15), 1.0)


## Barrera láser de suelo a techo. Inactiva, solo quedan los emisores.
class LaserGrid:
	extends Node2D
	var active: bool = true
	var height: float = 1180.0
	var flicker: float = 0.0
	var _t: float = 0.0

	func _ready() -> void:
		z_index = 9

	func _process(delta: float) -> void:
		_t += delta
		flicker = maxf(0.0, flicker - delta)
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-20, -16, 40, 16), Color("#2a2c33"))
		draw_rect(Rect2(-20, -height, 40, 16), Color("#2a2c33"))
		if not active:
			return
		var n: int = 9
		for i in n:
			var y: float = -40.0 - i * (height - 80.0) / float(n - 1)
			var a: float = 0.75 + 0.2 * sin(_t * 12.0 + i)
			if flicker > 0.0 and int(_t * 30.0 + i) % 3 == 0:
				a = 0.2
			draw_line(Vector2(-14, y), Vector2(14, y - 6), Color(0.86, 0.15, 0.15, a), 3.0, true)
		draw_line(Vector2(0, -16), Vector2(0, -height + 16), Color(0.86, 0.15, 0.15, 0.55 + 0.2 * sin(_t * 9.0)), 2.0, true)
		draw_rect(Rect2(-24, -height, 48, height), Color(0.86, 0.15, 0.15, 0.04))


## Caja de fusibles escondida tras una rejilla: invisible a simple vista. La
## Visión Detective la revela (y el cable hasta los láseres); un Batarang la
## revienta.
class HiddenFuse:
	extends Node2D
	signal shorted
	var cable: PackedVector2Array = PackedVector2Array()
	var revealed: bool = false
	var blown: bool = false
	var _t: float = 0.0

	func _ready() -> void:
		add_to_group("disc_targets")
		z_index = 3

	func is_hittable() -> bool:
		return revealed and not blown

	func aim_point() -> Vector2:
		return global_position

	func hit_by_disc(a: Vector2, b: Vector2) -> bool:
		if not is_hittable():
			return false
		var c: Vector2 = aim_point()
		if Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c) > 55.0:
			return false
		blown = true
		FX.sparks(get_parent(), c)
		FX.flash(get_parent(), c, 0.8, Color(1.0, 0.7, 0.3))
		AudioManager.play("spark", c)
		shorted.emit()
		return true

	func _process(delta: float) -> void:
		_t += delta
		var p: Node2D = GameState.level.get("player") if GameState.level != null else null
		if not revealed and GameState.detective_mode and p != null and p.global_position.distance_to(global_position) < 1300.0:
			revealed = true
			GameState.toast.emit("CAJA DE FUSIBLES TRAS LA REJILLA")
			AudioManager.play("scan_done", Vector2.INF, -10.0)
		queue_redraw()

	func _draw() -> void:
		# rejilla de ventilación decorativa (lo único que se ve sin Visión Detective)
		draw_rect(Rect2(-44, -36, 88, 72), Color("#15171c"))
		for i in 7:
			draw_line(Vector2(-40, -30 + i * 10), Vector2(40, -30 + i * 10), Color("#262a31"), 2.0)
		if blown:
			draw_rect(Rect2(-44, -36, 88, 72), Color(0.05, 0.04, 0.03, 0.7))
			if int(_t * 6.0) % 4 == 0:
				draw_circle(Vector2(randf_range(-20, 20), randf_range(-20, 20)), 3.0, Color(1.0, 0.8, 0.4, 0.8))
			return
		if GameState.detective_mode:
			draw_rect(Rect2(-30, -24, 60, 48), Color(1.0, 0.62, 0.15, 0.2))
			draw_rect(Rect2(-50, -42, 100, 84), Color(1.0, 0.62, 0.15, 0.9), false, 2.0)
			for i in range(1, cable.size()):
				var a2: Vector2 = to_local(cable[i - 1])
				var b2: Vector2 = to_local(cable[i])
				draw_dashed_line(a2, b2, Color(1.0, 0.62, 0.15, 0.6), 3.0, 14.0)
				draw_circle(a2.lerp(b2, fposmod(_t * 0.7 + i * 0.25, 1.0)), 4.0, Color(1.0, 0.8, 0.35, 0.9))


## Interruptor de «?» de Enygma sobre una columna. Cada Batarang lo gira 90°.
## La Visión Detective muestra el cable bajo el suelo y la orientación que pide
## la cerradura (flecha dorada fantasma).
class RiddleSwitch:
	extends Node2D
	signal rotated
	var state: int = 0
	var target: int = 0
	var enabled: bool = false
	var cable_end: Vector2 = Vector2.ZERO
	var _t: float = 0.0
	var _spin: float = 0.0
	var _cd: float = 0.0

	func _ready() -> void:
		add_to_group("disc_targets")
		z_index = 3
		_spin = state * PI * 0.5

	func aligned() -> bool:
		return state == target

	func is_hittable() -> bool:
		return enabled and _cd <= 0.0

	func aim_point() -> Vector2:
		return global_position

	func hit_by_disc(a: Vector2, b: Vector2) -> bool:
		if not is_hittable():
			return false
		var c: Vector2 = aim_point()
		if Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c) > 60.0:
			return false
		state = (state + 1) % 4
		_cd = 0.35
		FX.sparks(get_parent(), c)
		AudioManager.play("block", c, -4.0)
		if aligned():
			AudioManager.play("scan_done", c, -8.0)
		rotated.emit()
		return true

	func _process(delta: float) -> void:
		_t += delta
		_cd = maxf(0.0, _cd - delta)
		_spin = lerp_angle(_spin, state * PI * 0.5, minf(1.0, delta * 10.0))
		queue_redraw()

	func _draw() -> void:
		var ok: bool = aligned()
		var green := Color(0.0, 1.0, 0.4)
		draw_circle(Vector2.ZERO, 46.0, Color("#14161b"))
		draw_arc(Vector2.ZERO, 46.0, 0.0, TAU, 32, Color(0.79, 0.63, 0.29, 0.6), 3.0, true)
		# disco giratorio con el «?» y una punta que marca la orientación
		draw_set_transform(Vector2.ZERO, _spin, Vector2.ONE)
		draw_colored_polygon(PackedVector2Array([Vector2(0, -40), Vector2(10, -26), Vector2(-10, -26)]), green if ok else Color(0.56, 0.7, 0.77, 0.8))
		draw_string(UIKit.title_font(), Vector2(-13, 18), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 52, Color(green.r, green.g, green.b, 0.9 if ok else 0.45))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if ok:
			draw_circle(Vector2.ZERO, 54.0, Color(0.0, 1.0, 0.4, 0.08))
		if GameState.detective_mode and enabled:
			var ang: float = target * PI * 0.5
			var dir := Vector2(sin(ang), -cos(ang))
			draw_line(dir * 52.0, dir * 86.0, Color(1.0, 0.62, 0.15, 0.9), 4.0, true)
			draw_colored_polygon(PackedVector2Array([dir * 98.0, dir * 80.0 + dir.orthogonal() * 10.0, dir * 80.0 - dir.orthogonal() * 10.0]), Color(1.0, 0.62, 0.15, 0.9))
			# cable bajo la columna y el suelo hasta la cerradura
			var base: Vector2 = Vector2(0, -global_position.y - 6.0)
			var end: Vector2 = to_local(cable_end)
			draw_dashed_line(Vector2(0, 50), base, Color(1.0, 0.62, 0.15, 0.45), 2.0, 12.0)
			draw_dashed_line(base, end, Color(1.0, 0.62, 0.15, 0.45), 2.0, 12.0)
			draw_circle(base.lerp(end, fposmod(_t * 0.4, 1.0)), 4.0, Color(1.0, 0.8, 0.35, 0.9))


## Puertas de bronce de la Sala Central con un «?» verde proyectado.
class RotundaDoors:
	extends Node2D
	var _t: float = 0.0

	func _ready() -> void:
		z_index = -1

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-170, -560, 340, 560), Color("#16130e"))
		draw_rect(Rect2(-160, -550, 155, 550), Color("#2b2418"))
		draw_rect(Rect2(5, -550, 155, 550), Color("#2b2418"))
		for i in 4:
			draw_rect(Rect2(-140, -520 + i * 130, 115, 100), Color(0.79, 0.63, 0.29, 0.12), false, 2.0)
			draw_rect(Rect2(25, -520 + i * 130, 115, 100), Color(0.79, 0.63, 0.29, 0.12), false, 2.0)
		draw_arc(Vector2(0, -560), 170.0, PI, TAU, 24, Color(0.79, 0.63, 0.29, 0.35), 4.0, true)
		draw_string(UIKit.title_font(), Vector2(-30, -260), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 120, Color(0.0, 1.0, 0.4, 0.25 + 0.15 * sin(_t * 3.0)))
