extends ChapterLevel
## CAPÍTULO 4 · ACTO 4B — ENFRENTAMIENTO CON OSWALD COBBLEPOT (03:05 HRS).
## En el muelle, junto al Almacén 14, Oswald Cobblepot supervisa la carga de
## las cajas de fusiles en su barco. Combate de jefe en tres fases contra El
## Pingüino (esmoquin, abrigo con cuello de piel, boquilla de marfil y paraguas
## trucado) y sus escoltas, que llegan por oleadas cuando estalla su cólera.
## Los contenedores cortan la línea de tiro del paraguas.
## Después, en una cinemática bajo la lluvia, agentes corruptos del GCPD lo
## dejan libre sin cargos delante del teniente Jim Gordon, que mira hacia la
## grúa donde se esconde Batman.

const Docks = preload("res://scenes/chapters/chapter4_docks.gd")
const GOLD := Color("#C9A24B")
const RED := Color("#DC2626")

const ARENA_L := 560.0
const ARENA_R := 3340.0
const BOSS_X := 2080.0
const LEVEL_R := 3900.0
const PERCH := Vector2(1900, -760)
const START := Vector2(1000, 0)

var boss: CobblepotBoss
var escorts: Array = []
var arena_walls: Array = []
var boss_bar: BossBar
var police: PoliceLights
var stage: int = 0   # 0 intro · 1 combate · 2 cierre
var _failing: bool = false
var _hint_shield: bool = false
var _wave_tag: int = 0
var _shield_bonus: bool = false
## Punto de control del combate: fase de cólera alcanzada y vida del jefe al
## alcanzarla. Al morir se reintenta desde ahí, no desde el 100 %.
var _cp_phase: int = 1
var _cp_hp: int = CobblepotBoss.MAX_BOSS_HP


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
	player.armor_mul = 0.6
	_build_boss()
	fog(Rect2(-1800, -420, LEVEL_R + 3600.0, 470), 6, 0.3, Color(0.45, 0.52, 0.6, 0.32), 4.0)
	add_rain(1200, Color(0.68, 0.76, 0.86, 0.3), 16, 1.0)
	add_rain(600, Color(0.5, 0.58, 0.7, 0.15), -6, 0.6)
	add_splash()
	lightning = true
	build_ui()
	boss_bar = BossBar.new()
	add_ui(boss_bar)
	boss_bar.visible = false
	GameState.usable_gadgets = ["disco", "humo"]
	GameState.gadget_index = 0
	GameState.smoke_charges = maxi(GameState.smoke_charges, 3)
	player.died.connect(_on_player_died)
	AudioManager.set_music_state("tension")
	AudioManager.set_rain(true, -8.0)
	_play_intro()


# =================================================================== escenario

func _build_dock() -> void:
	WorldPieces.building(world, -400, 820, -560, "warehouse", true, 441)
	var sign = Docks.WarehouseSign.new()
	sign.position = Vector2(-20, -470)
	world.add_child(sign)
	# muelle despejado para el duelo; contenedores en los extremos y pasarelas
	# de carga elevadas: a ellas suben los tiradores y Batman con la Batgarra
	for c in [[720.0, 2], [3180.0, 1]]:
		for i in int(c[1]):
			WorldPieces.block(world, float(c[0]), -250.0 * i, Vector2(300, 250), "container")
		WorldPieces.hook(world, float(c[0]), -250.0 * int(c[1]))
	for cw in [1500.0, 2400.0]:
		WorldPieces.platform(world, cw, -330, 420, "catwalk")
		WorldPieces.hook(world, cw + 210.0, -330)
	var cr = Docks.Crane.new()
	cr.position = Vector2(1900, 0)
	cr.hook_y = -760.0
	world.add_child(cr)
	WorldPieces.gargoyle(world, 1900, -760, 1, "beam")
	for x in [1100.0, 2240.0, 2920.0]:
		var l := WorldPieces.lamp(world, x, 0, 540.0, false, 580.0)
		l.color = Color(0.86, 0.92, 1.0)
		l.light.color = l.color
		l.energy = 1.4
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
	world.add_child(boss)
	boss.setup_refs(player, director)
	boss.phase_changed.connect(_on_boss_phase)
	boss.health_changed.connect(_on_boss_hp)
	boss.defeated.connect(_on_boss_defeated)
	boss.shield_broken.connect(_on_shield_broken)
	_spawn_wave(1)
	for e in escorts:
		(e as Thug).set_physics_process(false)


func _escort(id: String, x: float, y: float, kind_: Thug.Kind, weapon_: String, face: int = -1) -> Thug:
	var e := Thug.new()
	e.enemy_id = id
	e.kind = kind_
	e.weapon = weapon_
	e.display_name = "Escolta de Cobblepot"
	e.patrol_min = 0.0
	e.patrol_max = 0.0
	e.post = true
	e.post_facing = face
	e.position = Vector2(x, y)
	world.add_child(e)
	e.setup_refs(player, director)
	escorts.append(e)
	return e


func _spawn_wave(n: int) -> Array:
	_wave_tag += 1
	var tag: String = "w%d_%d" % [n, _wave_tag]
	var out: Array = []
	match n:
		1:
			out = [
				_escort("ch4b_%s_a" % tag, 1600.0, 0.0, Thug.Kind.THUG, "pipe"),
				_escort("ch4b_%s_b" % tag, 2380.0, 0.0, Thug.Kind.THUG, "knife"),
				_escort("ch4b_%s_c" % tag, 2900.0, 0.0, Thug.Kind.ARMED, ""),
			]
		2:
			out = [
				_escort("ch4b_%s_a" % tag, 2950.0, 0.0, Thug.Kind.BRUTE, ""),
				_escort("ch4b_%s_b" % tag, 2800.0, 0.0, Thug.Kind.THUG, "bat"),
				_escort("ch4b_%s_c" % tag, 950.0, 0.0, Thug.Kind.THUG, "knife", 1),
			]
		3:
			out = [
				_escort("ch4b_%s_a" % tag, 1710.0, -330.0, Thug.Kind.ARMED, "", 1),
				_escort("ch4b_%s_b" % tag, 2610.0, -330.0, Thug.Kind.ARMED, ""),
				_escort("ch4b_%s_c" % tag, 2950.0, 0.0, Thug.Kind.THUG, "pipe"),
			]
	return out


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
	await C.line("COBBLEPOT_MUELLE", "¡¿Y vosotros a qué esperáis?! ¡Matadlo! ¡Y al que me manche el abrigo lo tiro a la bahía!", "ira")
	C.hide_dialogue()
	await C.end()
	busy = false
	_start_fight()


func _start_fight() -> void:
	stage = 1
	for w in arena_walls:
		(w as SolidBlock).set_enabled(true)
	AudioManager.set_music_state("combat")
	boss.engage()
	for e in escorts:
		var th: Thug = e
		th.set_physics_process(true)
		th.go_combat(true)
	boss_bar.visible = true
	boss_bar.set_frac(float(boss.boss_hp) / float(CobblepotBoss.MAX_BOSS_HP), boss.phase)
	MissionManager.set_objective("Enfrentamiento con Oswald Cobblepot", "Derrota a El Pingüino y a sus escoltas", "Opcional: rompe el escudo del paraguas con un Batarang")
	hud.hint("Rombo rojo: ESQUIVA con %s · barras de acero: CONTRAATACA con %s · paraguas abierto: Batarang (%s) o golpéalo por la espalda" % [
		InputSetup.label_for("dodge"), InputSetup.label_for("counter"), InputSetup.label_for("gadget_use")])


func _on_boss_hp(frac: float) -> void:
	if boss_bar != null:
		boss_bar.set_frac(frac, boss.phase)
	MissionManager.update_detail("Derrota a El Pingüino y a sus escoltas · Cobblepot %d %%" % int(round(frac * 100.0)))
	if not _hint_shield and frac < 0.85 and frac > 0.0:
		_hint_shield = true
		DialogueManager.say("ALFRED", "Ese paraguas para los golpes como una plancha de acero. Un Batarang a la tela, señor, y se cerrará de golpe.")


func _on_shield_broken() -> void:
	if _shield_bonus:
		return
	_shield_bonus = true
	GameState.add_intelligence(1)
	hud.toast_msg("OPCIONAL COMPLETADO · ESCUDO ROTO CON EL BATARANG · INT +1")


func _on_boss_phase(p: int) -> void:
	if stage != 1:
		return
	GameState.hitstop(0.12, 0.08)
	GameState.shake(8.0, 0.4)
	if p > _cp_phase:
		_cp_phase = p
		_cp_hp = boss.boss_hp
		hud.toast_msg("PUNTO DE CONTROL · FASE %d DE 3" % p)
	var wave: Array = _spawn_wave(p)
	for e in wave:
		(e as Thug).go_combat(true)
	if p == 2:
		DialogueManager.say("COBBLEPOT", "¡¡VOSOTROS, LOS DEL BARCO!! ¡BAJAD AHORA MISMO O NO VOLVÉIS A COBRAR EN VUESTRA VIDA!")
	else:
		DialogueManager.say("COBBLEPOT", "¡¡SUBID A LAS PASARELAS!! ¡DISPARADLE DESDE ARRIBA, ANIMALES!")
		hud.hint("Tiradores en las pasarelas: la Batgarra (%s) te sube con ellos · la bomba de humo te esconde de los disparos" % InputSetup.label_for("grapple"))


func _on_boss_defeated() -> void:
	if stage != 1:
		return
	stage = 2
	MissionManager.complete_current()
	GameState.set_time_base(0.3)
	GameState.shake(12.0, 0.5)
	AudioManager.play("hit_heavy", boss.global_position, 0.0)
	await get_tree().create_timer(0.25, true, false, true).timeout
	GameState.set_time_base(1.0)
	boss_bar.visible = false
	AudioManager.set_music_state("tension")
	# los escoltas que quedan en pie huyen hacia el barco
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
	hud.toast_msg("OSWALD COBBLEPOT DERROTADO")
	GameState.add_fear(10.0)
	await get_tree().create_timer(1.2).timeout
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
	var cob := actor("cobblepot", Vector2(bx, 0), -1)
	cob.set_pose("sit_pain")
	boss.visible = false
	player.facing = 1 if bx > player.global_position.x else -1
	var grab_x: float = bx - player.facing * 64.0
	player.cine_pose = "walk"
	var t := create_tween()
	t.tween_property(player, "global_position:x", grab_x, clampf(absf(grab_x - player.global_position.x) / 260.0, 0.3, 1.6))
	await C.camera_to(Vector2(bx - player.facing * 30.0, -190), 1.45, 1.0)
	if t.is_running():
		await t.finished
	cob.face(-player.facing)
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
	player.global_position = PERCH
	player.facing = 1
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
	await C.camera_to((gordon.global_position + PERCH) * 0.5 + Vector2(0, -60), 0.85, 2.4)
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
	for e in escorts:
		if is_instance_valid(e):
			(e as Node).queue_free()
	escorts.clear()
	boss.reset_boss(Vector2(BOSS_X, 0), _cp_hp, _cp_phase)
	_spawn_wave(_cp_phase)
	player.revive_at(START)
	camera.snap_to_target()
	boss_bar.set_frac(float(_cp_hp) / float(CobblepotBoss.MAX_BOSS_HP), _cp_phase)
	hud.fade_from_black(0.8)
	if _cp_phase > 1:
		hud.toast_msg("REINTENTO DESDE LA FASE %d · COBBLEPOT SIGUE HERIDO" % _cp_phase)
	else:
		hud.toast_msg("REINTENTO · ESQUIVA EL PARAGUAS Y USA LOS CONTENEDORES")
	await get_tree().create_timer(1.0).timeout
	boss.engage()
	for e in escorts:
		(e as Thug).go_combat(true)
	_failing = false
	busy = false


# =================================================================== piezas

## Barra de vida del jefe: nombre, tres fases marcadas y rastro de daño.
class BossBar:
	extends CanvasLayer
	var _c: Control
	var frac: float = 1.0
	var shown: float = 1.0
	var phase: int = 1
	var _t: float = 0.0

	func _ready() -> void:
		layer = 6
		_c = Control.new()
		_c.set_anchors_preset(Control.PRESET_FULL_RECT)
		_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_c.draw.connect(_draw_bar)
		add_child(_c)

	func set_frac(f: float, p: int) -> void:
		frac = clampf(f, 0.0, 1.0)
		phase = p

	func _process(delta: float) -> void:
		_t += delta
		shown = move_toward(shown, frac, delta * 0.35) if shown > frac else frac
		_c.queue_redraw()

	func _draw_bar() -> void:
		var vs: Vector2 = _c.size
		var w: float = 760.0
		var x0: float = (vs.x - w) * 0.5
		var y0: float = vs.y - 118.0
		_c.draw_rect(Rect2(x0 - 14, y0 - 40, w + 28, 70), Color(0.01, 0.015, 0.03, 0.72))
		_c.draw_string(UIKit.title_font(), Vector2(x0, y0 - 12), "OSWALD COBBLEPOT · EL PINGÜINO", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#C9A24B"))
		var ph: String = ["", "COMPOSTURA", "CÓLERA", "FURIA"][clampi(phase, 1, 3)]
		_c.draw_string(UIKit.mono_font(), Vector2(x0, y0 - 12), ph, HORIZONTAL_ALIGNMENT_RIGHT, w, 15, Color("#DC2626") if phase > 1 else Color("#8FB3C4"))
		_c.draw_rect(Rect2(x0, y0, w, 14), Color(0.12, 0.13, 0.16))
		_c.draw_rect(Rect2(x0, y0, w * shown, 14), Color(0.95, 0.85, 0.7, 0.55))
		var col := Color("#DC2626")
		if phase >= 3:
			col = col.lightened(0.15 + 0.15 * sin(_t * 10.0))
		_c.draw_rect(Rect2(x0, y0, w * frac, 14), col)
		for k in [0.33, 0.66]:
			_c.draw_line(Vector2(x0 + w * k, y0 - 3), Vector2(x0 + w * k, y0 + 17), Color("#020305"), 3.0)
		_c.draw_rect(Rect2(x0, y0, w, 14), Color(0.56, 0.7, 0.77, 0.5), false, 1.5)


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
