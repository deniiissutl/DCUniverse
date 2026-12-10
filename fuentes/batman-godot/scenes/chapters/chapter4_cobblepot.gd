extends ChapterLevel
## CAPÍTULO 4 · ACTO 4B — ENFRENTAMIENTO CON OSWALD COBBLEPOT (03:05 HRS).
## En el muelle, junto al Almacén 14, Oswald Cobblepot supervisa la carga de
## las cajas de fusiles en su barco. Duelo táctico en tres fases contra El
## Pingüino (ver CobblepotBoss), sin oleadas: como mucho dos escoltas en toda
## la pelea, que bajan del barco cuando se refugia en la pasarela.
##
## ARENA CON VERTICALIDAD
##   · Muelle (nivel bajo) con pilas de contenedores que cortan la línea de tiro
##     y la luz del foco; anclajes en lo alto de cada pila.
##   · Pasarela elevada de carga (nivel alto) con un charco metálico y el foco.
##   · Vigas de la grúa (atalayas) sobre el muelle y sobre la pasarela, para el
##     ataque en picado y para flanquearlo.
## ENTORNO INTERACTIVO (resaltado con la Visión Detective)
##   1. Generador del muelle cableado al charco de la pasarela: un Batarang lo
##      cortocircuita y electrocuta a Cobblepot si está encima del charco.
##   2. Carga suspendida de la grúa: un Batarang corta el cable; la carga
##      atraviesa la pasarela (derriba a Cobblepot si está debajo) y aplasta a
##      los escoltas que estén en el muelle.
## Después, en una cinemática bajo la lluvia, Batman le parte el paraguas y
## agentes corruptos del GCPD lo dejan libre delante del teniente Jim Gordon.

const Docks = preload("res://scenes/chapters/chapter4_docks.gd")
const GOLD := Color("#C9A24B")
const RED := Color("#DC2626")

const ARENA_L := 560.0
const ARENA_R := 3340.0
const BOSS_X := 2080.0
const LEVEL_R := 3900.0
const BEAMS := [Vector2(1550, -700), Vector2(2050, -700), Vector2(2400, -930), Vector2(2720, -930)]   # vigas de la grúa
const START := Vector2(1000, 0)
## Pasarela elevada (nivel alto) y su charco metálico.
const CW_L := 2250.0
const CW_R := 2850.0
const CW_Y := -430.0
const PUD_L := 2280.0
const PUD_R := 2490.0
## Grúa con la carga suspendida y generador del muelle.
const CRANE_X := 2560.0
const LOAD_TOP := -720.0
const LOAD_H := 150.0
const GEN_X := 2120.0
const BOSS_NAME := "EL PINGÜINO"
const PHASE_LABELS := ["", "1", "2", "3"]   # no se muestran: al cambiar, la barra destella

var boss: CobblepotBoss
var escorts: Array = []
var arena_walls: Array = []
var police: PoliceLights
var generator: Generator
var crane_load: CraneLoad
var searchlight: Searchlight
var catwalk_damage: CatwalkDamage
var blind: ColorRect
var stage: int = 0   # 0 intro · 1 combate · 2 cierre
var _failing: bool = false
var _escorts_called: bool = false
var _env_bonus: bool = false
var _hint_env: bool = false
var _hint_pull: bool = false
var _blind_k: float = 0.0
var _load_hit_boss: bool = false   # una misma caída de la carga solo le golpea una vez
## Punto de control del combate (se guarda al empezar y en cada fase): fase y
## vida del jefe. Al morir, o al continuar la partida, se reanuda desde ahí.
var _cp_phase: int = 1
var _cp_hp: int = CobblepotBoss.MAX_BOSS_HP
var _resume: bool = false


func _ready() -> void:
	area_name = "MUELLE 14 · ALMACÉN DE OSWALD COBBLEPOT"
	setup_base(-400.0, LEVEL_R, Color(0.36, 0.41, 0.53))
	build_storm_sky(Vector2(0.72, 0.12))
	build_skylines([
		[0.08, Color("#090c13"), 520.0, 1100.0, 0.05, 431, true],
		[0.22, Color("#0b0f17"), 420.0, 860.0, 0.07, 433, false],
	])
	var harbor = Docks.HarborBackdrop.new()
	harbor.from_x = -1800.0
	harbor.to_x = LEVEL_R + 1800.0
	world.add_child(harbor)
	fog(Rect2(-1800, -1500, LEVEL_R + 3600.0, 1560), -8, 0.42, Color(0.36, 0.43, 0.54, 0.55), 2.2)
	build_ground(Color("#17191e"), Color("#020305"), true)
	_build_dock()
	build_player("batman", START)
	frame_street_camera()
	player.armor_mul = 0.6
	_build_boss()
	fog(Rect2(-1800, -420, LEVEL_R + 3600.0, 470), 6, 0.3, Color(0.45, 0.52, 0.6, 0.32), 4.0)
	add_rain(1200, Color(0.68, 0.76, 0.86, 0.3), 16, 1.0)
	add_rain(600, Color(0.5, 0.58, 0.7, 0.15), -6, 0.6)
	add_splash()
	lightning = true
	build_ui()
	var bl := CanvasLayer.new()
	bl.layer = 5
	blind = ColorRect.new()
	blind.set_anchors_preset(Control.PRESET_FULL_RECT)
	blind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blind.color = Color(0.92, 0.95, 1.0, 0.0)
	bl.add_child(blind)
	add_ui(bl)
	GameState.usable_gadgets = ["disco", "humo"]
	GameState.gadget_index = 0
	GameState.smoke_charges = maxi(GameState.smoke_charges, 3)
	player.died.connect(_on_player_died)
	AudioManager.set_music_state("tension")
	AudioManager.set_rain(true, -8.0)
	# punto de control guardado (continuar la partida a mitad del combate)
	var cp: Variant = GameState.flags.get("ch4b_cp", null)
	if cp is Array and (cp as Array).size() == 2:
		_cp_phase = clampi(int(cp[0]), 1, 3)
		_cp_hp = clampi(int(cp[1]), 1, CobblepotBoss.MAX_BOSS_HP)
		_resume = true
	if _resume:
		_quick_start()
	else:
		_play_intro()


# =================================================================== escenario

func _build_dock() -> void:
	WorldPieces.building(world, -400, 820, -560, "warehouse", true, 441)
	var sign = Docks.WarehouseSign.new()
	sign.position = Vector2(-20, -470)
	world.add_child(sign)
	# grúa con la carga suspendida sobre la pasarela (detrás de todo)
	var cr = Docks.Crane.new()
	cr.position = Vector2(CRANE_X, 0)
	cr.hook_y = LOAD_TOP + 300.0
	world.add_child(cr)
	# NIVEL BAJO · pilas de contenedores: cubren de los perdigones y del foco
	for c in [[720.0, 2], [1300.0, 1], [3150.0, 2]]:
		for i in int(c[1]):
			WorldPieces.block(world, float(c[0]), -250.0 * i, Vector2(300, 250), "container")
		WorldPieces.hook(world, float(c[0]), -250.0 * int(c[1]))
	# NIVEL ALTO · pasarela de carga con escalerillas y anclajes en los extremos
	WorldPieces.platform(world, CW_L, CW_Y, CW_R - CW_L, "catwalk")
	WorldPieces.hook(world, CW_L + 20.0, CW_Y)
	WorldPieces.hook(world, CW_R - 20.0, CW_Y)
	var legs := CatwalkLegs.new()
	world.add_child(legs)
	catwalk_damage = CatwalkDamage.new()
	world.add_child(catwalk_damage)
	# VIGAS DE LA GRÚA · atalayas para el picado y para flanquearlo
	var beams := CraneBeams.new()
	world.add_child(beams)
	for b in BEAMS:
		WorldPieces.gargoyle(world, b.x, b.y, 1, "beam")
	# entorno interactivo
	generator = Generator.new()
	generator.position = Vector2(GEN_X, 0)
	world.add_child(generator)
	generator.shorted.connect(_on_generator)
	crane_load = CraneLoad.new()
	crane_load.position = Vector2(CRANE_X, LOAD_TOP)
	world.add_child(crane_load)
	crane_load.cut.connect(_on_load_cut)
	searchlight = Searchlight.new()
	searchlight.position = Vector2(CW_R - 24.0, CW_Y - 40.0)
	world.add_child(searchlight)
	for x in [1100.0, 1820.0, 2960.0]:
		var l := WorldPieces.lamp(world, x, 0, 540.0, false, 580.0)
		l.color = Color(0.86, 0.92, 1.0)
		l.light.color = l.color
		l.energy = 1.3
	# pasarela del barco de Cobblepot al fondo
	var gang := Gangway.new()
	gang.position = Vector2(3420, 0)
	world.add_child(gang)
	for x in [ARENA_L, ARENA_R]:
		var w := WorldPieces.block(world, x, 0, Vector2(60, 2600), "wall", false)
		w.visible = false
		w.set_enabled(false)
		arena_walls.append(w)
	police = PoliceLights.new()
	police.position = Vector2(-120, 0)
	police.visible = false
	world.add_child(police)


func _build_boss() -> void:
	boss = CobblepotBoss.new()
	boss.position = Vector2(BOSS_X, 0)
	boss.post_facing = -1
	boss.perch_spot = Vector2((CW_L + CW_R) * 0.5, CW_Y)
	boss.perch_min_x = CW_L + 40.0
	boss.perch_max_x = CW_R - 70.0
	world.add_child(boss)
	boss.setup_refs(player, director)
	boss.phase_changed.connect(_on_boss_phase)
	boss.health_changed.connect(_on_boss_hp)
	boss.defeated.connect(_on_boss_defeated)
	boss.guard_opened.connect(_on_guard_opened)
	boss.knocked_down.connect(_on_knocked_down)
	boss.retreated.connect(_on_boss_retreated)


func _escort(id: String, x: float, kind_: Thug.Kind, weapon_: String) -> Thug:
	var e := Thug.new()
	e.enemy_id = id
	e.kind = kind_
	e.weapon = weapon_
	e.display_name = "Escolta de Cobblepot"
	e.patrol_min = 0.0
	e.patrol_max = 0.0
	e.post = true
	e.post_facing = -1
	e.position = Vector2(x, 0)
	world.add_child(e)
	e.setup_refs(player, director)
	escorts.append(e)
	return e


## Los dos únicos guardias de toda la pelea: bajan del barco en la fase 2.
func _call_escorts() -> void:
	if _escorts_called:
		return
	_escorts_called = true
	var a := _escort("ch4b_escolta_a", ARENA_R - 90.0, Thug.Kind.THUG, "pipe")
	var b := _escort("ch4b_escolta_b", ARENA_R - 200.0, Thug.Kind.ARMED, "")
	for e in [a, b]:
		(e as Thug).go_combat(true)


func _clear_escorts() -> void:
	for e in escorts:
		if is_instance_valid(e):
			(e as Node).queue_free()
	escorts.clear()
	_escorts_called = false


# =================================================================== guion · presentación

func _play_intro() -> void:
	var C = CinematicManager
	busy = true
	await C.begin(camera, player, {"black": true})
	await C.camera_cut(Vector2(BOSS_X + 150.0, -250), 1.05)
	C.caption("MUELLE 14 · EL BARCO DE COBBLEPOT", "03:05 HRS · El envío zarpa al amanecer")
	await C.fade_in(2.2)
	await C.line("COBBLEPOT_MUELLE", "¡Más rápido, inútiles! ¡Ese barco zarpa a las cuatro y cargáis las cajas como si fuerais funcionarios del ayuntamiento!", "ira")
	await C.line("ESCOLTA", "Señor Cobblepot… los del patio no contestan. Ni los de las grúas.", "miedo")
	await C.line("COBBLEPOT_MUELLE", "Porque estarán borrachos. Como siempre. Recuérdame que les descuente la noche entera.", "arrogante")
	C.sfx("thunder", -4.0)
	flash_sky(1.0)
	await C.camera_to(Vector2((player.global_position.x + BOSS_X) * 0.5, -230), 0.85, 1.4)
	await C.line("BATMAN_TRAJE", "No están borrachos.", "serio")
	boss.facing = -1
	await C.line("COBBLEPOT_MUELLE", "Vaya, vaya… El famoso murciélago de los tejados. Creía que eras un cuento para asustar a mis contables.", "arrogante")
	await C.line("BATMAN_TRAJE", "Las armas del depósito de pruebas del GCPD. ¿Quién te las vende?", "ira")
	await C.line("COBBLEPOT_MUELLE", "¡Ja! Querido, en esta ciudad no se compra nada: se alquila. Y yo tengo alquilada a media comisaría.", "arrogante")
	await C.line("COBBLEPOT_MUELLE", "Volved al barco, inútiles. Este pajarraco es mío. Nadie me mancha el abrigo y vive para contarlo.", "ira")
	C.hide_dialogue()
	await C.end()
	busy = false
	_start_fight()


## Reanudar desde el punto de control guardado (continuar la partida).
func _quick_start() -> void:
	busy = true
	hud.set_black(1.0)
	_place_boss_for_checkpoint()
	camera.snap_to_target()
	await get_tree().create_timer(0.3).timeout
	hud.fade_from_black(0.8)
	hud.title_card("MUELLE 14", "")
	await get_tree().create_timer(0.9).timeout
	busy = false
	_start_fight()


func _place_boss_for_checkpoint() -> void:
	boss.reset_boss(Vector2(BOSS_X, 0), _cp_hp, _cp_phase)
	if _cp_phase == 2:
		boss.place_on_perch()


func _start_fight() -> void:
	stage = 1
	for w in arena_walls:
		(w as SolidBlock).set_enabled(true)
	AudioManager.set_music_state("combat")
	boss.engage()
	hud.boss_show(BOSS_NAME, [CobblepotBoss.PHASE_2_AT, CobblepotBoss.PHASE_3_AT])
	hud.boss_set(float(boss.boss_hp) / float(CobblepotBoss.MAX_BOSS_HP), PHASE_LABELS[boss.phase])
	MissionManager.set_objective("Muelle 14", "Derrota a El Pingüino")
	_save_checkpoint(_cp_phase, _cp_hp)
	hud.toast_msg("PUNTO DE CONTROL")
	if boss.mode == "perch":
		_on_boss_retreated()
	else:
		hud.hint("%s  ·  Batgarra contra el paraguas" % InputSetup.label_for("grapple"))


func _save_checkpoint(ph: int, hp_: int) -> void:
	_cp_phase = ph
	_cp_hp = hp_
	GameState.flags["ch4b_cp"] = [ph, hp_]
	CampaignManager.save_checkpoint()


# =================================================================== combate

func level_process(delta: float) -> void:
	if stage != 1 or boss == null:
		_blind_k = move_toward(_blind_k, 0.0, delta * 2.0)
		blind.color.a = _blind_k
		return
	# foco cegador: solo cuenta en la zona baja y si nada lo tapa
	var lit: bool = false
	if searchlight.on and boss.mode == "perch" and player.state != PlayerController.S.DEAD:
		var cp: Vector2 = player.chest_position()
		lit = player.global_position.y > CW_Y + 120.0 and not player.in_smoke and searchlight.covers(cp) and _clear(searchlight.global_position, cp)
		searchlight.track(cp, lit, delta)
	boss.lit_target = lit
	_blind_k = move_toward(_blind_k, 0.3 if lit else 0.0, delta * (2.5 if lit else 1.2))
	blind.color.a = _blind_k


func _clear(a: Vector2, b: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(a, b, 1)
	return world.get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _on_boss_hp(frac: float) -> void:
	hud.boss_set(frac, PHASE_LABELS[clampi(boss.phase, 1, 3)])
	if not _hint_pull and frac < 0.9 and frac > 0.0 and boss.phase == 1:
		_hint_pull = true
		DialogueManager.say("ALFRED", "Arránquele el paraguas con la Batgarra, señor. O cáigale desde arriba.")


func _on_guard_opened() -> void:
	GameState.add_fear(3.0)


func _on_boss_phase(p: int) -> void:
	if stage != 1:
		return
	GameState.hitstop(0.12, 0.08)
	GameState.shake(8.0, 0.4)
	hud.boss_set(float(boss.boss_hp) / float(CobblepotBoss.MAX_BOSS_HP), PHASE_LABELS[p])
	if p > _cp_phase:
		_save_checkpoint(p, boss.boss_hp)
		hud.toast_msg("PUNTO DE CONTROL")
	if p == 2:
		DialogueManager.say("COBBLEPOT", "¡Vosotros dos, bajad del barco! ¡Y encended ese foco!")
	else:
		searchlight.set_on(false)
		DialogueManager.say("COBBLEPOT", "¡Espera! ¡Podemos llegar a un acuerdo! …¡¿No?! ¡Pues ARDE!")
		hud.hint("Rojo: %s esquivar   ·   Azul: %s contraatacar" % [InputSetup.label_for("dodge"), InputSetup.label_for("counter")])


func _on_boss_retreated() -> void:
	if stage != 1:
		return
	if not searchlight.on:
		searchlight.set_on(true)
	_call_escorts()
	if not _hint_env:
		_hint_env = true
		hud.hint("%s  ·  Batarang al generador o a la grúa" % InputSetup.label_for("gadget_use"))


func _on_knocked_down(cause: String) -> void:
	if stage != 1:
		return
	if cause in ["generador", "carga"] and not _env_bonus:
		_env_bonus = true
		GameState.add_intelligence(1)
		hud.toast_msg("INT +1")


## Batarang al generador: descarga en el charco metálico de la pasarela.
func _on_generator() -> void:
	AudioManager.play("zap", Vector2((PUD_L + PUD_R) * 0.5, CW_Y), 0.0)
	GameState.shake(5.0, 0.25)
	var x: float = PUD_L
	while x <= PUD_R:
		FX.sparks(world, Vector2(x, CW_Y - 6.0))
		x += 52.0
	FX.flash(world, Vector2((PUD_L + PUD_R) * 0.5, CW_Y - 30.0), 1.4, Color(0.6, 0.8, 1.0))
	if stage != 1:
		return
	var on_puddle: bool = boss.mode == "perch" and boss.global_position.x > PUD_L - 30.0 and boss.global_position.x < PUD_R + 30.0
	if on_puddle:
		boss.shock()
	# Batman también se electrocuta si está sobre el charco
	var pp: Vector2 = player.global_position
	if absf(pp.y - CW_Y) < 30.0 and pp.x > PUD_L - 20.0 and pp.x < PUD_R + 20.0:
		player.receive_attack(12, generator, "shock")


## Batarang al cable: la carga cae, atraviesa la pasarela y aplasta lo de debajo.
func _on_load_cut() -> void:
	_load_hit_boss = false
	AudioManager.play("spark", crane_load.global_position, -2.0)
	var t := create_tween()
	var y_walk: float = CW_Y - LOAD_H
	t.tween_property(crane_load, "position:y", y_walk, 0.32).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(_load_hits_catwalk)
	t.tween_property(crane_load, "position:y", -LOAD_H, 0.26).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(_load_hits_dock)


func _load_hits_catwalk() -> void:
	AudioManager.play("crash", Vector2(CRANE_X, CW_Y), 0.0)
	GameState.shake(10.0, 0.3)
	FX.burst(world, Vector2(CRANE_X, CW_Y), Color(0.55, 0.6, 0.66), 20, 420.0, 0.6, 5.0)
	catwalk_damage.broken_at = CRANE_X
	catwalk_damage.queue_redraw()
	if stage == 1 and boss.mode == "perch" and absf(boss.global_position.x - CRANE_X) < 150.0:
		_load_hit_boss = true
		boss.knock_down(5, "carga")


func _load_hits_dock() -> void:
	AudioManager.play("debris", Vector2(CRANE_X, 0), 0.0)
	GameState.shake(14.0, 0.4)
	FX.dust(world, Vector2(CRANE_X, 0))
	FX.burst(world, Vector2(CRANE_X, -20), Color(0.5, 0.52, 0.55), 26, 520.0, 0.7, 6.0)
	crane_load.landed = true
	var crushed: int = 0
	for e in escorts:
		if is_instance_valid(e) and not (e as Thug).is_down() and absf((e as Node2D).global_position.x - CRANE_X) < 200.0:
			(e as Thug).knockout(false)
			crushed += 1
	if stage == 1 and not _load_hit_boss and boss.mode == "ground" and absf(boss.global_position.x - CRANE_X) < 200.0:
		_load_hit_boss = true
		boss.env_hit(5)
	if absf(player.global_position.x - CRANE_X) < 160.0 and player.global_position.y > -120.0:
		player.receive_attack(25, crane_load, "crush")


func _on_boss_defeated() -> void:
	if stage != 1:
		return
	stage = 2
	MissionManager.complete_current()
	GameState.flags.erase("ch4b_cp")
	GameState.set_time_base(0.3)
	GameState.shake(12.0, 0.5)
	AudioManager.play("hit_heavy", boss.global_position, 0.0)
	await get_tree().create_timer(0.25, true, false, true).timeout
	GameState.set_time_base(1.0)
	hud.boss_hide()
	searchlight.set_on(false)
	AudioManager.set_music_state("tension")
	# el escolta que siga en pie huye hacia el barco
	for e in escorts:
		var th: Thug = e
		if is_instance_valid(th) and not th.is_down():
			th.set_physics_process(false)
			th.set_collision_layer_value(3, false)
			th.facing = 1
			th.rig.facing = 1
			th.rig.set_pose(HumanRig.named_pose("run_away"), 12.0)
			var t := th.create_tween()
			t.tween_property(th, "global_position:x", ARENA_R + 700.0, 2.0)
			t.tween_callback(th.queue_free)
	GameState.add_fear(10.0)
	await get_tree().create_timer(1.0).timeout
	_play_release()


# =================================================================== cierre · liberación corrupta

func _play_release() -> void:
	var C = CinematicManager
	busy = true
	for w in arena_walls:
		(w as SolidBlock).set_enabled(false)
	await C.begin(camera, player)
	# Cobblepot en el suelo del muelle
	var bx: float = boss.global_position.x
	# REMATE: tambaleándose, intenta una última estocada; Batman le arranca el
	# paraguas trucado y lo parte en dos sobre la rodilla
	var cob := actor("cobblepot", Vector2(bx, 0), -1)
	cob.set_pose("upright")
	boss.visible = false
	player.facing = 1 if bx > player.global_position.x else -1
	cob.face(-player.facing)
	var grab_x: float = bx - player.facing * 64.0
	player.cine_pose = "walk"
	var t := create_tween()
	t.tween_property(player, "global_position:x", grab_x - player.facing * 60.0, clampf(absf(grab_x - player.global_position.x) / 260.0, 0.3, 1.6))
	await C.camera_to(Vector2(bx - player.facing * 30.0, -190), 1.45, 1.0)
	if t.is_running():
		await t.finished
	await C.line("COBBLEPOT_MUELLE", "¡Atrás! ¡Atrás, te digo! ¡Esta cosa todavía tiene una cuchilla!", "ira")
	C.sfx("whoosh", -2.0)
	cob.set_pose("pinned")
	player.global_position.x = grab_x
	player.cine_pose = "grab"
	C.sfx("counter", 0.0)
	C.shake(6.0, 0.2)
	await C.wait(0.45)
	cob.rig.umbrella_broken = true
	var pieces := UmbrellaPieces.new()
	pieces.position = Vector2(grab_x + player.facing * 40.0, -120)
	pieces.dir = player.facing
	world.add_child(pieces)
	C.sfx("umbrella_block", 0.0)
	C.sfx("crash", -4.0)
	C.shake(10.0, 0.3)
	FX.sparks(world, pieces.position)
	await C.wait(0.5)
	cob.set_pose("sit_pain")
	player.cine_pose = ""
	await C.wait(0.4)
	await C.line("COBBLEPOT_MUELLE", "¡Mi paraguas! ¡¿Tienes idea de lo que cuesta un paraguas de Milán, salvaje?!", "ira")
	player.cine_pose = "grab"
	cob.set_pose("pinned")
	cob.rig.root_offset = Vector2(0, -20)
	C.shake(6.0, 0.25)
	C.sfx("hit_light", -2.0)
	await C.line("BATMAN_TRAJE", "Nombres. ¿Quién te vende las armas del depósito de pruebas?", "ira")
	C.sfx("siren", -6.0)
	police.visible = true
	await C.line("COBBLEPOT_MUELLE", "Escucha eso, murciélago. Ahí llega la caballería. Mis amigos. Tú, en cambio, no tienes ni un solo amigo en esta ciudad.", "arrogante")
	await C.line("ALFRED", "Seis coches patrulla, señor. Ninguno ha encendido la sirena hasta cruzar la verja del puerto.", "preocupado")
	# Batman lo deja atado con bridas y desaparece en lo alto de la grúa
	player.cine_pose = ""
	cob.rig.root_offset = Vector2.ZERO
	cob.set_pose("sit")
	C.sfx("grapple", -2.0)
	await C.fade_out(0.35)
	# a la viga baja más cercana, siempre por delante de los coches que llegan
	var perch: Vector2 = BEAMS[0] if absf(bx - BEAMS[0].x) < absf(bx - BEAMS[1].x) else BEAMS[1]
	player.velocity = Vector2.ZERO
	player.cine_hold = true   # la viga no es suelo: que no caiga durante la escena
	player.global_position = perch
	player.facing = 1 if bx - 380.0 > perch.x else -1   # mirando hacia donde se quedará Gordon
	player.cine_pose = "kneel"
	await C.camera_cut(Vector2(bx - 500.0, -240), 0.9)
	await C.fade_in(0.5)
	# llegan los agentes y, el último, Jim Gordon
	var sarge := actor("gcpd", Vector2(-200, 0), 1)
	var cop := actor("gcpd", Vector2(-320, 0), 1)
	var gordon := actor("gordon", Vector2(-480, 0), 1)
	sarge.walk_to(bx - 170.0, 170.0)
	cop.walk_to(bx - 280.0, 170.0)
	gordon.walk_to(bx - 470.0, 160.0)
	await C.camera_to(Vector2(bx - 300.0, -230), 1.0, 2.6)
	await C.wait(0.6)
	sarge.teleport(bx - 170.0)
	cop.teleport(bx - 280.0)
	gordon.teleport(bx - 470.0)
	await C.line("SARGENTO", "Vaya nochecita, señor Cobblepot. ¿Quién le ha dejado atado como un pavo de Navidad?", "neutral")
	await C.line("COBBLEPOT_MUELLE", "¡Un lunático vestido de murciélago! ¡Quiero que lo encontréis! ¡Y quiero mi paraguas!", "ira")
	gordon.walk_to(bx - 330.0, 130.0)
	await C.line("GORDON", "Sargento, hay cuarenta cajas de fusiles con etiquetas de nuestro propio depósito de pruebas. Esto es una detención.", "serio")
	gordon.teleport(bx - 330.0)
	await C.line("SARGENTO", "Esto es un malentendido, Gordon. El señor Cobblepot es un empresario respetable al que han asaltado en su propio muelle.", "neutral")
	cop.walk_to(bx - 70.0, 140.0)
	await C.wait(0.9)
	cop.teleport(bx - 70.0)
	cop.set_pose("tend")
	C.sfx("keys", -4.0)
	await C.wait(0.6)
	cob.set_pose("upright")
	cop.set_pose("idle")
	await C.line("GORDON", "¡¿Le estáis quitando las bridas?! ¡Tiene las armas delante de las narices! ¡Firmaré el atestado yo mismo!", "ira")
	await C.line("SARGENTO", "Tú no vas a firmar nada, teniente. Vuelve a la comisaría o mañana estarás dirigiendo el tráfico bajo la lluvia.", "serio")
	# Cobblepot pasa junto a Gordon de camino a los coches
	cob.face(-1)
	cob.walk_to(bx - 380.0, 90.0)
	await C.camera_to(Vector2(bx - 360.0, -200), 1.35, 1.8)
	cob.teleport(bx - 380.0)
	cob.face(-1)
	gordon.face(1)
	await C.line("COBBLEPOT_MUELLE", "Un consejo, teniente: en Gotham, los hombres honrados mueren jóvenes. Y sin pensión.", "arrogante")
	await C.line("GORDON", "…", "serio")
	cob.walk_to(-500.0, 110.0)
	sarge.face(-1)
	sarge.walk_to(-400.0, 130.0)
	cop.face(-1)
	cop.walk_to(-300.0, 130.0)
	await C.wait(1.4)
	# Gordon se queda solo bajo la lluvia y mira hacia arriba
	gordon.face(1)
	gordon.set_pose("upright")
	await C.camera_to((gordon.global_position + perch) * 0.5 + Vector2(0, -60), 0.85, 2.4)
	await C.line("GORDON", "Sé que sigues ahí arriba. Te he visto en la grúa cuando llegaban los coches.", "preocupado")
	await C.line("GORDON", "Azotea de la comisaría central. Mañana, a medianoche. Si de verdad quieres limpiar esta ciudad, vas a necesitar a alguien dentro.", "serio")
	C.sfx("thunder", -6.0)
	flash_sky(1.0)
	player.visible = false
	await C.wait(0.9)
	await C.line("GORDON", "…Y hablas muy poco. Eso me gusta.", "neutral")
	C.hide_dialogue()
	await C.fade_out(1.6)
	CampaignManager.cover()
	await C.end()
	finish_part()


# =================================================================== muerte

func _on_player_died() -> void:
	if _failing or stage != 1:
		return
	_failing = true
	busy = true
	DialogueManager.clear()
	DialogueManager.say("COBBLEPOT", "¡JA! ¡¿Eso es todo?! ¡Tiradlo a la bahía con las demás basuras!")
	await get_tree().create_timer(1.6).timeout
	await hud.fade_to_black(0.6)
	director.clear()
	GameState.heal_full()
	GameState.break_combo()
	_clear_escorts()
	crane_load.reset()
	catwalk_damage.broken_at = -1.0
	catwalk_damage.queue_redraw()
	generator.reset()
	searchlight.set_on(false)
	_place_boss_for_checkpoint()
	player.revive_at(START)
	camera.snap_to_target()
	hud.boss_set(float(_cp_hp) / float(CobblepotBoss.MAX_BOSS_HP), PHASE_LABELS[_cp_phase])
	hud.fade_from_black(0.8)
	hud.toast_msg("PUNTO DE CONTROL")
	await get_tree().create_timer(1.0).timeout
	boss.engage()
	if boss.mode == "perch":
		_on_boss_retreated()
	_failing = false
	busy = false


# =================================================================== entorno interactivo

## Generador del muelle: cuadro eléctrico con un cable que sube por un poste
## hasta el charco metálico de la pasarela. Un Batarang lo cortocircuita; se
## recarga en unos segundos.
class Generator:
	extends Node2D
	signal shorted
	const RECHARGE := 9.0
	var charge: float = RECHARGE
	var _t: float = 0.0

	func _ready() -> void:
		add_to_group("disc_targets")
		z_index = 0

	## Resaltado de la Visión Detective: contorno ámbar y rótulo.
	func _tag(r: Rect2, ready_: bool) -> void:
		if not GameState.detective_mode:
			return
		var col := Color(1.0, 0.62, 0.15, 0.9) if ready_ else Color(0.56, 0.7, 0.77, 0.5)
		draw_rect(r, Color(col.r, col.g, col.b, 0.1))
		draw_rect(r, col, false, 2.0)

	func reset() -> void:
		charge = RECHARGE

	func is_hittable() -> bool:
		return charge >= RECHARGE

	func aim_point() -> Vector2:
		return global_position + Vector2(0, -95)

	func hit_by_disc(a: Vector2, b: Vector2) -> bool:
		if not is_hittable():
			return false
		var c: Vector2 = aim_point()
		if Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c) > 60.0:
			return false
		charge = 0.0
		FX.sparks(get_parent(), c)
		shorted.emit()
		return true

	func _process(delta: float) -> void:
		_t += delta
		charge = minf(RECHARGE, charge + delta)
		queue_redraw()

	func _draw() -> void:
		var ready: bool = charge >= RECHARGE
		# cuadro eléctrico
		draw_rect(Rect2(-46, -150, 92, 150), Color("#20252c"))
		draw_rect(Rect2(-46, -150, 92, 150), Color("#3a414b"), false, 2.0)
		draw_rect(Rect2(-34, -136, 68, 40), Color("#14181d"))
		for i in 3:
			draw_line(Vector2(-26 + i * 18, -130), Vector2(-26 + i * 18, -104), Color("#5a626d"), 3.0)
		# señal amarilla de alta tensión
		draw_colored_polygon(PackedVector2Array([Vector2(0, -80), Vector2(16, -52), Vector2(-16, -52)]), Color(0.95, 0.78, 0.2, 0.85))
		draw_line(Vector2(2, -76), Vector2(-3, -62), Color("#14181d"), 2.0)
		draw_line(Vector2(-3, -62), Vector2(3, -60), Color("#14181d"), 2.0)
		var blink: bool = int(_t * 2.0) % 2 == 0
		draw_circle(Vector2(30, -140), 4.0, Color(0.3, 1.0, 0.4, 0.9) if ready and blink else Color(0.86, 0.15, 0.15, 0.6))
		# barra de recarga
		draw_rect(Rect2(-34, -20, 68, 6), Color(0.1, 0.12, 0.14))
		draw_rect(Rect2(-34, -20, 68 * charge / RECHARGE, 6), Color(0.4, 0.7, 1.0) if not ready else Color(0.3, 1.0, 0.4))
		# cable al poste y a la pasarela
		var cable := Color("#101317")
		var px: float = 150.0
		draw_line(Vector2(46, -40), Vector2(px, -40), cable, 4.0)
		draw_line(Vector2(px, 0), Vector2(px, -440), Color("#262b33"), 8.0)
		draw_line(Vector2(px + 6, -40), Vector2(px + 6, -432), cable, 3.0)
		# charco metálico sobre la pasarela (coordenadas del nivel)
		var p0: Vector2 = to_local(Vector2(2280, -430))
		var p1: Vector2 = to_local(Vector2(2490, -430))
		var shimmer: float = 0.18 + 0.08 * sin(_t * 2.3)
		draw_rect(Rect2(p0 + Vector2(0, -3), Vector2(p1.x - p0.x, 4)), Color(0.55, 0.68, 0.8, shimmer))
		if charge < 1.2:
			# arcos eléctricos recién disparados
			var k: float = 1.0 - charge / 1.2
			var rr := RandomNumberGenerator.new()
			rr.seed = int(_t * 30.0)
			var x: float = p0.x
			while x < p1.x:
				var y0: float = p0.y - rr.randf_range(4.0, 46.0) * k
				draw_line(Vector2(x, p0.y), Vector2(x + rr.randf_range(8, 26), y0), Color(0.6, 0.85, 1.0, k), 2.0, true)
				x += 18.0
		_tag(Rect2(-52, -156, 104, 162), ready)
		if GameState.detective_mode:
			draw_rect(Rect2(p0 + Vector2(0, -10), Vector2(p1.x - p0.x, 12)), Color(1.0, 0.62, 0.15, 0.5), false, 1.5)


## Carga suspendida de la grúa (palé de cajas de fusiles en una red). Un
## Batarang al cable la suelta; el nivel anima la caída.
class CraneLoad:
	extends Node2D
	signal cut
	var is_cut: bool = false
	var landed: bool = false
	var _home: Vector2
	var _t: float = 0.0

	func _ready() -> void:
		add_to_group("disc_targets")
		_home = position
		z_index = 1

	## Resaltado de la Visión Detective: contorno ámbar y rótulo.
	func _tag(r: Rect2, ready_: bool) -> void:
		if not GameState.detective_mode:
			return
		var col := Color(1.0, 0.62, 0.15, 0.9) if ready_ else Color(0.56, 0.7, 0.77, 0.5)
		draw_rect(r, Color(col.r, col.g, col.b, 0.1))
		draw_rect(r, col, false, 2.0)

	func reset() -> void:
		position = _home
		is_cut = false
		landed = false

	func is_hittable() -> bool:
		return not is_cut

	func aim_point() -> Vector2:
		return global_position + Vector2(0, -60)

	func hit_by_disc(a: Vector2, b: Vector2) -> bool:
		if is_cut:
			return false
		# cable y eslingas: tramo vertical por encima de la carga
		var c0: Vector2 = global_position + Vector2(0, -110)
		var c1: Vector2 = global_position + Vector2(0, -10)
		var cut_pt: Vector2 = Geometry2D.get_closest_points_between_segments(a, b, c0, c1)[0]
		if Geometry2D.get_closest_point_to_segment(cut_pt, c0, c1).distance_to(cut_pt) > 40.0:
			return false
		is_cut = true
		FX.sparks(get_parent(), cut_pt)
		cut.emit()
		return true

	func _process(delta: float) -> void:
		_t += delta
		if not is_cut:
			rotation = sin(_t * 0.9) * 0.015
		else:
			rotation = 0.0
		queue_redraw()

	func _draw() -> void:
		var h: float = 150.0
		if not is_cut:
			# eslingas desde el travesaño de la grúa hasta el palé
			draw_line(Vector2(-70, 0), Vector2(-100, 10), Color("#2a2e35"), 3.0)
			draw_line(Vector2(70, 0), Vector2(100, 10), Color("#2a2e35"), 3.0)
		# palé con cajas
		for i in 3:
			draw_rect(Rect2(-100 + i * 68, 8, 64, h - 30), Color("#3a2f22").darkened(0.1 * i))
			draw_rect(Rect2(-100 + i * 68, 8, 64, h - 30), Color("#1c1610"), false, 2.0)
			draw_line(Vector2(-100 + i * 68, 8), Vector2(-36 + i * 68, h - 22), Color("#1c1610"), 2.0)
		draw_rect(Rect2(-106, h - 22, 212, 14), Color("#2b2419"))
		# red de carga
		for k in 6:
			var x: float = -100.0 + k * 40.0
			draw_line(Vector2(x, 0), Vector2(x + 20, h - 22), Color(0.1, 0.1, 0.1, 0.6), 1.5)
		draw_string(UIKit.mono_font(), Vector2(-70, 60), "PROPIEDAD GCPD", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.85, 0.8, 0.6, 0.4))
		if not landed:
			_tag(Rect2(-110, -116, 220, h + 112), not is_cut)


## Foco de la pasarela: barre el muelle y sigue a Batman cuando lo ilumina.
class Searchlight:
	extends Node2D
	var on: bool = false
	var angle: float = deg_to_rad(155.0)
	var half: float = deg_to_rad(7.5)
	var reach: float = 1900.0
	var _t: float = 0.0
	var _k: float = 0.0
	var _tracking: float = 0.0

	func _ready() -> void:
		z_index = 3

	func set_on(v: bool) -> void:
		if v and not on:
			AudioManager.play("spotlight", global_position, -2.0)
		on = v

	## ¿El cono cubre ese punto?
	func covers(p: Vector2) -> bool:
		if _k < 0.6:
			return false
		var d: Vector2 = p - global_position
		return d.length() < reach and absf(angle_difference(d.angle(), angle)) < half

	func track(p: Vector2, lit: bool, delta: float) -> void:
		if lit:
			_tracking = 1.2
		if _tracking > 0.0:
			var want: float = (p - global_position).angle()
			angle = lerp_angle(angle, want, clampf(delta * 3.5, 0.0, 1.0))

	func _process(delta: float) -> void:
		_t += delta
		_k = move_toward(_k, 1.0 if on else 0.0, delta * 2.0)
		_tracking = maxf(0.0, _tracking - delta)
		if _tracking <= 0.0:
			var sweep: float = deg_to_rad(lerpf(139.0, 166.0, 0.5 + 0.5 * sin(_t * 0.45)))
			angle = lerp_angle(angle, sweep, clampf(delta * 1.5, 0.0, 1.0))
		queue_redraw()

	func _draw() -> void:
		# carcasa
		draw_rect(Rect2(-20, -10, 40, 50), Color("#262b33"))
		draw_set_transform(Vector2.ZERO, angle, Vector2.ONE)
		draw_rect(Rect2(-14, -18, 46, 36), Color("#30363f"))
		draw_circle(Vector2(32, 0), 15.0, Color(1.0, 0.97, 0.85, 0.3 + 0.7 * _k))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if _k <= 0.01:
			return
		var a0: Vector2 = Vector2.from_angle(angle - half) * reach
		var a1: Vector2 = Vector2.from_angle(angle + half) * reach
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO, a0, a1]), Color(0.95, 0.97, 1.0, 0.07 * _k))
		var b0: Vector2 = Vector2.from_angle(angle - half * 0.45) * reach
		var b1: Vector2 = Vector2.from_angle(angle + half * 0.45) * reach
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO, b0, b1]), Color(0.95, 0.97, 1.0, 0.07 * _k))


## Patas y escalerillas de la pasarela elevada.
class CatwalkLegs:
	extends Node2D

	func _ready() -> void:
		z_index = -1

	func _draw() -> void:
		var steel := Color("#1f242b")
		for x in [2262.0, 2550.0, 2838.0]:
			draw_line(Vector2(x, 0), Vector2(x, -424), steel, 10.0)
		for x in [2262.0, 2550.0]:
			draw_line(Vector2(x, -40), Vector2(x + 288, -400), Color("#191d23"), 4.0)
		# escalerilla
		for x in [2232.0, 2252.0]:
			draw_line(Vector2(x, 0), Vector2(x, -430), Color("#2a2f37"), 3.0)
		var y: float = -24.0
		while y > -430.0:
			draw_line(Vector2(2232, y), Vector2(2252, y), Color("#2a2f37"), 2.0)
			y -= 32.0


## Tramo de la pasarela reventado por la carga de la grúa.
class CatwalkDamage:
	extends Node2D
	var broken_at: float = -1.0

	func _ready() -> void:
		z_index = 2

	func _draw() -> void:
		if broken_at < 0.0:
			return
		# barandillas dobladas hacia abajo y tablones colgando del boquete
		var y: float = -430.0
		var steel := Color("#2b3038")
		for sd in [-1.0, 1.0]:
			var e := Vector2(broken_at + sd * 96.0, y)
			draw_line(e, e + Vector2(-sd * 26.0, 44.0), steel, 4.0)
			draw_line(e + Vector2(0, -46), e + Vector2(-sd * 40.0, -6.0), steel, 3.0)
			draw_line(e + Vector2(0, -22), e + Vector2(-sd * 30.0, 18.0), Color("#22262d"), 2.0)
		draw_line(Vector2(broken_at - 40, y + 4), Vector2(broken_at - 20, y + 70), Color("#3a2f22"), 5.0)
		draw_line(Vector2(broken_at + 30, y + 2), Vector2(broken_at + 52, y + 58), Color("#3a2f22"), 4.0)


## Vigas de la grúa (nivel superior): una sobre el muelle y otra sobre la
## pasarela, colgadas del brazo por cables.
class CraneBeams:
	extends Node2D

	func _ready() -> void:
		z_index = -1

	func _draw() -> void:
		var steel := Color("#22272e")
		for b in [[1470.0, 2130.0, -700.0], [2330.0, 2800.0, -930.0]]:
			var x0: float = b[0]
			var x1: float = b[1]
			var y: float = b[2]
			draw_rect(Rect2(x0, y - 4, x1 - x0, 18), steel)
			var x: float = x0
			while x < x1:
				draw_line(Vector2(x, y - 4), Vector2(x + 30, y + 14), Color("#171b21"), 2.0)
				x += 40.0
			for cx in [x0 + 40.0, x1 - 40.0]:
				draw_line(Vector2(cx, y - 4), Vector2(cx, -1300), Color("#2a2e35"), 2.0)


## Paraguas trucado partido en dos en el remate final: las dos mitades caen.
class UmbrellaPieces:
	extends Node2D
	var dir: int = 1
	var _t: float = 0.0

	func _ready() -> void:
		z_index = 4

	func _process(delta: float) -> void:
		_t += delta
		if _t > 4.0:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var fall: float = minf(_t, 0.55)
		var g: float = 0.5 * 2050.0 * fall * fall
		var land: bool = _t >= 0.55
		# mitad del mango (con la empuñadura de marfil)
		var p1 := Vector2(-dir * (30.0 + fall * 160.0), minf(-0.0 + g - 200.0 * fall, 110.0))
		var r1: float = -dir * (0.4 + (fall * 7.0 if not land else 3.85))
		draw_set_transform(p1, r1, Vector2.ONE)
		draw_line(Vector2(-40, 0), Vector2(40, 0), Color("#0c0c10"), 4.0, true)
		draw_arc(Vector2(-44, 6), 7.0, PI * 0.5, PI * 1.6, 10, Color("#e2d6bc"), 3.5, true)
		draw_line(Vector2(36, -3), Vector2(42, 3), Color("#8a96a0"), 2.0, true)
		# mitad de la punta (tela plegada, cañón y cuchilla)
		var p2 := Vector2(dir * (40.0 + fall * 220.0), minf(g - 260.0 * fall, 112.0))
		var r2: float = dir * (0.6 + (fall * 9.0 if not land else 4.95))
		draw_set_transform(p2, r2, Vector2.ONE)
		draw_colored_polygon(PackedVector2Array([Vector2(-40, -5), Vector2(30, -2), Vector2(46, 0), Vector2(30, 2), Vector2(-40, 5)]), Color("#141418"))
		draw_line(Vector2(30, 0), Vector2(50, 0), Color("#8a96a0"), 3.0, true)
		draw_line(Vector2(-44, -6), Vector2(-36, 6), Color("#8a96a0"), 2.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Coches patrulla del GCPD en la verja: luces rojas y azules alternas.
class PoliceLights:
	extends Node2D
	var _t: float = 0.0
	var _r: PointLight2D
	var _b: PointLight2D

	func _ready() -> void:
		z_index = -1
		_r = PointLight2D.new()
		_r.texture = FX.radial_texture()
		_r.texture_scale = 5.0
		_r.color = Color(1.0, 0.15, 0.12)
		_r.position = Vector2(-60, -150)
		add_child(_r)
		_b = PointLight2D.new()
		_b.texture = FX.radial_texture()
		_b.texture_scale = 5.0
		_b.color = Color(0.2, 0.4, 1.0)
		_b.position = Vector2(80, -150)
		add_child(_b)

	func _process(delta: float) -> void:
		_t += delta
		var on: bool = int(_t * 4.0) % 2 == 0
		_r.energy = 1.6 if on else 0.15
		_b.energy = 0.15 if on else 1.6
		queue_redraw()

	func _draw() -> void:
		for cx in [-220.0, 60.0]:
			draw_rect(Rect2(cx - 120, -96, 240, 70), Color("#101318"))
			draw_rect(Rect2(cx - 70, -140, 140, 48), Color("#0c0f14"))
			draw_rect(Rect2(cx - 112, -70, 224, 14), Color("#d8dce2").darkened(0.6))
			draw_circle(Vector2(cx - 74, -24), 22.0, Color("#060709"))
			draw_circle(Vector2(cx + 74, -24), 22.0, Color("#060709"))
			var on: bool = int(_t * 4.0) % 2 == 0
			draw_rect(Rect2(cx - 40, -150, 36, 10), Color(1.0, 0.15, 0.12, 0.95 if on else 0.25))
			draw_rect(Rect2(cx + 4, -150, 36, 10), Color(0.2, 0.4, 1.0, 0.25 if on else 0.95))
			draw_string(UIKit.mono_font(), Vector2(cx - 50, -42), "GCPD", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.75, 0.8, 0.9, 0.5))


## Pasarela del barco de Cobblepot con el casco al fondo.
class Gangway:
	extends Node2D

	func _ready() -> void:
		z_index = -3

	func _draw() -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(0, -60), Vector2(900, -60), Vector2(900, -520), Vector2(120, -520)]), Color("#0d1117"))
		for k in 8:
			draw_circle(Vector2(200 + k * 80, -430), 9.0, Color(0.85, 0.62, 0.32, 0.2 if k % 3 else 0.05))
		draw_line(Vector2(-180, 0), Vector2(160, -300), Color("#2a2e35"), 10.0)
		draw_line(Vector2(-180, -60), Vector2(160, -360), Color("#3a3f47"), 3.0)
		for k in 6:
			var p: Vector2 = Vector2(-180, 0).lerp(Vector2(160, -300), float(k) / 5.0)
			draw_line(p, p + Vector2(0, -60), Color("#3a3f47"), 2.0)
		draw_string(UIKit.title_font(), Vector2(260, -300), "COBBLEPOT · GOTHAM", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(0.79, 0.63, 0.29, 0.35))
