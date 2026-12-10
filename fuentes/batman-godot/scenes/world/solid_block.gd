class_name SolidBlock
extends StaticBody2D
## Bloque sólido (cajas, contenedores, muros, verjas, puertas).
## Origen: centro de la base.

var size: Vector2 = Vector2(100, 100)
var style: String = "crate"
var occlude: bool = true
var is_open: bool = false
var open_k: float = 0.0
var destroyed: bool = false
var _shape: CollisionShape2D
var _occ: LightOccluder2D


func _ready() -> void:
	collision_layer = 0
	set_collision_layer_value(1, true)
	collision_mask = 0
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	_shape.shape = r
	_shape.position = Vector2(0, -size.y * 0.5)
	add_child(_shape)
	if occlude:
		_occ = LightOccluder2D.new()
		var op := OccluderPolygon2D.new()
		var hw: float = size.x * 0.5
		op.polygon = PackedVector2Array([Vector2(-hw, 0), Vector2(hw, 0), Vector2(hw, -size.y), Vector2(-hw, -size.y)])
		_occ.occluder = op
		add_child(_occ)
	z_index = 1
	if style == "invisible":
		visible = true
		set_enabled(false)


func set_enabled(on: bool) -> void:
	_shape.set_deferred("disabled", not on)


func open() -> void:
	if is_open:
		return
	is_open = true
	_shape.set_deferred("disabled", true)
	if _occ != null:
		_occ.visible = false
	var t := create_tween()
	t.tween_property(self, "open_k", 1.0, 1.2).set_trans(Tween.TRANS_CUBIC)
	AudioManager.play("hack", global_position, -4.0)


func destroy() -> void:
	if destroyed:
		return
	destroyed = true
	_shape.set_deferred("disabled", true)
	if _occ != null:
		_occ.visible = false
	FX.explosion(get_parent(), global_position + Vector2(0, -size.y * 0.5))
	queue_redraw()


func _process(_delta: float) -> void:
	if style == "gate" or style == "door" or style == "weak":
		queue_redraw()


func _draw() -> void:
	var hw: float = size.x * 0.5
	var rect := Rect2(-hw, -size.y, size.x, size.y)
	match style:
		"invisible":
			pass
		"crate":
			draw_rect(rect, Color("#2a2620"))
			draw_rect(rect, Color("#3d362c"), false, 3.0)
			draw_line(rect.position, rect.end, Color("#3d362c"), 3.0)
			draw_line(Vector2(rect.position.x, rect.end.y), Vector2(rect.end.x, rect.position.y), Color("#3d362c"), 3.0)
			draw_line(Vector2(-hw, -size.y), Vector2(hw, -size.y), Color(0.56, 0.7, 0.77, 0.2), 2.0)
		"dumpster":
			draw_rect(rect, Color("#1d2a24"))
			draw_rect(Rect2(-hw - 6, -size.y - 8, size.x + 12, 12), Color("#15201b"))
			draw_rect(Rect2(-hw + 12, -size.y + 20, size.x - 24, 8), Color("#121a16"))
			draw_string(UIKit.mono_font(), Vector2(-hw + 16, -20), "D.E. 07", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.6, 0.6, 0.5, 0.4))
		"cache":
			draw_rect(rect, Color("#2a2b22"))
			for i in 3:
				var bx: float = -hw + i * size.x / 3.0
				draw_rect(Rect2(bx + 4, -size.y + 4, size.x / 3.0 - 8, size.y - 8), Color("#33362a"), false, 2.0)
				draw_string(UIKit.mono_font(), Vector2(bx + 12, -size.y * 0.5), "7.62", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.7, 0.6, 0.3, 0.6))
			if destroyed:
				draw_rect(rect, Color(0.05, 0.04, 0.03, 0.8))
		"wall":
			if destroyed:
				return
			draw_rect(rect, Color("#1a1c21"))
			var y: float = -size.y
			while y < 0.0:
				draw_line(Vector2(-hw, y), Vector2(hw, y), Color("#121418"), 1.0)
				y += 24.0
			draw_line(Vector2(-hw, -size.y), Vector2(-hw, 0), Color(0.56, 0.7, 0.77, 0.15), 2.0)
		"weak":
			if destroyed:
				return
			draw_rect(rect, Color("#1d1f24"))
			var c := Color("#0b0c0f")
			draw_line(Vector2(-hw * 0.6, -size.y * 0.9), Vector2(0, -size.y * 0.5), c, 2.0)
			draw_line(Vector2(0, -size.y * 0.5), Vector2(hw * 0.5, -size.y * 0.2), c, 2.0)
			draw_line(Vector2(0, -size.y * 0.5), Vector2(-hw * 0.3, -size.y * 0.1), c, 2.0)
			if GameState.detective_mode:
				draw_rect(rect, Color(0.79, 0.63, 0.29, 0.25))
				draw_rect(rect, Color("#C9A24B"), false, 2.0)
		"gate":
			var lift: float = open_k * size.y * 0.92
			var r2 := Rect2(-hw, -size.y - lift, size.x, size.y)
			draw_rect(r2, Color("#16181c"))
			var x: float = -hw
			while x <= hw:
				draw_line(Vector2(x, r2.position.y), Vector2(x, r2.end.y), Color("#3a3f47"), 3.0)
				x += 10.0
			draw_line(Vector2(-hw, r2.end.y - 6), Vector2(hw, r2.end.y - 6), Color("#4a505a"), 6.0)
		"door":
			# la hoja se recoge DENTRO de su marco (hacia el dintel): nunca se
			# dibuja por encima de su altura ni tapa lo que hay sobre ella
			# abierta queda solo un dintel de 24 px
			var lift2: float = open_k * maxf(0.0, size.y - 24.0)
			var r3 := Rect2(-hw, -size.y, size.x, size.y - lift2)
			draw_rect(r3, Color("#24262b"))
			var yy: float = r3.end.y - 16.0
			while yy > r3.position.y:
				draw_line(Vector2(-hw, yy), Vector2(hw, yy), Color("#2f3238"), 2.0)
				yy -= 16.0
			if not is_open:
				draw_circle(Vector2(0, -size.y * 0.55), 5.0, Color("#DC2626"))
			elif r3.end.y - 10.0 > r3.position.y:
				draw_circle(Vector2(0, r3.end.y - 10.0), 5.0, Color("#8FB3C4"))
		"container":
			# contenedor de carga ondulado (Muelle 14): color según su posición
			var cols := [Color("#3a1f1c"), Color("#1c2a3a"), Color("#24322c"), Color("#3a3324"), Color("#2b2d33")]
			var base: Color = cols[absi(int(global_position.x / 37.0 + global_position.y / 53.0)) % cols.size()]
			draw_rect(rect, base)
			var x2: float = -hw + 8.0
			while x2 < hw - 4.0:
				draw_line(Vector2(x2, -size.y + 8.0), Vector2(x2, -8.0), base.darkened(0.35), 3.0)
				draw_line(Vector2(x2 + 4.0, -size.y + 8.0), Vector2(x2 + 4.0, -8.0), base.lightened(0.06), 1.0)
				x2 += 16.0
			draw_rect(Rect2(-hw, -size.y, size.x, 8.0), base.darkened(0.45))
			draw_rect(Rect2(-hw, -8.0, size.x, 8.0), base.darkened(0.5))
			draw_rect(rect, base.darkened(0.55), false, 3.0)
			# cerrojos de las puertas y estarcido de la autoridad portuaria
			for bx in [hw - 30.0, hw - 52.0]:
				draw_line(Vector2(bx, -size.y + 14.0), Vector2(bx, -14.0), Color(0.55, 0.55, 0.5, 0.35), 2.5)
			if size.x > 220.0:
				draw_string(UIKit.mono_font(), Vector2(-hw + 22.0, -size.y * 0.5 + 8.0), "GPA %04d" % (absi(int(global_position.x)) % 9000 + 1000), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.85, 0.82, 0.72, 0.28))
			draw_line(Vector2(-hw, -size.y), Vector2(hw, -size.y), Color(0.56, 0.7, 0.77, 0.18), 2.0)
		"vitrina":
			# vitrina del Museo de Gotham: zócalo de mármol oscuro y urna iluminada
			var bh: float = size.y * 0.42
			draw_rect(Rect2(-hw, -bh, size.x, bh), Color("#1f2026"))
			draw_rect(Rect2(-hw - 6, -bh - 6, size.x + 12, 8), Color("#2b2c33"))
			draw_line(Vector2(-hw, -bh * 0.5), Vector2(hw, -bh * 0.5), Color(0.79, 0.63, 0.29, 0.25), 1.0)
			var g := Rect2(-hw + 6, -size.y, size.x - 12, size.y - bh - 6)
			draw_rect(g, Color(0.55, 0.68, 0.8, 0.08))
			draw_rect(Rect2(g.position.x, g.position.y, g.size.x, 10), Color(1.0, 0.92, 0.75, 0.28))
			# pieza expuesta (silueta) y reflejo diagonal en el cristal
			draw_colored_polygon(PackedVector2Array([Vector2(-g.size.x * 0.18, g.end.y), Vector2(-g.size.x * 0.1, g.end.y - g.size.y * 0.55),
				Vector2(0, g.end.y - g.size.y * 0.7), Vector2(g.size.x * 0.12, g.end.y - g.size.y * 0.5), Vector2(g.size.x * 0.2, g.end.y)]), Color(0.42, 0.36, 0.26, 0.85))
			draw_line(g.position + Vector2(g.size.x * 0.2, 12), g.position + Vector2(g.size.x * 0.05, g.size.y - 8), Color(1, 1, 1, 0.12), 3.0)
			draw_rect(g, Color(0.75, 0.85, 0.95, 0.35), false, 1.5)
		"pedestal":
			# pedestal de mármol con moldura dorada
			draw_rect(rect, Color("#202127"))
			draw_rect(Rect2(-hw - 8, -size.y, size.x + 16, 12), Color("#2b2c33"))
			draw_rect(Rect2(-hw - 8, -12, size.x + 16, 12), Color("#2b2c33"))
			draw_line(Vector2(-hw, -size.y + 18), Vector2(hw, -size.y + 18), Color(0.79, 0.63, 0.29, 0.35), 1.5)
			draw_line(Vector2(-hw + 8, -size.y + 12), Vector2(-hw + 8, -12), Color(0.56, 0.7, 0.77, 0.12), 2.0)
		_:
			draw_rect(rect, Color("#1e2026"))
