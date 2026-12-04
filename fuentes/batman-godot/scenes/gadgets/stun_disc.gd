class_name StunDisc
extends Node2D
## Batarang aturdidor: aturde enemigos, revienta farolas y distrae al chocar.

var vel: Vector2 = Vector2.ZERO
var life: float = 1.3
var spin: float = 0.0
var owner_player: Node2D = null


func setup(origin: Vector2, dir: Vector2, by: Node2D) -> void:
	global_position = origin
	vel = dir.normalized() * 1500.0
	owner_player = by
	z_index = 25


func _physics_process(delta: float) -> void:
	life -= delta
	spin += delta * 30.0
	var next: Vector2 = global_position + vel * delta
	# farolas
	for l in get_tree().get_nodes_in_group("lights"):
		if l.has_method("hit_by_disc") and l.call("hit_by_disc", global_position, next):
			_end()
			return
	# blancos de práctica y drones de WayneTech
	for t in get_tree().get_nodes_in_group("disc_targets"):
		if t.call("hit_by_disc", global_position, next):
			GameState.hitstop(0.05, 0.1)
			GameState.shake(4.0, 0.12)
			_end()
			return
	# enemigos
	for e in get_tree().get_nodes_in_group("enemies"):
		var en: Node2D = e
		if not en.call("is_hittable"):
			continue
		var c: Vector2 = en.global_position + Vector2(0, -110)
		if Geometry2D.get_closest_point_to_segment(c, global_position, next).distance_to(c) < 60.0:
			en.call("take_hit", 0 if en.get("kind") == 1 else 1, "stun", 1 if vel.x > 0.0 else -1)
			FX.hit(get_parent(), c, false)
			AudioManager.play("hit_light", c)
			GameState.register_hit(5.0)
			GameState.hitstop(0.045, 0.1)
			GameState.shake(3.0, 0.1)
			_end()
			return
	# paredes
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(global_position, next, 1)
	var hit: Dictionary = space.intersect_ray(q)
	if not hit.is_empty():
		var p: Vector2 = hit["position"]
		FX.sparks(get_parent(), p)
		AudioManager.play("block", p, -4.0)
		GameState.make_noise(p, 520.0, "disco")
		_end()
		return
	global_position = next
	vel.y += 60.0 * delta
	if life <= 0.0:
		_end()
	queue_redraw()


func _end() -> void:
	queue_free()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, spin, Vector2(1.0, 0.55))
	var bat := Batarang.shape(1.0)
	draw_colored_polygon(bat, Color("#1b2230"))
	bat.append(bat[0])
	draw_polyline(bat, Color("#8FB3C4"), 1.5, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_line(Vector2.ZERO, -vel.normalized() * 34.0, Color(0.56, 0.7, 0.77, 0.25), 6.0, true)
