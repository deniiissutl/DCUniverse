class_name Prop
extends Actor
## Elementos del escenario del simulador:
##   barrier   barrera energética (solo cede a golpes pesados que demuelen)
##   generator generador del campo inhibidor (se apaga a distancia)
##   ring      anillo del circuito de vuelo
##   mine      mina de entrenamiento (obstáculo del circuito; se puede derribar)
##   crystal   cristal de memoria del Cuerpo (exploración)

var kind: String = "barrier"
var hp: float = 50.0
var dead: bool = false
var t: float = 0.0
var flash: float = 0.0
var taken: bool = false
var missed: bool = false
var hinted: bool = false


func _ready() -> void:
	draw_shadow = kind in ["generator", "crystal", "mine"]
	shadow_r = 40.0
	if kind == "ring" or kind == "mine":
		draw_shadow = false
	sync_pos()


func is_target() -> bool:
	return not dead and kind in ["barrier", "generator", "mine"]


func box() -> Array:
	match kind:
		"barrier":
			return [wx - 34.0, wx + 34.0, wz, 160.0, 0.0, 900.0]
		"generator":
			return [wx - 45.0, wx + 45.0, wz, 60.0, alt + 120.0, alt + 330.0]
		"mine":
			return [wx - 40.0, wx + 40.0, wz, 60.0, alt - 40.0, alt + 40.0]
		"crystal":
			return [wx - 30.0, wx + 30.0, wz, 40.0, alt - 30.0, alt + 50.0]
	return [wx - 20.0, wx + 20.0, wz, 40.0, alt - 120.0, alt + 120.0]


func take_hit(info: Dictionary) -> bool:
	if dead:
		return false
	flash = 1.0
	match kind:
		"barrier":
			var demolish: bool = bool(info.get("breaks_guard", false)) or (bool(info.get("heavy", false)) and int(info.get("c", -1)) == 5)
			if demolish:
				hp -= float(info.get("dmg", 10.0))
				level.burst("guard", wx, wz, 160.0, Color(0.5, 1.0, 0.7), 1.6)
				level.shake(10.0)
				if hp <= 0.0:
					dead = true
					level.on_barrier_broken(self)
			else:
				level.burst("guard", wx, wz, 140.0, Color(0.5, 1.0, 0.7), 0.6)
				Sfx.play("block", -6.0, 0.1, 0.8)
				if not hinted:
					hinted = true
					level.on_barrier_bounce()
		"generator", "mine":
			hp -= float(info.get("dmg", 10.0))
			level.burst("spark", wx, wz, alt + (200.0 if kind == "generator" else 0.0), Color(1.0, 0.85, 0.3), 1.0)
			if hp <= 0.0:
				dead = true
				level.burst("boom", wx, wz, alt + (220.0 if kind == "generator" else 0.0), Color(1.0, 0.75, 0.3), 1.2)
				Sfx.play("explode", -4.0)
				if kind == "generator":
					level.on_generator_down(self)
				else:
					level.add_score("flight", 60)
	return true


func _process(delta: float) -> void:
	t += delta
	flash = maxf(0.0, flash - delta * 4.0)
	if dead and kind != "barrier":
		queue_free()
		return
	if dead and kind == "barrier":
		modulate.a = maxf(0.0, modulate.a - delta * 2.0)
		if modulate.a <= 0.0:
			queue_free()
	sync_pos()


func _draw() -> void:
	super()
	var g: Texture2D = RigBase.sprite("res://assets/art/glow.png")
	match kind:
		"barrier":
			# muro de energía hexagonal que ocupa toda la profundidad (de lado)
			var top: float = -880.0
			var a: float = 0.55 + 0.15 * sin(t * 3.0)
			var pts := PackedVector2Array([Vector2(-30, -130), Vector2(30, 130), Vector2(30, top + 130), Vector2(-30, top - 130)])
			draw_colored_polygon(pts, Color(0.3, 1.0, 0.55, 0.16 * a + flash * 0.3))
			for i in 18:
				var y: float = -i * 50.0
				draw_line(Vector2(-30, y - 130), Vector2(30, y + 130), Color(0.6, 1.0, 0.75, 0.35 * a), 2.0, true)
			draw_line(Vector2(-30, -130), Vector2(-30, top - 130), Color(0.7, 1.0, 0.8, 0.9), 4.0, true)
			draw_line(Vector2(30, 130), Vector2(30, top + 130), Color(0.7, 1.0, 0.8, 0.9), 4.0, true)
			# pilones de los extremos
			for e in [Vector2(-30, -130), Vector2(30, 130)]:
				draw_rect(Rect2(e + Vector2(-16, -60), Vector2(32, 60)), Color("#0d2a1c"))
				draw_circle(e + Vector2(0, -62), 10.0, Color(0.6, 1.0, 0.75))
		"generator":
			var base := Vector2(0, -alt / maxf(depth_scale(), 0.01))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var p0 := Vector2(0, 0)
			draw_line(p0, p0 + Vector2(0, -alt - 120.0), Color("#1d2421"), 18.0)
			var c := Vector2(0, -alt - 230.0)
			draw_rect(Rect2(c + Vector2(-48, 70), Vector2(96, 40)), Color("#20262a"))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-40, 70), c + Vector2(40, 70), c + Vector2(24, -70), c + Vector2(-24, -70)]), Color("#2b3238").lerp(Color.WHITE, flash * 0.4))
			var pulse: float = 0.6 + 0.4 * sin(t * 7.0)
			draw_circle(c, 26.0, Color(1.0, 0.85, 0.3, pulse))
			draw_circle(c, 12.0, Color(1, 1, 0.9))
			if g != null:
				draw_texture_rect(g, Rect2(c - Vector2(110, 110), Vector2(220, 220)), false, Color(1.0, 0.85, 0.3, 0.5 * pulse))
			# barra de vida mínima
			var k: float = clampf(hp / 40.0, 0.0, 1.0)
			draw_rect(Rect2(c + Vector2(-40, -100), Vector2(80, 6)), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(c + Vector2(-40, -100), Vector2(80 * k, 6)), Color(1.0, 0.85, 0.3))
			base = base
		"ring":
			var col := Color(0.55, 1.0, 0.7) if not taken else Color(1, 1, 1)
			var a2: float = 1.0 if not taken else clampf(1.0 - (t - float(get_meta("tt", t))) * 3.0, 0.0, 1.0)
			if missed:
				col = Color(1.0, 0.4, 0.35)
				a2 = 0.5
			var s2: float = 1.0 + (0.4 * (t - float(get_meta("tt", t))) if taken else 0.0)
			if g != null and Game.perf() < 2:
				draw_texture_rect(g, Rect2(Vector2(-160, -160) * s2, Vector2(320, 320) * s2), false, Color(col, 0.25 * a2))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.4 * s2, 1.0 * s2))
			draw_arc(Vector2.ZERO, 120.0, 0, TAU, 40, Color(col, a2), 18.0, true)
			draw_arc(Vector2.ZERO, 120.0, 0, TAU, 40, Color(1, 1, 1, a2 * 0.8), 6.0, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"mine":
			var r: float = 30.0
			for i in 8:
				var an: float = i * TAU / 8.0 + t
				draw_line(Vector2(cos(an), sin(an)) * r * 0.6, Vector2(cos(an), sin(an)) * r * 1.5, Color("#2a2a2e"), 6.0)
			draw_circle(Vector2.ZERO, r, Color("#18181c").lerp(Color.WHITE, flash * 0.5))
			draw_circle(Vector2.ZERO, r * 0.45, Color(1.0, 0.8, 0.2, 0.6 + 0.4 * sin(t * 9.0)))
			draw_arc(Vector2.ZERO, r, 0, TAU, 24, Color(1.0, 0.8, 0.2, 0.8), 3.0)
		"crystal":
			if taken:
				return
			var bob: float = sin(t * 2.5) * 8.0
			var c2 := Vector2(0, bob)
			if g != null:
				draw_texture_rect(g, Rect2(c2 - Vector2(90, 90), Vector2(180, 180)), false, Color(0.5, 1.0, 0.7, 0.5))
			var pts2 := PackedVector2Array([c2 + Vector2(0, -36), c2 + Vector2(18, 0), c2 + Vector2(0, 30), c2 + Vector2(-18, 0)])
			draw_colored_polygon(pts2, Color(0.6, 1.0, 0.75, 0.85))
			draw_polyline(pts2 + PackedVector2Array([pts2[0]]), Color(1, 1, 1, 0.9), 2.0, true)
			draw_line(c2 + Vector2(0, -36), c2 + Vector2(0, 30), Color(1, 1, 1, 0.6), 1.5)
