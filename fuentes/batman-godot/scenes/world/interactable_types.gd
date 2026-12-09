class_name InteractableTypes
extends RefCounted
## Tipos concretos de interactuables del East End.


class FuseBox:
	extends Interactable
	var lamps: Array = []
	var noise_radius: float = 900.0
	var on_cut: Callable

	func _init() -> void:
		label = "Sabotear caja de fusibles"
		hold = 1.0
		reach = 120.0

	func interact(p: Node2D) -> void:
		enabled = false
		for l in lamps:
			if is_instance_valid(l):
				l.call("set_powered", false)
		FX.sparks(get_parent(), global_position + Vector2(0, -90))
		AudioManager.play("spark", global_position)
		GameState.make_noise(global_position, noise_radius, "apagón")
		GameState.toast.emit("SUMINISTRO ELÉCTRICO CORTADO")
		if on_cut.is_valid():
			on_cut.call()
		super.interact(p)

	func _draw() -> void:
		draw_rect(Rect2(-22, -130, 44, 64), Color("#2a2d33"))
		draw_rect(Rect2(-22, -130, 44, 64), Color("#3c4048"), false, 2.0)
		draw_line(Vector2(0, -66), Vector2(0, 0), Color("#1a1c20"), 4.0)
		var led := Color("#DC2626") if enabled else Color(0.2, 0.2, 0.2)
		if enabled and int(_t * 2.0) % 2 == 0:
			led = led.lightened(0.3)
		draw_circle(Vector2(12, -120), 3.0, led)
		draw_line(Vector2(-14, -110), Vector2(4, -110), Color("#C9A24B").darkened(0.4), 2.0)
		if GameState.detective_mode and enabled:
			draw_rect(Rect2(-28, -136, 56, 76), Color(0.56, 0.7, 0.77, 0.8), false, 2.0)
			draw_string(UIKit.mono_font(), Vector2(-60, -146), "CIRCUITO · FAROLAS", HORIZONTAL_ALIGNMENT_CENTER, 120, 13, Color("#8FB3C4"))
			for l in lamps:
				if is_instance_valid(l):
					var lp: Vector2 = to_local((l as Node2D).global_position + (l as StreetLamp).head_pos())
					draw_dashed_line(Vector2(0, -100), lp, Color(0.56, 0.7, 0.77, 0.35), 2.0, 10.0)


class Clue:
	extends Interactable
	var clue_id: String = ""
	var look: String = "casings"
	var scanned: bool = false
	var on_scanned: Callable

	func _init() -> void:
		label = "Analizar prueba"
		hold = 1.3
		reach = 130.0
		needs_detective = true

	func interact(p: Node2D) -> void:
		scanned = true
		enabled = false
		GameState.add_clue(clue_id)
		AudioManager.play("scan_done")
		if on_scanned.is_valid():
			on_scanned.call(clue_id)
		super.interact(p)

	func _draw() -> void:
		var det: bool = GameState.detective_mode
		match look:
			"casings":
				for i in 4:
					var x: float = -18.0 + i * 11.0
					draw_rect(Rect2(x, -5 - (i % 2) * 2, 7, 4), Color(0.6, 0.5, 0.25, 0.9 if det else 0.5))
			"blood":
				var a: float = 0.85 if det else 0.35
				draw_circle(Vector2(0, -2), 14.0, Color(0.35, 0.03, 0.03, a))
				for i in 6:
					draw_circle(Vector2(26 + i * 22, -2 + (i % 2) * 2), 4.0 - i * 0.4, Color(0.35, 0.03, 0.03, a * 0.8))
			"phone":
				draw_rect(Rect2(-12, -6, 24, 6), Color("#111316"))
				if int(_t * 1.5) % 2 == 0:
					draw_rect(Rect2(-9, -6, 18, 3), Color(0.4, 0.5, 0.6, 0.8))
			"papers":
				# manifiesto de carga con un sello del GCPD
				draw_rect(Rect2(-16, -10, 32, 8), Color(0.82, 0.8, 0.72, 0.9 if det else 0.55))
				draw_rect(Rect2(-12, -14, 26, 6), Color(0.75, 0.73, 0.66, 0.85 if det else 0.5))
				draw_circle(Vector2(6, -10), 4.0, Color(0.2, 0.32, 0.6, 0.9 if det else 0.4))
			"rifle":
				# fusil de asalto con la etiqueta del depósito de pruebas
				draw_line(Vector2(-34, -6), Vector2(30, -9), Color("#15161a"), 5.0)
				draw_line(Vector2(-34, -6), Vector2(-46, -2), Color("#2a2018"), 7.0)
				draw_rect(Rect2(-6, -14, 14, 8), Color(0.85, 0.75, 0.25, 0.9 if det else 0.45))
			"radio":
				# radio policial sintonizada en la frecuencia del puerto
				draw_rect(Rect2(-8, -26, 16, 26), Color("#16181c"))
				draw_line(Vector2(4, -26), Vector2(6, -44), Color("#2a2d33"), 2.0)
				if int(_t * 2.0) % 2 == 0:
					draw_circle(Vector2(0, -20), 2.5, Color(0.36, 0.56, 0.84, 0.9))
			"hole":
				if det:
					draw_circle(Vector2.ZERO, 6.0, Color(0.02, 0.02, 0.02))
					for i in 5:
						var ang: float = TAU * i / 5.0
						draw_line(Vector2(cos(ang), sin(ang)) * 6.0, Vector2(cos(ang), sin(ang)) * 14.0, Color(0.05, 0.05, 0.05), 1.5)
		if det and not scanned:
			var pulse: float = 0.5 + 0.5 * sin(_t * 4.0)
			var c := Color("#C9A24B")
			c.a = 0.4 + 0.5 * pulse
			draw_arc(Vector2(0, -6), 30.0 + pulse * 6.0, 0, TAU, 32, c, 2.0, true)
			draw_string(UIKit.mono_font(), Vector2(-80, -48), "PRUEBA SIN ANALIZAR", HORIZONTAL_ALIGNMENT_CENTER, 160, 13, c)
		elif det and scanned:
			draw_arc(Vector2(0, -6), 24.0, 0, TAU, 24, Color(0.56, 0.7, 0.77, 0.5), 1.5, true)
			var info: Dictionary = GameState.CLUES.get(clue_id, {})
			draw_string(UIKit.mono_font(), Vector2(-100, -44), String(info.get("title", "")).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 200, 13, Color("#8FB3C4"))


class Document:
	extends Interactable
	var doc_id: String = ""

	func _init() -> void:
		label = "Recoger expediente"
		hold = 0.0
		reach = 100.0

	func interact(p: Node2D) -> void:
		GameState.add_document(doc_id)
		AudioManager.play("ui_select")
		super.interact(p)
		queue_free()

	func _draw() -> void:
		var bob: float = sin(_t * 2.5) * 3.0
		draw_rect(Rect2(-16, -26 + bob, 32, 22), Color("#2b2418"))
		draw_rect(Rect2(-16, -26 + bob, 32, 22), Color("#C9A24B").darkened(0.3), false, 1.5)
		draw_line(Vector2(-10, -18 + bob), Vector2(8, -18 + bob), Color(0.7, 0.65, 0.5, 0.6), 1.0)
		draw_line(Vector2(-10, -12 + bob), Vector2(4, -12 + bob), Color(0.7, 0.65, 0.5, 0.6), 1.0)
		var g: float = 0.3 + 0.3 * sin(_t * 3.0)
		draw_circle(Vector2(0, -15 + bob), 26.0, Color(0.79, 0.63, 0.29, g * 0.15))


class VentEntry:
	extends Interactable
	var path: PackedVector2Array = PackedVector2Array()

	func _init() -> void:
		label = "Entrar en el conducto"
		hold = 0.0
		reach = 100.0

	func interact(p: Node2D) -> void:
		if p.has_method("enter_vent"):
			p.call("enter_vent", path)
		GameState.flags["ruta"] = "conducto"
		super.interact(p)

	func _draw() -> void:
		draw_rect(Rect2(-36, -70, 72, 50), Color("#1a1c20"))
		for i in 6:
			draw_line(Vector2(-32, -64 + i * 8), Vector2(32, -64 + i * 8), Color("#2c3037"), 2.0)
		draw_rect(Rect2(-36, -70, 72, 50), Color("#33373e"), false, 2.0)
		if GameState.detective_mode:
			draw_rect(Rect2(-40, -74, 80, 58), Color(0.56, 0.7, 0.77, 0.8), false, 2.0)
			for i in range(1, path.size()):
				draw_dashed_line(to_local(path[i - 1]), to_local(path[i]), Color(0.56, 0.7, 0.77, 0.4), 2.0, 12.0)


class WeakWallCharge:
	extends Interactable
	var wall: SolidBlock

	func _init() -> void:
		label = "Aplicar gel explosivo"
		hold = 0.9
		reach = 140.0
		needs_detective = false

	func interact(p: Node2D) -> void:
		enabled = false
		GameState.toast.emit("CARGA COLOCADA · APÁRTATE")
		AudioManager.play("hack", global_position)
		super.interact(p)
		var t := get_tree().create_timer(1.8)
		t.timeout.connect(_detonate)

	func _detonate() -> void:
		if is_instance_valid(wall):
			wall.destroy()
		AudioManager.play("explosion", global_position)
		GameState.shake(18.0, 0.5)
		GameState.make_noise(global_position, 1600.0, "explosión")
		GameState.add_fear(10.0)
		GameState.flags["ruta"] = "explosiva"

	func _draw() -> void:
		if not enabled and is_instance_valid(wall) and not wall.destroyed:
			var blink: bool = int(_t * 8.0) % 2 == 0
			draw_circle(Vector2(0, -60), 6.0, Color("#DC2626") if blink else Color(0.3, 0.05, 0.05))


class SecurityCamera:
	extends Interactable
	var watch_from: float = 0.0
	var range_len: float = 560.0
	var base_angle: float = PI * 0.75
	var sweep: float = 0.45
	var hacked: bool = false
	var alarm_cd: float = 0.0
	var detect_level: float = 0.0
	var player_ref: Node2D

	func _init() -> void:
		label = "Hackear cámara"
		hold = 1.4
		reach = 300.0

	func can_interact(p: Node2D) -> bool:
		if hacked:
			return false
		var d: Vector2 = p.global_position - global_position
		return absf(d.x) < 260.0 and d.y > 0.0 and d.y < 600.0

	func interact(p: Node2D) -> void:
		hacked = true
		enabled = false
		AudioManager.play("hack", global_position)
		GameState.toast.emit("CÁMARA EN BUCLE")
		GameState.add_intelligence(1)
		super.interact(p)

	func current_angle() -> float:
		return base_angle + sin(_t * 0.7) * sweep

	func _physics_process(delta: float) -> void:
		alarm_cd = maxf(0.0, alarm_cd - delta)
		if hacked or player_ref == null or not is_instance_valid(player_ref):
			return
		var d: Vector2 = player_ref.global_position + Vector2(0, -100) - global_position
		var ang: float = current_angle()
		var vis: float = float(player_ref.call("get_visibility"))
		var seen: bool = d.length() < range_len and absf(wrapf(d.angle() - ang, -PI, PI)) < 0.33 and vis > 0.15
		if seen:
			detect_level = minf(1.0, detect_level + delta * 1.6 * vis)
		else:
			detect_level = maxf(0.0, detect_level - delta * 0.6)
		if detect_level >= 1.0 and alarm_cd <= 0.0:
			alarm_cd = 8.0
			detect_level = 0.0
			AudioManager.play("alert", global_position)
			GameState.toast.emit("¡LA CÁMARA TE HA DETECTADO!")
			for e in get_tree().get_nodes_in_group("enemies"):
				var en: Node2D = e
				if en.global_position.distance_to(global_position) < 1400.0:
					en.call("hear_noise", player_ref.global_position, 99999.0, "cámara")
					en.call("become_nervous", global_position)

	func _draw() -> void:
		draw_line(Vector2(0, 0), Vector2(0, -24), Color("#23262c"), 4.0)
		var ang: float = current_angle()
		var dir := Vector2(cos(ang), sin(ang))
		draw_set_transform(Vector2.ZERO, ang, Vector2.ONE)
		draw_rect(Rect2(-6, -10, 34, 20), Color("#2c3038"))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var led := Color(0.56, 0.7, 0.77) if hacked else (Color("#DC2626") if int(_t * 3.0) % 2 == 0 else Color(0.4, 0.05, 0.05))
		draw_circle(dir * 30.0, 4.0, led)
		if not hacked:
			var a1: float = ang - 0.33
			var a2: float = ang + 0.33
			var col := Color(0.86, 0.15, 0.15, 0.07 + detect_level * 0.18)
			draw_colored_polygon(PackedVector2Array([dir * 24.0, Vector2(cos(a1), sin(a1)) * range_len, Vector2(cos(a2), sin(a2)) * range_len]), col)
			if detect_level > 0.0:
				draw_arc(Vector2(0, -44), 12.0, -PI * 0.5, -PI * 0.5 + TAU * detect_level, 20, Color("#DC2626"), 3.0, true)
