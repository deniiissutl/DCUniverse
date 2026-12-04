extends ChapterLevel
## CAPÍTULO 1 · PARTE A — CALLEJÓN DEL CRIMEN, GOTHAM, 1990 (22:47 HRS).
## Bruce Wayne, con 8 años, sale del teatro con Thomas y Martha Wayne bajo la
## lluvia. En el callejón, Joe Chill exige el dinero y las joyas y dispara dos
## veces con su revólver del .38. Las perlas de Martha ruedan hasta la
## alcantarilla humeante y el reloj de Thomas queda detenido a las 22:47.

const NIGHT := Color("#070B12")
const BLACK := Color("#020305")
const GOLD := Color("#C9A24B")

const ALLEY_X := 1560.0
const TRIGGER_X := 1880.0
const GRATE_X := 2095.0
const MARTHA_X := 2000.0
const THOMAS_X := 2300.0
const CHILL_X := 2500.0

var thomas: StoryActor
var martha: StoryActor
var chill: StoryActor
var grate: SewerGrate
var pearls: FallingPearls
var watch: StoppedWatch
var _robbery: bool = false
var _talk_t: float = 0.0
var _talk_i: int = 0

const WALK_TALK := [
	[900.0, "MARTHA", "¿Te ha gustado la función, Bruce?"],
	[1180.0, "BRUCE", "Sí… aunque los murciélagos del segundo acto daban un poco de miedo."],
	[1420.0, "THOMAS", "Atajaremos por aquí. El coche está a dos calles y esta lluvia no piensa parar."],
	[1680.0, "MARTHA", "Thomas… este callejón no me gusta."],
]


func _ready() -> void:
	area_name = "GOTHAM · CALLEJÓN DEL CRIMEN · 1990"
	setup_base(-200.0, 2760.0, Color(0.42, 0.46, 0.58))
	build_storm_sky(Vector2(0.18, 0.14))
	build_skylines([
		[0.12, Color("#0a0d14"), 520.0, 1100.0, 0.05, 101, true],
		[0.3, Color("#0c1018"), 420.0, 880.0, 0.08, 113, false],
		[0.5, Color("#0f131b"), 320.0, 700.0, 0.11, 127, false],
	])
	fog(Rect2(-1600, -1500, 5600, 1560), -8, 0.42, Color(0.38, 0.45, 0.55, 0.55), 2.2)
	build_ground(Color("#15181e"), BLACK, true)
	_build_street()
	_build_alley()
	build_player("child", Vector2(140, 0))
	camera.y_offset = -150.0
	thomas = actor("thomas", Vector2(240, 0))
	martha = actor("martha", Vector2(60, 0))
	# Thomas abre la marcha a la derecha de Bruce y Martha cierra por detrás:
	# posiciones fijas en la calle (no se cruzan si Bruce se da la vuelta).
	thomas.follow_target = player
	thomas.follow_offset = 95.0
	thomas.follow_mirror = false
	martha.follow_target = player
	martha.follow_offset = -80.0
	martha.follow_mirror = false
	chill = actor("chill", Vector2(2700, 0), -1)
	chill.visible = false
	fog(Rect2(-1600, -420, 5600, 470), 6, 0.3, Color(0.45, 0.52, 0.6, 0.35), 4.0)
	add_rain(1300, Color(0.68, 0.76, 0.86, 0.32), 16, 1.0)
	add_rain(700, Color(0.5, 0.58, 0.7, 0.16), -6, 0.6)
	add_splash()
	lightning = true
	build_ui()
	AudioManager.set_music_state("explore")
	AudioManager.set_rain(true, -8.0)
	_play_intro()


# =================================================================== escenario

func _build_street() -> void:
	var th := TheatreFacade.new()
	th.position = Vector2(-200, 0)
	world.add_child(th)
	WorldPieces.building(world, 740, 380, -820, "deco", false, 41)
	WorldPieces.building(world, 1120, 440, -700, "gothic", false, 43)
	WorldPieces.lamp(world, 420, 0, 420.0)
	WorldPieces.lamp(world, 1000, 0, 400.0)
	WorldPieces.lamp(world, 1460, 0, 380.0)


func _build_alley() -> void:
	var al := AlleyBackdrop.new()
	al.position = Vector2(ALLEY_X, 0)
	al.width = 2760.0 - ALLEY_X + 120.0
	world.add_child(al)
	var l := WorldPieces.lamp(world, 2180, -380, 360.0, true)
	l.faulty = true
	l.color = Color(1.0, 0.78, 0.45)
	WorldPieces.block(world, 2580, 0, Vector2(150, 96), "dumpster", true)
	grate = SewerGrate.new()
	grate.position = Vector2(GRATE_X, 0)
	world.add_child(grate)
	pearls = FallingPearls.new()
	pearls.grate_x = GRATE_X
	world.add_child(pearls)
	watch = StoppedWatch.new()
	watch.position = Vector2(THOMAS_X - 95.0, -8.0)
	watch.visible = false
	world.add_child(watch)


# =================================================================== guion

func _play_intro() -> void:
	var C = CinematicManager
	await C.begin(camera, player, {"black": true})
	await C.camera_cut(Vector2(160, -260), 1.2)
	await C.wait(0.6)
	C.caption("GOTHAM · 1990", "22:41 HRS · A la salida del teatro")
	await C.fade_in(2.4)
	await C.camera_to(Vector2(200, -170), 1.35, 2.6)
	await C.line("MARTHA", "Abróchate el abrigo, cariño. Gotham no perdona a los que se mojan.", "sonrisa")
	await C.line("THOMAS", "Tu madre tiene razón. Vamos, campeón: a casa.", "sonrisa")
	await C.line("BRUCE_NIÑO", "¿Puedo ir delante?", "sonrisa")
	C.hide_dialogue()
	await C.end()
	MissionManager.set_objective("Vuelve a casa con tus padres", "Camina con Thomas y Martha Wayne bajo la lluvia")
	hud.hint("%s/%s  caminar" % [InputSetup.label_for("move_left"), InputSetup.label_for("move_right")])


func level_process(delta: float) -> void:
	if _robbery or CinematicManager.active:
		return
	var px: float = player.global_position.x
	_talk_t -= delta
	if _talk_i < WALK_TALK.size() and px > float(WALK_TALK[_talk_i][0]) and _talk_t <= 0.0:
		DialogueManager.say(String(WALK_TALK[_talk_i][1]), String(WALK_TALK[_talk_i][2]))
		_talk_t = 3.0
		_talk_i += 1
	if px > TRIGGER_X:
		_robbery = true
		_play_robbery()


func _play_robbery() -> void:
	busy = true
	var C = CinematicManager
	DialogueManager.clear()
	MissionManager.reset()
	await C.begin(camera, player)
	AudioManager.set_music_state("tension")
	thomas.follow_target = null
	martha.follow_target = null
	player.facing = 1
	# la familia se detiene en mitad del callejón
	_actor_to(martha, MARTHA_X - 70.0, 140.0)
	_actor_to(thomas, THOMAS_X - 120.0, 140.0)
	await _player_to(MARTHA_X - 160.0, 120.0)
	await C.camera_to(Vector2(2160, -150), 1.25, 1.6, false)
	# Joe Chill sale de detrás del contenedor
	chill.visible = true
	chill.global_position.x = 2720.0
	C.sfx("step", -6.0)
	await _actor_to(chill, CHILL_X, 210.0)
	chill.face(-1)
	chill.set_pose("aim")
	C.shake(4.0, 0.2)
	await C.line("CHILL", "¡Quietos! ¡La cartera y las joyas! ¡Ya!", "ira")
	thomas.face(1)
	martha.face(1)
	await _actor_to(thomas, THOMAS_X, 90.0)
	thomas.set_pose("hands_up")
	await C.line("THOMAS", "Tranquilo. Te daré lo que quieras. Nadie tiene por qué salir herido.", "preocupado")
	await _actor_to(martha, MARTHA_X, 90.0)
	martha.set_pose("protect")
	await _player_to(MARTHA_X - 190.0, 100.0)
	player.cine_pose = "clutch"
	await C.line("MARTHA", "Bruce… quédate detrás de mí.", "miedo")
	await C.line("CHILL", "¡El collar también, señora! ¡Rápido!", "panico")
	await C.camera_to(Vector2(2220, -115), 1.6, 1.0)
	await C.line("THOMAS", "Aquí tienes. Baja el arma… hay un niño delante.", "preocupado")
	thomas.set_pose("protect")
	await C.wait(0.5)
	# primer disparo
	_shot()
	thomas.fall(CHILL_X)
	await C.wait(1.1)
	await C.line("MARTHA", "¡¡THOMAS!!", "miedo")
	martha.set_pose("clutch")
	# segundo disparo: el collar se rompe
	_shot()
	martha.rig.pearls_broken = true
	pearls.burst(Vector2(MARTHA_X + 6.0, -118.0), not C.skipping)
	martha.fall(CHILL_X)
	C.sfx("pearls", -4.0)
	await C.wait(1.4)
	# Chill huye presa del pánico
	chill.set_pose("run")
	await C.line("CHILL", "No… no… ¡no tenía que…!", "panico")
	chill.face(1)
	chill.set_pose("walk")
	_actor_to(chill, 2900.0, 420.0)
	await C.wait(1.0)
	chill.visible = false
	AudioManager.set_music_state("explore")
	# Bruce, solo
	player.cine_pose = ""
	await C.camera_to(Vector2(2080, -125), 1.45, 1.6, false)
	await _player_to(GRATE_X - 75.0, 70.0)
	player.cine_pose = "kneel_reach"
	await C.line("BRUCE_NIÑO", "¿Papá…? ¿Mamá…? Levantaos… por favor…", "llanto")
	C.hide_dialogue()
	# planos de detalle: las perlas y el reloj
	await C.camera_to(Vector2(GRATE_X + 10.0, -40.0), 3.0, 2.0)
	C.mark(grate, "PERLAS DE MARTHA · ALCANTARILLA", GOLD, 0, Vector2(70, 60))
	await C.wait(2.6)
	C.clear_marks()
	watch.visible = true
	await C.camera_to(watch.global_position + Vector2(0, -6), 3.6, 1.8)
	C.mark(watch, "RELOJ DE THOMAS · 22:47", GOLD, 0, Vector2(40, 40))
	C.sfx("p_e4", -10.0)
	await C.wait(3.0)
	C.clear_marks()
	# plano final: Bruce arrodillado en el asfalto mojado
	player.cine_pose = "kneel"
	await C.camera_to(Vector2(2080, -200), 1.1, 3.5, false)
	C.caption("GOTHAM · 1990", "22:47 HRS · Callejón del Crimen", 5.0)
	await C.wait(4.2)
	await C.fade_out(2.6)
	await C.chapter_card("CAPÍTULO 1", "EL ORIGEN DEL TRAUMA Y LA MONTAÑA", "Años después · Santuario de la Liga de las Sombras, Himalaya", 4.0)
	CampaignManager.cover()
	await C.end()
	finish_part()


func _shot() -> void:
	var C = CinematicManager
	C.sfx("gunshot", 2.0)
	C.shake(14.0, 0.3)
	if not C.skipping:
		flash_sky(0.5)
		FX.sparks(world, chill.global_position + Vector2(-70, -122))


func _actor_to(a: StoryActor, x: float, speed: float) -> void:
	if CinematicManager.skipping:
		a.teleport(x)
		return
	await a.walk_to(x, speed)


func _player_to(x: float, speed: float) -> void:
	var d: float = x - player.global_position.x
	if absf(d) < 2.0:
		return
	player.facing = 1 if d > 0.0 else -1
	if CinematicManager.skipping:
		player.global_position.x = x
		player.facing = 1
		return
	player.cine_pose = "walk"
	var t := create_tween()
	t.tween_property(player, "global_position:x", x, absf(d) / speed)
	await t.finished
	player.cine_pose = ""
	player.facing = 1


# =================================================================== piezas

class TheatreFacade:
	extends Node2D
	var _t: float = 0.0

	func _ready() -> void:
		z_index = -3
		add_to_group("lights")

	func light_at(p: Vector2) -> float:
		var d: float = (global_position + Vector2(470, -300)).distance_to(p)
		return clampf(1.0 - d / 560.0, 0.0, 1.0) * 0.6

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var gold := Color("#C9A24B")
		draw_rect(Rect2(0, -980, 940, 980), Color("#0c0f16"))
		# pilastras y frontón art déco
		for i in 5:
			var x: float = 40.0 + i * 215.0
			draw_rect(Rect2(x, -940, 26, 940), Color("#11151d"))
		draw_colored_polygon(PackedVector2Array([Vector2(0, -980), Vector2(470, -1080), Vector2(940, -980)]), Color("#0e121a"))
		# ventanas altas
		for i in 4:
			var x2: float = 90.0 + i * 215.0
			draw_rect(Rect2(x2, -860, 110, 220), Color(0.85, 0.62, 0.32, 0.18))
			draw_rect(Rect2(x2, -860, 110, 220), Color("#1c222c"), false, 3.0)
		# marquesina con bombillas
		var mq := Rect2(110, -560, 720, 150)
		draw_rect(mq, Color("#141820"))
		draw_rect(mq, gold.darkened(0.3), false, 4.0)
		var font: Font = UIKit.title_font()
		draw_string(font, Vector2(110, -462), "TEATRO", HORIZONTAL_ALIGNMENT_CENTER, 720, 64, gold)
		var n: int = 36
		for i in n:
			var bx: float = mq.position.x + mq.size.x * float(i) / float(n - 1)
			var on: bool = int(_t * 5.0 + i) % 3 != 0
			var c: Color = Color(1.0, 0.85, 0.5, 0.95) if on else Color(0.4, 0.3, 0.15, 0.6)
			draw_circle(Vector2(bx, mq.position.y - 8), 5.0, c)
			draw_circle(Vector2(bx, mq.end.y + 8), 5.0, c)
		# toldo y puertas iluminadas
		draw_colored_polygon(PackedVector2Array([Vector2(80, -400), Vector2(860, -400), Vector2(900, -340), Vector2(40, -340)]), Color("#2a1014"))
		for i in 3:
			var dx: float = 230.0 + i * 170.0
			draw_rect(Rect2(dx, -300, 120, 300), Color(1.0, 0.78, 0.45, 0.35))
			draw_rect(Rect2(dx, -300, 120, 300), Color("#1a1f28"), false, 5.0)
			draw_line(Vector2(dx + 60, -300), Vector2(dx + 60, 0), Color("#1a1f28"), 3.0)
		# halo cálido sobre la acera
		for i in 6:
			draw_circle(Vector2(470, -240), 380.0 - i * 55.0, Color(1.0, 0.75, 0.4, 0.025))


class AlleyBackdrop:
	extends Node2D
	var width: float = 1300.0

	func _ready() -> void:
		z_index = -3

	func _draw() -> void:
		# fondo del callejón: ladrillo oscuro, escalera de incendios y tuberías
		draw_rect(Rect2(0, -1300, width, 1300), Color("#0a0c11"))
		var y: float = -1300.0
		var row: int = 0
		while y < 0.0:
			var off: float = 0.0 if row % 2 == 0 else 34.0
			var x: float = -off
			while x < width:
				draw_rect(Rect2(x, y, 66, 24), Color("#0d1016"))
				x += 68.0
			y += 26.0
			row += 1
		# esquina de entrada en sombra
		for i in 8:
			draw_rect(Rect2(i * 14.0, -1300, 14, 1300), Color(0, 0, 0, 0.5 - i * 0.06))
		# escalera de incendios
		var fx: float = 360.0
		for k in 3:
			var py: float = -520.0 - k * 260.0
			draw_rect(Rect2(fx, py, 300, 8), Color("#171a20"))
			for j in 13:
				draw_line(Vector2(fx + j * 25.0, py), Vector2(fx + j * 25.0, py - 50), Color("#14171c"), 2.0)
			draw_line(Vector2(fx, py - 50), Vector2(fx + 300, py - 50), Color("#171a20"), 3.0)
			draw_line(Vector2(fx + 20, py + 8), Vector2(fx + 260, py + 250), Color("#14171c"), 4.0)
		# tubería con vapor
		draw_rect(Rect2(width - 250, -1300, 18, 1220), Color("#12151b"))
		# muro del fondo (sin salida)
		draw_rect(Rect2(width - 140, -1300, 140, 1300), Color("#07090d"))
		# charcos que reflejan la farola
		draw_rect(Rect2(500, -6, 260, 6), Color(1.0, 0.78, 0.45, 0.12))
		draw_rect(Rect2(820, -5, 180, 5), Color(0.56, 0.7, 0.77, 0.1))


class SewerGrate:
	extends Node2D
	var steam: CPUParticles2D

	func _ready() -> void:
		z_index = 3
		steam = CPUParticles2D.new()
		steam.amount = 26
		steam.lifetime = 3.2
		steam.preprocess = 3.0
		steam.position = Vector2(0, -6)
		steam.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		steam.emission_rect_extents = Vector2(42, 2)
		steam.direction = Vector2(0.1, -1)
		steam.spread = 14.0
		steam.initial_velocity_min = 30.0
		steam.initial_velocity_max = 60.0
		steam.gravity = Vector2(6, -8)
		steam.texture = FX.radial_texture()
		steam.scale_amount_min = 0.5
		steam.scale_amount_max = 1.1
		var g := Gradient.new()
		g.set_color(0, Color(0.75, 0.8, 0.88, 0.16))
		g.set_color(1, Color(0.75, 0.8, 0.88, 0.0))
		steam.color_ramp = g
		add_child(steam)

	func _draw() -> void:
		draw_rect(Rect2(-48, -14, 96, 12), Color("#0b0c0f"))
		for i in 8:
			draw_line(Vector2(-42 + i * 12.0, -13), Vector2(-42 + i * 12.0, -3), Color("#2a2e35"), 3.0)
		draw_rect(Rect2(-48, -14, 96, 12), Color("#2a2e35"), false, 2.0)


class FallingPearls:
	extends Node2D
	## Las perlas del collar de Martha: caen, rebotan y ruedan hasta la alcantarilla.
	var grate_x: float = 0.0
	var _p: Array = []   # [pos, vel, resting]

	func _ready() -> void:
		z_index = 4

	func burst(from: Vector2, animate: bool) -> void:
		var r := RandomNumberGenerator.new()
		r.seed = 2247
		_p.clear()
		for i in 22:
			var pos: Vector2 = from + Vector2(r.randf_range(-8, 8), r.randf_range(-4, 4))
			var vel := Vector2(r.randf_range(20.0, 210.0), r.randf_range(-260.0, -40.0))
			if not animate:
				pos = Vector2(grate_x + r.randf_range(-70.0, 40.0), -18.0)
				vel = Vector2.ZERO
			_p.append([pos, vel, not animate])

	func _process(delta: float) -> void:
		for p in _p:
			if p[2]:
				continue
			var v: Vector2 = p[1]
			var pos: Vector2 = p[0]
			v.y += 1500.0 * delta
			pos += v * delta
			if pos.y > -17.0:
				pos.y = -17.0
				v.y = -v.y * 0.35
				if absf(pos.x - grate_x) < 40.0:
					# atrapadas entre los barrotes de la alcantarilla
					v.x *= 0.5
				else:
					# la pendiente hacia la alcantarilla las arrastra
					v.x = v.x * 0.8 + signf(grate_x - pos.x) * 8.0
				if absf(v.y) < 40.0 and absf(v.x) < 12.0:
					p[2] = true
			p[0] = pos
			p[1] = v
		queue_redraw()

	func _draw() -> void:
		for p in _p:
			var pos: Vector2 = p[0]
			draw_circle(pos, 3.6, Color("#efe9dc"))
			draw_circle(pos + Vector2(-1.2, -1.2), 1.3, Color(1, 1, 1, 0.95))


class StoppedWatch:
	extends Node2D
	## Reloj de bolsillo de Thomas Wayne, cristal roto, detenido a las 22:47.

	func _ready() -> void:
		z_index = 5

	func _draw() -> void:
		var gold := Color("#C9A24B")
		draw_circle(Vector2.ZERO, 11.0, gold.darkened(0.25))
		draw_circle(Vector2.ZERO, 9.4, Color("#e9e2cf"))
		for i in 12:
			var a: float = TAU * i / 12.0
			draw_line(Vector2(cos(a), sin(a)) * 7.6, Vector2(cos(a), sin(a)) * 8.8, Color("#2a2520"), 0.8)
		# 22:47 → horaria cerca de las 11, minutero en el 47
		var ha: float = TAU * (10.0 + 47.0 / 60.0) / 12.0 - PI * 0.5
		var ma: float = TAU * 47.0 / 60.0 - PI * 0.5
		draw_line(Vector2.ZERO, Vector2(cos(ha), sin(ha)) * 5.0, Color("#1a1612"), 1.4)
		draw_line(Vector2.ZERO, Vector2(cos(ma), sin(ma)) * 7.6, Color("#1a1612"), 1.0)
		draw_circle(Vector2.ZERO, 0.9, Color("#1a1612"))
		# cristal roto
		draw_line(Vector2(-6, -5), Vector2(1, 1), Color(1, 1, 1, 0.7), 0.6)
		draw_line(Vector2(1, 1), Vector2(7, -2), Color(1, 1, 1, 0.7), 0.6)
		draw_line(Vector2(1, 1), Vector2(3, 7), Color(1, 1, 1, 0.6), 0.6)
		# cadena
		draw_line(Vector2(0, -11), Vector2(-6, -16), gold, 1.0)
		draw_line(Vector2(-6, -16), Vector2(-16, -14), gold, 1.0)
