class_name SkylineLayer
extends Node2D
## Capa de horizonte procedural con parallax manual (scroll < 1 = más lejos).
## Mezcla agujas Art Déco, torres góticas, depósitos de agua y ventanas encendidas.

var scroll: float = 0.2
var span_from: float = -2000.0
var span_to: float = 4000.0
var base_y: float = 0.0
var min_h: float = 300.0
var max_h: float = 900.0
var color: Color = Color("#0b0e15")
var window_color: Color = Color(0.8, 0.6, 0.3, 0.5)
var window_density: float = 0.12
var seed_: int = 7
var landmark: bool = false
var _beacons: Array = []
var _beacon_node: BeaconLights


## Trozos de horizonte: cada uno es un CanvasItem propio, así Godot descarta
## los que quedan fuera de cámara en lugar de dibujar miles de ventanas por fotograma.
const CHUNK := 1024.0
var _chunks: Dictionary = {}
var _cur: SkylineChunk


func _ready() -> void:
	z_index = -10
	_beacon_node = BeaconLights.new()
	add_child(_beacon_node)
	_build.call_deferred()


func _use_chunk(x: float) -> void:
	var i: int = int(floor(x / CHUNK))
	if not _chunks.has(i):
		var c := SkylineChunk.new()
		add_child(c)
		move_child(c, 0)
		_chunks[i] = c
	_cur = _chunks[i]


func _rect(rect: Rect2, col: Color) -> void:
	_cur.cmds.append([0, rect, col])


func _poly(pts: PackedVector2Array, col: Color) -> void:
	_cur.cmds.append([1, pts, col])


func _line(a: Vector2, b: Vector2, col: Color, width: float = -1.0) -> void:
	_cur.cmds.append([2, a, b, col, width])


func update_scroll(cam_center: Vector2) -> void:
	position = Vector2(cam_center.x * (1.0 - scroll), cam_center.y * (1.0 - scroll) * 0.6)


func _build() -> void:
	for c in _chunks.values():
		(c as Node).queue_free()
	_chunks.clear()
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	_beacons.clear()
	var x: float = span_from
	while x < span_to:
		var w: float = r.randf_range(90.0, 260.0)
		var h: float = r.randf_range(min_h, max_h)
		var kind: int = r.randi() % 6
		var top: float = base_y - h
		_use_chunk(x)
		_rect(Rect2(x, top, w, h + 2000.0), color)
		match kind:
			0:
				# aguja Art Déco escalonada
				var s1: float = w * 0.7
				_rect(Rect2(x + (w - s1) * 0.5, top - 60.0, s1, 62.0), color)
				var s2: float = w * 0.4
				_rect(Rect2(x + (w - s2) * 0.5, top - 120.0, s2, 62.0), color)
				_poly(PackedVector2Array([Vector2(x + w * 0.5 - 8.0, top - 118.0), Vector2(x + w * 0.5, top - 260.0), Vector2(x + w * 0.5 + 8.0, top - 118.0)]), color)
				_beacons.append(Vector2(x + w * 0.5, top - 262.0))
			1:
				# torre gótica con pináculos
				_poly(PackedVector2Array([Vector2(x, top), Vector2(x + w * 0.5, top - w * 0.9), Vector2(x + w, top)]), color)
				_poly(PackedVector2Array([Vector2(x - 6.0, top + 10.0), Vector2(x + 4.0, top - 70.0), Vector2(x + 14.0, top + 10.0)]), color)
				_poly(PackedVector2Array([Vector2(x + w - 14.0, top + 10.0), Vector2(x + w - 4.0, top - 70.0), Vector2(x + w + 6.0, top + 10.0)]), color)
			2:
				# depósito de agua
				_rect(Rect2(x + w * 0.3, top - 70.0, w * 0.4, 50.0), color)
				_poly(PackedVector2Array([Vector2(x + w * 0.28, top - 70.0), Vector2(x + w * 0.5, top - 100.0), Vector2(x + w * 0.72, top - 70.0)]), color)
				_line(Vector2(x + w * 0.35, top - 20.0), Vector2(x + w * 0.35, top), color, 3.0)
				_line(Vector2(x + w * 0.65, top - 20.0), Vector2(x + w * 0.65, top), color, 3.0)
			3:
				_rect(Rect2(x + w * 0.1, top - 30.0, w * 0.8, 32.0), color)
			_:
				pass
		# ventanas
		var wy: float = top + 24.0
		while wy < base_y - 30.0:
			var wx: float = x + 12.0
			while wx < x + w - 16.0:
				if r.randf() < window_density:
					var wc: Color = window_color
					wc.a *= r.randf_range(0.4, 1.0)
					_rect(Rect2(wx, wy, 7.0, 10.0), wc)
				wx += 16.0
			wy += 22.0
		x += w + r.randf_range(-20.0, 40.0)
	if landmark:
		# gran torre de la ciudad (corporativa) con baliza roja
		var lx: float = span_from + (span_to - span_from) * 0.55
		var lw: float = 220.0
		var lt: float = base_y - 1500.0
		_use_chunk(lx)
		_rect(Rect2(lx, lt, lw, 3000.0), color.lightened(0.02))
		_rect(Rect2(lx + 30.0, lt - 120.0, lw - 60.0, 122.0), color.lightened(0.02))
		_rect(Rect2(lx + 70.0, lt - 230.0, lw - 140.0, 112.0), color.lightened(0.02))
		_line(Vector2(lx + lw * 0.5, lt - 230.0), Vector2(lx + lw * 0.5, lt - 420.0), color.lightened(0.05), 6.0)
		for i in 40:
			var yy: float = lt + 30.0 + i * 34.0
			_line(Vector2(lx + 12.0, yy), Vector2(lx + lw - 12.0, yy), Color(0.7, 0.75, 0.8, 0.07), 2.0)
		_beacons.append(Vector2(lx + lw * 0.5, lt - 422.0))
	if _beacon_node != null:
		_beacon_node.points = _beacons.duplicate()
	for c in _chunks.values():
		(c as CanvasItem).queue_redraw()


class SkylineChunk:
	extends Node2D
	var cmds: Array = []

	func _draw() -> void:
		for c in cmds:
			match int(c[0]):
				0:
					draw_rect(c[1], c[2])
				1:
					draw_colored_polygon(c[1], c[2])
				2:
					draw_line(c[1], c[2], c[3], c[4])


class BeaconLights:
	extends Node2D
	var points: Array = []
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		for b in points:
			var on: bool = fmod(_t + (b as Vector2).x * 0.001, 2.0) < 0.9
			if on:
				draw_circle(b, 4.0, Color(0.95, 0.15, 0.1, 0.95))
				draw_circle(b, 14.0, Color(0.95, 0.15, 0.1, 0.15))
