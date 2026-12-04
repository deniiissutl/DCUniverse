extends ChapterLevel
## CAPÍTULO 2 · ACTO 2A — MANSIÓN WAYNE, GOTHAM, 2012 (19:00 HRS).
## Bruce Wayne (30 años, 1,96 m) vuelve tras los años con la Liga de las
## Sombras. Recorre el vestíbulo con Alfred Pennyworth (retrato de sus padres,
## la Gotham Gazette con la ola de extorsiones del East End y el reloj que
## esconde las cuevas), rechaza el papel de playboy fiestero, se viste con ropa
## civil táctica oscura —sin capa, sin Kevlar, sin gadgets— y sale a patrullar.

const GOLD := Color("#C9A24B")
const DOOR_X := 80.0
const PORTRAIT_X := 760.0
const PAPER_X := 1300.0
const CLOCK_X := 1780.0
const WARDROBE_X := 2420.0
const GARAGE_X := 3180.0

var alfred: StoryActor
var hall: ManorHall
var points: Dictionary = {}
var _seen: int = 0
var _stage: int = 0   # 0 recorrido · 1 vestidor · 2 garaje · 3 salida


func _ready() -> void:
	area_name = "MANSIÓN WAYNE · GOTHAM · 2012"
	setup_base(-160.0, 3400.0, Color(0.62, 0.56, 0.52))
	hall = ManorHall.new()
	hall.position = Vector2(-160, 0)
	hall.width = 3560.0
	world.add_child(hall)
	build_ground(Color("#2a2320"), Color("#0b0908"), false)
	var rug := Rug.new()
	rug.position = Vector2(420, 0)
	world.add_child(rug)
	_build_lights()
	build_player("civilian", Vector2(DOOR_X + 40.0, 0))
	(player.rig as HumanRig).apply_look("bruce_suit")
	camera.y_offset = -230.0
	alfred = actor("alfred", Vector2(DOOR_X + 250.0, 0), -1)
	alfred.set_pose("upright")
	alfred.follow_speed = 140.0
	_build_points()
	build_ui()
	AudioManager.set_music_state("explore")
	AudioManager.set_rain(true, -20.0)
	_play_intro()


# =================================================================== escenario

func _build_lights() -> void:
	for x in [300.0, 1050.0, 1800.0, 2600.0]:
		var c := Chandelier.new()
		c.position = Vector2(x, -620)
		world.add_child(c)
	var fire := Fireplace.new()
	fire.position = Vector2(PORTRAIT_X, 0)
	world.add_child(fire)


func _build_points() -> void:
	points["retrato"] = _point(PORTRAIT_X, "Retrato de Thomas y Martha Wayne", Vector2(0, -420))
	points["periodico"] = _point(PAPER_X, "Leer la Gotham Gazette", Vector2(0, -150))
	points["reloj"] = _point(CLOCK_X, "Reloj de pie del bisabuelo", Vector2(0, -330))
	points["vestidor"] = _point(WARDROBE_X, "Vestidor", Vector2(0, -330))
	points["garaje"] = _point(GARAGE_X, "Salir por el garaje", Vector2(0, -300))
	points["vestidor"].enabled = false
	points["garaje"].enabled = false
	for k in ["retrato", "periodico", "reloj"]:
		var key: String = k
		(points[k] as StoryPoint).used.connect(func() -> void: _on_point(key))
	(points["vestidor"] as StoryPoint).used.connect(_play_wardrobe)
	(points["garaje"] as StoryPoint).used.connect(_play_departure)


func _point(x: float, lbl: String, marker: Vector2) -> StoryPoint:
	var p := StoryPoint.new()
	p.position = Vector2(x, 0)
	p.label = lbl
	p.reach = 130.0
	p.marker_offset = marker
	world.add_child(p)
	return p


# =================================================================== guion

func _play_intro() -> void:
	var C = CinematicManager
	busy = true
	await C.begin(camera, player, {"black": true})
	await C.camera_cut(Vector2(DOOR_X + 160.0, -300), 1.25)
	C.caption("MANSIÓN WAYNE · 2012", "19:00 HRS · El heredero vuelve a casa")
	await C.fade_in(2.2)
	C.sfx("thunder", -10.0)
	await C.camera_to(Vector2(DOOR_X + 170.0, -190), 1.5, 2.2)
	await C.line("ALFRED_M", "Bienvenido a casa, señor Wayne. Doce años sin una sola postal. Empezaba a sospechar que en el Himalaya cobraban por sello.", "sarcastico")
	await C.line("BRUCE_2012", "Te escribí, Alfred. Desde lugares sin oficina de correos.", "neutral")
	await C.line("ALFRED_M", "Qué considerado. La junta directiva de Empresas Wayne le espera mañana a las nueve. La prensa, esta misma noche: tres cadenas en la verja.", "neutral")
	await C.line("BRUCE_2012", "Que esperen. No pienso darles al heredero de las fiestas que vienen a buscar.", "serio")
	await C.line("ALFRED_M", "Tomo nota: ni champán, ni modelos, ni yates. La junta sufrirá un desmayo colectivo. Confieso que lo estoy deseando.", "sarcastico")
	C.hide_dialogue()
	await C.camera_to(Vector2(1300, -320), 0.85, 2.0)
	C.mark(points["retrato"], "RETRATO · THOMAS Y MARTHA WAYNE", GOLD, 0, Vector2(140, 300))
	C.mark(points["periodico"], "GOTHAM GAZETTE", GOLD, 1, Vector2(60, 90))
	C.mark(points["reloj"], "RELOJ DE PIE", GOLD, 0, Vector2(60, 300))
	await C.wait(2.4)
	C.clear_marks()
	await C.camera_to(Vector2(DOOR_X + 200.0, -230), 1.0, 1.4)
	await C.end()
	busy = false
	alfred.follow_target = player
	alfred.follow_offset = -150.0
	alfred.follow_mirror = true
	MissionManager.set_objective("Recorre la Mansión Wayne", "Examina el vestíbulo con Alfred (0/3)")
	hud.hint("%s/%s  caminar · %s  examinar" % [InputSetup.label_for("move_left"), InputSetup.label_for("move_right"), InputSetup.label_for("interact")])


func _on_point(key: String) -> void:
	busy = true
	var C = CinematicManager
	await C.begin(camera, player)
	alfred.follow_target = null
	alfred.set_pose("upright")
	alfred.look_at_x(player.global_position.x)
	match key:
		"retrato":
			player.facing = 1 if PORTRAIT_X > player.global_position.x else -1
			await C.camera_to(Vector2(PORTRAIT_X, -400), 1.35, 1.4)
			await C.line("BRUCE_2012", "Thomas y Martha Wayne. Él curaba a cualquiera que cruzara la puerta del hospital. Ella pagaba los comedores del East End.", "serio")
			await C.line("ALFRED_M", "Su padre habría reconocido esa mirada, señor. La ponía antes de entrar en quirófano.", "neutral")
			await C.line("BRUCE_2012", "Veintidós años, Alfred. Y Gotham sigue fabricando hombres como Joe Chill cada noche.", "serio")
		"periodico":
			await C.camera_to(Vector2(PAPER_X, -190), 1.6, 1.2)
			hud.show_document("GOTHAM GAZETTE", "EDICIÓN DE NOCHE · GOTHAM, 2012", [
				"# El heredero de los Wayne regresa: frío, distante y sin fiestas",
				"Bruce Wayne, único hijo de Thomas y Martha Wayne, ha vuelto a Gotham tras años de ausencia en el extranjero. Quienes esperaban al playboy de las revistas se encontraron con un hombre callado que evitó a la prensa y se dirigió directamente a la Mansión Wayne.",
				"En Empresas Wayne nadie confirma si piensa ocupar un sillón en la junta. Lucius Fox, consejero delegado, se limitó a declarar que «la puerta siempre ha estado abierta».",
				"# Ola de extorsiones en el East End",
				"Una banda callejera cobra semanalmente a los comercios del East End a cambio de «protección». Los dueños que se niegan a pagar amanecen con el escaparate roto… o con el local calcinado. Ya son once los incendios en lo que va de mes.",
				"Fuentes vecinales aseguran que los cobradores actúan a cara descubierta y sin miedo a las patrullas. El GCPD califica la situación de «conflicto vecinal» y no ha practicado ninguna detención.",
				"«Pagamos o cerramos», resume un comerciante que pide no ser identificado. «Aquí nadie va a venir a ayudarnos».",
			])
			if C.skipping:
				hud._close_modal()
			else:
				await hud.document_closed
			await C.line("BRUCE_2012", "Cobros semanales en el East End. Y el que no paga, amanece con el local calcinado.", "serio")
			await C.line("ALFRED_M", "El GCPD lo llama «conflicto vecinal». Supongo que sale más barato que llamarlo por su nombre.", "sarcastico")
			await C.line("BRUCE_2012", "Media comisaría cobra de alguien. Esta noche empiezo a averiguar de quién.", "serio")
		"reloj":
			player.facing = 1 if CLOCK_X > player.global_position.x else -1
			await C.camera_to(Vector2(CLOCK_X, -330), 1.4, 1.3)
			await C.line("ALFRED_M", "El reloj de su bisabuelo. Sigue adelantando cuatro minutos… y sigue abriendo lo que usted ya sabe.", "neutral")
			await C.line("BRUCE_2012", "Las cuevas.", "neutral")
			await C.line("ALFRED_M", "Murciélagos, humedad y un eco excelente. He bajado una camilla, instrumental quirúrgico y una lámpara. Llámelo intuición de mayordomo.", "sarcastico")
	C.hide_dialogue()
	await C.end()
	_seen += 1
	alfred.follow_target = player
	busy = false
	if _seen < 3:
		MissionManager.update_detail("Examina el vestíbulo con Alfred (%d/3)" % _seen)
		return
	_stage = 1
	MissionManager.complete_current()
	DialogueManager.say("ALFRED PENNYWORTH", "Si ha terminado de reencontrarse con los muebles, le he preparado algo en el vestidor.")
	MissionManager.set_objective("Prepárate para salir", "Ve al vestidor, bajo la escalera")
	points["vestidor"].enabled = true


func _play_wardrobe() -> void:
	busy = true
	var C = CinematicManager
	await C.begin(camera, player)
	alfred.follow_target = null
	if CinematicManager.skipping:
		alfred.teleport(WARDROBE_X - 180.0)
	else:
		alfred.walk_to(WARDROBE_X - 180.0, 160.0)
	player.facing = -1 if player.global_position.x > WARDROBE_X - 180.0 else 1
	await C.camera_to(Vector2(WARDROBE_X - 90.0, -210), 1.35, 1.4)
	alfred.look_at_x(player.global_position.x)
	alfred.set_pose("upright")
	await C.line("ALFRED_M", "El esmoquin, señor. La Fundación Wayne celebra esta noche su gala benéfica y la prensa espera al Bruce Wayne de las portadas.", "neutral")
	var pick: int = await C.choice("BRUCE_2012", "¿Qué le respondes a Alfred?", PackedStringArray([
		"El Bruce Wayne de las portadas murió en aquel callejón. Que hablen de mi frialdad.",
		"No pienso fingir ser un playboy fiestero. Ni esta noche ni nunca.",
	]))
	if pick == 0:
		GameState.add_intelligence(1)
		GameState.flags["ch2_fachada"] = "frialdad"
		await C.line("ALFRED_M", "Un heredero distante y calculador. La junta lo odiará. Los accionistas, curiosamente, lo adorarán.", "sarcastico")
	else:
		GameState.add_fear(5.0)
		GameState.flags["ch2_fachada"] = "rechazo"
		await C.line("ALFRED_M", "Ni esta noche ni nunca. Lo enmarcaré junto a su promesa de los doce años de no volver a subirse al tejado.", "sarcastico")
	await C.line("ALFRED_M", "Entonces, ¿qué se pone un heredero que no piensa ir a ninguna fiesta?", "neutral")
	await C.line("BRUCE_2012", "Algo oscuro. Sin logotipos. Que nadie me reconozca.", "serio")
	C.hide_dialogue()
	# cambio de vestuario: ropa civil táctica oscura, sin blindaje
	await C.fade_out(0.6)
	(player.rig as HumanRig).apply_look("bruce_civil")
	player.facing = -1 if player.global_position.x > alfred.global_position.x else 1
	C.sfx("whoosh", -10.0)
	await C.wait(0.5)
	await C.fade_in(0.8)
	await C.camera_to(Vector2((player.global_position.x + alfred.global_position.x) * 0.5, -200), 1.45, 1.0)
	await C.line("ALFRED_M", "Abrigo negro, guantes de cuero y ni un gramo de blindaje. Muy elegante, señor. Muy fúnebre.", "sarcastico")
	await C.line("ALFRED_M", "Su negativa a fingir ser un playboy desconcierta a la junta directiva. Pero esta noche saldrá a la calle sin blindaje, y eso me preocupa mucho más.", "preocupado")
	await C.line("BRUCE_CIVIL", "Llevo años preparándome para esto.", "serio")
	await C.line("ALFRED_M", "Para pelear, sin duda. Para que no le peguen un tiro, me temo que todavía no hemos encontrado maestro.", "preocupado")
	C.hide_dialogue()
	await C.end()
	_stage = 2
	busy = false
	alfred.follow_target = player
	MissionManager.complete_current()
	MissionManager.set_objective("Sal a patrullar el East End", "Dirígete a la puerta del garaje")
	points["garaje"].enabled = true
	hud.toast_msg("ROPA CIVIL TÁCTICA · SIN KEVLAR · SIN GADGETS")


func _play_departure() -> void:
	busy = true
	_stage = 3
	var C = CinematicManager
	await C.begin(camera, player)
	alfred.follow_target = null
	player.facing = -1
	alfred.look_at_x(player.global_position.x)
	alfred.set_pose("upright")
	await C.camera_to(Vector2(GARAGE_X - 120.0, -210), 1.3, 1.4)
	await C.line("ALFRED_M", "Llevaré el teléfono encima. Si necesita algo, llame. Si necesita un cirujano… llame antes.", "neutral")
	var pick: int = await C.choice("BRUCE_CIVIL", "¿Cómo inicias tu patrulla nocturna?", PackedStringArray([
		"Infiltrarme por las escaleras de incendios del East End y vigilar desde los tejados.",
		"Caminar directo hacia los callejones. Que me vean llegar.",
	]))
	if pick == 0:
		GameState.add_fear(5.0)
		GameState.add_intelligence(1)
		GameState.flags["ch2_entrada"] = "tejados"
		await C.line("ALFRED_M", "Los tejados. Sensato. Procure no confundir una cornisa con una opinión.", "sarcastico")
	else:
		GameState.add_fear(10.0)
		GameState.flags["ch2_entrada"] = "calle"
		await C.line("ALFRED_M", "Por la puerta principal, como un recaudador de impuestos. Esperemos que los atracadores de Gotham sepan leer.", "sarcastico")
	await C.line("BRUCE_CIVIL", "No me esperes despierto.", "neutral")
	await C.line("ALFRED_M", "Nunca lo hago, señor. Simplemente coincide que no duermo.", "sarcastico")
	C.hide_dialogue()
	MissionManager.complete_current()
	await C.fade_out(1.6)
	await C.chapter_card("CAPÍTULO 2 · EL REGRESO A GOTHAM", "PRIMERA PATRULLA SIN TRAJE", "East End · 01:15 HRS", 3.4)
	CampaignManager.cover()
	await C.end()
	finish_part()


func level_process(_delta: float) -> void:
	# Alfred no se queda atrás si Bruce corre por el vestíbulo
	if alfred.follow_target != null and absf(alfred.global_position.x - player.global_position.x) > 700.0:
		alfred.teleport(player.global_position.x - 260.0 * player.facing)


# =================================================================== piezas

class ManorHall:
	extends Node2D
	## Vestíbulo de la Mansión Wayne: paneles de roble, ventanales con la
	## tormenta de Gotham, chimenea, retrato de los Wayne, reloj de pie,
	## escalera principal, vestidor y puerta del garaje.
	var width: float = 3500.0
	var _t: float = 0.0
	var _flash: float = 0.0
	var _next: float = 5.0

	func _ready() -> void:
		z_index = -3

	func _process(delta: float) -> void:
		_t += delta
		_next -= delta
		if _next <= 0.0:
			_next = randf_range(8.0, 15.0)
			_flash = 1.0
			get_tree().create_timer(0.9).timeout.connect(func() -> void: AudioManager.play("thunder", Vector2.INF, -12.0, 0.1))
		_flash = maxf(0.0, _flash - delta * 2.2)
		queue_redraw()

	func _draw() -> void:
		var gold := Color("#C9A24B")
		var wood := Color("#1c140f")
		var panel := Color("#231912")
		draw_rect(Rect2(0, -1250, width, 1250), wood)
		# zócalo de madera tallada
		var x: float = 0.0
		while x < width:
			draw_rect(Rect2(x + 10, -260, 150, 230), panel)
			draw_rect(Rect2(x + 10, -260, 150, 230), Color("#2d2118"), false, 3.0)
			x += 170.0
		draw_line(Vector2(0, -270), Vector2(width, -270), gold.darkened(0.55), 4.0)
		draw_line(Vector2(0, -1000), Vector2(width, -1000), gold.darkened(0.6), 6.0)
		# ventanales con la tormenta
		for wx in [320.0, 1460.0, 2060.0]:
			_window(Vector2(wx, -900))
		# puerta principal (izquierda)
		draw_rect(Rect2(120, -440, 200, 440), Color("#120c08"))
		draw_rect(Rect2(120, -440, 200, 440), gold.darkened(0.5), false, 5.0)
		draw_line(Vector2(220, -440), Vector2(220, 0), Color("#2a1d14"), 3.0)
		# chimenea y retrato de Thomas y Martha Wayne
		var px: float = 920.0
		draw_rect(Rect2(px - 210, -300, 420, 300), Color("#2a2522"))
		draw_rect(Rect2(px - 240, -320, 480, 28), Color("#3a332e"))
		draw_rect(Rect2(px - 130, -210, 260, 210), Color("#0b0807"))
		_family_portrait(px)
		# mesa con la Gotham Gazette
		var tx: float = 1460.0
		draw_rect(Rect2(tx - 120, -110, 240, 14), Color("#3a2a1e"))
		draw_rect(Rect2(tx - 110, -96, 14, 96), Color("#2a1d14"))
		draw_rect(Rect2(tx + 96, -96, 14, 96), Color("#2a1d14"))
		draw_rect(Rect2(tx - 50, -124, 100, 14), Color("#d8d2c2"))
		draw_line(Vector2(tx - 40, -119), Vector2(tx + 30, -119), Color("#2a2a2a"), 2.0)
		# reloj de pie
		var cx: float = 1940.0
		draw_rect(Rect2(cx - 55, -420, 110, 420), Color("#2b1c12"))
		draw_rect(Rect2(cx - 55, -420, 110, 420), gold.darkened(0.5), false, 3.0)
		draw_circle(Vector2(cx, -340), 38.0, Color("#d9cfb6"))
		draw_arc(Vector2(cx, -340), 38.0, 0, TAU, 32, gold.darkened(0.2), 3.0)
		var ma: float = _t * 0.1
		draw_line(Vector2(cx, -340), Vector2(cx, -340) + Vector2(sin(ma), -cos(ma)) * 30.0, Color("#1a1410"), 2.0)
		draw_line(Vector2(cx, -340), Vector2(cx, -340) + Vector2(sin(ma / 12.0 + 3.6), -cos(ma / 12.0 + 3.6)) * 20.0, Color("#1a1410"), 3.0)
		var sw: float = sin(_t * 2.4) * 0.35
		draw_line(Vector2(cx, -280), Vector2(cx, -280) + Vector2(sin(sw), cos(sw)) * 140.0, gold.darkened(0.3), 2.0)
		draw_circle(Vector2(cx, -280) + Vector2(sin(sw), cos(sw)) * 140.0, 12.0, gold.darkened(0.2))
		# escalera principal con barandilla
		var sx: float = 2280.0
		for i in 12:
			draw_rect(Rect2(sx + i * 60.0, -40.0 - i * 60.0, 62, 40.0 + i * 60.0), Color("#1f1610"))
			draw_line(Vector2(sx + i * 60.0, -40.0 - i * 60.0), Vector2(sx + i * 60.0 + 60, -40.0 - i * 60.0), Color("#3a2a1e"), 3.0)
		draw_line(Vector2(sx, -140), Vector2(sx + 720, -860), gold.darkened(0.45), 5.0)
		# vestidor bajo la escalera
		draw_rect(Rect2(2490, -330, 180, 330), Color("#140e0a"))
		draw_rect(Rect2(2490, -330, 180, 330), gold.darkened(0.55), false, 3.0)
		# puerta del garaje (derecha)
		draw_rect(Rect2(3240, -400, 220, 400), Color("#0f1114"))
		for i in 8:
			draw_line(Vector2(3240, -400 + i * 50.0), Vector2(3460, -400 + i * 50.0), Color("#1d2026"), 3.0)
		draw_string(UIKit.mono_font(), Vector2(3270, -420), "GARAJE", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, gold.darkened(0.3))

	func _ell(c: Vector2, rx: float, ry: float, col: Color, seg: int = 24) -> void:
		var pts := PackedVector2Array()
		for i in seg:
			var a: float = TAU * float(i) / float(seg)
			pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		draw_colored_polygon(pts, col)

	## Óleo de Thomas y Martha Wayne sobre la chimenea: fondo de estudio en
	## penumbra, luz de cuadro de latón, barniz cálido y placa grabada.
	func _family_portrait(px: float) -> void:
		var gold := Color("#C9A24B")
		var fr := Rect2(px - 150, -640, 300, 280)
		# luz de cuadro de latón y su cono sobre la pared
		draw_colored_polygon(PackedVector2Array([Vector2(px - 60, -664), Vector2(px + 60, -664), Vector2(px + 190, -300), Vector2(px - 190, -300)]), Color(1.0, 0.82, 0.55, 0.045))
		draw_line(Vector2(px, -700), Vector2(px, -672), gold.darkened(0.4), 3.0)
		draw_rect(Rect2(px - 64, -674, 128, 10), gold.darkened(0.2))
		draw_line(Vector2(px - 60, -664), Vector2(px + 60, -664), Color(1.0, 0.9, 0.7, 0.8), 2.0)
		# marco tallado: moldura, bisel y filete interior
		draw_rect(fr.grow(10), Color("#2a1d10"))
		draw_rect(fr, gold.darkened(0.22))
		draw_rect(fr.grow(-4), gold.lightened(0.1), false, 2.0)
		draw_rect(fr.grow(-11), gold.darkened(0.55))
		for c in [fr.position, fr.position + Vector2(fr.size.x, 0), fr.end, fr.position + Vector2(0, fr.size.y)]:
			draw_circle(c, 9.0, gold.darkened(0.1))
			draw_circle(c, 4.0, gold.darkened(0.5))
		var cv := fr.grow(-14)
		draw_rect(cv, Color("#17110c"))
		# fondo de estudio: halo cálido detrás de las figuras y cortinaje
		for i in 7:
			draw_circle(cv.get_center() + Vector2(0, -24), 150.0 - i * 19.0, Color(0.36, 0.25, 0.15, 0.09 + i * 0.012))
		draw_colored_polygon(PackedVector2Array([cv.position, cv.position + Vector2(44, 0), cv.position + Vector2(28, 110), cv.position + Vector2(40, cv.size.y), cv.position + Vector2(0, cv.size.y)]), Color("#2c1313"))
		draw_line(cv.position + Vector2(20, 0), cv.position + Vector2(14, cv.size.y), Color("#3d1b18"), 3.0)
		var floor_y: float = cv.end.y
		# --- Thomas Wayne: traje oscuro, corbata granate, pelo castaño y bigote
		var tx: float = px - 52.0
		draw_colored_polygon(PackedVector2Array([Vector2(tx - 72, floor_y), Vector2(tx - 66, -440), Vector2(tx - 42, -462), Vector2(tx - 14, -468), Vector2(tx + 14, -468), Vector2(tx + 42, -462), Vector2(tx + 64, -440), Vector2(tx + 68, floor_y)]), Color("#16181d"))
		draw_colored_polygon(PackedVector2Array([Vector2(tx - 15, -467), Vector2(tx, -428), Vector2(tx + 15, -467)]), Color("#d8d1c2"))
		draw_colored_polygon(PackedVector2Array([Vector2(tx - 5, -462), Vector2(tx + 5, -462), Vector2(tx + 7, -420), Vector2(tx, -410), Vector2(tx - 7, -420)]), Color("#4a1c24"))
		draw_line(Vector2(tx - 15, -467), Vector2(tx - 4, -404), Color("#0c0d10"), 3.0)
		draw_line(Vector2(tx + 15, -467), Vector2(tx + 4, -404), Color("#0c0d10"), 3.0)
		draw_line(Vector2(tx - 64, -440), Vector2(tx - 42, -461), Color(0.85, 0.7, 0.45, 0.35), 2.0)
		draw_rect(Rect2(tx - 11, -486, 22, 22), Color("#a8826a"))
		_ell(Vector2(tx - 23, -512), 4.5, 8.0, Color("#b08a70"))
		_ell(Vector2(tx, -514), 23.0, 29.0, Color("#c29b7f"))
		_ell(Vector2(tx + 9, -511), 14.0, 25.0, Color(0.25, 0.14, 0.1, 0.22))
		_ell(Vector2(tx - 8, -522), 8.0, 10.0, Color(1.0, 0.9, 0.78, 0.12))
		draw_colored_polygon(PackedVector2Array([Vector2(tx - 24, -514), Vector2(tx - 25, -530), Vector2(tx - 16, -545), Vector2(tx, -549), Vector2(tx + 16, -545), Vector2(tx + 25, -530), Vector2(tx + 24, -516), Vector2(tx + 18, -532), Vector2(tx - 4, -538), Vector2(tx - 18, -530)]), Color("#2b1c13"))
		draw_line(Vector2(tx - 6, -548), Vector2(tx - 10, -536), Color("#1a110b"), 2.0)
		for sx in [-1.0, 1.0]:
			draw_line(Vector2(tx + sx * 4, -523), Vector2(tx + sx * 14, -524), Color("#2b1c13"), 2.5)
			draw_circle(Vector2(tx + sx * 9, -517), 2.2, Color("#2a1e18"))
		draw_polyline(PackedVector2Array([Vector2(tx + 1, -516), Vector2(tx + 3, -503), Vector2(tx - 2, -501)]), Color("#8a604a"), 1.5)
		draw_colored_polygon(PackedVector2Array([Vector2(tx - 11, -497), Vector2(tx, -500), Vector2(tx + 11, -497), Vector2(tx + 9, -493), Vector2(tx, -495), Vector2(tx - 9, -493)]), Color("#2b1c13"))
		draw_line(Vector2(tx - 6, -489), Vector2(tx + 6, -489), Color("#7a4a3a"), 2.0)
		# --- Martha Wayne: vestido ciruela, pelo recogido castaño rojizo y perlas
		var mx: float = px + 52.0
		_ell(Vector2(mx + 4, -528), 27.0, 30.0, Color("#4a2216"))
		_ell(Vector2(mx + 18, -550), 13.0, 12.0, Color("#4a2216"))
		draw_colored_polygon(PackedVector2Array([Vector2(mx - 64, floor_y), Vector2(mx - 60, -436), Vector2(mx - 38, -456), Vector2(mx - 18, -460), Vector2(mx, -444), Vector2(mx + 18, -460), Vector2(mx + 38, -456), Vector2(mx + 58, -436), Vector2(mx + 62, floor_y)]), Color("#3b2230"))
		draw_line(Vector2(mx + 56, -436), Vector2(mx + 60, floor_y), Color(0.0, 0.0, 0.0, 0.35), 6.0)
		draw_colored_polygon(PackedVector2Array([Vector2(mx - 18, -460), Vector2(mx - 9, -486), Vector2(mx + 9, -486), Vector2(mx + 18, -460), Vector2(mx, -444)]), Color("#c9a389"))
		_ell(Vector2(mx, -517), 21.0, 27.0, Color("#d2ad93"))
		_ell(Vector2(mx + 8, -514), 12.0, 23.0, Color(0.25, 0.13, 0.1, 0.18))
		draw_colored_polygon(PackedVector2Array([Vector2(mx - 22, -514), Vector2(mx - 22, -532), Vector2(mx - 10, -545), Vector2(mx + 8, -547), Vector2(mx + 22, -536), Vector2(mx + 22, -518), Vector2(mx + 12, -534), Vector2(mx - 8, -536)]), Color("#56281a"))
		for sx in [-1.0, 1.0]:
			draw_line(Vector2(mx + sx * 4, -524), Vector2(mx + sx * 13, -526), Color("#3a1d12"), 2.0)
			draw_circle(Vector2(mx + sx * 8.5, -519), 2.0, Color("#2a1e18"))
			draw_circle(Vector2(mx + sx * 21, -506), 2.4, Color("#efe9dc"))
		draw_polyline(PackedVector2Array([Vector2(mx + 1, -518), Vector2(mx + 2, -506), Vector2(mx - 2, -504)]), Color("#9a6c56"), 1.3)
		draw_colored_polygon(PackedVector2Array([Vector2(mx - 7, -494), Vector2(mx, -496), Vector2(mx + 7, -494), Vector2(mx, -490)]), Color("#8c3a3a"))
		for i in 11:
			var a: float = lerpf(0.25, PI - 0.25, float(i) / 10.0)
			draw_circle(Vector2(mx + cos(a) * 16.0, -472 + sin(a) * 12.0), 2.6, Color("#efe9dc"))
		# barniz cálido, viñeta y craquelado
		draw_rect(cv, Color(0.85, 0.6, 0.3, 0.05))
		for i in 6:
			draw_rect(cv.grow(-float(i) * 3.0), Color(0.0, 0.0, 0.0, 0.16 - i * 0.025), false, 3.0)
		var rr := RandomNumberGenerator.new()
		rr.seed = 1990
		for i in 9:
			var p0 := cv.position + Vector2(rr.randf() * cv.size.x, rr.randf() * cv.size.y)
			draw_line(p0, p0 + Vector2(rr.randf_range(-14, 14), rr.randf_range(-10, 10)), Color(0.0, 0.0, 0.0, 0.12), 1.0)
		# placa grabada
		draw_rect(Rect2(px - 96, -356, 192, 22), gold.darkened(0.3))
		draw_rect(Rect2(px - 96, -356, 192, 22), gold.lightened(0.05), false, 1.5)
		draw_string(UIKit.mono_font(), Vector2(px - 90, -340), "THOMAS Y MARTHA WAYNE", HORIZONTAL_ALIGNMENT_CENTER, 180, 11, Color("#2a1d10"))

	func _window(p: Vector2) -> void:
		var r := Rect2(p, Vector2(260, 520))
		var sky: Color = Color("#0a1020").lerp(Color("#8fa6c8"), _flash * 0.6)
		draw_rect(r, sky)
		# lluvia contra el cristal
		var rr := RandomNumberGenerator.new()
		rr.seed = int(p.x)
		for i in 26:
			var x: float = r.position.x + rr.randf() * r.size.x
			var y0: float = fmod(rr.randf() * r.size.y + _t * rr.randf_range(380.0, 620.0), r.size.y)
			draw_line(Vector2(x, r.position.y + y0), Vector2(x - 3.0, r.position.y + minf(y0 + 26.0, r.size.y)), Color(0.7, 0.78, 0.9, 0.35), 1.5)
		# silueta de la ciudad a lo lejos
		draw_rect(Rect2(r.position + Vector2(0, 400), Vector2(260, 120)), Color("#05070c"))
		for i in 6:
			draw_rect(Rect2(r.position + Vector2(10 + i * 42.0, 360 - (i % 3) * 30.0), Vector2(30, 160)), Color("#06090f"))
		draw_rect(r, Color("#3a2a1e"), false, 10.0)
		draw_line(r.position + Vector2(130, 0), r.position + Vector2(130, 520), Color("#3a2a1e"), 6.0)
		draw_line(r.position + Vector2(0, 260), r.position + Vector2(260, 260), Color("#3a2a1e"), 6.0)


class Rug:
	extends Node2D
	## Alfombra persa del vestíbulo.

	func _ready() -> void:
		z_index = -1

	func _draw() -> void:
		draw_rect(Rect2(0, -14, 2300, 12), Color("#3a1414"))
		draw_rect(Rect2(0, -14, 2300, 3), Color("#C9A24B").darkened(0.45))
		var x: float = 30.0
		while x < 2270.0:
			draw_rect(Rect2(x, -10, 18, 6), Color("#5a2a1a"))
			x += 60.0


class Chandelier:
	extends Node2D
	## Lámpara de araña: luz cálida que baña el vestíbulo.
	var light: PointLight2D

	func _ready() -> void:
		z_index = -1
		light = PointLight2D.new()
		light.texture = FX.radial_texture()
		light.texture_scale = 7.0
		light.energy = 1.1
		light.color = Color(1.0, 0.78, 0.5)
		light.position = Vector2(0, 40)
		add_child(light)

	func _draw() -> void:
		var gold := Color("#C9A24B")
		draw_line(Vector2(0, -400), Vector2(0, 0), Color("#1a1612"), 3.0)
		draw_arc(Vector2(0, 10), 60.0, 0.0, PI, 20, gold.darkened(0.3), 4.0)
		for i in 7:
			var a: float = PI * float(i) / 6.0
			var p := Vector2(cos(a) * 60.0, 10.0 + sin(a) * 60.0 * 0.4)
			draw_circle(p + Vector2(0, -12), 5.0, Color(1.0, 0.85, 0.55, 0.95))
			draw_circle(p + Vector2(0, -12), 14.0, Color(1.0, 0.8, 0.5, 0.12))


class Fireplace:
	extends Node2D
	## Fuego de la chimenea: luz parpadeante y brasas.
	var light: PointLight2D
	var _t: float = 0.0

	func _ready() -> void:
		z_index = -2
		light = PointLight2D.new()
		light.texture = FX.radial_texture()
		light.texture_scale = 5.5
		light.color = Color(1.0, 0.55, 0.25)
		light.position = Vector2(0, -80)
		add_child(light)

	func _process(delta: float) -> void:
		_t += delta
		light.energy = 1.0 + 0.25 * sin(_t * 9.0) + 0.15 * sin(_t * 23.0)
		queue_redraw()

	func _draw() -> void:
		var base := Vector2(0, -20)
		# resplandor del hogar
		for i in 5:
			draw_circle(base + Vector2(0, -40), 125.0 - i * 22.0, Color(1.0, 0.42, 0.1, 0.035 + i * 0.012))
		# llamas en tres capas (rojo exterior, naranja, amarillo) con lenguas que se mecen
		var cols: Array = [Color(0.78, 0.18, 0.05, 0.8), Color(1.0, 0.48, 0.1, 0.88), Color(1.0, 0.8, 0.32, 0.92)]
		var scl: Array = [1.0, 0.7, 0.42]
		for layer in 3:
			var k: float = scl[layer]
			for i in 6:
				var x: float = base.x - 75.0 + i * 30.0
				var h: float = (72.0 + 32.0 * sin(_t * 6.3 + i * 1.9) + 12.0 * sin(_t * 15.0 + i * 0.7)) * k
				var w: float = 24.0 - layer * 5.0
				var sw: float = sin(_t * 4.1 + i * 2.3) * 9.0 * k
				var by: float = base.y - 4.0
				draw_colored_polygon(PackedVector2Array([Vector2(x - w, by), Vector2(x - w * 0.62, by - h * 0.36), Vector2(x - w * 0.25 + sw * 0.5, by - h * 0.72),
					Vector2(x + sw, by - h), Vector2(x + w * 0.3 + sw * 0.5, by - h * 0.66), Vector2(x + w * 0.62, by - h * 0.3), Vector2(x + w, by)]), cols[layer])
		# leños cruzados y brasas
		draw_colored_polygon(PackedVector2Array([Vector2(-96, -10), Vector2(72, -26), Vector2(78, -12), Vector2(-92, 4)]), Color("#3a2414"))
		draw_colored_polygon(PackedVector2Array([Vector2(-72, -26), Vector2(96, -10), Vector2(92, 4), Vector2(-78, -12)]), Color("#2e1c10"))
		for i in 12:
			var ex: float = -84.0 + i * 15.0
			var a: float = 0.45 + 0.4 * sin(_t * 5.0 + i * 1.3)
			draw_circle(Vector2(ex, -8.0 + sin(i * 2.1) * 4.0), 3.0, Color(1.0, 0.45, 0.1, a))
		# chispas que suben por el tiro
		for i in 10:
			var p: float = fmod(_t * 55.0 + i * 37.0, 170.0)
			var sx: float = -60.0 + fmod(i * 53.0, 120.0) + sin(_t * 3.0 + i) * 10.0
			draw_circle(Vector2(sx, base.y - 24.0 - p), 1.6, Color(1.0, 0.72, 0.3, 1.0 - p / 170.0))
		draw_rect(Rect2(base.x - 100, base.y, 200, 12), Color("#2a1a10"))
