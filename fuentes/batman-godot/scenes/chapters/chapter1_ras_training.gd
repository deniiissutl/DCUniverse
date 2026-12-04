extends ChapterLevel
## CAPÍTULO 1 · PARTE B — SANTUARIO DE LA LIGA DE LAS SOMBRAS, HIMALAYA.
## Bruce Wayne joven entrena con Henri Ducard / Ra's al Ghul:
##   · Meditación zen: Ducard interroga a Bruce (decisión: miedo o análisis).
##   · Prueba 1: cruzar el patio nevado y derribar a dos discípulos sin ser visto.
##   · Prueba 2: duelo de la Espada de Lázaro (bloquear tres estocadas).
##   · Cierre: transición al Capítulo 2, El regreso a Gotham (2012).

const GOLD := Color("#C9A24B")
const START_X := 260.0
const STEALTH_START := 1000.0
const GATE_X := 2700.0
const DUEL_START := 2960.0
const DUCARD_X := 3500.0

var stage: int = 0   # 0 meditación · 1 sigilo · 2 duelo · 3 cierre
var ducard_actor: StoryActor
var ducard: DucardBoss
var disciples: Array = []
var gate: SolidBlock
var _failing: bool = false
var _choice_fear: bool = false
var _duel_intro_done: bool = false

const LEAGUE_BARKS := {
	"idle": ["El maestro observa.", "La nieve borra las huellas… no los errores.", "Silencio. Escucha la montaña."],
	"suspicious": ["¿Quién anda ahí?", "Esa sombra se ha movido…", "¿Wayne?"],
	"alert": ["¡Te veo, Wayne!", "¡Has fallado!", "¡Ahí está!"],
	"body": ["¡Han caído! ¡Atentos!", "Un hermano en la nieve…"],
	"nervous": ["Está cerca.", "Vigila las sombras."],
	"terrified": ["…"],
	"search": ["Revisad las columnas.", "No puede haber ido lejos."],
	"lost": ["A vuestros puestos.", "Ojos abiertos."],
	"noise": ["¿Qué ha sido eso?", "Algo en la nieve…"],
	"power": ["…"],
	"blast": ["…"],
}


func _ready() -> void:
	area_name = "SANTUARIO DE LA LIGA DE LAS SOMBRAS · HIMALAYA"
	setup_base(-100.0, 4000.0, Color(0.5, 0.55, 0.7))
	_build_sky()
	build_ground(Color("#c9d2de"), Color("#0c0e13"), false)
	_build_sanctuary()
	build_player("training", Vector2(START_X, 0))
	ducard_actor = actor("ducard", Vector2(START_X + 230.0, 0), -1)
	ducard_actor.set_pose("meditate")
	ducard_actor.rig.sword_out = false
	_build_courtyard()
	_build_arena()
	add_snow(260, Color(0.92, 0.95, 1.0, 0.8), 16, 1.0)
	add_snow(160, Color(0.8, 0.86, 0.95, 0.4), -6, 0.6)
	fog(Rect2(-1600, -420, 7200, 470), 6, 0.26, Color(0.75, 0.8, 0.9, 0.3), 4.0)
	build_ui()
	player.died.connect(_on_player_died)
	AudioManager.set_music_state("explore")
	AudioManager.set_rain(false)
	_play_meditation()


# =================================================================== escenario

func _build_sky() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -20
	add_child(layer)
	var sky := HimalayaSky.new()
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(sky)
	for d in [[0.08, Color("#1a2232"), 900.0, 11], [0.22, Color("#121926"), 650.0, 23], [0.42, Color("#0c1119"), 420.0, 37]]:
		var m := MountainLayer.new()
		m.scroll = d[0]
		m.color = d[1]
		m.peak = d[2]
		m.seed_ = d[3]
		m.span_from = left_x - 2000.0
		m.span_to = right_x + 2400.0
		world.add_child(m)
		parallax.append(m)


func _build_sanctuary() -> void:
	var t := Temple.new()
	t.position = Vector2(-100, 0)
	world.add_child(t)
	_torch(80.0)
	_torch(720.0)
	var v := LazarusVapor.new()
	v.position = Vector2(560, 0)
	world.add_child(v)


func _build_courtyard() -> void:
	# patio nevado: antorchas que delatan, columnas y estatuas que dan sombra
	var yard := CourtyardArt.new()
	yard.position = Vector2(STEALTH_START - 60.0, 0)
	world.add_child(yard)
	_torch(1260.0)
	_torch(1980.0)
	_torch(2480.0)
	WorldPieces.block(world, 1560.0, 0, Vector2(90, 150), "crate", true).modulate = Color(0.75, 0.75, 0.82)
	WorldPieces.block(world, 2200.0, 0, Vector2(90, 150), "crate", true).modulate = Color(0.75, 0.75, 0.82)
	var d1 := enemy("discipulo_1", "league", 1700.0, 1420.0, 2060.0, false, 1, "Discípulo de la Liga")
	var d2 := enemy("discipulo_2", "league", 2420.0, 2420.0, 2420.0, true, -1, "Discípulo de la Liga")
	disciples = [d1, d2]
	for d in disciples:
		var th: Thug = d
		th.barks = LEAGUE_BARKS
		th.alerted.connect(_on_spotted)
		th.set_physics_process(false)
		th.visible = false
	gate = WorldPieces.block(world, GATE_X, 0, Vector2(70, 420), "wall", true)
	gate.modulate = Color(0.6, 0.58, 0.55)


func _build_arena() -> void:
	var ar := ArenaArt.new()
	ar.position = Vector2(GATE_X + 60.0, 0)
	world.add_child(ar)
	_torch(DUEL_START + 40.0)
	_torch(3880.0)
	ducard = DucardBoss.new()
	ducard.position = Vector2(DUCARD_X, 0)
	world.add_child(ducard)
	ducard.setup_refs(player, director)
	ducard.visible = false
	ducard.set_physics_process(false)
	ducard.strike_blocked.connect(_on_strike_blocked)
	ducard.duel_won.connect(_on_duel_won)


func _torch(x: float) -> Torch:
	var t := Torch.new()
	t.position = Vector2(x, 0)
	world.add_child(t)
	return t


# =================================================================== guion

func _play_meditation() -> void:
	var C = CinematicManager
	player.facing = 1
	player.cine_pose = "meditate"
	await C.begin(camera, player, {"black": true})
	await C.camera_cut(Vector2(START_X + 115.0, -120), 1.5)
	C.caption("SANTUARIO DE LA LIGA DE LAS SOMBRAS", "Himalaya · Años antes de 2012")
	await C.fade_in(2.6)
	await C.wait(0.6)
	await C.line("DUCARD", "Respira, Bruce. El frío no es tu enemigo. Es un maestro honesto: no miente sobre lo que eres.", "neutral")
	await C.line("DUCARD", "Vuelve a aquel callejón. 22:47. Dos disparos de un revólver del .38. ¿Qué ves?", "neutral")
	await C.line("BRUCE_JOVEN", "Perlas en la alcantarilla. Un reloj parado. Y un hombre corriente que huyó temblando.", "serio")
	await C.line("DUCARD", "Joe Chill no era un monstruo. Era un síntoma. Gotham fabrica cientos como él cada noche.", "neutral")
	var pick: int = await C.choice("DUCARD", "Entonces dime, Bruce: ¿con qué piensas enfrentarte a la corrupción de Gotham?", PackedStringArray([
		"Con miedo. El mismo que sentí aquella noche, devuelto a los que lo provocan.",
		"Con análisis. Chill fue un síntoma: seguiré el dinero hasta la enfermedad.",
	]))
	_choice_fear = pick == 0
	if _choice_fear:
		GameState.add_fear(10.0)
		GameState.flags["ch1_respuesta"] = "miedo"
		await C.line("DUCARD", "Bien. El miedo es una herramienta… pero la que no controlas acaba controlándote a ti.", "sonrisa")
		await C.line("DUCARD", "Para infundir terror, primero debes desaparecer. Conviértete en sombra.", "neutral")
	else:
		GameState.add_intelligence(1)
		GameState.flags["ch1_respuesta"] = "analisis"
		await C.line("DUCARD", "Un detective. Tu padre era médico: diagnosticaba antes de cortar. Lo llevas en la sangre.", "sonrisa")
		await C.line("DUCARD", "Pero un diagnóstico no sirve de nada si el enfermo te ve venir. Aprende a ser invisible.", "neutral")
	await C.line("DUCARD", "Primera prueba. Cruza el patio. Dos de mis discípulos lo vigilan.", "neutral")
	await C.line("DUCARD", "Neutralízalos sin que te vean. Si uno solo da la alarma… volverás a empezar.", "neutral")
	C.hide_dialogue()
	ducard_actor.set_pose("idle")
	await C.camera_to(Vector2(1900, -300), 0.85, 2.4)
	for d in disciples:
		(d as Thug).visible = true
	C.mark(disciples[0], "DISCÍPULO · PATRULLA", Color("#DC2626"), 0)
	C.mark(disciples[1], "DISCÍPULO · GUARDIA FIJA", Color("#DC2626"), 1)
	await C.wait(2.4)
	C.clear_marks()
	await C.camera_to(Vector2(START_X + 160.0, -260), 1.0, 1.6)
	player.cine_pose = ""
	ducard_actor.visible = false
	await C.end()
	_start_stealth()


func _start_stealth() -> void:
	stage = 1
	for d in disciples:
		(d as Thug).visible = true
		(d as Thug).set_physics_process(true)
	MissionManager.set_objective("Prueba 1 · Sigilo en el santuario", "Derriba a los discípulos sin ser visto")
	MissionManager.track_enemies(disciples, "Discípulos neutralizados", _on_stealth_done)
	hud.hint("%s agacharse en las sombras · %s derribo silencioso por la espalda · las antorchas te delatan" % [InputSetup.label_for("crouch_stealth"), InputSetup.label_for("takedown")])


func _on_spotted() -> void:
	if stage != 1 or _failing:
		return
	_failing = true
	busy = true
	AudioManager.play("alert", Vector2.INF, -6.0)
	DialogueManager.say("DUCARD", "Te han visto. Un hombre visto es un hombre muerto. Otra vez.")
	await get_tree().create_timer(1.6).timeout
	await hud.fade_to_black(0.6)
	for d in disciples:
		(d as Thug).revive_full()
	director.clear()
	GameState.heal_full()
	player.revive_at(Vector2(STEALTH_START - 120.0, 0))
	camera.snap_to_target()
	MissionManager.track_enemies(disciples, "Discípulos neutralizados", _on_stealth_done)
	hud.fade_from_black(0.8)
	hud.toast_msg("PRUEBA 1 · REINTENTO")
	_failing = false
	busy = false


func _on_stealth_done() -> void:
	if stage != 1:
		return
	stage = 2
	MissionManager.complete_current()
	DialogueManager.say("DUCARD", "Limpio. Ni un susurro. La puerta del patio de armas está abierta.")
	gate.set_enabled(false)
	var t := create_tween()
	t.tween_property(gate, "modulate:a", 0.0, 1.2)
	MissionManager.set_objective("Prueba 2 · Duelo de la Espada de Lázaro", "Reúnete con Henri Ducard en el patio de armas")


func level_process(_delta: float) -> void:
	if stage == 2 and not _duel_intro_done and not CinematicManager.active and not busy and player.global_position.x > DUEL_START:
		_duel_intro_done = true
		busy = true
		_play_duel_intro()


func _play_duel_intro() -> void:
	var C = CinematicManager
	ducard.visible = true
	ducard.set_physics_process(true)
	await C.begin(camera, player)
	# muro a la espalda: el duelo no tiene salida
	WorldPieces.block(world, GATE_X + 120.0, 0, Vector2(40, 2600), "wall", false).visible = false
	await C.camera_to(Vector2((DUEL_START + DUCARD_X) * 0.5, -190), 1.05, 1.6)
	await C.line("DUCARD", "Las sombras te ocultan. Pero tarde o temprano tendrás que dar la cara.", "neutral")
	await C.line("DUCARD", "Esta hoja ha bebido de los Pozos de Lázaro… y yo también. No esperes clemencia.", "feral")
	C.shake(5.0, 0.3)
	await C.line("DUCARD", "Bloquea mis tres estocadas. Después castígame. Si puedes.", "feral")
	await C.line("BRUCE_JOVEN", "Adelante.", "serio")
	C.hide_dialogue()
	await C.end()
	busy = false
	_begin_duel()


func _begin_duel() -> void:
	stage = 2
	ducard.start_duel()
	AudioManager.set_music_state("combat")
	MissionManager.set_objective("Prueba 2 · Duelo de la Espada de Lázaro", "Bloquea las estocadas de Ducard (0/3)")
	hud.hint("%s contraataca cuando su espada brille · %s golpe contundente mientras esté aturdido · %s esquivar" % [InputSetup.label_for("counter"), InputSetup.label_for("attack_heavy"), InputSetup.label_for("dodge")])


func _on_strike_blocked(count: int) -> void:
	MissionManager.update_detail("Bloquea las estocadas de Ducard (%d/3)" % count)
	if count == 1:
		DialogueManager.say("DUCARD", "Una. No te confíes.")
	elif count == 2:
		DialogueManager.say("DUCARD", "Dos. ¡Más rápido!")


func _on_duel_won() -> void:
	stage = 3
	MissionManager.complete_current()
	AudioManager.set_music_state("explore")
	await get_tree().create_timer(0.6).timeout
	_play_closing()


func _on_player_died() -> void:
	if stage == 1:
		_on_spotted()
		return
	if stage != 2:
		return
	busy = true
	ducard.dueling = false
	DialogueManager.say("DUCARD", "Muerto. Otra vez. Hasta que tu cuerpo aprenda lo que tu mente ya sabe.")
	await get_tree().create_timer(1.6).timeout
	await hud.fade_to_black(0.6)
	director.clear()
	GameState.heal_full()
	GameState.break_combo()
	player.revive_at(Vector2(DUEL_START + 80.0, 0))
	ducard.reset_duel(Vector2(DUCARD_X, 0))
	camera.snap_to_target()
	hud.fade_from_black(0.8)
	hud.toast_msg("DUELO · REINTENTO")
	await get_tree().create_timer(1.0).timeout
	busy = false
	_begin_duel()


func _play_closing() -> void:
	busy = true
	var C = CinematicManager
	await C.begin(camera, player)
	player.facing = 1 if ducard.global_position.x > player.global_position.x else -1
	await C.camera_to(Vector2((player.global_position.x + ducard.global_position.x) * 0.5, -150), 1.3, 1.4)
	await C.line("DUCARD", "Suficiente.", "neutral")
	await C.line("DUCARD", "Has aprendido a bloquear la hoja. Ahora aprende a bloquear tu rabia: es la única estocada que no verás venir.", "neutral")
	if _choice_fear:
		await C.line("DUCARD", "Querías miedo. Úsalo… pero recuerda quién te lo enseñó.", "sonrisa")
	else:
		await C.line("DUCARD", "Querías análisis. Entonces analiza esto: la Liga siempre cobra sus lecciones.", "sonrisa")
	await C.line("BRUCE_JOVEN", "Gotham no necesita un verdugo, Ducard. Necesita a alguien que la entienda.", "serio")
	await C.line("RAS", "Gotham necesita arder. Pero vuelve, si quieres. Veremos cuál de los dos tenía razón.", "feral")
	C.hide_dialogue()
	await C.fade_out(2.0)
	await C.chapter_card("CAPÍTULO 1 · COMPLETADO", "EL ORIGEN DEL TRAUMA Y LA MONTAÑA", "Henri Ducard / Ra's al Ghul te ha enseñado a desaparecer", 3.2)
	await C.chapter_card("GOTHAM · 2012", "CAPÍTULO 2 · EL REGRESO A GOTHAM", "Bruce Wayne, 30 años, vuelve como heredero corporativo calculador", 4.2)
	CampaignManager.cover()
	await C.end()
	finish_part()


# =================================================================== piezas

class Torch:
	extends Node2D
	## Antorcha dorada del santuario: ilumina (y delata) a quien pase cerca.
	var light: PointLight2D
	var _t: float = 0.0

	func _ready() -> void:
		add_to_group("lights")
		z_index = 1
		light = PointLight2D.new()
		light.texture = FX.radial_texture()
		light.texture_scale = 3.0
		light.color = Color(1.0, 0.72, 0.32)
		light.energy = 1.3
		light.position = Vector2(0, -232)
		light.shadow_enabled = true
		add_child(light)
		var fire := CPUParticles2D.new()
		fire.amount = 30
		fire.lifetime = 0.6
		fire.position = Vector2(0, -226)
		fire.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		fire.emission_rect_extents = Vector2(9, 3)
		fire.direction = Vector2(0, -1)
		fire.spread = 14.0
		fire.initial_velocity_min = 50.0
		fire.initial_velocity_max = 110.0
		fire.gravity = Vector2(0, -50)
		fire.scale_amount_min = 5.0
		fire.scale_amount_max = 10.0
		var g := Gradient.new()
		g.set_color(0, Color(1.0, 0.86, 0.45, 0.95))
		g.set_color(1, Color(0.7, 0.2, 0.05, 0.0))
		fire.color_ramp = g
		add_child(fire)

	func light_at(p: Vector2) -> float:
		var d: float = (global_position + Vector2(0, -150)).distance_to(p)
		return clampf(1.0 - d / 280.0, 0.0, 1.0)

	func _process(delta: float) -> void:
		_t += delta
		light.energy = 1.2 + sin(_t * 15.0) * 0.12 + sin(_t * 6.1) * 0.1

	func _draw() -> void:
		var gold := Color("#C9A24B")
		draw_rect(Rect2(-5, -220, 10, 220), Color("#2a2420"))
		draw_colored_polygon(PackedVector2Array([Vector2(-16, -226), Vector2(16, -226), Vector2(9, -206), Vector2(-9, -206)]), gold.darkened(0.2))
		draw_rect(Rect2(-12, -16, 24, 16), Color("#1c1a18"))


class LazarusVapor:
	extends Node2D
	## Vapor verde tenue que sube desde una grieta: los Pozos de Lázaro, bajo el santuario.

	func _ready() -> void:
		z_index = 2
		var p := CPUParticles2D.new()
		p.amount = 34
		p.lifetime = 4.0
		p.preprocess = 4.0
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(60, 2)
		p.direction = Vector2(0, -1)
		p.spread = 16.0
		p.initial_velocity_min = 20.0
		p.initial_velocity_max = 50.0
		p.gravity = Vector2(4, -6)
		p.texture = FX.radial_texture()
		p.scale_amount_min = 0.8
		p.scale_amount_max = 1.6
		var g := Gradient.new()
		g.set_color(0, Color(0.35, 0.95, 0.55, 0.12))
		g.set_color(1, Color(0.35, 0.95, 0.55, 0.0))
		p.color_ramp = g
		add_child(p)

	func _draw() -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(-70, -12), Vector2(-20, -16), Vector2(30, -13), Vector2(72, -11), Vector2(40, -6), Vector2(-40, -6)]), Color("#0d1a12"))
		draw_line(Vector2(-60, -12), Vector2(60, -12), Color(0.35, 0.95, 0.55, 0.35), 2.0)


class HimalayaSky:
	extends Control
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var s: Vector2 = size
		var steps: int = 24
		for i in steps:
			var k: float = float(i) / float(steps - 1)
			var c: Color = Color("#03050b").lerp(Color("#1b2740"), pow(k, 1.6))
			draw_rect(Rect2(0, s.y * k - 2.0, s.x, s.y / steps + 4.0), c)
		var r := RandomNumberGenerator.new()
		r.seed = 1990
		for i in 220:
			var p := Vector2(r.randf() * s.x, r.randf() * s.y * 0.7)
			var tw: float = 0.5 + 0.5 * sin(_t * r.randf_range(1.0, 3.0) + i)
			draw_circle(p, r.randf_range(0.6, 1.6), Color(0.85, 0.9, 1.0, 0.25 + 0.55 * tw))
		var moon := Vector2(s.x * 0.22, s.y * 0.2)
		for i in 6:
			draw_circle(moon, 70.0 + i * 26.0, Color(0.7, 0.8, 1.0, 0.03))
		draw_circle(moon, 46.0, Color(0.88, 0.9, 0.95))


class MountainLayer:
	extends Node2D
	var scroll: float = 0.2
	var color: Color = Color("#121926")
	var peak: float = 700.0
	var seed_: int = 1
	var span_from: float = -2000.0
	var span_to: float = 6000.0

	func _ready() -> void:
		z_index = -10

	func update_scroll(cc: Vector2) -> void:
		position = Vector2(cc.x * (1.0 - scroll), cc.y * (1.0 - scroll) * 0.6)

	func _draw() -> void:
		var r := RandomNumberGenerator.new()
		r.seed = seed_
		var pts := PackedVector2Array([Vector2(span_from, 600)])
		var x: float = span_from
		while x < span_to:
			var h: float = r.randf_range(peak * 0.45, peak)
			pts.append(Vector2(x, 140.0 - h))
			x += r.randf_range(160.0, 380.0)
			pts.append(Vector2(x, 140.0 - h * r.randf_range(0.35, 0.65)))
			x += r.randf_range(120.0, 260.0)
		pts.append(Vector2(span_to, 600))
		draw_colored_polygon(pts, color)
		# nieve en las cumbres
		for i in range(1, pts.size() - 2, 2):
			var top: Vector2 = pts[i]
			var w: float = 60.0 + (140.0 - top.y) * 0.08
			draw_colored_polygon(PackedVector2Array([top, top + Vector2(w * 0.6, w * 0.7), top + Vector2(w * 0.15, w * 0.5), top + Vector2(-w * 0.3, w * 0.75)]), Color(0.78, 0.84, 0.95, 0.35 - scroll * 0.4))


class Temple:
	extends Node2D
	## Santuario: tejado de pagoda con remates dorados y estera de meditación.

	func _ready() -> void:
		z_index = -3

	func _draw() -> void:
		var gold := Color("#C9A24B")
		var wood := Color("#1d1414")
		draw_rect(Rect2(0, -520, 860, 520), Color("#120f12"))
		for i in 5:
			draw_rect(Rect2(30 + i * 200, -520, 30, 520), wood)
		draw_colored_polygon(PackedVector2Array([Vector2(-80, -520), Vector2(940, -520), Vector2(860, -620), Vector2(0, -620)]), Color("#191215"))
		draw_colored_polygon(PackedVector2Array([Vector2(-120, -520), Vector2(-60, -540), Vector2(-90, -505)]), gold.darkened(0.2))
		draw_colored_polygon(PackedVector2Array([Vector2(980, -520), Vector2(920, -540), Vector2(950, -505)]), gold.darkened(0.2))
		draw_colored_polygon(PackedVector2Array([Vector2(60, -620), Vector2(800, -620), Vector2(700, -700), Vector2(160, -700)]), Color("#161013"))
		draw_line(Vector2(-80, -520), Vector2(940, -520), gold.darkened(0.35), 4.0)
		# farolillos y estandarte de la Liga
		draw_rect(Rect2(400, -470, 60, 260), Color("#3a1414"))
		draw_circle(Vector2(430, -380), 18.0, gold.darkened(0.4))
		draw_circle(Vector2(430, -380), 10.0, Color("#3a1414"))
		draw_rect(Rect2(150, -10, 520, 10), Color("#2a1f18"))
		# nieve acumulada en el tejado
		draw_colored_polygon(PackedVector2Array([Vector2(160, -700), Vector2(700, -700), Vector2(690, -712), Vector2(170, -714)]), Color(0.86, 0.9, 0.96))


class CourtyardArt:
	extends Node2D
	## Patio nevado: muro de piedra al fondo, columnas y faroles apagados.

	func _ready() -> void:
		z_index = -3

	func _draw() -> void:
		var w: float = 1780.0
		draw_rect(Rect2(0, -360, w, 360), Color("#141820"))
		var y: float = -360.0
		while y < 0.0:
			var x: float = fmod(-y, 90.0)
			while x < w:
				draw_rect(Rect2(x, y, 84, 40), Color("#171b24"))
				x += 90.0
			y += 44.0
		draw_rect(Rect2(0, -372, w, 14), Color(0.82, 0.87, 0.94))
		for i in 6:
			var cx: float = 140.0 + i * 300.0
			draw_rect(Rect2(cx, -620, 46, 620), Color("#10131a"))
			draw_rect(Rect2(cx - 10, -630, 66, 16), Color("#191d26"))
			draw_rect(Rect2(cx - 10, -642, 66, 8), Color(0.82, 0.87, 0.94))


class ArenaArt:
	extends Node2D
	## Patio de armas: estandartes, armero de espadas y círculo de duelo.

	func _ready() -> void:
		z_index = -3

	func _draw() -> void:
		var gold := Color("#C9A24B")
		draw_rect(Rect2(0, -700, 1240, 700), Color("#100e12"))
		for i in 4:
			var bx: float = 120.0 + i * 300.0
			draw_rect(Rect2(bx, -640, 80, 360), Color("#2a0f12"))
			draw_colored_polygon(PackedVector2Array([Vector2(bx, -280), Vector2(bx + 80, -280), Vector2(bx + 40, -240)]), Color("#2a0f12"))
			draw_circle(Vector2(bx + 40, -520), 20.0, gold.darkened(0.45))
		# armero de espadas
		for j in 6:
			draw_line(Vector2(560 + j * 24, -40), Vector2(560 + j * 24, -230), Color("#9aa4ae"), 3.0)
			draw_line(Vector2(552 + j * 24, -60), Vector2(568 + j * 24, -60), gold.darkened(0.3), 3.0)
		draw_rect(Rect2(540, -40, 160, 40), Color("#1d1414"))
		# círculo de duelo en la nieve
		draw_arc(Vector2(620, -6), 420.0, PI * 1.02, PI * 1.98, 48, Color(gold.r, gold.g, gold.b, 0.25), 3.0)
