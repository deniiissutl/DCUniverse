class_name Captura
extends RefCounted
## Sistema de COMBATE: captura y desarme (Prioridad 1).
## Un Linterna no busca matar: desarma y reduce. `Armado` es un hostil con
## arma de energía y guardia frontal:
##   armado     · los golpes normales chocan con la guardia (no le hacen nada).
##                ESPADA (cerca) o GANCHO (lejos) le arrancan el arma.
##   desarmado  · ya no dispara; los golpes le quitan aguante, y el GANCHO lo
##                captura al instante.
##   capturado  · queda en una celda de luz, rendido (`on_capture`).

const VERDE := Color(0.5, 1.0, 0.7)


static func armado(level: Node, x: float, z: float, tint: Color = Color.WHITE) -> Armado:
	var a := Armado.new()
	a.level = level
	a.wx = x
	a.wz = z
	a.tint = tint
	level.world.add_child(a)
	level._decor.append(a)  # clear_stage lo libera al cambiar de fase
	level.targets.append(a)
	return a


## Cuántos de `list` están capturados.
static func capturados(list: Array) -> int:
	var n: int = 0
	for a in list:
		if is_instance_valid(a) and a.state == "capturado":
			n += 1
	return n


class Armado extends Actor:
	var rig: SoldierRig
	var tint: Color = Color.WHITE
	var state: String = "armado"
	var grit: float = 30.0          # aguante una vez desarmado
	var facing: int = -1
	var flash: float = 0.0
	var guard_k: float = 0.0
	var on_disarm: Callable = Callable()    # (self)
	var on_blocked: Callable = Callable()   # (self)
	var on_capture: Callable = Callable()   # (self)
	var _cd: float = 1.6
	var _t: float = 0.0
	var _weapon: Vector3 = Vector3(-1, 0, 0)   # arma soltada (x, z, t)

	func _ready() -> void:
		rig = SoldierRig.new()
		rig.size_mul = 1.15
		rig.modulate = tint
		add_child(rig)
		rig.set_pose(Enemy.POSES["aim"], 100.0)
		rig.snap_pose()
		draw_shadow = true
		shadow_r = 34.0
		sync_pos()

	func is_target() -> bool:
		return state != "capturado"

	func box() -> Array:
		return [wx - 30.0, wx + 30.0, wz, 32.0, alt, alt + 190.0]

	func take_hit(info: Dictionary) -> bool:
		if state == "capturado":
			return false
		var c: int = int(info.get("c", -1))
		flash = 1.0
		if state == "armado":
			if c == 1 or (c == 4 and bool(info.get("heavy", false))):
				disarm()
			else:
				guard_k = 1.0
				level.burst("spark", wx + facing * 30.0, wz, alt + 110.0, Color(1.0, 0.85, 0.3), 0.6)
				Sfx.play("block", -6.0)
				if on_blocked.is_valid():
					on_blocked.call(self)
			return true
		grit -= float(info.get("dmg", 8.0))
		wx += float(info.get("dir", 1)) * 24.0
		rig.set_pose(Enemy.POSES["hurt"], 20.0)
		if grit <= 0.0:
			capture()
		return true

	func pulled(by: Actor) -> void:
		if state == "armado":
			disarm()
		elif state == "desarmado":
			wx = move_toward(wx, by.wx, 160.0)
			capture()

	func disarm() -> void:
		if state != "armado":
			return
		state = "desarmado"
		rig.rifle = false
		_weapon = Vector3(wx + facing * 60.0, wz, 0.0)
		level.burst("ring", wx, wz, alt + 110.0, VERDE, 0.9)
		Sfx.play("slash", -4.0, 0.0, 1.3)
		level.add_score("combat", 150)
		if on_disarm.is_valid():
			on_disarm.call(self)

	func capture() -> void:
		if state == "capturado":
			return
		state = "capturado"
		rig.surrender = true
		rig.set_pose(Enemy.POSES["down"] if Enemy.POSES.has("down") else Enemy.POSES["hurt"], 8.0)
		level.targets.erase(self)
		level.add_score("combat", 300)
		level.burst("ring", wx, wz, 100.0, VERDE, 1.3)
		Sfx.play("construct", -4.0, 0.0, 0.7)
		if on_capture.is_valid():
			on_capture.call(self)

	func _process(delta: float) -> void:
		_t += delta
		flash = maxf(0.0, flash - delta * 4.0)
		guard_k = maxf(0.0, guard_k - delta * 3.0)
		if _weapon.x >= 0.0:
			_weapon.z += delta
		var hal: Actor = level.hal
		if state != "capturado" and not level.cine.active:
			facing = 1 if hal.wx > wx else -1
			if state == "armado":
				# guarda la distancia y dispara
				var want: float = hal.wx - facing * 520.0
				wx = move_toward(wx, want, 150.0 * delta)
				wz = move_toward(wz, hal.wz, 70.0 * delta)
				_cd -= delta
				if _cd <= 0.0 and absf(hal.wx - wx) < 1100.0:
					_cd = randf_range(1.6, 2.4) - 0.12 * Game.diff()
					var from := Vector3(wx + facing * 50.0, wz, alt + 125.0)
					var to := Vector3(hal.wx, hal.wz, hal.alt + 100.0)
					level.spawn_projectile(1, from, (to - from).normalized() * 760.0, 7.0 + Game.diff(), {"radius": 12.0, "hp": 1.0})
					rig.set_pose(Enemy.POSES["aim"], 16.0)
			else:
				# desarmado: retrocede, sin dar la espalda
				wx = move_toward(wx, hal.wx - facing * 700.0, 90.0 * delta)
				if flash <= 0.0:
					rig.set_pose(Enemy.POSES["idle"], 6.0)
		rig.facing = facing
		rig.guard = guard_k
		rig.modulate = tint.lerp(Color(1.6, 1.6, 1.6), flash)
		sync_pos()
		queue_redraw()

	func _draw() -> void:
		super()
		if state == "capturado":
			# celda de luz
			var a: float = 0.5 + 0.2 * sin(_t * 3.0)
			draw_rect(Rect2(-70, -230, 140, 230), Color(0.4, 1.0, 0.6, 0.08))
			for i in 6:
				var x: float = -70.0 + i * 28.0
				draw_line(Vector2(x, -230), Vector2(x, 0), Color(0.6, 1.0, 0.75, a), 3.0)
			draw_rect(Rect2(-70, -230, 140, 230), Color(0.6, 1.0, 0.75, 0.8), false, 3.0)
		elif state == "desarmado":
			# aguante restante
			draw_rect(Rect2(-40, -220, 80, 7), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(-39, -219, 78.0 * clampf(grit / 30.0, 0.0, 1.0), 5), Color(1.0, 0.8, 0.4))
		if _weapon.x >= 0.0 and _weapon.z < 2.5:
			# arma arrancada que cae y se disuelve
			var p := Vector2(_weapon.x - wx, minf(0.0, -140.0 + _weapon.z * 260.0))
			draw_line(p + Vector2(-26, 0), p + Vector2(26, -6), Color(0.3, 0.3, 0.35, 1.0 - _weapon.z / 2.5), 8.0)
