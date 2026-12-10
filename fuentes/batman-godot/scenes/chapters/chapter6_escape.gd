extends ChapterLevel
## CAPÍTULO 6 · ACTO 6C — LA TRAMPA EXPLOSIVA Y EL GRAN GIRO (04:48 HRS).
## Edward Nygma aparece en los monitores de la guarida: ha resuelto el mayor
## acertijo de Gotham y sabe que Bruce Wayne es Batman. Anuncia su plan en Ace
## Chemicals y detona las cargas ocultas para sepultar a Batman bajo la
## comisaría.
##   1. Huida por la guarida (contrarreloj): la onda de las explosiones avanza
##      detrás de Batman, caen cascotes (aviso rojo) y el foso sigue
##      electrificado: Batgarra para cruzarlo.
##   2. El pozo de ventilación: subida con la Batgarra de cornisa en cornisa
##      mientras el fuego sube desde abajo y el techo se desprende.
##   3. Las calderas: Gordon y dos agentes del GCPD llegan al sótano. Para que
##      nadie le relacione con Batman, Batman finge golpear a Jim Gordon y
##      desaparece en el humo. Enlaza con el Capítulo 7 · Ace Chemicals.
## Punto de control al empezar cada tramo; si el reloj llega a cero, la guarida
## se viene abajo y se reintenta el tramo.

const P := preload("res://scenes/chapters/chapter6_piezas.gd")
const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")
const GREEN := Color("#00FF66")
const RED := Color("#DC2626")

const LEVEL_R := 6500.0
const CEIL_Y := -1100.0
const START_X := 5850.0
const TERMINAL_X := 6050.0
const LIVE_A := 3300.0
const LIVE_B := 3900.0
const SHAFT_L := 520.0
const SHAFT_R := 1280.0
const SURFACE_Y := -2380.0
const TOTAL_TIME := 80.0
const SHAFT_TIME := 50.0
const BLAST_SPEED := 230.0
const BLAST_DELAY := 3.5
const FIRE_SPEED := 52.0

var stage: int = 0   # 0 revelación · 1 huida · 2 pozo · 3 calderas
var monitors: Node2D
var live_floor: Node2D
var blast: BlastFront
var fire: FireRise
var timer_ui: EscapeTimer
var gordon: StoryActor
var cops: Array = []
var _checkpoint := Vector2(START_X, 0)
var _failing: bool = false
var time_left: float = TOTAL_TIME
var _blast_x: float = LEVEL_R + 200.0
var _blast_wait: float = BLAST_DELAY
var _fire_y: float = 260.0
var _debris_t: float = 1.5
var _boom_t: float = 0.0
var _alarm_t: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	area_name = "LA GUARIDA DE ENYGMA · BAJO EL GCPD"
	setup_base(-100.0, LEVEL_R, Color(0.42, 0.56, 0.48))
	build_storm_sky(Vector2(0.5, -0.5))
	var shaft_art := ShaftArt.new()
	world.add_child(shaft_art)
	var art := P.LairArt.new()
	art.from_x = SHAFT_R + 40.0
	art.to_x = LEVEL_R + 400.0
	art.ceil_y = CEIL_Y
	art.ruined = true
	art.labels = [[3000.0, "SUBESTACIÓN · 11 KV"], [5300.0, "TERMINAL"]]
	world.add_child(art)
	build_ground(Color("#141a16"), Color("#020305"), false)
	_build_route()
	_build_shaft()
	build_player("batman", _checkpoint)
	player.armor_mul = 0.6
	camera.limit_top = int(SURFACE_Y - 820.0)
	add_snow(60, Color(0.6, 0.55, 0.5, 0.12), 7, 0.6)   # ceniza y polvo de hormigón
	build_ui()
	var layer := CanvasLayer.new()
	layer.layer = 12
	add_ui(layer)
	timer_ui = EscapeTimer.new()
	timer_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	timer_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	timer_ui.visible = false
	layer.add_child(timer_ui)
	GameState.usable_gadgets = ["disco", "humo"]
	GameState.gadget_index = 0
	GameState.smoke_charges = maxi(GameState.smoke_charges, 3)
	player.died.connect(_on_player_died)
	AudioManager.set_rain(false)
	AudioManager.set_music_state("tension")
	_rng.seed = 6600
	var cp: int = int(GameState.flags.get("ch6c_cp", 0))
	if cp >= 1:
		_quick_start(cp)
	else:
		_play_reveal()


# =================================================================== escenario

func _build_route() -> void:
	monitors = P.LairMonitors.new()
	monitors.cols = 5
	monitors.rows = 3
	monitors.mode = "files"
	monitors.position = Vector2(TERMINAL_X, -300.0)
	world.add_child(monitors)
	WorldPieces.block(world, LEVEL_R - 40.0, 0, Vector2(80, -CEIL_Y), "wall", false)
	# bastidores caídos que cortan el paso (saltar)
	WorldPieces.block(world, 5100.0, 0, Vector2(150, 150), "crate")
	WorldPieces.block(world, 4400.0, 0, Vector2(120, 170), "crate")
	WorldPieces.block(world, 2300.0, 0, Vector2(140, 140), "crate")
	# el foso sigue electrificado: dos anclajes para cruzarlo hacia el oeste
	live_floor = P.LiveFloor.new()
	live_floor.position = Vector2(LIVE_A, 0)
	live_floor.width = LIVE_B - LIVE_A
	world.add_child(live_floor)
	WorldPieces.platform(world, 3500.0, -380.0, 250.0, "metal")
	WorldPieces.hook(world, 3730.0, -380.0)
	WorldPieces.platform(world, 3050.0, -560.0, 240.0, "metal")
	WorldPieces.hook(world, 3270.0, -560.0)
	for x in [5600.0, 4000.0, 2600.0]:
		var l := WorldPieces.lamp(world, x, -960.0, 420.0, true, 100.0)
		l.color = Color(1.0, 0.35, 0.25)
		l.faulty = true
	blast = BlastFront.new()
	blast.ceil_y = CEIL_Y
	world.add_child(blast)


func _build_shaft() -> void:
	# paredes del pozo de ventilación (abierto abajo a la derecha, hacia la guarida)
	WorldPieces.block(world, SHAFT_L - 40.0, 0, Vector2(80, -SURFACE_Y), "wall", false)
	WorldPieces.block(world, SHAFT_R + 40.0, -420.0, Vector2(80, -SURFACE_Y - 420.0), "wall", false)
	# cornisas en zigzag con sus anclajes
	var defs := [[560.0, -420.0, 850.0], [940.0, -820.0, 950.0], [560.0, -1220.0, 850.0], [940.0, -1620.0, 950.0], [560.0, -2020.0, 850.0]]
	for d in defs:
		WorldPieces.platform(world, float(d[0]), float(d[1]), 300.0, "metal")
		WorldPieces.hook(world, float(d[2]), float(d[1]))
	# salida: el suelo de la sala de calderas
	WorldPieces.platform(world, SHAFT_L - 20.0, SURFACE_Y, SHAFT_R - SHAFT_L + 40.0, "catwalk")
	WorldPieces.hook(world, 900.0, SURFACE_Y)
	WorldPieces.block(world, 200.0, SURFACE_Y + 100.0, Vector2(600, 100), "wall", false)
	WorldPieces.block(world, -60.0, SURFACE_Y, Vector2(80, 900), "wall", false)
	WorldPieces.block(world, SHAFT_R + 120.0, SURFACE_Y, Vector2(80, 900), "wall", false)
	for y in [-700.0, -1500.0]:
		var l := WorldPieces.lamp(world, 900.0, y, 380.0, true, 60.0)
		l.color = Color(1.0, 0.45, 0.3)
		l.faulty = true
	var bl := WorldPieces.lamp(world, 300.0, SURFACE_Y - 560.0, 420.0, true, 160.0)
	bl.color = Color(1.0, 0.78, 0.5)
	fire = FireRise.new()
	fire.from_x = SHAFT_L
	fire.to_x = SHAFT_R
	world.add_child(fire)


# =================================================================== guion

func _play_reveal() -> void:
	var C = CinematicManager
	busy = true
	player.global_position = Vector2(TERMINAL_X - 160.0, 0)
	player.facing = 1
	await C.begin(camera, player, {"black": true})
	await C.camera_cut(Vector2(TERMINAL_X - 60.0, -420.0), 0.78)
	C.caption("LA GUARIDA DE ENYGMA · TERMINAL PRINCIPAL", "04:48 HRS")
	await C.fade_in(1.6)
	C.sfx("hack", -2.0)
	C.shake(3.0, 0.3)
	monitors.set("mode", "face")
	await C.wait(0.5)
	await C.line("ENYGMA_GUARIDA", "¿Te gusta mi pequeño archivo? Doce meses de trabajo. Cada partida opaca de Ciencias Aplicadas… y cada noche en que un murciélago apareció en Gotham.", "sonrisa")
	await C.line("ENYGMA_GUARIDA", "Los números no mienten, detective. Nunca mienten. Solo hacía falta alguien lo bastante listo para escucharlos.", "sonrisa")
	await C.line("ENYGMA_GUARIDA", "Así que dime: ¿qué tiene mil millones de dólares, ninguna fiesta a la que asistir… y una capa?", "sonrisa")
	C.sfx("type", -4.0)
	monitors.set("mode", "name")
	await C.camera_to(Vector2(TERMINAL_X, -480.0), 0.95, 0.8)
	await C.line("ENYGMA_GUARIDA", "Bruce Wayne.", "sonrisa")
	var pick: int = await C.choice("BATMAN_TRAJE", "¿Qué le respondes a Enygma?", PackedStringArray([
		"Negarlo: «Te equivocas de hombre, Nygma.»",
		"No darle nada: silencio, y buscar la salida.",
	]))
	if pick == 0:
		GameState.flags["ch6_respuesta"] = "negar"
		await C.line("BATMAN_TRAJE", "Te equivocas de hombre, Nygma.", "ira")
		await C.line("ENYGMA_GUARIDA", "¿Ah, sí? Entonces no te importará que lo diga en voz alta. Muy alta. Delante de toda Gotham.", "sonrisa")
	else:
		GameState.flags["ch6_respuesta"] = "silencio"
		await C.line("ENYGMA_GUARIDA", "¿Nada? ¿Ni un «¿cómo lo has sabido?»? Qué decepción… El silencio también es una respuesta, Bruce.", "ira")
	monitors.set("mode", "face")
	await C.line("ENYGMA_GUARIDA", "He resuelto el mayor acertijo de Gotham. Y un acertijo resuelto merece un público.", "sonrisa")
	await C.line("ENYGMA_GUARIDA", "Mañana por la noche, en Ace Chemicals, la ciudad entera sabrá quién se esconde bajo la máscara. A menos que llegues antes. Esa es la última pregunta.", "sonrisa")
	await C.line("ENYGMA_GUARIDA", "Pero primero… un pequeño simulacro de evacuación. Ochenta segundos. Bueno, ahora setenta y nueve.", "sonrisa")
	C.hide_dialogue()
	# las cargas: la guarida empieza a venirse abajo
	C.sfx("explosion", 0.0)
	C.shake(14.0, 0.8)
	monitors.set("alarm", 1.0)
	monitors.set("broken", 0.4)
	FX.explosion(world, Vector2(TERMINAL_X + 300.0, -600.0))
	FX.explosion(world, Vector2(TERMINAL_X - 500.0, -800.0))
	_set_alarm_light()
	await C.wait(0.6)
	C.sfx("alarm", -2.0)
	await C.line("ALFRED", "¡Señor! Detecto cargas en toda la estructura. ¡Salga de ahí! El pozo de ventilación del oeste sube hasta las calderas de la comisaría.", "preocupado")
	await C.line("BATMAN_TRAJE", "Al oeste. Ochenta segundos.", "serio")
	C.hide_dialogue()
	await C.camera_to(player.global_position + Vector2(-260, -190), 1.0, 0.8)
	await C.end()
	busy = false
	_start_run(true)


func _set_alarm_light() -> void:
	base_modulate = Color(0.66, 0.44, 0.4)
	canvas_mod.color = base_modulate


## Tramo 1: la huida por la guarida.
func _start_run(fresh: bool) -> void:
	stage = 1
	_checkpoint = Vector2(START_X, 0)
	time_left = TOTAL_TIME
	_blast_x = LEVEL_R + 200.0
	_blast_wait = BLAST_DELAY
	_fire_y = 260.0
	_debris_t = 1.5
	timer_ui.visible = true
	timer_ui.total = TOTAL_TIME
	AudioManager.set_music_state("combat")
	MissionManager.set_objective("¡La guarida se derrumba!", "Huye hacia el pozo de ventilación del oeste")
	if fresh:
		hud.hint("%s correr · %s Batgarra" % [InputSetup.label_for("run"), InputSetup.label_for("grapple")])
	_save_cp(1)


## Tramo 2: el pozo de ventilación.
func _start_shaft() -> void:
	stage = 2
	_checkpoint = Vector2(SHAFT_R - 120.0, 0)
	time_left = maxf(time_left, 38.0)
	_fire_y = 260.0
	_debris_t = 1.6
	MissionManager.complete_current()
	MissionManager.set_objective("El pozo de ventilación", "Sube con la Batgarra hasta las calderas de la comisaría")
	DialogueManager.say("ALFRED", "¡Arriba, señor! El fuego sube por el pozo. De cornisa en cornisa, como en los tejados.")
	_save_cp(2)


func _quick_start(cp: int) -> void:
	monitors.set("mode", "face")
	monitors.set("broken", 0.6)
	_set_alarm_light()
	if cp >= 2:
		player.global_position = Vector2(SHAFT_R - 120.0, 0)
		_start_run(false)
		_blast_x = SHAFT_R + 60.0
		_blast_wait = 0.0
		_start_shaft()
		time_left = SHAFT_TIME
	else:
		player.global_position = Vector2(START_X, 0)
		_start_run(false)
	camera.snap_to_target()
	hud.fade_from_black(0.8)
	hud.toast_msg("PUNTO DE CONTROL")


func _save_cp(n: int) -> void:
	GameState.flags["ch6c_cp"] = n
	CampaignManager.save_checkpoint()


# =================================================================== bucle

func level_process(delta: float) -> void:
	timer_ui.time_left = time_left
	blast.position.x = _blast_x
	fire.top_y = _fire_y
	if CinematicManager.active or busy or _failing or stage < 1 or stage > 2:
		return
	time_left -= delta
	if time_left <= 0.0:
		time_left = 0.0
		_fail(true)
		return
	_alarm_t -= delta
	if _alarm_t <= 0.0:
		_alarm_t = 4.0
		AudioManager.play("alarm", Vector2.INF, -16.0)
	var pp: Vector2 = player.global_position
	# la onda de las explosiones avanza detrás de Batman (hasta la boca del pozo)
	if _blast_wait > 0.0:
		_blast_wait -= delta
	else:
		_blast_x = maxf(SHAFT_R + 60.0, _blast_x - BLAST_SPEED * delta)
		_boom_t -= delta
		if _boom_t <= 0.0 and _blast_x > SHAFT_R + 80.0:
			_boom_t = 0.45
			FX.explosion(world, Vector2(_blast_x + _rng.randf_range(0, 160), _rng.randf_range(CEIL_Y + 200.0, -120.0)))
			if _rng.randf() < 0.5:
				AudioManager.play("explosion", Vector2(_blast_x, -300), -10.0)
	if pp.x > _blast_x - 30.0 and pp.y > CEIL_Y:
		if player.receive_attack(25, blast, "melee"):
			FX.explosion(world, pp + Vector2(40, -100))
	# suelo electrificado
	if live_floor.call("touches", player):
		player.receive_attack(15, live_floor, "melee")
		FX.sparks(world, player.chest_position())
	# cascotes con aviso (en pleno tirón de la Batgarra, Batman va demasiado rápido para que le alcancen)
	var pulling: bool = player.state == PlayerController.S.GRAPPLE
	_debris_t -= delta
	if _debris_t <= 0.0 and not pulling:
		_debris_t = 1.05 if stage == 1 else 1.9
		_spawn_debris()
	if not pulling:
		for d in get_tree().get_nodes_in_group("ch6_debris"):
			if (d as Node2D).call("hits", player):
				player.receive_attack(18, d, "melee")
	# el pozo
	if stage == 1 and pp.x < SHAFT_R and pp.y > -400.0:
		_start_shaft()
	if stage == 2:
		_fire_y = maxf(SURFACE_Y + 60.0, _fire_y - FIRE_SPEED * delta)
		if pp.y > _fire_y - 10.0:
			if player.receive_attack(20, fire, "melee"):
				FX.burst(world, pp + Vector2(0, -60), Color(1.0, 0.5, 0.2, 0.8), 12, 300.0, 0.5, 5.0)
		if pp.y <= SURFACE_Y + 4.0 and player.is_on_floor():
			_play_escape_end()


func _spawn_debris() -> void:
	var pp: Vector2 = player.global_position
	var d := P.Debris.new()
	d.add_to_group("ch6_debris")
	var x: float
	var land: float = pp.y if player.is_on_floor() else 0.0
	if stage == 1:
		# delante de Batman (hacia el oeste) o justo encima
		x = pp.x - _rng.randf_range(-40.0, 520.0)
		land = 0.0 if absf(x - pp.x) > 120.0 or not player.is_on_floor() else pp.y
		d.top_y = CEIL_Y + 30.0
	else:
		x = clampf(pp.x + _rng.randf_range(-160.0, 160.0), SHAFT_L + 50.0, SHAFT_R - 50.0)
		d.top_y = pp.y - 760.0
	if land < d.top_y + 100.0:
		land = d.top_y + 400.0
	d.land_y = land
	d.position = Vector2(x, land)
	world.add_child(d)


func _fail(by_timer: bool) -> void:
	if _failing:
		return
	_failing = true
	busy = true
	DialogueManager.clear()
	if by_timer:
		AudioManager.play("explosion", Vector2.INF, 0.0)
		GameState.shake(18.0, 1.0)
		for k in 4:
			FX.explosion(world, player.global_position + Vector2(_rng.randf_range(-400, 400), _rng.randf_range(-600, 0)))
		DialogueManager.say("ENYGMA", "Tiempo. Qué lástima: con lo bien que ibas. Otra vez, Bruce.")
	else:
		DialogueManager.say("ENYGMA", "¿Ya? ¿El gran detective, aplastado bajo una comisaría? Otra vez, Bruce. Otra vez.")
	await get_tree().create_timer(1.4).timeout
	await hud.fade_to_black(0.6)
	director.clear()
	GameState.heal_full()
	GameState.break_combo()
	for d in get_tree().get_nodes_in_group("ch6_debris"):
		(d as Node).queue_free()
	player.revive_at(_checkpoint)
	if stage == 2:
		time_left = SHAFT_TIME
		_fire_y = 260.0
		_debris_t = 1.6
	else:
		time_left = TOTAL_TIME
		_blast_x = LEVEL_R + 200.0
		_blast_wait = BLAST_DELAY
		_debris_t = 1.5
	camera.snap_to_target()
	hud.fade_from_black(0.8)
	hud.toast_msg("REINTENTO · INICIO DEL TRAMO")
	await get_tree().create_timer(0.6).timeout
	_failing = false
	busy = false


func _on_player_died() -> void:
	_fail(false)


# =================================================================== final

func _play_escape_end() -> void:
	if stage != 2:
		return
	stage = 3
	busy = true
	timer_ui.visible = false
	MissionManager.complete_current()
	for d in get_tree().get_nodes_in_group("ch6_debris"):
		(d as Node).queue_free()
	var C = CinematicManager
	# Gordon y dos agentes bajan por la escalera de las calderas
	gordon = actor("gordon", Vector2(150.0, SURFACE_Y), 1)
	gordon.set_pose("protect")
	for x in [40.0, 120.0]:
		var cop := actor("gcpd", Vector2(x, SURFACE_Y), 1)
		cop.visible = false
		cops.append(cop)
	await C.begin(camera, player)
	player.global_position = Vector2(560.0, SURFACE_Y)
	player.facing = -1
	C.sfx("explosion", -2.0)
	C.shake(12.0, 0.8)
	FX.explosion(world, Vector2(900.0, SURFACE_Y + 40.0))
	await C.camera_cut(Vector2(360.0, SURFACE_Y - 300.0), 1.0)
	_fire_y = SURFACE_Y + 200.0
	AudioManager.set_music_state("tension")
	await C.wait(0.8)
	gordon.set_pose("upright")
	gordon.face(1)
	gordon.walk_to(445.0, 160.0)
	await C.line("GORDON_SÓTANO", "¡Estás vivo! Todo el edificio ha temblado. Media comisaría viene escaleras abajo.", "preocupado")
	gordon.teleport(445.0)
	gordon.face(1)
	await C.line("BATMAN_TRAJE", "Nygma ya no está ahí abajo. Ni su guarida.", "serio")
	for c in cops:
		(c as StoryActor).visible = true
		(c as StoryActor).set_pose("aim")
	C.sfx("alert", -4.0)
	await C.camera_to(Vector2(200.0, SURFACE_Y - 300.0), 1.0, 0.8)
	await C.line("AGENTE_COMISARÍA", "¡Teniente! ¡Apártese de él! ¡Es el murciélago!", "ira")
	await C.camera_to(Vector2(380.0, SURFACE_Y - 280.0), 1.2, 0.8)
	await C.line("GORDON_SÓTANO", "(en voz baja) Si me ven contigo, mañana no me queda ni la placa. Y tú te quedas sin el único policía que te cubre.", "serio")
	await C.line("BATMAN_TRAJE", "(en voz baja) Entonces que vean otra cosa.", "serio")
	await C.line("GORDON_SÓTANO", "(en voz baja) …Hazlo creíble.", "neutral")
	C.hide_dialogue()
	# el golpe fingido
	player.cine_pose = "punch"
	C.sfx("hit_heavy", 0.0)
	C.shake(9.0, 0.3)
	FX.hit(world, Vector2(gordon.global_position.x + 20.0, SURFACE_Y - 150.0), true)
	await C.wait(0.15)
	gordon.fall(player.global_position.x)
	await C.wait(0.45)
	player.cine_pose = ""
	await C.line("AGENTE_COMISARÍA", "¡Ha golpeado al teniente! ¡Alto o disparo!", "ira")
	C.hide_dialogue()
	C.sfx("gunshot", -2.0)
	C.sfx("smoke", 0.0)
	FX.burst(world, player.global_position + Vector2(0, -80), Color(0.5, 0.55, 0.6, 0.7), 40, 320.0, 1.4, 12.0, 0.0)
	await C.wait(0.4)
	player.visible = false
	await C.wait(1.0)
	await C.line("GORDON_SÓTANO", "¡Estoy bien! ¡Ha ido hacia las calderas! ¡Rodead el edificio, vamos!", "preocupado")
	await C.line("GORDON_SÓTANO", "(frotándose la mandíbula) …Creíble. Desde luego.", "neutral")
	C.hide_dialogue()
	await C.fade_out(1.4)
	await C.wait(0.4)
	# epílogo por radio, ya en el Batmóvil
	C.sfx("engine", -12.0)
	await C.line("ALFRED", "Le he perdido durante cuatro minutos, señor. Los cuatro minutos más largos desde que volvió del Himalaya.", "preocupado")
	await C.line("BATMAN_TRAJE", "Lo sabe, Alfred. Nygma sabe quién soy.", "serio")
	await C.line("ALFRED", "Entonces Bruce Wayne tiene un problema bastante mayor que su contable.", "sarcastico")
	await C.line("BATMAN_TRAJE", "Ace Chemicals. Mañana por la noche quiere enseñarle su respuesta a toda Gotham.", "analiza")
	await C.line("ALFRED", "¿Y qué piensa hacer?", "neutral")
	await C.line("BATMAN_TRAJE", "Llegar antes. Un acertijo solo vale algo si alguien lo escucha.", "analiza")
	C.hide_dialogue()
	await C.chapter_card("CAPÍTULO 6 COMPLETADO · EL GRAN GIRO BAJO LA COMISARÍA", "PRÓXIMAMENTE · CAPÍTULO 7", "El clímax en Ace Chemicals", 4.0)
	GameState.flags.erase("ch6c_cp")
	CampaignManager.cover()
	await C.end()
	finish_part()


# =================================================================== piezas

## Pozo de ventilación de hormigón y, encima, la sala de calderas de la
## comisaría central (donde termina la huida).
class ShaftArt:
	extends Node2D
	const SL := 520.0
	const SR := 1280.0
	const SY := -2380.0

	func _ready() -> void:
		z_index = -5

	func _draw() -> void:
		var top: float = SY - 900.0
		# fondo general (izquierda del pozo y sobre la guarida)
		draw_rect(Rect2(-500, top, SR + 600.0, -top), Color("#070807"))
		# pozo
		draw_rect(Rect2(SL, SY, SR - SL, -SY), Color("#0e0f0e"))
		var y: float = SY
		while y < 0.0:
			draw_line(Vector2(SL, y), Vector2(SR, y), Color(0.5, 0.48, 0.42, 0.06), 2.0)
			y += 120.0
		for x in [SL + 20.0, SR - 40.0]:
			draw_rect(Rect2(x, SY, 20, -SY), Color("#151614"))
		# escalerilla de mantenimiento arrancada
		var ly: float = -200.0
		while ly > SY + 200.0:
			draw_line(Vector2(SR - 70.0, ly), Vector2(SR - 30.0, ly), Color(0.3, 0.28, 0.24, 0.4), 3.0)
			ly -= 34.0
		# sala de calderas encima
		draw_rect(Rect2(-500, top, SR + 1800.0, SY - top), Color("#120d0b"))
		var rr := RandomNumberGenerator.new()
		rr.seed = 61
		var by: float = top
		var row: int = 0
		while by < SY:
			var bx: float = -500.0 - (32.0 if row % 2 == 1 else 0.0)
			while bx < SR + 1300.0:
				draw_rect(Rect2(bx, by + 2, 61, 22), Color(0.2, 0.13, 0.1).darkened(rr.randf_range(0.45, 0.7)))
				bx += 64.0
			by += 26.0
			row += 1
		for cx in [200.0, 1050.0, 1900.0]:
			draw_rect(Rect2(cx - 140, SY - 480, 280, 480), Color("#1c1a18"))
			for k in 4:
				draw_line(Vector2(cx - 140, SY - 430 + k * 110), Vector2(cx + 140, SY - 430 + k * 110), Color(0.36, 0.3, 0.22, 0.4), 3.0)
		for k in 8:
			draw_rect(Rect2(-80 + k * 30, SY - 40 - k * 64, 110, 12), Color("#17181b"))
		draw_string(UIKit.title_font(), Vector2(-40, SY - 700), "SALA DE CALDERAS · GCPD", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.79, 0.63, 0.29, 0.3))


## Frente de las explosiones: fuego y humo a la derecha de «front_x».
class BlastFront:
	extends Node2D
	var ceil_y: float = -1100.0
	var _t: float = 0.0

	func _ready() -> void:
		z_index = 10

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if global_position.x > 7000.0:
			return
		draw_rect(Rect2(60.0, ceil_y, 3000.0, -ceil_y), Color(0.12, 0.05, 0.02, 0.85))
		var pts := PackedVector2Array([Vector2(260.0, ceil_y)])
		var y: float = ceil_y
		var k: int = 0
		while y < 0.0:
			pts.append(Vector2(30.0 * sin(_t * 9.0 + k) + (60.0 if k % 2 == 0 else 0.0), y))
			y += 70.0
			k += 1
		pts.append(Vector2(0.0, 0.0))
		pts.append(Vector2(260.0, 0.0))
		draw_colored_polygon(pts, Color(1.0, 0.45, 0.12, 0.55))
		draw_rect(Rect2(-140.0, ceil_y, 200.0, -ceil_y), Color(1.0, 0.6, 0.2, 0.08 + 0.04 * sin(_t * 13.0)))


## Fuego que sube por el pozo: lenguas anaranjadas desde «top_y» hasta el suelo.
class FireRise:
	extends Node2D
	var from_x: float = 520.0
	var to_x: float = 1280.0
	var top_y: float = 260.0
	var _t: float = 0.0

	func _ready() -> void:
		z_index = 10

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if top_y > 0.0:
			return
		draw_rect(Rect2(from_x, top_y + 40.0, to_x - from_x, -top_y), Color(0.35, 0.1, 0.03, 0.85))
		var pts := PackedVector2Array([Vector2(from_x, top_y + 120.0)])
		var x: float = from_x
		var k: int = 0
		while x <= to_x:
			pts.append(Vector2(x, top_y + 20.0 * sin(_t * 8.0 + k * 1.7) - (40.0 if k % 2 == 0 else 0.0)))
			x += 48.0
			k += 1
		pts.append(Vector2(to_x, top_y + 120.0))
		draw_colored_polygon(pts, Color(1.0, 0.5, 0.15, 0.7))
		draw_rect(Rect2(from_x, top_y - 260.0, to_x - from_x, 260.0), Color(0.5, 0.45, 0.4, 0.12))


## Cuenta atrás de las cargas: una barra roja fina y los segundos, sin más.
class EscapeTimer:
	extends Control
	var total: float = 80.0
	var time_left: float = 80.0
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var w: float = 520.0
		var x0: float = (size.x - w) * 0.5
		var y0: float = 96.0
		var k: float = clampf(time_left / maxf(1.0, total), 0.0, 1.0)
		var red := Color("#DC2626")
		var hot: bool = time_left < 15.0
		draw_rect(Rect2(x0 - 3, y0 - 3, w + 6, 12), Color(0.008, 0.012, 0.02, 0.75))
		draw_rect(Rect2(x0, y0, w, 6), Color(0.15, 0.05, 0.05, 0.9))
		var a: float = 1.0 if not hot or int(_t * 6.0) % 2 == 0 else 0.55
		draw_rect(Rect2(x0, y0, w * k, 6), Color(red.r, red.g, red.b, a))
		var s: String = "%02d" % int(ceil(time_left))
		var f: Font = UIKit.mono_font()
		var sw: float = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		draw_string(f, Vector2(size.x * 0.5 - sw * 0.5, y0 - 14), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, red.lerp(Color.WHITE, 0.25 if hot else 0.0))
