extends ChapterLevel
## CAPÍTULO 5 · ACTO 5C — SALA CENTRAL Y ENFRENTAMIENTO CON ENYGMA (03:10 HRS).
## Edward Nygma encierra a Batman en la rotonda del museo y lo observa desde
## una cabina blindada, burlándose por megafonía y por las pantallas.
##   Fase 1: dos torretas del techo fijan a Batman y disparan tras un aviso (el
##           humo las ciega) y entra una oleada corta. Dos nodos de control en
##           las paredes abren su blindaje a ratos: Batarang.
##   Fase 2: Enygma pierde los nervios. Electrifica el suelo por tramos (aviso
##           ámbar, luego descarga), manda otra oleada y baja dos nodos colgantes
##           del techo: la Batgarra los arranca.
##   Final:  sin nodos, la cabina se abre. Batman reduce a Enygma y lo
##           interroga mientras Alfred termina de triangular la señal maestra
##           del hackeo de WayneTech: el nodo central está bajo la comisaría
##           central del GCPD, en los niveles sellados del viejo metro. Enygma
##           se burla y escapa tras una cortina de humo; Batman avisa a Jim
##           Gordon (gancho del Capítulo 6).
## Punto de control al empezar cada fase.

const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")
const GREEN := Color("#00FF66")
const RED := Color("#DC2626")

const LEVEL_R := 3600.0
const CEIL_Y := -940.0
const BOOTH_X := 2700.0
const BOOTH_Y := -440.0
const ENTRY_X := 320.0

var stage: int = 0   # 0 intro · 1 fase 1 · 2 fase 2 · 3 final
var booth: Booth
var nygma: StoryActor
var turrets: Array = []
var nodes1: Array = []
var nodes2: Array = []
var floor_traps: Array = []
var wave1: Array = []
var wave2: Array = []
var _checkpoint := Vector2(ENTRY_X + 200.0, 0)
var _failing: bool = false
var _taunt_t: float = 14.0
var _taunt_i: int = 0
var _trap_t: float = 4.0
var _trap_i: int = 0

const TAUNTS_1 := [
	"¿Qué tiene dientes pero no muerde? Mis torretas no, desde luego.",
	"Te mueves bien para alguien que lleva el traje de un presupuesto de defensa.",
	"Los nodos, detective. Están a la vista. Por eso no los ves.",
	"¿Sabes cuántas cámaras tiene este museo? Cuarenta y dos. Te estoy viendo desde todas.",
]
const TAUNTS_2 := [
	"¡Deja de tocar mis cosas! ¡Ese nodo me costó tres semanas!",
	"¡No es justo! ¡Un acertijo se resuelve pensando, no a golpes!",
	"¡El suelo! ¡Mira el suelo, animal!",
	"¡Te crees muy listo! ¡NADIE es más listo que yo!",
]


func _ready() -> void:
	area_name = "MUSEO DE GOTHAM · SALA CENTRAL"
	setup_base(-100.0, LEVEL_R, Color(0.56, 0.58, 0.68))
	build_storm_sky(Vector2(0.5, 0.06))
	var art := RotundaArt.new()
	art.from_x = -400.0
	art.to_x = LEVEL_R + 400.0
	art.ceil_y = CEIL_Y
	world.add_child(art)
	build_ground(Color("#1c1d22"), Color("#020305"), false)
	_build_room()
	build_player("batman", _checkpoint)
	player.armor_mul = 0.6
	camera.limit_top = int(CEIL_Y - 40.0)
	build_ui()
	GameState.usable_gadgets = ["disco", "humo"]
	GameState.gadget_index = 0
	GameState.smoke_charges = maxi(GameState.smoke_charges, 4)
	player.died.connect(_on_player_died)
	AudioManager.set_rain(true, -24.0)
	AudioManager.set_music_state("tension")
	var cp: int = int(GameState.flags.get("ch5c_cp", 0))
	if cp >= 1:
		_quick_start(cp)
	else:
		_play_intro()


# =================================================================== escenario

func _build_room() -> void:
	# puertas selladas a ambos lados
	WorldPieces.block(world, 40.0, 0, Vector2(80, -CEIL_Y), "door", false)
	WorldPieces.block(world, LEVEL_R - 40.0, 0, Vector2(80, -CEIL_Y), "door", false)
	# cabina blindada sobre su pedestal
	WorldPieces.block(world, BOOTH_X, 0, Vector2(360, -BOOTH_Y), "pedestal")
	booth = Booth.new()
	booth.position = Vector2(BOOTH_X, BOOTH_Y)
	world.add_child(booth)
	nygma = actor("nygma", Vector2(BOOTH_X, BOOTH_Y), -1)
	nygma.set_pose("upright")
	nygma.z_index = 2
	# pasarelas laterales para moverse por altura
	WorldPieces.platform(world, 560.0, -520.0, 420.0, "metal")
	WorldPieces.hook(world, 600.0, -520.0)
	WorldPieces.hook(world, 940.0, -520.0)
	WorldPieces.platform(world, 1700.0, -620.0, 360.0, "metal")
	WorldPieces.hook(world, 1740.0, -620.0)
	WorldPieces.hook(world, 2020.0, -620.0)
	# techo de la cabina y pasarela derecha: se puede cruzar por arriba
	# y volver desde el lado derecho con la Batgarra
	WorldPieces.platform(world, BOOTH_X - 180.0, BOOTH_Y - 320.0, 360.0, "metal")
	WorldPieces.hook(world, BOOTH_X - 160.0, BOOTH_Y - 320.0)
	WorldPieces.hook(world, BOOTH_X + 160.0, BOOTH_Y - 320.0)
	WorldPieces.platform(world, 3160.0, -400.0, 320.0, "metal")
	WorldPieces.hook(world, 3180.0, -400.0)
	WorldPieces.hook(world, 3460.0, -400.0)
	WorldPieces.gargoyle(world, 1240.0, -360.0, 1)
	WorldPieces.block(world, 1240.0, 0, Vector2(110, 360), "pedestal")
	for x in [900.0, 2150.0]:
		WorldPieces.block(world, x, 0, Vector2(150, 190), "vitrina")
		var l := WorldPieces.lamp(world, x, -560.0, 300.0, true, 120.0)
		l.color = Color(1.0, 0.86, 0.62)
	var bl := WorldPieces.lamp(world, BOOTH_X, CEIL_Y + 10.0, 520.0, true, 140.0)
	bl.color = Color(0.55, 1.0, 0.75)
	# torretas del techo
	for x in [1000.0, 2200.0]:
		var t := Turret.new()
		t.position = Vector2(x, CEIL_Y + 250.0)
		t.mount = 250.0
		world.add_child(t)
		turrets.append(t)
	# nodos de pared (Batarang) y nodos colgantes (Batgarra)
	for p in [[300.0, -640.0, 0.0], [3300.0, -640.0, 1.6]]:
		var n := WallNode.new()
		n.position = Vector2(float(p[0]), float(p[1]))
		n.phase_off = float(p[2])
		n.destroyed.connect(_on_node_down)
		world.add_child(n)
		nodes1.append(n)
	for x in [1450.0, 3050.0]:
		var h := HangingNode.new()
		h.position = Vector2(x, -470.0)
		h.ceil_y = CEIL_Y
		h.destroyed.connect(_on_node_down)
		world.add_child(h)
		nodes2.append(h)
	# tramos de suelo electrificable
	for x in [500.0, 1150.0, 1800.0, 2300.0, 3150.0]:
		var f := FloorTrap.new()
		f.position = Vector2(x, 0)
		world.add_child(f)
		floor_traps.append(f)


func _thug(id: String, x: float, kind_: Thug.Kind, weapon_: String) -> Thug:
	var e := Thug.new()
	e.enemy_id = id
	e.kind = kind_
	e.weapon = weapon_
	e.display_name = "Mercenario de Enygma"
	e.post = true
	e.post_facing = -1 if x > player.global_position.x else 1
	e.position = Vector2(x, 0)
	world.add_child(e)
	e.setup_refs(player, director)
	e.enemy_neutralized.connect(func(silent: bool) -> void: GameState.add_fear(5.0 if silent else 3.0))
	return e


# =================================================================== guion

func _play_intro() -> void:
	var C = CinematicManager
	busy = true
	player.global_position = Vector2(ENTRY_X, 0)
	player.facing = 1
	await C.begin(camera, player, {"black": true})
	await C.camera_cut(Vector2(1700, -560), 0.5)
	C.caption("MUSEO DE GOTHAM · SALA CENTRAL", "03:10 HRS")
	await C.fade_in(2.0)
	C.sfx("elevator", -4.0)
	C.shake(4.0, 0.4)
	await C.wait(0.6)
	await C.camera_to(Vector2(BOOTH_X - 60.0, BOOTH_Y - 200.0), 1.0, 2.2)
	booth.screens = 1.0
	await C.line("ENYGMA", "Por fin. Edward Nygma, a tu servicio. Bueno… a tu servicio no. Pero encantado.", "sonrisa")
	await C.line("BATMAN_TRAJE", "Las cuentas de Empresas Wayne. ¿Qué buscabas?", "serio")
	await C.line("ENYGMA", "¿Buscar? Yo no busco, yo encuentro. Pero esa respuesta hay que ganársela. Las reglas son sencillas: tú intentas llegar a mí; yo intento que no llegues.", "sonrisa")
	C.sfx("alarm", -8.0)
	for t in turrets:
		(t as Turret).active = true
	await C.camera_to(Vector2(1600, CEIL_Y + 300.0), 0.62, 1.6)
	await C.line("ENYGMA", "Cuatro nodos sostienen esta cabina. Dos en las paredes, dos que bajarán cuando yo quiera. Adivina cuáles.", "sonrisa")
	await C.line("ALFRED", "Señor, las torretas disparan tras fijar el blanco. El humo debería cegarlas.", "preocupado")
	C.hide_dialogue()
	await C.camera_to(player.global_position + Vector2(240, -200), 0.85, 1.2)
	await C.end()
	busy = false
	_start_phase1()


func _start_phase1() -> void:
	stage = 1
	_checkpoint = Vector2(ENTRY_X + 200.0, 0)
	_taunt_t = 12.0
	_taunt_i = 0
	for t in turrets:
		(t as Turret).active = true
	for n in nodes1:
		(n as WallNode).armed = true
	AudioManager.set_music_state("combat")
	hud.boss_show("ENYGMA", [0.5])
	_update_bar()
	wave1 = [
		_thug("ch5c_a1", 1500.0, Thug.Kind.THUG, "pipe"),
		_thug("ch5c_a2", 1850.0, Thug.Kind.THUG, ""),
		_thug("ch5c_a3", 2200.0, Thug.Kind.THUG, "knife"),
	]
	for e in wave1:
		(e as Thug).go_combat(true)
	MissionManager.set_objective("Sala Central", "Inutiliza los nodos de control de la cabina de Enygma")
	hud.hint("%s Batarang a los nodos abiertos · %s humo contra las torretas" % [InputSetup.label_for("gadget_use"), InputSetup.label_for("gadget_next")])
	_save_cp(1)


func _start_phase2() -> void:
	stage = 2
	_checkpoint = Vector2(1500.0, 0)
	_taunt_t = 6.0
	_taunt_i = 0
	_trap_t = 3.0
	for h in nodes2:
		(h as HangingNode).lower()
	for f in floor_traps:
		(f as FloorTrap).reset()
	wave2 = [
		_thug("ch5c_b1", 700.0, Thug.Kind.THUG, "bat"),
		_thug("ch5c_b2", 2000.0, Thug.Kind.BRUTE, ""),
		_thug("ch5c_b3", 3250.0, Thug.Kind.THUG, "knife"),
	]
	for e in wave2:
		(e as Thug).go_combat(true)
	MissionManager.set_objective("Sala Central", "Arranca con la Batgarra los nodos colgantes")
	hud.hint("%s Batgarra · arranca los nodos desde el suelo · cuidado con el suelo electrificado" % InputSetup.label_for("grapple"))
	_update_bar()
	_save_cp(2)


func _play_phase2() -> void:
	var C = CinematicManager
	busy = true
	await C.begin(camera, player)
	await C.camera_to(Vector2(BOOTH_X - 60.0, BOOTH_Y - 200.0), 1.0, 1.0)
	booth.rage = 1.0
	C.shake(6.0, 0.5)
	C.sfx("alarm", -4.0)
	await C.line("ENYGMA", "¡No! ¡No, no, no! ¡Eso no se hace así! ¡Se supone que tenías que PENSAR!", "ira")
	await C.line("ENYGMA", "Muy bien. ¿Quieres jugar sucio? ¡Toca el suelo, a ver qué pasa!", "ira")
	C.hide_dialogue()
	await C.camera_to(Vector2(1800, -420), 0.55, 1.4)
	C.sfx("zap", -4.0)
	await C.wait(0.8)
	await C.camera_to(player.global_position + Vector2(200, -200), 0.85, 1.0)
	await C.end()
	busy = false
	_start_phase2()


## Continuar la partida a mitad del enfrentamiento.
func _quick_start(cp: int) -> void:
	booth.screens = 1.0
	player.global_position = Vector2(ENTRY_X + 200.0, 0)
	if cp >= 2:
		for n in nodes1:
			(n as WallNode).kill_silent()
		booth.rage = 1.0
		player.global_position = Vector2(1500.0, 0)
		_start_phase2()
	else:
		_start_phase1()
	camera.snap_to_target()
	hud.fade_from_black(0.8)
	hud.toast_msg("PUNTO DE CONTROL")


func _update_bar() -> void:
	var left: int = 0
	for n in nodes1 + nodes2:
		if not n.get("dead"):
			left += 1
	hud.boss_set(float(left) / 4.0, "%d" % stage)


func _on_node_down() -> void:
	AudioManager.play("explosion", Vector2.INF, -10.0)
	GameState.shake(8.0, 0.3)
	GameState.add_fear(4.0)
	booth.hits += 1
	_update_bar()
	_check_progress()


func _all_down(arr: Array) -> bool:
	for n in arr:
		if not n.get("dead"):
			return false
	return true


func _wave_down(arr: Array) -> bool:
	for e in arr:
		if is_instance_valid(e) and not (e as Thug).is_down():
			return false
	return true


func _check_progress() -> void:
	if busy or CinematicManager.active:
		return
	if stage == 1 and _all_down(nodes1):
		if _wave_down(wave1):
			_play_phase2()
		elif not _hinted_wave:
			_hinted_wave = true
			DialogueManager.say("ALFRED", "Los dos nodos de pared han caído. Acabe con esos mercenarios, señor: Enygma no bajará los otros con ellos en pie.")
	elif stage == 2 and _all_down(nodes2) and _wave_down(wave2):
		_play_final()


var _hinted_wave: bool = false


func level_process(delta: float) -> void:
	if CinematicManager.active or busy or _failing or stage < 1 or stage > 2:
		return
	# burlas por megafonía
	_taunt_t -= delta
	if _taunt_t <= 0.0:
		var arr: Array = TAUNTS_1 if stage == 1 else TAUNTS_2
		DialogueManager.say("ENYGMA", String(arr[_taunt_i % arr.size()]))
		_taunt_i += 1
		_taunt_t = 15.0 if stage == 1 else 11.0
	# torretas: apuntan a Batman salvo dentro del humo
	for t in turrets:
		var tu: Turret = t
		if tu.fired_at(player):
			player.receive_attack(20, tu, "bullet")
	# suelo electrificado (fase 2): un tramo tras otro, con aviso
	if stage == 2:
		_trap_t -= delta
		if _trap_t <= 0.0:
			var f: FloorTrap = floor_traps[_trap_i % floor_traps.size()]
			# el siguiente tramo es siempre el más cercano a Batman, alternando
			var best: FloorTrap = f
			var bd: float = 1e9
			for ft in floor_traps:
				var d: float = absf((ft as FloorTrap).global_position.x - player.global_position.x)
				if d < bd and not (ft as FloorTrap).busy():
					bd = d
					best = ft
			if _trap_i % 2 == 0:
				f = best
			if not f.busy():
				f.arm()
			_trap_i += 1
			_trap_t = 2.4
		for ft in floor_traps:
			if (ft as FloorTrap).shocks(player):
				player.receive_attack(15, ft, "melee")
	_check_progress()


func _play_final() -> void:
	stage = 3
	var C = CinematicManager
	busy = true
	director.clear()
	for t in turrets:
		(t as Turret).active = false
	for f in floor_traps:
		(f as FloorTrap).reset()
	hud.boss_set(0.0)
	await C.begin(camera, player)
	hud.boss_hide()
	AudioManager.set_music_state("tension")
	await C.camera_to(Vector2(BOOTH_X - 60.0, BOOTH_Y - 200.0), 1.0, 1.2)
	C.sfx("glass", 0.0)
	C.shake(8.0, 0.5)
	booth.open = true
	FX.burst(world, Vector2(BOOTH_X - 120.0, BOOTH_Y - 120.0), Color(0.75, 0.9, 1.0, 0.8), 24, 520.0, 0.8, 4.0)
	await C.wait(0.6)
	await C.line("ENYGMA", "Vale. Vale, vale. Hablemos como personas civilizadas, ¿de acuerdo? Yo soy una persona civilizada.", "ira")
	# Enygma salta del pedestal e intenta huir; Batman le corta el paso
	nygma.set_pose("run_away")
	C.sfx("whoosh", -4.0)
	await C.wait(0.4)
	await C.fade_out(0.25)
	player.global_position = Vector2(BOOTH_X - 760.0, 0)
	player.facing = 1
	nygma.global_position = Vector2(BOOTH_X - 640.0, 0)
	nygma.face(-1)
	nygma.set_pose("pinned")
	player.cine_pose = "grab"
	await C.camera_cut(Vector2(BOOTH_X - 680.0, -200.0), 1.25)
	await C.fade_in(0.25)
	C.sfx("hit_heavy", 0.0)
	C.shake(10.0, 0.3)
	await C.wait(0.5)
	await C.line("ENYGMA", "¡Ay! ¡Las gafas! ¿Tienes idea de lo que cuestan estas gafas?", "ira")
	await C.line("BATMAN_TRAJE", "Las cuentas de Empresas Wayne. Habla.", "ira")
	var pick: int = await C.choice("BATMAN_TRAJE", "¿Cómo interrogas a Enygma?", PackedStringArray([
		"Intimidarle: levantarlo de la solapa contra el pedestal.",
		"Jugar a su juego: dejarle presumir de lo que sabe.",
	]))
	if pick == 0:
		GameState.flags["ch5_interrogatorio"] = "miedo"
		GameState.add_fear(10.0)
		C.sfx("hit_light", -2.0)
		C.shake(5.0, 0.2)
		await C.line("BATMAN_TRAJE", "No tengo paciencia para acertijos. Qué. Has. Visto.", "ira")
		await C.line("ENYGMA", "¡Vale! ¡Vale! Qué poco sentido del espectáculo…", "ira")
	else:
		GameState.flags["ch5_interrogatorio"] = "ego"
		GameState.add_intelligence(1)
		await C.line("BATMAN_TRAJE", "Seguro que lo que has encontrado no es para tanto.", "serio")
		await C.line("ENYGMA", "¿Que no es para tanto? ¡Es lo mejor que ha encontrado nadie en esta ciudad! Escucha, escucha…", "sonrisa")
	await C.line("ENYGMA", "Las cuentas de Empresas Wayne son un acertijo precioso. Ciencias Aplicadas compra Kevlar como quien compra clips, y nadie en la junta sabe para qué. Me falta una pieza. Solo una.", "sonrisa")
	await C.line("BATMAN_TRAJE", "Esta cabina no tiene enlace con Torre Wayne. ¿Desde dónde lees esas cuentas?", "analiza")
	await C.line("ENYGMA", "¿Esta cabina? Esto es un escenario, murciélago. Atrezo. ¿De verdad creías que un genio trabaja donde se le puede ver?", "sonrisa")
	# Alfred termina la triangulación iniciada en la Batcueva
	C.sfx("radio", -6.0)
	await C.line("ALFRED", "Señor, la triangulación ha terminado. He seguido la señal maestra del hackeo de WayneTech, la que nunca pasó por el museo.", "preocupado")
	C.sfx("scan_done", -8.0)
	await C.line("ALFRED", "Rebota por media Gotham, pero el nodo central es uno solo: justo debajo de la comisaría central del GCPD. En los niveles sellados del viejo metro, bajo el edificio.", "preocupado")
	await C.line("BATMAN_TRAJE", "Bajo la comisaría. Donde nadie mira.", "analiza")
	await C.line("ENYGMA", "¡Ding, ding, ding! ¿Qué tiene cien ojos, una placa en cada puerta y nunca mira hacia abajo? El GCPD.", "sonrisa")
	await C.line("ENYGMA", "Meses trabajando bajo los pies de Jim Gordon mientras él archiva informes encima de mi cabeza. Tiene algo de poético, ¿no crees?", "sonrisa")
	await C.line("ENYGMA", "El museo era la pregunta, murciélago. El verdadero juego nunca estuvo aquí… sino bajo los pies de Gordon. Y ya ha empezado.", "sonrisa")
	# cortina de humo verde: Enygma se escurre de entre las manos de Batman
	C.hide_dialogue()
	C.sfx("smoke", 0.0)
	C.shake(5.0, 0.4)
	FX.burst(world, nygma.global_position + Vector2(0, -90), Color(0.2, 0.9, 0.45, 0.55), 46, 340.0, 1.4, 14.0, 0.0)
	FX.burst(world, player.global_position + Vector2(0, -80), Color(0.5, 0.55, 0.6, 0.6), 30, 300.0, 1.2, 10.0, 0.0)
	await C.wait(0.5)
	nygma.visible = false
	player.cine_pose = "grab"
	await C.wait(0.9)
	player.cine_pose = ""
	await C.camera_to(Vector2(BOOTH_X - 400.0, -420.0), 0.85, 1.2)
	booth.screens = 1.0
	C.sfx("hack", -6.0)
	await C.line("ENYGMA_TV", "¡Nos vemos abajo, detective! Trae linterna: allí no llega la luz de la Bat-señal.", "sonrisa")
	await C.line("BATMAN_TRAJE", "Alfred.", "ira")
	await C.line("ALFRED", "Ha salido por el conducto de servicio de la cúpula. Y la señal maestra sigue activa, señor: sea lo que sea lo que hay ahí abajo, sigue trabajando.", "preocupado")
	C.hide_dialogue()
	await C.fade_out(1.2)
	await C.wait(0.4)
	# aviso a Gordon por la línea segura
	C.sfx("radio", -6.0)
	await C.line("BATMAN_TRAJE", "Gordon. ¿Qué hay debajo de tu comisaría?", "serio")
	await C.line("GORDON_RADIO", "…Calderas. Archivo muerto. Y los túneles del viejo metro, tapiados desde los años setenta. ¿Por qué?", "preocupado")
	await C.line("BATMAN_TRAJE", "Porque Edward Nygma lleva meses operando desde ahí. Bajo tus pies.", "serio")
	await C.line("GORDON_RADIO", "Esos niveles están sellados con hormigón… Aunque la factura de la luz del sótano lleva un año disparada y nadie ha sabido explicármela.", "serio")
	await C.line("BATMAN_TRAJE", "Baja a las calderas. No avises a nadie más. Voy para allá.", "serio")
	await C.line("GORDON_RADIO", "Te espero junto al archivo muerto. Date prisa: ahí abajo nadie me cubre las espaldas.", "neutral")
	C.hide_dialogue()
	GameState.add_document("doc_enygma")
	await C.chapter_card("CAPÍTULO 5 COMPLETADO · LA AMENAZA DE ENYGMA", "A CONTINUACIÓN · CAPÍTULO 6", "El gran giro bajo la comisaría", 4.0)
	GameState.flags.erase("ch5c_cp")
	CampaignManager.cover()
	await C.end()
	finish_part()


func _save_cp(n: int) -> void:
	GameState.flags["ch5c_cp"] = n
	CampaignManager.save_checkpoint()


func _on_player_died() -> void:
	if _failing:
		return
	_failing = true
	busy = true
	DialogueManager.clear()
	DialogueManager.say("ENYGMA", "¡Ja! ¿Esa era la respuesta? Incorrecta. Otra vez desde el principio de la fase.")
	await get_tree().create_timer(1.4).timeout
	await hud.fade_to_black(0.6)
	director.clear()
	GameState.heal_full()
	GameState.break_combo()
	for f in floor_traps:
		(f as FloorTrap).reset()
	for t in turrets:
		(t as Turret).reset()
	var arr: Array = wave1 if stage == 1 else wave2
	for e in arr:
		if is_instance_valid(e):
			(e as Thug).revive_full()
			(e as Thug).go_combat(false)
	if stage == 1:
		for n in nodes1:
			(n as WallNode).restore()
	else:
		for h in nodes2:
			(h as HangingNode).restore()
	_update_bar()
	player.revive_at(_checkpoint)
	camera.snap_to_target()
	hud.fade_from_black(0.8)
	hud.toast_msg("REINTENTO · INICIO DE LA FASE")
	await get_tree().create_timer(0.6).timeout
	_failing = false
	busy = false


# =================================================================== piezas

## La rotonda: cúpula con óculo, galería de columnas, pantallas gigantes con
## la cara de Enygma y el suelo de mármol en damero.
class RotundaArt:
	extends Node2D
	var from_x: float = 0.0
	var to_x: float = 1000.0
	var ceil_y: float = -940.0
	var _t: float = 0.0

	func _ready() -> void:
		z_index = -5

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var top: float = ceil_y - 400.0
		draw_rect(Rect2(from_x, top, to_x - from_x, -top), Color("#0a0c11"))
		var cx: float = (from_x + to_x) * 0.5
		# cúpula y óculo
		draw_arc(Vector2(cx, ceil_y + 260), 1500.0, PI * 1.08, PI * 1.92, 48, Color(0.79, 0.63, 0.29, 0.12), 6.0, true)
		draw_arc(Vector2(cx, ceil_y + 260), 1250.0, PI * 1.1, PI * 1.9, 48, Color(0.79, 0.63, 0.29, 0.07), 3.0, true)
		draw_circle(Vector2(cx, ceil_y - 40), 130.0, Color(0.2, 0.28, 0.4, 0.5))
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 120, ceil_y), Vector2(cx + 120, ceil_y), Vector2(cx + 420, 0), Vector2(cx - 420, 0)]), Color(0.55, 0.68, 0.85, 0.04))
		# columnas de la galería
		var x: float = from_x + 150.0
		while x < to_x:
			draw_rect(Rect2(x - 30, ceil_y + 120, 60, -ceil_y - 120), Color("#12151b"))
			draw_rect(Rect2(x - 42, ceil_y + 100, 84, 26), Color("#181b22"))
			draw_line(Vector2(x + 24, ceil_y + 128), Vector2(x + 24, -20), Color(0.56, 0.7, 0.77, 0.07), 2.0)
			x += 520.0
		# pantallas gigantes con el rostro de Enygma (verde) y «?»
		var tf: Font = UIKit.title_font()
		for sx in [cx - 900.0, cx + 380.0]:
			var r := Rect2(sx, ceil_y + 140, 520, 280)
			draw_rect(r.grow(8), Color("#07080a"))
			draw_rect(r, Color(0.0, 0.12, 0.06))
			for k in 14:
				var yy: float = r.position.y + fposmod(_t * 50.0 + k * 22.0, r.size.y)
				draw_line(Vector2(r.position.x, yy), Vector2(r.end.x, yy), Color(0.0, 1.0, 0.4, 0.07), 1.0)
			# silueta de Enygma en la señal pirata: bombín, rostro afilado, gafas y sonrisa ladeada
			var face_c: Vector2 = r.get_center() + Vector2(60, 20)
			var g := Color(0.0, 1.0, 0.4)
			var head := PackedVector2Array()
			for k in 20:
				var a: float = TAU * float(k) / 20.0
				head.append(face_c + Vector2(cos(a) * 46.0, sin(a) * 64.0 + (8.0 if sin(a) > 0.6 else 0.0)))
			draw_colored_polygon(head, Color(g.r, g.g, g.b, 0.14))
			draw_colored_polygon(PackedVector2Array([face_c + Vector2(-70, -54), face_c + Vector2(74, -60), face_c + Vector2(74, -50), face_c + Vector2(-70, -44)]), Color(g.r, g.g, g.b, 0.45))
			var crown := PackedVector2Array()
			for k in 13:
				var a2: float = PI + PI * float(k) / 12.0
				crown.append(face_c + Vector2(2 + cos(a2) * 44.0, -56 + sin(a2) * 52.0))
			draw_colored_polygon(crown, Color(g.r, g.g, g.b, 0.35))
			draw_rect(Rect2(face_c + Vector2(-38, -14), Vector2(30, 14)), Color(g.r, g.g, g.b, 0.55))
			draw_rect(Rect2(face_c + Vector2(6, -14), Vector2(30, 14)), Color(g.r, g.g, g.b, 0.55))
			draw_line(face_c + Vector2(-8, -8), face_c + Vector2(6, -8), Color(g.r, g.g, g.b, 0.55), 2.0)
			draw_polyline(PackedVector2Array([face_c + Vector2(-20, 26), face_c + Vector2(0, 32), face_c + Vector2(22, 26), face_c + Vector2(30, 16)]), Color(g.r, g.g, g.b, 0.7), 3.0, true)
			draw_string(tf, r.position + Vector2(20, 90), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 80, Color(0.0, 1.0, 0.4, 0.35 + 0.15 * sin(_t * 3.0)))
		# suelo de mármol en damero (franja visible delante del suelo)
		x = from_x
		var i: int = 0
		while x < to_x:
			draw_rect(Rect2(x, -150, 75, 150), Color("#15171c") if i % 2 == 0 else Color("#1b1d23"))
			x += 75.0
			i += 1
		draw_line(Vector2(from_x, -150), Vector2(to_x, -150), Color(0.79, 0.63, 0.29, 0.2), 2.0)


## Cabina blindada de Enygma: cristal verde, consola y pantallas. «hits»
## agrieta el cristal; «open» lo revienta.
class Booth:
	extends Node2D
	var screens: float = 0.0
	var rage: float = 0.0
	var hits: int = 0
	var open: bool = false
	var _t: float = 0.0

	func _ready() -> void:
		z_index = 3

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(-170, -300, 340, 300)
		draw_rect(Rect2(-180, -320, 360, 24), Color("#20232a"))
		draw_rect(Rect2(-180, -8, 360, 8), Color("#20232a"))
		for sx in [-180.0, 168.0]:
			draw_rect(Rect2(sx, -320, 12, 320), Color("#20232a"))
		if not open:
			var g := Color(0.0, 1.0, 0.4, 0.1 + 0.05 * sin(_t * 2.0) + rage * 0.05 * sin(_t * 18.0))
			draw_rect(r, g)
			draw_line(r.position + Vector2(30, 20), r.position + Vector2(120, 260), Color(1, 1, 1, 0.1), 4.0)
			# grietas por cada nodo destruido
			var rr := RandomNumberGenerator.new()
			rr.seed = 77
			for k in hits:
				var c: Vector2 = Vector2(rr.randf_range(-130, 130), rr.randf_range(-260, -40))
				for j in 6:
					var a: float = rr.randf() * TAU
					draw_line(c, c + Vector2(cos(a), sin(a)) * rr.randf_range(30, 90), Color(0.85, 0.95, 1.0, 0.5), 1.5, true)
		else:
			for k in 5:
				draw_colored_polygon(PackedVector2Array([Vector2(-170 + k * 70, -300), Vector2(-150 + k * 70, -270), Vector2(-130 + k * 70, -300)]), Color(0.7, 0.9, 0.8, 0.3))
		# consola
		draw_rect(Rect2(40, -80, 120, 80), Color("#14161b"))
		if screens > 0.0:
			draw_rect(Rect2(50, -74, 100, 40), Color(0.0, 1.0, 0.4, 0.35 * screens))


## Torreta del techo: sigue a Batman, fija (línea roja de aviso) y dispara.
## Dentro del humo pierde el blanco.
class Turret:
	extends Node2D
	var active: bool = false
	var _aim: float = 0.0          # 0..1 fijando
	var _cool: float = 1.5
	var _fire: float = 0.0
	var _ang: float = PI * 0.5
	var _fired: bool = false
	var _target: Vector2 = Vector2.ZERO
	var _t: float = 0.0
	var mount: float = 40.0
	const LOCK := 1.3
	const RANGE := 1500.0

	func _ready() -> void:
		z_index = 8

	func reset() -> void:
		_aim = 0.0
		_cool = 2.0
		_fire = 0.0

	## true en el fotograma en que la ráfaga alcanza a Batman.
	func fired_at(p: PlayerController) -> bool:
		var hit: bool = _fired
		_fired = false
		if not active:
			_aim = 0.0
			return false
		var tgt: Vector2 = p.chest_position()
		var d: Vector2 = tgt - global_position
		var sees: bool = d.length() < RANGE and not bool(p.get("in_smoke")) and p.visible
		var dt: float = get_process_delta_time()
		if _cool > 0.0:
			_cool -= dt
			_aim = 0.0
		elif sees:
			_aim += dt / LOCK
			_target = tgt
			if _aim >= 1.0:
				_aim = 0.0
				_cool = 2.2
				_fire = 0.25
				AudioManager.play("gunshot", global_position, -4.0)
				FX.flash(get_parent(), global_position + Vector2(cos(_ang), sin(_ang)) * 40.0, 0.6, Color(1.0, 0.5, 0.3))
				# esquiva: si Batman se ha movido del punto fijado, falla
				if p.chest_position().distance_to(_target) < 90.0:
					return true
		else:
			_aim = maxf(0.0, _aim - dt)
		return hit

	func _process(delta: float) -> void:
		_t += delta
		_fire = maxf(0.0, _fire - delta)
		var lvl: Node = GameState.level
		if active and lvl != null and lvl.get("player") != null:
			var p: Node2D = lvl.get("player")
			var want: float = (p.global_position + Vector2(0, -120) - global_position).angle()
			if _aim > 0.85:
				want = (_target - global_position).angle()
			_ang = lerp_angle(_ang, want, minf(1.0, delta * 3.0))
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-6, -mount, 12, mount - 40), Color("#1a1d22"))
		draw_rect(Rect2(-40, -50, 80, 30), Color("#1d2026"))
		draw_circle(Vector2(0, -6), 26.0, Color("#262a31"))
		var d := Vector2(cos(_ang), sin(_ang))
		draw_line(Vector2(0, -6), Vector2(0, -6) + d * 46.0, Color("#3a3f47"), 10.0)
		draw_circle(Vector2(0, -6), 8.0, Color(0.86, 0.15, 0.15, 0.9) if active else Color(0.2, 0.22, 0.25))
		if active and _aim > 0.0:
			var to: Vector2 = to_local(_target) if _target != Vector2.ZERO else d * 800.0
			draw_line(Vector2(0, -6), to, Color(0.86, 0.15, 0.15, 0.2 + 0.6 * _aim), 1.0 + 2.0 * _aim, true)
		if _fire > 0.0:
			draw_line(Vector2(0, -6) + d * 46.0, to_local(_target), Color(1.0, 0.75, 0.4, _fire * 3.0), 4.0, true)


## Nodo de control en la pared: blindaje que se abre y se cierra en ciclo; con
## el blindaje abierto, un Batarang lo destruye.
class WallNode:
	extends Node2D
	signal destroyed
	var dead: bool = false
	var armed: bool = false
	var phase_off: float = 0.0
	var _t: float = 0.0
	const CYCLE := 5.0
	const OPEN := 2.4

	func _ready() -> void:
		add_to_group("disc_targets")
		z_index = 3

	func is_open() -> bool:
		return armed and not dead and fposmod(_t + phase_off, CYCLE) < OPEN

	func is_hittable() -> bool:
		return is_open()

	func aim_point() -> Vector2:
		return global_position

	func hit_by_disc(a: Vector2, b: Vector2) -> bool:
		var c: Vector2 = aim_point()
		if Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c) > 60.0:
			return false
		if not is_open():
			if armed and not dead:
				FX.sparks(get_parent(), c)
				AudioManager.play("block", c, -6.0)
				return true
			return false
		dead = true
		FX.explosion(get_parent(), c)
		destroyed.emit()
		return true

	func kill_silent() -> void:
		dead = true

	func restore() -> void:
		dead = false

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-60, -70, 120, 140), Color("#16181d"))
		draw_rect(Rect2(-60, -70, 120, 140), Color(0.79, 0.63, 0.29, 0.4), false, 2.0)
		if dead:
			draw_rect(Rect2(-44, -44, 88, 88), Color(0.04, 0.04, 0.05))
			for k in 4:
				draw_line(Vector2(-30 + k * 20, -30), Vector2(-20 + k * 14, 30), Color(0.3, 0.3, 0.3), 2.0)
			return
		var open_k: float = 1.0 if is_open() else 0.0
		# núcleo verde de Enygma
		draw_circle(Vector2.ZERO, 30.0, Color(0.0, 1.0, 0.4, 0.25 + 0.5 * open_k))
		draw_string(UIKit.title_font(), Vector2(-11, 14), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(0.0, 1.0, 0.4, 0.9))
		# blindaje: dos hojas que se cierran
		var gap: float = 46.0 * open_k
		draw_rect(Rect2(-50, -50, 50 - gap * 0.5, 100), Color("#2a2e36"))
		draw_rect(Rect2(gap * 0.5, -50, 50 - gap * 0.5, 100), Color("#2a2e36"))
		if GameState.detective_mode and armed:
			draw_rect(Rect2(-66, -76, 132, 152), Color(1.0, 0.62, 0.15, 0.9 if open_k > 0.0 else 0.4), false, 2.0)


## Nodo colgante del techo: baja con un cable en la fase 2. La Batgarra (desde
## el suelo, de frente) lo arranca.
class HangingNode:
	extends Node2D
	signal destroyed
	var dead: bool = false
	var down: bool = false
	var ceil_y: float = -1260.0
	var _k: float = 0.0
	var _t: float = 0.0
	var _home: Vector2

	func _ready() -> void:
		add_to_group("pull_targets")
		z_index = 4
		_home = position

	func lower() -> void:
		down = true

	func restore() -> void:
		dead = false
		down = true
		position = _home

	func aim_point() -> Vector2:
		return global_position + Vector2(0, (1.0 - _k) * (ceil_y - _home.y))

	func pull_label() -> String:
		return "arrancar el nodo"

	func can_be_grapple_pulled(p: Node2D) -> bool:
		if dead or _k < 0.95:
			return false
		var d: Vector2 = aim_point() - p.global_position
		var pf: int = int(p.get("facing"))
		return d.x * pf > -40.0 and absf(d.x) < 650.0 and absf(d.y) < 760.0

	func grapple_pull(_p: Node2D) -> void:
		dead = true
		var c: Vector2 = aim_point()
		FX.sparks(get_parent(), c)
		FX.explosion(get_parent(), c)
		AudioManager.play("debris", c)
		destroyed.emit()

	func _process(delta: float) -> void:
		_t += delta
		_k = move_toward(_k, 1.0 if down else 0.0, delta * 0.8)
		queue_redraw()

	func _draw() -> void:
		var off: float = (1.0 - _k) * (ceil_y - _home.y)
		var c := Vector2(0, off)
		if dead:
			draw_line(Vector2(0, ceil_y - _home.y), c + Vector2(0, -200), Color(0.3, 0.32, 0.36), 2.0)
			draw_rect(Rect2(c + Vector2(-30, -10), Vector2(60, 40)), Color(0.08, 0.08, 0.09))
			return
		draw_line(Vector2(0, ceil_y - _home.y), c + Vector2(0, -40), Color(0.45, 0.48, 0.52), 3.0)
		draw_rect(Rect2(c + Vector2(-44, -40), Vector2(88, 80)), Color("#1d2026"))
		draw_rect(Rect2(c + Vector2(-44, -40), Vector2(88, 80)), Color(0.79, 0.63, 0.29, 0.5), false, 2.0)
		draw_circle(c, 24.0, Color(0.0, 1.0, 0.4, 0.3 + 0.2 * sin(_t * 4.0)))
		draw_string(UIKit.title_font(), c + Vector2(-10, 13), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color(0.0, 1.0, 0.4, 0.9))
		if GameState.detective_mode and _k > 0.95:
			draw_rect(Rect2(c + Vector2(-56, -52), Vector2(112, 104)), Color(1.0, 0.62, 0.15, 0.9), false, 2.0)


## Tramo de suelo electrificable: aviso ámbar 1,2 s y descarga 0,8 s.
class FloorTrap:
	extends Node2D
	var _warn: float = 0.0
	var _shock: float = 0.0
	var _hit_done: bool = false
	var _t: float = 0.0
	const W := 300.0

	func _ready() -> void:
		z_index = 9

	func busy() -> bool:
		return _warn > 0.0 or _shock > 0.0

	func arm() -> void:
		_warn = 1.2
		_hit_done = false

	func reset() -> void:
		_warn = 0.0
		_shock = 0.0

	func shocks(p: Node2D) -> bool:
		if _shock <= 0.0 or _hit_done:
			return false
		if absf(p.global_position.x - global_position.x) < W * 0.5 and p.global_position.y > -24.0 and p.is_on_floor():
			_hit_done = true
			FX.sparks(get_parent(), p.global_position + Vector2(0, -20))
			return true
		return false

	func _process(delta: float) -> void:
		_t += delta
		if _warn > 0.0:
			_warn -= delta
			if _warn <= 0.0:
				_shock = 0.8
				AudioManager.play("zap", global_position, -4.0)
		elif _shock > 0.0:
			_shock -= delta
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(-W * 0.5, -6, W, 8)
		draw_rect(r, Color(0.12, 0.13, 0.15))
		if _warn > 0.0:
			var a: float = 0.3 + 0.5 * absf(sin(_t * 14.0))
			draw_rect(Rect2(-W * 0.5, -10, W, 12), Color(1.0, 0.62, 0.15, a))
		elif _shock > 0.0:
			draw_rect(Rect2(-W * 0.5, -14, W, 16), Color(0.6, 0.9, 1.0, 0.6))
			var rr := RandomNumberGenerator.new()
			rr.seed = int(_t * 40.0)
			var x: float = -W * 0.5
			while x < W * 0.5:
				draw_line(Vector2(x, -4), Vector2(x + rr.randf_range(6, 20), -rr.randf_range(10, 60)), Color(0.7, 0.9, 1.0, 0.9), 2.0, true)
				x += 16.0
