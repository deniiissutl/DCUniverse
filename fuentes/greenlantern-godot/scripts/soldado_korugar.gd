class_name SoldadoKorugar
extends Enemy
## Soldado de Korugar que obedece a una escuadra (`Escuadra`): mismo cuerpo, misma vida y mismos
## ataques que `Enemy`, más las órdenes. Sin orden, piensa como siempre.
##
## Órdenes (las pone la escuadra):
##   ""        a su aire
##   "sitio"   va a `punto` y espera allí
##   "apunta"  quieto, con el arma fija en `blanco`
##   "escuda"  (antidisturbios) avanza hacia Hal con el escudo alto y no ataca
##   "tras"    camina a cubierto detrás de `paves`: de frente no le llega nada

var orden: String = ""
var punto := Vector2.ZERO            # (x, z)
var blanco := Vector3.ZERO           # (x, z, altura)
var paves: SoldadoKorugar = null     # quien lo cubre


## ¿Le cubre el escudo de un compañero? Solo de frente, y mientras ese escudo aguante.
func cubierto(dir: int) -> bool:
	return orden == "tras" and is_instance_valid(paves) and paves.escudo_alto() and dir != paves.facing and level.hal.alt < 200.0


func escudo_alto() -> bool:
	return not dead and not surrendered and guard_up and guard_broken_t <= 0.0 and state in ["approach", "guard", "idle", "recover"]


func disponible() -> bool:
	return not dead and not surrendered and state in ["approach", "recover", "idle", "guard"]


func manda(o: String) -> void:
	if o != "":
		_release_token()
		if state in ["recover", "idle", "guard"]:
			_set_state("approach")
	orden = o


func _think(delta: float) -> void:
	# aturdido, derribado o en pleno golpe: lo de siempre
	if orden == "" or state not in ["approach", "guard", "idle", "recover"]:
		super(delta)
		return
	rig.root_rot = lerpf(rig.root_rot, 0.0, clampf(delta * 8.0, 0.0, 1.0))
	rig.root_offset = rig.root_offset.lerp(Vector2.ZERO, clampf(delta * 8.0, 0.0, 1.0))
	var hal: Actor = level.hal
	match orden:
		"sitio":
			facing = 1 if hal.wx > wx else -1
			_anda(delta, punto, 420.0)
		"apunta":
			facing = 1 if blanco.x > wx else -1
			rig.set_pose(POSES["aim"], 14.0)
		"escuda":
			facing = 1 if hal.wx > wx else -1
			_anda(delta, Vector2(hal.wx - facing * 170.0, hal.wz), 120.0)
		"tras":
			if is_instance_valid(paves):
				facing = paves.facing
				_anda(delta, punto, 360.0)


func _anda(delta: float, a: Vector2, vel: float) -> void:
	var to := Vector2(a.x - wx, (a.y - wz) * 1.4)
	var base: Dictionary = POSES["guard" if role == "heavy" else "aim" if orden == "tras" else "idle"]
	if to.length() < 14.0:
		rig.set_pose(base, 10.0)
		return
	var v: Vector2 = to.normalized() * minf(vel, to.length() / maxf(delta, 0.001))
	wx += v.x * delta
	wz = clampf(wz + v.y * delta / 1.4, float(level.fondo_min), DEPTH)
	_walk += delta * 8.0
	var s: float = sin(_walk)
	var p: Dictionary = base.duplicate()
	p["l_hip"] = -s * 0.45
	p["r_hip"] = s * 0.45
	p["l_knee"] = 0.25 + maxf(0.0, s) * 0.7
	p["r_knee"] = 0.25 + maxf(0.0, -s) * 0.7
	rig.set_pose(p, 14.0)


func en_sitio() -> bool:
	return absf(wx - punto.x) < 50.0


## Boca del arma.
func boca() -> Vector3:
	return Vector3(wx + facing * 70.0, wz, alt + 118.0)


## Un tiro de la maniobra, a donde se avisó: no corrige.
func dispara_a(a: Vector3, vel: float, dmg: float) -> void:
	var de: Vector3 = boca()
	level.spawn_projectile(1, de, (a - de).normalized() * vel, dmg, {"radius": 11.0, "kind": "bolt"})
	Sfx.play("enemy_shot", -6.0, 0.06)


func take_hit(info: Dictionary) -> bool:
	var dir: int = int(info.get("dir", 1))
	if bool(info.get("radial", false)):
		dir = 1 if wx > float(info.get("x", wx)) else -1
	if is_target() and cubierto(dir):
		Sfx.play("block", -4.0, 0.08)
		level.burst("guard", paves.wx + paves.facing * 40.0, paves.wz, 120.0, Color(1.0, 0.42, 0.34), 0.8)
		level.on_guard_blocked()
		return true
	return super(info)
