extends ChapterLevel
## CAPÍTULO 2 · ACTO 2B — PRIMERA PATRULLA SIN TRAJE, EAST END (01:15 HRS).
## Bruce Wayne sale a la calle con ropa civil táctica oscura: sin Kevlar, sin
## capa y sin gadgets (modo «Sin Blindaje»: pega con brutalidad marcial, pero
## cada golpe recibido entra entero). Tres objetivos encadenados:
##   1. Rastreo de la banda: tejados y escaleras de incendios (parkour básico),
##      callejón vigilado con sigilo y derribos silenciosos, interrogatorio al
##      informante de la red de extorsión.
##   2. Combate sin armadura en la calle Grant: tres atracadores acorralan a una
##      pareja y llegan dos oleadas más (navajas, tuberías y bates).
##   3. La emboscada: los cabecillas caen en el almacén textil, pero un último
##      atracador escondido dispara a quemarropa con un revólver del .38 y hiere
##      a Bruce en el hombro izquierdo.

const GOLD := Color("#C9A24B")
const RED := Color("#DC2626")

const ALLEY_X := 2100.0
const INFORMANT_X := 4020.0
const STREET_X := 4400.0
const AMBUSH_X := 4620.0
const ARENA_L := 4380.0
const ARENA_R := 6400.0
const WAREHOUSE_X := 6620.0
const WH_TRIGGER := 6820.0
const WH_R := 9250.0
const OFFICE_X := 9020.0

const STREET_BARKS := {
	"idle": ["Esta lluvia no para nunca.", "El de la panadería vuelve a ir tarde con el pago.", "Si el jefe no cobra, no cobramos nosotros.", "Odio el turno de noche.", "¿Has visto al nuevo? No dura una semana."],
	"suspicious": ["¿Hola?", "¿Quién anda ahí?", "He visto algo…", "¿Eh?"],
	"alert": ["¡Eh, tú! ¡El del abrigo!", "¡Ahí hay alguien!", "¡A por él!", "¡Te vas a enterar!"],
	"body": ["¡Han tumbado a Rocco!", "¡Está inconsciente! ¡Atentos!", "¡Eh! ¡Despierta!"],
	"nervous": ["No me gusta esto…", "Alguien nos está cazando.", "Quédate cerca, ¿vale?", "Esto no es la poli."],
	"terrified": ["¡Aléjate de mí!", "¡¿Quién demonios eres?!", "¡No quiero acabar como ellos!"],
	"search": ["Se ha esfumado.", "Mirad detrás de los contenedores.", "Sé que sigues aquí."],
	"lost": ["Nada. A vuestros puestos.", "Ojos abiertos."],
	"noise": ["¿Qué ha sido eso?", "Voy a echar un vistazo.", "¿Has oído eso?"],
	"power": ["…"],
	"blast": ["…"],
}

var stage: int = 0   # 0 tejados · 1 callejón · 2 interrogatorio · 3 calle Grant · 4 almacén · 5 disparo
var lookouts: Array = []
var informant: StoryActor
var interrogate_point: StoryPoint
var couple: Array = []
var wave: int = 0
var wave_enemies: Array = []
var leaders: Array = []
var shooter: StoryActor
var arena_walls: Array = []
var street_gate: SolidBlock
var wh_walls: Array = []
var _spotted: bool = false
var _failing: bool = false
var _checkpoint := Vector2(150, 0)
var _street_intro: bool = false
var _alley_intro: bool = false
var _wh_intro: bool = false
var _rain_on: bool = true
var _qte: String = ""


func _ready() -> void:
	area_name = "EAST END · GOTHAM · 2012"
	setup_base(-100.0, WH_R + 50.0, Color(0.38, 0.42, 0.54))
	build_storm_sky(Vector2(0.62, 0.12))
	build_skylines([
		[0.1, Color("#0a0d14"), 560.0, 1150.0, 0.05, 211, true],
		[0.28, Color("#0c1018"), 440.0, 900.0, 0.08, 223, false],
		[0.48, Color("#0f131b"), 340.0, 720.0, 0.11, 227, false],
	])
	fog(Rect2(-1600, -1500, WH_R + 4000.0, 1560), -8, 0.4, Color(0.36, 0.43, 0.54, 0.55), 2.2)
	build_ground(Color("#15181e"), Color("#020305"), true)
	_build_rooftops()
	_build_alley()
	_build_street()
	_build_warehouse()
	var start := Vector2(150, 0)
	if GameState.flags.get("ch2_entrada", "tejados") == "tejados":
		start = Vector2(260, -320)
	_checkpoint = start
	build_player("civilian", start)
	player.unarmored = true
	_build_enemies()
	fog(Rect2(-1600, -420, WH_R + 4000.0, 470), 6, 0.28, Color(0.45, 0.52, 0.6, 0.32), 4.0)
	add_rain(1200, Color(0.68, 0.76, 0.86, 0.3), 16, 1.0)
	add_rain(600, Color(0.5, 0.58, 0.7, 0.15), -6, 0.6)
	add_splash()
	lightning = true
	build_ui()
	player.died.connect(_on_player_died)
	AudioManager.set_music_state("explore")
	AudioManager.set_rain(true, -8.0)
	_play_intro()


# =================================================================== escenario

func _build_rooftops() -> void:
	WorldPieces.building(world, -100, 660, -320, "brick", true, 301)
	WorldPieces.building(world, 720, 520, -380, "deco", true, 303)
	WorldPieces.building(world, 1400, 520, -300, "brick", true, 307)
	_ladder(640.0, 380.0, 90.0)
	_ladder(1960.0, 300.0, -90.0)
	WorldPieces.lamp(world, 420, 0, 380.0)
	WorldPieces.lamp(world, 1280, 0, 400.0)
	WorldPieces.block(world, 1080, 0, Vector2(150, 96), "dumpster", true)


func _build_alley() -> void:
	var art := AlleyArt.new()
	art.position = Vector2(ALLEY_X, 0)
	art.width = STREET_X - ALLEY_X
	world.add_child(art)
	WorldPieces.lamp(world, 2480, 0, 380.0)
	var hl := WorldPieces.lamp(world, 3180, -400, 360.0, true)
	hl.color = Color(1.0, 0.82, 0.5)
	var l3 := WorldPieces.lamp(world, 3880, 0, 340.0)
	l3.faulty = true
	WorldPieces.block(world, 2330, 0, Vector2(150, 96), "dumpster", true)
	WorldPieces.block(world, 2920, 0, Vector2(90, 90), "crate", true)
	WorldPieces.block(world, 3560, 0, Vector2(120, 110), "crate", true)
	# escaleras de incendios: rutas por encima de los vigías
	WorldPieces.platform(world, 2620, -270, 300, "metal")
	_ladder(2600.0, 270.0, 70.0)
	WorldPieces.platform(world, 3240, -290, 330, "metal")
	_ladder(3220.0, 290.0, 70.0)


func _build_street() -> void:
	WorldPieces.building(world, STREET_X - 40.0, 700, -760, "gothic", false, 311)
	WorldPieces.building(world, STREET_X + 820.0, 560, -620, "deco", false, 313)
	WorldPieces.building(world, STREET_X + 1500.0, 520, -700, "brick", false, 317)
	WorldPieces.lamp(world, 4700, 0, 430.0)
	WorldPieces.lamp(world, 5350, 0, 430.0)
	WorldPieces.lamp(world, 6000, 0, 430.0)
	# hasta interrogar al informante, Bruce no sabe adónde ir
	street_gate = WorldPieces.block(world, STREET_X - 60.0, 0, Vector2(60, 2600), "wall", false)
	street_gate.visible = false
	var sign := StreetSign.new()
	sign.position = Vector2(STREET_X + 120.0, -260)
	world.add_child(sign)
	for x in [ARENA_L, ARENA_R]:
		var w := WorldPieces.block(world, x, 0, Vector2(60, 2600), "wall", false)
		w.visible = false
		w.set_enabled(false)
		arena_walls.append(w)


func _build_warehouse() -> void:
	var wh := WarehouseArt.new()
	wh.position = Vector2(WAREHOUSE_X, 0)
	wh.width = WH_R - WAREHOUSE_X + 50.0
	world.add_child(wh)
	for x in [7150.0, 7900.0, 8650.0]:
		var l := WorldPieces.lamp(world, x, -560, 420.0, true)
		l.color = Color(0.95, 0.85, 0.62)
	WorldPieces.block(world, 7450, 0, Vector2(140, 120), "crate", true)
	WorldPieces.block(world, 7560, 0, Vector2(90, 90), "crate", true)
	WorldPieces.block(world, 8250, 0, Vector2(120, 140), "crate", true)
	WorldPieces.block(world, 8880, 0, Vector2(110, 160), "crate", true)
	for x in [WAREHOUSE_X + 60.0, WH_R - 20.0]:
		var w := WorldPieces.block(world, x, 0, Vector2(60, 2600), "wall", false)
		w.visible = false
		w.set_enabled(false)
		wh_walls.append(w)


func _ladder(x: float, h: float, top_off: float) -> FireLadder:
	var l := FireLadder.new()
	l.position = Vector2(x, 0)
	l.height = h
	l.top_offset = top_off
	world.add_child(l)
	return l


func _thug(id: String, x: float, weapon: String, kind: Thug.Kind, display: String, pmin: float = 0.0, pmax: float = 0.0, post: bool = true, face: int = -1) -> Thug:
	var e := Thug.new()
	e.enemy_id = id
	e.kind = kind
	e.weapon = weapon
	e.display_name = display
	e.patrol_min = pmin if pmin != 0.0 else x
	e.patrol_max = pmax if pmax != 0.0 else x
	e.post = post
	e.post_facing = face
	e.position = Vector2(x, 0)
	e.barks = STREET_BARKS
	world.add_child(e)
	e.setup_refs(player, director)
	return e


func _build_enemies() -> void:
	# vigías del callejón (sigilo)
	var v0 := _thug("ch2_vigia_calle", 1700.0, "", Thug.Kind.THUG, "Vigía", 0.0, 0.0, true, -1)
	var v1 := _thug("ch2_vigia_1", 2600.0, "pipe", Thug.Kind.THUG, "Vigía", 2180.0, 2800.0, false, 1)
	var v2 := _thug("ch2_vigia_2", 3180.0, "", Thug.Kind.THUG, "Vigía", 0.0, 0.0, true, -1)
	var v3 := _thug("ch2_vigia_3", 3720.0, "knife", Thug.Kind.THUG, "Vigía", 0.0, 0.0, true, 1)
	lookouts = [v0, v1, v2, v3]
	for e in lookouts:
		(e as Thug).alerted.connect(_on_lookout_alerted)
	informant = actor("informant", Vector2(INFORMANT_X, 0), -1)
	informant.set_pose("arms_crossed")
	interrogate_point = StoryPoint.new()
	interrogate_point.position = Vector2(INFORMANT_X, 0)
	interrogate_point.label = "Interrogar al informante"
	interrogate_point.reach = 140.0
	interrogate_point.marker_offset = Vector2(0, -230)
	interrogate_point.enabled = false
	world.add_child(interrogate_point)
	interrogate_point.used.connect(_play_interrogation)
	# la pareja acorralada en la calle Grant
	couple = [actor("civilian_m", Vector2(5150, 0), 1), actor("civilian_f", Vector2(5080, 0), 1)]
	(couple[0] as StoryActor).set_pose("hands_up")
	(couple[1] as StoryActor).set_pose("protect")
	# el atracador escondido del almacén
	shooter = actor("atracador", Vector2(OFFICE_X + 160.0, 0), -1)
	shooter.visible = false


# =================================================================== guion · tejados y callejón

func _play_intro() -> void:
	var C = CinematicManager
	busy = true
	await C.begin(camera, player, {"black": true})
	var p: Vector2 = player.global_position
	await C.camera_cut(Vector2(1200, -700), 0.7)
	C.caption("EAST END · GOTHAM", "01:15 HRS · Primera patrulla sin traje")
	await C.fade_in(2.4)
	await C.camera_to(p + Vector2(80, -190), 1.25, 3.2)
	C.sfx("ring", -8.0)
	await C.line("ALFRED_TEL", "¿Señor? Solo para dejar constancia: es la una y cuarto, llueve a cántaros y usted está en el East End vestido como un enterrador.", "sarcastico")
	await C.line("BRUCE_CIVIL", "Gorro calado y una cicatriz de látex en la mejilla. Si alguien me describe esta noche, describirá a otro hombre.", "serio")
	await C.line("ALFRED_TEL", "Un disfraz de matón de muelle. Muy acertado: es la primera vez que alguien en Gotham le confunde con alguien que no es Bruce Wayne.", "sarcastico")
	await C.line("BRUCE_CIVIL", "La Gazette tenía razón, Alfred. Los comercios de esta calle tienen las persianas quemadas.", "serio")
	await C.line("ALFRED_TEL", "Según la radio de la policía, la banda pone vigías en el callejón de detrás. Si quiere respuestas, alguien de ese callejón las tiene.", "neutral")
	await C.line("ALFRED_TEL", "Y, señor: sin blindaje, una navaja es una navaja. Procure que no lleguen a tocarle.", "preocupado")
	C.hide_dialogue()
	await C.end()
	busy = false
	stage = 0
	MissionManager.set_objective("Rastreo de la banda", "Llega al callejón vigilado del East End")
	if player.global_position.y < -100.0:
		hud.hint("Salta hacia una cornisa para agarrarte · %s en una escalera de incendios para trepar o bajar" % InputSetup.label_for("interact"))
	else:
		hud.hint("%s saltar · salta hacia una cornisa para encaramarte · %s trepar por las escaleras de incendios" % [InputSetup.label_for("jump"), InputSetup.label_for("interact")])


func level_process(_delta: float) -> void:
	var px: float = player.global_position.x
	if CinematicManager.active or busy:
		return
	if stage == 0 and px > ALLEY_X - 450.0 and not _alley_intro:
		_alley_intro = true
		_play_alley_intro()
	elif stage == 2 and px > AMBUSH_X and not _street_intro:
		_street_intro = true
		_play_ambush()
	elif stage == 4 and px > WH_TRIGGER and not _wh_intro:
		_wh_intro = true
		_play_warehouse()
	# dentro del almacén no llueve
	var inside: bool = camera.get_screen_center_position().x > WAREHOUSE_X + 500.0
	if inside == _rain_on:
		_rain_on = not inside
		for w in weather:
			(w as CPUParticles2D).emitting = _rain_on
		if splash != null:
			splash.emitting = _rain_on
		AudioManager.set_rain(true, -8.0 if _rain_on else -20.0)


func _play_alley_intro() -> void:
	var C = CinematicManager
	busy = true
	await C.begin(camera, player)
	await C.camera_to(Vector2(3100, -260), 0.78, 2.2)
	for i in lookouts.size():
		if i == 0:
			continue
		C.mark(lookouts[i], "VIGÍA", RED, i % 2)
	C.mark(informant, "INFORMANTE", GOLD, 0)
	await C.line("BRUCE_CIVIL", "Tres vigías y el que cobra en la puerta. Si uno grita, el informante sale corriendo.", "analiza")
	await C.line("ALFRED_TEL", "Le sugiero las sombras, señor. Las farolas de esa calle funcionan mejor que el ayuntamiento.", "sarcastico")
	C.clear_marks()
	C.hide_dialogue()
	await C.end()
	busy = false
	stage = 1
	_checkpoint = Vector2(ALLEY_X - 300.0, 0)
	MissionManager.complete_current()
	MissionManager.set_objective("Rastreo de la banda", "Neutraliza a los vigías del callejón", "Opcional: que ninguno dé la alarma")
	MissionManager.track_enemies(lookouts, "Vigías neutralizados", _on_lookouts_done)
	hud.hint("%s agacharse en las sombras · %s derribo silencioso por la espalda · mantén %s al caer de una escalera para no hacer ruido" % [InputSetup.label_for("crouch_stealth"), InputSetup.label_for("takedown"), InputSetup.label_for("crouch_stealth")])


func _on_lookout_alerted() -> void:
	if _spotted:
		return
	_spotted = true
	AudioManager.set_music_state("combat")
	informant.set_pose("cower")
	DialogueManager.say("ALFRED", "Le han visto. Bueno, ya que estamos: sin armadura, no deje que le rodeen.")


func _on_lookouts_done() -> void:
	if stage > 1:
		return
	stage = 2
	MissionManager.complete_current()
	AudioManager.set_music_state("explore")
	if not _spotted:
		GameState.add_intelligence(1)
		hud.toast_msg("VIGÍAS NEUTRALIZADOS EN SILENCIO · INT +1")
		DialogueManager.say("ALFRED", "Ni un grito. Su maestro del Himalaya estaría orgulloso, y eso no sé si es un cumplido.")
	else:
		DialogueManager.say("ALFRED", "Ruidoso, pero eficaz. El informante sigue ahí: está demasiado asustado para correr.")
	informant.set_pose("cower")
	interrogate_point.enabled = true
	MissionManager.set_objective("Rastreo de la banda", "Interroga al informante de la red de extorsión")


func _play_interrogation() -> void:
	var C = CinematicManager
	busy = true
	await C.begin(camera, player)
	player.facing = 1 if INFORMANT_X > player.global_position.x else -1
	informant.face(-player.facing)
	informant.set_pose("cower")
	informant.rig.root_offset = Vector2.ZERO
	# Bruce se acerca andando hasta quedar pegado a él…
	var grab_x: float = INFORMANT_X - player.facing * 62.0
	player.cine_pose = "walk"
	var t := create_tween()
	t.tween_property(player, "global_position:x", grab_x, clampf(absf(grab_x - player.global_position.x) / 260.0, 0.25, 1.4))
	await C.camera_to(Vector2(INFORMANT_X - player.facing * 35.0, -170), 1.6, 0.9)
	if t.is_running():
		await t.finished
	# …y solo entonces lo levanta de la solapa contra el muro
	player.global_position.x = grab_x
	player.cine_pose = "grab"
	informant.set_pose("pinned")
	C.shake(6.0, 0.25)
	C.sfx("hit_light", -2.0)
	await C.line("INFORMANTE", "¡Vale, vale! ¡No me pegues! ¿Quién demonios eres? ¿Poli?", "miedo")
	var pick: int = await C.choice("BRUCE_CIVIL", "¿Cómo le sacas la información?", PackedStringArray([
		"Intimidarle: levantarlo del suelo contra el muro mojado.",
		"Razonar: dejarle claro que su banda ya no le va a proteger.",
	]))
	if pick == 0:
		GameState.add_fear(8.0)
		GameState.flags["ch2_interrogatorio"] = "miedo"
		informant.rig.root_offset = Vector2(0, -24)
		C.shake(8.0, 0.3)
		await C.line("BRUCE_CIVIL", "Mírame bien. No soy policía. Y tengo toda la noche.", "ira")
		await C.line("INFORMANTE", "¡Está bien! ¡Te lo cuento todo, pero bájame!", "miedo")
	else:
		GameState.add_intelligence(1)
		GameState.flags["ch2_interrogatorio"] = "analisis"
		await C.line("BRUCE_CIVIL", "Tus amigos están en el suelo. Nadie va a venir a buscarte. La pregunta es si quieres estar en ese almacén cuando caiga.", "analiza")
		await C.line("INFORMANTE", "…Mierda. Vale. Vale.", "preocupado")
	await C.line("INFORMANTE", "Cobramos «protección» a todo el barrio. El que no paga, arde. Esta noche hacen la recaudación en el almacén textil de la calle Grant.", "preocupado")
	player.cine_pose = "grab"
	informant.set_pose("pinned")
	informant.rig.root_offset = Vector2(0, -16)
	C.shake(4.0, 0.2)
	await C.line("BRUCE_CIVIL", "El dinero. ¿A dónde va?", "serio")
	await C.line("INFORMANTE", "No lo sé, lo juro. Baja a los muelles… al Muelle 14. Más arriba no pregunta nadie que quiera seguir respirando.", "miedo")
	# lo suelta: el informante resbala por el muro
	player.cine_pose = ""
	informant.rig.root_offset = Vector2.ZERO
	informant.set_pose("cower")
	await C.line("ALFRED_TEL", "El Muelle 14. Lo anoto en la lista de lugares que no me gustan, señor. Está quedando muy completa.", "sarcastico")
	C.hide_dialogue()
	# Bruce lo deja inconsciente en el suelo: no avisará a nadie
	player.cine_pose = ""
	C.sfx("takedown", -2.0)
	C.shake(6.0, 0.2)
	informant.fall(player.global_position.x)
	informant.rig.root_offset = Vector2.ZERO
	await C.wait(0.8)
	await C.end()
	busy = false
	street_gate.set_enabled(false)
	MissionManager.complete_current()
	MissionManager.set_objective("Combate sin armadura", "Ve al almacén textil de la calle Grant")
	_checkpoint = Vector2(STREET_X + 40.0, 0)
	hud.toast_msg("PISTA · RECAUDACIÓN EN EL ALMACÉN DE LA CALLE GRANT · MUELLE 14")


# =================================================================== calle Grant · oleadas

func _play_ambush() -> void:
	var C = CinematicManager
	busy = true
	# primera oleada: tres atracadores acorralando a una pareja (atraco en curso)
	var w1 := [
		_thug("ch2_w1_a", 5330.0, "knife", Thug.Kind.THUG, "Atracador", 0.0, 0.0, true, -1),
		_thug("ch2_w1_b", 5420.0, "pipe", Thug.Kind.THUG, "Atracador", 0.0, 0.0, true, -1),
		_thug("ch2_w1_c", 5210.0, "", Thug.Kind.THUG, "Cabecilla", 0.0, 0.0, true, -1),
	]
	# con la IA en pausa el esqueleto no recibe la orientación: se fija a mano.
	# Todos miran a los comerciantes; el cabecilla agarra al dueño por la camisa.
	for e in w1:
		(e as Thug).set_physics_process(false)
		(e as Thug).facing = -1
		(e as Thug).rig.facing = -1
	(w1[2] as Thug).rig.set_pose(HumanRig.named_pose("grab"), 10.0)
	(w1[0] as Thug).rig.set_pose(HumanRig.named_pose("aim"), 10.0)
	(w1[1] as Thug).rig.set_pose(HumanRig.named_pose("guard_sword"), 10.0)
	(couple[0] as StoryActor).face(1)
	(couple[0] as StoryActor).set_pose("hands_up")
	(couple[1] as StoryActor).face(1)
	(couple[1] as StoryActor).set_pose("protect")
	await C.begin(camera, player)
	await C.camera_to(Vector2(5250, -200), 1.15, 1.8)
	await C.line("VECINA", "¡Por favor! ¡Ya os pagamos el lunes! ¡No tenemos más!", "miedo")
	await C.line("PANDILLERO", "El lunes era el lunes, señora. Esta semana la tarifa ha subido.", "arrogante")
	await C.camera_to(Vector2((player.global_position.x + 5250.0) * 0.5, -200), 0.95, 1.2)
	await C.line("BRUCE_CIVIL", "Soltadlos.", "serio")
	# el cabecilla suelta al dueño y se encara con Bruce
	for e in w1:
		(e as Thug).facing = -1
		(e as Thug).rig.facing = -1
		(e as Thug).rig.set_pose(HumanRig.named_pose("guard_sword"), 8.0)
	(couple[0] as StoryActor).set_pose("protect")
	await C.line("PANDILLERO", "¿Y tú quién eres? ¿El enterrador? Mira, chicos: viene sin pistola y sin placa.", "arrogante")
	await C.line("ALFRED_TEL", "Tres hombres armados, señor, y usted viste únicamente un abrigo oscuro. Tenga extremo cuidado.", "preocupado")
	C.hide_dialogue()
	await C.end()
	busy = false
	stage = 3
	_checkpoint = Vector2(ARENA_L + 160.0, 0)
	for w in arena_walls:
		(w as SolidBlock).set_enabled(true)
	# la pareja huye mientras empieza la pelea
	for a in couple:
		(a as StoryActor).set_pose("walk")
		(a as StoryActor).walk_to(ARENA_L - 600.0, 230.0)
	get_tree().create_timer(6.0).timeout.connect(func() -> void:
		for a in couple:
			(a as StoryActor).visible = false)
	_start_wave(1, w1)


func _start_wave(n: int, enemies: Array) -> void:
	wave = n
	wave_enemies = enemies
	AudioManager.set_music_state("combat")
	for e in enemies:
		var th: Thug = e
		th.set_physics_process(true)
		th.visible = true
		th.go_combat(true)
	MissionManager.set_objective("Combate sin armadura · Oleada %d/3" % n, "Neutraliza a la banda")
	MissionManager.track_enemies(enemies, "Pandilleros neutralizados", _on_wave_done)
	if n == 1:
		hud.hint("%s golpe · %s golpe pesado · %s contraataca cuando brille el aviso · %s esquivar — SIN BLINDAJE: cada golpe cuenta" % [InputSetup.label_for("attack_light"), InputSetup.label_for("attack_heavy"), InputSetup.label_for("counter"), InputSetup.label_for("dodge")])


func _on_wave_done() -> void:
	if stage != 3:
		return
	MissionManager.complete_current()
	# pequeña tregua: Bruce recupera el aliento
	GameState.health = mini(GameState.max_health, GameState.health + 30)
	GameState.break_combo()
	match wave:
		1:
			DialogueManager.say("ALFRED", "Uno, dos y tres. Respire, señor. La radio dice que vienen más por la calle Grant.")
			await get_tree().create_timer(2.6).timeout
			DialogueManager.say("PANDILLERO", "¡Eh! ¡Ese tío ha tumbado a los de Rocco! ¡A por él!")
			_start_wave(2, [
				_thug("ch2_w2_a", ARENA_R - 80.0, "bat", Thug.Kind.THUG, "Pandillero"),
				_thug("ch2_w2_b", ARENA_R - 180.0, "knife", Thug.Kind.THUG, "Pandillero"),
				_thug("ch2_w2_c", ARENA_L + 90.0, "pipe", Thug.Kind.THUG, "Pandillero", 0.0, 0.0, true, 1),
				_thug("ch2_w2_d", ARENA_R - 280.0, "", Thug.Kind.THUG, "Pandillero"),
			])
		2:
			DialogueManager.say("ALFRED", "Le sangra la ceja. Lo digo por si quiere apuntarlo en algún sitio.")
			await get_tree().create_timer(2.6).timeout
			DialogueManager.say("PANDILLERO", "¡Traed al grandullón! ¡Que se encargue él!")
			_start_wave(3, [
				_thug("ch2_w3_bruto", ARENA_R - 100.0, "", Thug.Kind.BRUTE, "Matón acorazado"),
				_thug("ch2_w3_a", ARENA_R - 220.0, "bat", Thug.Kind.THUG, "Pandillero"),
				_thug("ch2_w3_b", ARENA_L + 90.0, "knife", Thug.Kind.THUG, "Pandillero", 0.0, 0.0, true, 1),
				_thug("ch2_w3_c", ARENA_L + 190.0, "pipe", Thug.Kind.THUG, "Pandillero", 0.0, 0.0, true, 1),
			])
			hud.hint("El acorazado bloquea los golpes rápidos: rómpele la guardia con %s o con un contraataque" % InputSetup.label_for("attack_heavy"))
		3:
			stage = 4
			AudioManager.set_music_state("explore")
			for w in arena_walls:
				(w as SolidBlock).set_enabled(false)
			_checkpoint = Vector2(WAREHOUSE_X - 120.0, 0)
			DialogueManager.say("ALFRED", "Calle Grant despejada. El almacén textil está al final de la manzana. Y, señor… no parece que su abrigo vaya a sobrevivir a la noche.")
			MissionManager.set_objective("La emboscada", "Entra en el almacén textil y derriba a los cabecillas")


# =================================================================== almacén · cabecillas y disparo

func _play_warehouse() -> void:
	var C = CinematicManager
	busy = true
	leaders = [
		_thug("ch2_cabecilla_1", 8420.0, "bat", Thug.Kind.BRUTE, "Cabecilla"),
		_thug("ch2_cabecilla_2", 8620.0, "knife", Thug.Kind.THUG, "Cabecilla"),
		_thug("ch2_alm_a", 7700.0, "pipe", Thug.Kind.THUG, "Pandillero"),
		_thug("ch2_alm_b", 7980.0, "", Thug.Kind.THUG, "Pandillero"),
	]
	for e in leaders:
		(e as Thug).set_physics_process(false)
		(e as Thug).facing = -1
	await C.begin(camera, player)
	await C.camera_to(Vector2(8200, -230), 0.85, 2.0)
	C.mark(leaders[0], "CABECILLA · BATE", RED, 0)
	C.mark(leaders[1], "CABECILLA · NAVAJA", RED, 1)
	await C.line("LÍDER", "Así que tú eres el que va rompiendo a mis chicos por todo el barrio.", "arrogante")
	await C.line("LÍDER", "Mira a tu alrededor, guapo. Billetes, cajas y cuatro tíos. Aquí dentro nadie te oye gritar.", "arrogante")
	C.clear_marks()
	await C.camera_to(Vector2(player.global_position.x + 260.0, -200), 1.05, 1.1)
	await C.line("BRUCE_CIVIL", "Eso mismo iba a decirte yo.", "serio")
	C.hide_dialogue()
	await C.end()
	busy = false
	_checkpoint = Vector2(WH_TRIGGER, 0)
	for w in wh_walls:
		(w as SolidBlock).set_enabled(true)
	AudioManager.set_music_state("combat")
	for e in leaders:
		(e as Thug).set_physics_process(true)
		(e as Thug).go_combat(true)
	MissionManager.set_objective("La emboscada", "Derriba a los cabecillas de la banda")
	MissionManager.track_enemies(leaders, "Banda del almacén neutralizada", _on_leaders_done)


func _on_leaders_done() -> void:
	if stage != 4:
		return
	stage = 5
	MissionManager.complete_current()
	AudioManager.set_music_state("tension")
	await get_tree().create_timer(1.0).timeout
	_play_gunshot()


func _play_gunshot() -> void:
	var C = CinematicManager
	busy = true
	var boss: Thug = leaders[0]
	await C.begin(camera, player)
	var bx: float = boss.global_position.x
	player.facing = 1 if bx > player.global_position.x else -1
	var stand_x: float = bx - player.facing * 90.0
	if not C.skipping:
		player.cine_pose = "walk"
		var t := create_tween()
		t.tween_property(player, "global_position:x", stand_x, absf(stand_x - player.global_position.x) / 140.0 + 0.05)
		await t.finished
	else:
		player.global_position.x = stand_x
	player.cine_pose = "kneel_reach"
	await C.camera_to(Vector2(bx - player.facing * 40.0, -140), 1.45, 1.2)
	await C.line("BRUCE_CIVIL", "El dinero. ¿Adónde va?", "serio")
	await C.line("LÍDER", "Je… ¿crees que esto se acaba conmigo? El que cobra de verdad no pisa el East End…", "dolor")
	# el atracador escondido sale de la oficina, por la espalda de Bruce
	var from_x: float = player.global_position.x - player.facing * 360.0
	shooter.teleport(from_x)
	shooter.face(player.facing)
	shooter.visible = true
	shooter.set_pose("walk")
	C.sfx("step", -6.0)
	if not C.skipping:
		await shooter.walk_to(player.global_position.x - player.facing * 110.0, 160.0)
	else:
		shooter.teleport(player.global_position.x - player.facing * 110.0)
	shooter.face(player.facing)
	shooter.set_pose("aim")
	await C.line("ATRACADOR", "Eh, grandullón.", "arrogante")
	player.cine_pose = ""
	player.facing = -player.facing
	await C.camera_to(Vector2((player.global_position.x + shooter.global_position.x) * 0.5, -170), 1.7, 0.5)
	# disparo a quemarropa: revólver del .38, hombro izquierdo
	C.sfx("gunshot", 3.0)
	C.shake(16.0, 0.35)
	if not C.skipping:
		flash_sky(0.6)
		FX.sparks(world, shooter.global_position + Vector2(shooter.facing * 40.0, -122))
		FX.burst(world, player.global_position + Vector2(0, -140), Color(0.55, 0.03, 0.04), 18, 260.0, 0.5, 4.0, 900.0)
	player.cine_pose = "shot"
	(player.rig as HumanRig).wound = 0.6
	player.rig.flash = 1.0
	GameState.apply_damage(30)
	await C.wait(0.6)
	await C.line("BRUCE_CIVIL", "¡Agh…!", "dolor")
	C.hide_dialogue()
	# QTE: desarmarle antes del segundo disparo
	player.cine_pose = "hold_shoulder"
	var ok: bool = await _quick_time("counter", "¡DESARMAR!", 1.6)
	if ok:
		GameState.flags["ch2_atracador"] = "desarmado"
		player.cine_pose = "grab"
		C.sfx("hit_heavy", 0.0)
		C.shake(10.0, 0.25)
		shooter.fall(player.global_position.x)
		shooter.rig.has_gun = false
		GameState.add_fear(10.0)
		await C.wait(0.7)
		player.cine_pose = "hold_shoulder"
		await C.line("BRUCE_CIVIL", "Calibre .38. Un revólver barato… de los que se compran en cualquier callejón.", "dolor")
	else:
		GameState.flags["ch2_atracador"] = "huido"
		C.sfx("whoosh", -4.0)
		shooter.face(-player.facing)
		shooter.set_pose("walk")
		shooter.walk_to(shooter.global_position.x - player.facing * 700.0, 420.0)
		await C.wait(1.0)
		shooter.visible = false
		await C.line("BRUCE_CIVIL", "Se escapa… con el .38 todavía caliente.", "dolor")
	# sirenas del GCPD acudiendo por los disparos
	C.sfx("siren", -4.0)
	await C.line("GCPD", "Central a todas las unidades: disparos en un almacén de la calle Grant, East End. Acudan con precaución.", "neutral")
	C.sfx("ring", -10.0)
	await C.line("BRUCE_CIVIL", "Alfred… me han disparado.", "dolor")
	await C.line("ALFRED_TEL", "Ya lo suponía, señor: es la única razón por la que me llamaría a estas horas. ¿Dónde?", "preocupado")
	await C.line("BRUCE_CIVIL", "Hombro izquierdo. Puedo andar. El coche está a cuatro manzanas.", "dolor")
	await C.line("ALFRED_TEL", "Entonces ande. Y evite a la policía: un heredero de los Wayne desangrándose en un almacén no es la portada que buscábamos.", "preocupado")
	C.hide_dialogue()
	MissionManager.complete_current()
	await C.fade_out(1.6)
	await C.chapter_card("CAPÍTULO 2 · EL REGRESO A GOTHAM", "RETIRADA HERIDO", "East End · 02:05 HRS · Bala del .38 en el hombro izquierdo", 3.2)
	CampaignManager.cover()
	await C.end()
	finish_part()


## Pulsación rápida con cámara lenta: devuelve true si se acierta a tiempo.
func _quick_time(action: String, text: String, window: float) -> bool:
	if CinematicManager.skipping:
		return true
	_qte = "%s  %s" % [InputSetup.label_for(action), text]
	CinematicManager.layer.caption(_qte, "Pulsa a tiempo", window + 0.4)
	GameState.set_time_base(0.35)
	var t: float = 0.0
	var ok: bool = false
	while t < window:
		await get_tree().process_frame
		t += get_process_delta_time() / maxf(Engine.time_scale, 0.01)
		if Input.is_action_just_pressed(action):
			ok = true
			break
	GameState.set_time_base(1.0)
	_qte = ""
	return ok


# =================================================================== derrota y reintentos

func _on_player_died() -> void:
	if _failing:
		return
	_failing = true
	busy = true
	DialogueManager.clear()
	DialogueManager.say("ALFRED", "¿Señor? ¿Señor Wayne? …Por eso existe el Kevlar.")
	await get_tree().create_timer(1.6).timeout
	await hud.fade_to_black(0.6)
	director.clear()
	GameState.heal_full()
	GameState.break_combo()
	var group: Array = []
	match stage:
		1:
			group = lookouts
		3:
			group = wave_enemies
		4:
			group = leaders
	for e in group:
		if is_instance_valid(e):
			(e as Thug).revive_full()
	player.revive_at(_checkpoint)
	camera.snap_to_target()
	hud.fade_from_black(0.8)
	hud.toast_msg("REINTENTO · SIN BLINDAJE NO HAY MARGEN DE ERROR")
	await get_tree().create_timer(0.8).timeout
	if stage == 3 or stage == 4:
		for e in group:
			if is_instance_valid(e):
				(e as Thug).go_combat(true)
		MissionManager.track_enemies(group, "Pandilleros neutralizados" if stage == 3 else "Banda del almacén neutralizada", _on_wave_done if stage == 3 else _on_leaders_done)
	elif stage == 1:
		_spotted = false
		informant.set_pose("idle")
		MissionManager.track_enemies(lookouts, "Vigías neutralizados", _on_lookouts_done)
	_failing = false
	busy = false


# =================================================================== piezas

class AlleyArt:
	extends Node2D
	## Callejón del East End: ladrillo, puertas de servicio, persianas quemadas
	## y la pintada de la banda.
	var width: float = 2300.0

	func _ready() -> void:
		z_index = -4

	func _draw() -> void:
		draw_rect(Rect2(0, -1200, width, 1200), Color("#0b0d12"))
		var y: float = -1200.0
		var row: int = 0
		while y < 0.0:
			var off: float = 0.0 if row % 2 == 0 else 34.0
			var x: float = -off
			while x < width:
				draw_rect(Rect2(x, y, 66, 24), Color("#0f1117") if (int(x / 68.0) + row) % 5 != 0 else Color("#12141b"))
				x += 68.0
			y += 26.0
			row += 1
		# puertas de servicio y persianas quemadas
		for dx in [420.0, 1180.0, 1860.0]:
			draw_rect(Rect2(dx, -260, 120, 260), Color("#07080b"))
			draw_rect(Rect2(dx, -260, 120, 260), Color("#1d2026"), false, 4.0)
		for sx in [760.0, 1480.0]:
			draw_rect(Rect2(sx, -300, 260, 230), Color("#14161a"))
			for i in 9:
				draw_line(Vector2(sx, -300 + i * 26.0), Vector2(sx + 260, -300 + i * 26.0), Color("#0a0b0d"), 3.0)
			# hollín del incendio
			draw_colored_polygon(PackedVector2Array([Vector2(sx + 40, -300), Vector2(sx + 220, -300), Vector2(sx + 180, -420), Vector2(sx + 90, -460)]), Color(0, 0, 0, 0.55))
		# pintada de la banda
		draw_string(UIKit.title_font(), Vector2(980, -520), "PAGA O ARDE", HORIZONTAL_ALIGNMENT_LEFT, -1, 64, Color(0.62, 0.1, 0.1, 0.55))
		# tuberías
		draw_rect(Rect2(300, -1200, 16, 1180), Color("#13161c"))
		draw_rect(Rect2(1660, -1200, 16, 1180), Color("#13161c"))


class StreetSign:
	extends Node2D
	## Rótulo de la calle Grant.

	func _ready() -> void:
		z_index = -2

	func _draw() -> void:
		draw_rect(Rect2(-6, 0, 10, 260), Color("#1d2026"))
		draw_rect(Rect2(-80, -40, 200, 44), Color("#1f4a2e"))
		draw_rect(Rect2(-80, -40, 200, 44), Color("#d8d8d8"), false, 2.0)
		draw_string(UIKit.bold_font(), Vector2(-70, -10), "CALLE GRANT", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#e8e8e8"))


class WarehouseArt:
	extends Node2D
	## Almacén textil de la calle Grant: fachada con muelle de carga abierto e
	## interior con vigas, balas de tela, la mesa de la recaudación y la oficina.
	var width: float = 2600.0

	func _ready() -> void:
		z_index = -3

	func _draw() -> void:
		var wall := Color("#13161a")
		# fachada exterior (borde izquierdo) con el muelle de carga
		draw_rect(Rect2(0, -760, 120, 760), Color("#1a1d22"))
		draw_rect(Rect2(0, -760, 120, 420), Color("#20242a"))
		draw_string(UIKit.mono_font(), Vector2(-260, -640), "TEXTILES · CALLE GRANT", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#C9A24B").darkened(0.35))
		# interior
		draw_rect(Rect2(120, -760, width - 120, 760), wall)
		var x: float = 120.0
		while x < width:
			draw_line(Vector2(x, -760), Vector2(x, 0), Color("#181b20"), 3.0)
			x += 46.0
		# vigas del techo
		draw_rect(Rect2(120, -760, width - 120, 40), Color("#0c0e11"))
		x = 200.0
		while x < width:
			draw_colored_polygon(PackedVector2Array([Vector2(x, -720), Vector2(x + 360, -720), Vector2(x + 180, -640)]), Color("#0e1014"))
			x += 380.0
		# mesa de la recaudación con billetes
		var mx: float = 1600.0
		draw_rect(Rect2(mx, -90, 220, 12), Color("#2a2018"))
		draw_rect(Rect2(mx + 10, -78, 12, 78), Color("#1f1812"))
		draw_rect(Rect2(mx + 198, -78, 12, 78), Color("#1f1812"))
		for i in 6:
			draw_rect(Rect2(mx + 20 + i * 32.0, -102, 26, 12), Color("#3b5a3a"))
		# oficina del fondo (de donde sale el atracador)
		var ox: float = width - 330.0
		draw_rect(Rect2(ox, -340, 240, 340), Color("#0a0b0e"))
		draw_rect(Rect2(ox, -340, 240, 340), Color("#22262d"), false, 4.0)
		draw_rect(Rect2(ox + 30, -300, 80, 60), Color(1.0, 0.8, 0.5, 0.12))
		draw_string(UIKit.mono_font(), Vector2(ox + 40, -350), "OFICINA", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.7, 0.7, 0.7, 0.5))
