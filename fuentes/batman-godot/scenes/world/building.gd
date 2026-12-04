class_name Building
extends Node2D
## Fachada de edificio (gótico, Art Déco o ladrillo) con azotea transitable opcional.
## El origen es la esquina inferior izquierda a nivel de calle.

var width: float = 600.0
var roof_y: float = -500.0
var style: String = "brick"
var walkable_roof: bool = true
var seed_: int = 1
var windows: Array = []


func _ready() -> void:
	z_index = -3
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var cols: int = maxi(2, int((width - 80.0) / 110.0))
	var rows: int = maxi(1, int((-roof_y - 160.0) / 140.0))
	for row in rows:
		for c in cols:
			var lit: float = 0.0
			if r.randf() < 0.22:
				lit = r.randf_range(0.35, 1.0)
			windows.append([c, row, lit, r.randf() < 0.3])
	if walkable_roof:
		var p := OneWayPlatform.new()
		p.position = Vector2(0, roof_y)
		p.width = width
		p.style = "roof"
		add_child(p)


func _draw() -> void:
	var wall := Color("#1a1d24")
	var trim := Color("#2a2f3a")
	match style:
		"brick":
			wall = Color("#231a19")
			trim = Color("#352725")
		"deco":
			wall = Color("#1b1f27")
			trim = Color("#3a3a33")
		"gothic":
			wall = Color("#1c1e24")
			trim = Color("#2d313b")
		"warehouse":
			wall = Color("#191c20")
			trim = Color("#2a2e33")
	draw_rect(Rect2(0, roof_y, width, -roof_y), wall)
	# textura de ladrillo / sillares
	var step: float = 28.0 if style == "brick" else 46.0
	var y: float = roof_y + 30.0
	var row: int = 0
	while y < -10.0:
		draw_line(Vector2(0, y), Vector2(width, y), wall.darkened(0.25), 1.0)
		var off: float = 0.0 if row % 2 == 0 else step
		var x: float = off
		while x < width:
			draw_line(Vector2(x, y), Vector2(x, y + step * 0.5 if style == "brick" else y + 46.0), wall.darkened(0.2), 1.0)
			x += step * 2.0
		y += step * 0.5 if style == "brick" else 46.0
		row += 1
	# ventanas
	var cols: int = maxi(2, int((width - 80.0) / 110.0))
	var gap: float = (width - 80.0) / cols
	for w in windows:
		var c: int = w[0]
		var rr: int = w[1]
		var lit: float = w[2]
		var cx: float = 40.0 + gap * (c + 0.5)
		var wy: float = roof_y + 90.0 + rr * 140.0
		var ww: float = 46.0
		var wh: float = 74.0
		var glass := Color(0.05, 0.06, 0.08)
		if lit > 0.0:
			glass = Color(0.85, 0.62, 0.3).lerp(Color(0.95, 0.85, 0.6), lit * 0.4) * Color(1, 1, 1, 1)
			glass = glass.darkened(0.25)
		if style == "gothic":
			var pts := PackedVector2Array([
				Vector2(cx - ww * 0.5, wy + wh), Vector2(cx - ww * 0.5, wy + 18.0),
				Vector2(cx, wy - 10.0), Vector2(cx + ww * 0.5, wy + 18.0), Vector2(cx + ww * 0.5, wy + wh),
			])
			draw_colored_polygon(pts, glass)
			pts.append(pts[0])
			draw_polyline(pts, trim, 3.0)
			draw_line(Vector2(cx, wy), Vector2(cx, wy + wh), trim, 2.0)
		elif style == "deco":
			draw_rect(Rect2(cx - ww * 0.5, wy, ww, wh), glass)
			draw_rect(Rect2(cx - ww * 0.5, wy, ww, wh), trim, false, 2.0)
			draw_line(Vector2(cx - ww * 0.5, wy + wh * 0.33), Vector2(cx + ww * 0.5, wy + wh * 0.33), trim, 2.0)
		else:
			draw_rect(Rect2(cx - ww * 0.5, wy, ww, wh), glass)
			draw_rect(Rect2(cx - ww * 0.5 - 4, wy + wh, ww + 8, 6), trim)
			draw_line(Vector2(cx, wy), Vector2(cx, wy + wh), trim.darkened(0.3), 2.0)
		if bool(w[3]) and lit > 0.0:
			# cortina a medio cerrar
			draw_rect(Rect2(cx - ww * 0.5, wy, ww * 0.45, wh), Color(0.18, 0.08, 0.06, 0.8))
	# remate superior
	match style:
		"gothic":
			draw_rect(Rect2(-8, roof_y - 4, width + 16, 22), trim)
			var n: int = int(width / 60.0)
			for i in n + 1:
				var px: float = i * width / n
				draw_colored_polygon(PackedVector2Array([Vector2(px - 7, roof_y - 4), Vector2(px, roof_y - 34), Vector2(px + 7, roof_y - 4)]), trim)
			draw_rect(Rect2(0, roof_y + 18, 18, -roof_y - 18), trim.darkened(0.2))
			draw_rect(Rect2(width - 18, roof_y + 18, 18, -roof_y - 18), trim.darkened(0.2))
		"deco":
			draw_rect(Rect2(-6, roof_y - 6, width + 12, 16), trim)
			draw_line(Vector2(0, roof_y + 22), Vector2(width, roof_y + 22), Color("#C9A24B").darkened(0.45), 2.0)
			draw_line(Vector2(0, roof_y + 28), Vector2(width, roof_y + 28), Color("#C9A24B").darkened(0.6), 1.0)
			var m: int = int(width / 120.0)
			for i in m:
				var px2: float = 60.0 + i * 120.0
				draw_line(Vector2(px2, roof_y + 30), Vector2(px2, -20), trim.darkened(0.1), 3.0)
		"warehouse":
			draw_rect(Rect2(-4, roof_y - 6, width + 8, 14), trim)
			for i in int(width / 40.0):
				draw_line(Vector2(i * 40.0, roof_y + 8), Vector2(i * 40.0, -6), wall.lightened(0.04), 1.0)
		_:
			draw_rect(Rect2(-6, roof_y - 8, width + 12, 18), trim)
			draw_rect(Rect2(width * 0.6, roof_y - 70, 40, 62), trim.darkened(0.2))
	# sombra en la base
	draw_rect(Rect2(0, -40, width, 40), Color(0, 0, 0, 0.35))
