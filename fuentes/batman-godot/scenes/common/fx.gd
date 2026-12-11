class_name FX
extends RefCounted
## Utilidades de efectos visuales: texturas procedurales y partículas puntuales.

static var _radial: GradientTexture2D
static var _streak: ImageTexture
static var _streak_solid: ImageTexture
static var _soft: GradientTexture2D


static func radial_texture() -> GradientTexture2D:
	if _radial == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.25, Color(1, 1, 1, 0.75))
		g.add_point(0.6, Color(1, 1, 1, 0.22))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.width = 256
		t.height = 256
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		_radial = t
	return _radial


static func soft_texture() -> GradientTexture2D:
	if _soft == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.width = 64
		t.height = 64
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		_soft = t
	return _soft


static func streak_texture() -> ImageTexture:
	if _streak == null:
		var img := Image.create(2, 28, false, Image.FORMAT_RGBA8)
		for y in 28:
			var a: float = float(y) / 27.0
			for x in 2:
				img.set_pixel(x, y, Color(1, 1, 1, a * a))
		_streak = ImageTexture.create_from_image(img)
	return _streak


## Perfil «Aula / Sin GPU»: trazo de lluvia opaco y corto, sin degradado de
## alfa (menos píxeles semitransparentes que mezclar por CPU).
static func streak_solid_texture() -> ImageTexture:
	if _streak_solid == null:
		var img := Image.create(2, 16, false, Image.FORMAT_RGBA8)
		img.fill(Color(1, 1, 1, 1))
		_streak_solid = ImageTexture.create_from_image(img)
	return _streak_solid


static func burst(parent: Node, pos: Vector2, color: Color, amount: int = 14, speed: float = 380.0, life: float = 0.45, size: float = 4.0, gravity: float = 900.0) -> void:
	if parent == null:
		return
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = false
	# chispas según el perfil gráfico (Medio 45 %, Aula 10 %)
	p.amount = maxi(2, int(round(amount * GameState.particle_scale())))
	p.lifetime = life
	p.explosiveness = 0.95
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector2(0, gravity)
	p.scale_amount_min = size * 0.5
	p.scale_amount_max = size
	p.color = color
	if not GameState.aula_gfx():
		var ramp := Gradient.new()
		ramp.set_color(0, color)
		ramp.set_color(1, Color(color.r, color.g, color.b, 0.0))
		p.color_ramp = ramp
	p.global_position = pos
	p.z_index = 30
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


## Destello aditivo breve en el punto de impacto («game juice»).
static func flash(parent: Node, pos: Vector2, size: float = 1.0, col: Color = Color(0.85, 0.92, 1.0)) -> void:
	if parent == null or GameState.low_gfx():
		return   # Modo Rendimiento: sin destellos aditivos
	var s := Sprite2D.new()
	s.texture = radial_texture()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = m
	s.modulate = Color(col.r, col.g, col.b, 0.9)
	s.global_position = pos
	s.scale = Vector2.ONE * 0.12 * size
	s.z_index = 32
	parent.add_child(s)
	var t := s.create_tween().set_parallel(true)
	t.tween_property(s, "scale", Vector2.ONE * 0.55 * size, 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(s, "modulate:a", 0.0, 0.16)
	t.chain().tween_callback(s.queue_free)


static func sparks(parent: Node, pos: Vector2) -> void:
	burst(parent, pos, Color(1.0, 0.78, 0.4), 18, 520.0, 0.5, 3.0, 1300.0)


static func hit(parent: Node, pos: Vector2, heavy: bool = false) -> void:
	burst(parent, pos, Color(0.85, 0.92, 1.0, 0.9), 10 if not heavy else 20, 420.0 if not heavy else 650.0, 0.25, 4.0, 200.0)
	flash(parent, pos, 1.3 if heavy else 0.8)
	if heavy:
		# gotas de sudor y lluvia despedidas por el impacto
		burst(parent, pos, Color(0.6, 0.7, 0.82, 0.7), 16, 520.0, 0.5, 2.5, 1400.0)
	var ring := HitRing.new()
	ring.global_position = pos
	ring.big = heavy
	parent.add_child(ring)


static func dust(parent: Node, pos: Vector2) -> void:
	burst(parent, pos, Color(0.55, 0.6, 0.68, 0.5), 10, 160.0, 0.6, 7.0, -40.0)


static func explosion(parent: Node, pos: Vector2) -> void:
	burst(parent, pos, Color(1.0, 0.6, 0.2), 40, 900.0, 0.9, 9.0, 600.0)
	burst(parent, pos, Color(0.25, 0.25, 0.28, 0.8), 30, 300.0, 2.2, 22.0, -80.0)
	var l := PointLight2D.new()
	l.texture = radial_texture()
	l.texture_scale = 6.0
	l.energy = 3.5
	l.color = Color(1.0, 0.6, 0.3)
	l.global_position = pos
	parent.add_child(l)
	var t := l.create_tween()
	t.tween_property(l, "energy", 0.0, 0.9)
	t.tween_callback(l.queue_free)
	var ring := HitRing.new()
	ring.global_position = pos
	ring.big = true
	ring.max_r = 260.0
	ring.col = Color(1.0, 0.75, 0.45)
	parent.add_child(ring)


class HitRing:
	extends Node2D
	var t: float = 0.0
	var big: bool = false
	var max_r: float = 60.0
	var col: Color = Color(0.85, 0.93, 1.0)

	func _ready() -> void:
		z_index = 31
		if big and max_r < 100.0:
			max_r = 95.0

	func _process(delta: float) -> void:
		t += delta * 4.0
		if t >= 1.0:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var r: float = lerpf(8.0, max_r, sqrt(t))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(col.r, col.g, col.b, 1.0 - t), maxf(1.0, 4.0 * (1.0 - t) + 1.0), true)
		for i in 6:
			var a: float = TAU * i / 6.0 + 0.4
			var d := Vector2(cos(a), sin(a))
			draw_line(d * r * 0.6, d * r * 1.15, Color(1, 1, 1, (1.0 - t) * 0.8), 2.0, true)
