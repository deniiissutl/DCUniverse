class_name ComandanteBoss
extends Actor
## Comandante de la Guardia de Sinestro: jefe del Capítulo 6. No es un villano: cree que
## protege su planeta. Se le vence sin matarlo: al agotar su resistencia, se rinde.
## Es un duelo: Hal está solo. Bucle completo y valores en docs/JEFE_DREN.md.
##
## Se lee así: de frente su escudo lo para todo. Se le hace daño por la espalda, desde arriba,
## rompiéndole la guardia (golpe pesado de PUÑO o embestida) o en la ventana que deja después de
## cada ataque (`expuesto`), marcada con un triángulo verde.
##   lanza      carga en línea recta (se esquiva o se bloquea)
##   salva      tres disparos con anticipación
##   artilleria señala el suelo y caen descargas: hay que moverse
##   barrido    giro corto: no está en el ciclo, castiga a quien se le pega
## Los ataques salen en el orden de `CICLO`, sin azar: se aprende.
## Fases:
##   1  presenta los tres ataques, de uno en uno
##   2  (66 %) dos emisores lo hacen invulnerable. Rotos los dos, queda aturdido
##   3  (33 %) sus soldados dejan de obedecer; encadena dos ataques antes de descubrirse

signal fase_nueva(n: int)
signal ventana                       # se abre un hueco en su defensa
signal rendido_ya

const FASE_2 := 0.66
const FASE_3 := 0.33
const CICLO := {
	1: ["lanza", "salva", "lanza", "artilleria"],
	2: ["artilleria", "salva", "artilleria", "lanza"],
	3: ["lanza", "salva", "lanza", "artilleria", "salva"],
}
const AVISO := {"lanza": 0.55, "salva": 0.5, "artilleria": 0.6, "barrido": 0.42}
## Fase 3: ataques seguidos antes de bajar la guardia.
const CADENA := 2
const VENTANA := {1: 1.35, 2: 1.35, 3: 1.6}
const EXTRA := 1.6                   # daño en la ventana
const ROJO := Color(1.0, 0.42, 0.36)
const POSES := Enemy.POSES

var rig: GuardiaSinestro.Rig
var hp: float = 340.0
var max_hp: float = 340.0
var dead: bool = false               # solo para el HUD y la cámara: rendido
var surrendered: bool = false
var token: bool = false
var state: String = "intro"          # intro · acecho · aviso · ataque · expuesto · aturdido · golpeado · rendido
var fase: int = 1
var facing: int = -1
var stun: float = 0.0
var emisores: Array = []
var atk: String = ""
var _st_t: float = 0.0
var _aviso: float = 0.6
var _cd: float = 1.2
var _vx: float = 0.0
var _hecho: bool = false
var _paso_ciclo: int = 0
var _cadena: int = 0
var _tiros: int = 0
var _flash: float = 0.0
var _rota: float = 0.0
var _paso: float = 0.0
var _t: float = 0.0


func _ready() -> void:
	shadow_r = 50.0
	max_hp = 340.0 * Game.ai("hp")
	hp = max_hp
	rig = GuardiaSinestro.Rig.new()
	rig.mando = true
	rig.heavy = true
	rig.size_mul = 1.36
	add_child(rig)
	rig.set_pose(POSES["idle"], 100.0)
	rig.snap_pose()
	sync_pos()


func empieza() -> void:
	_pon("acecho")


func box() -> Array:
	return [wx - 36.0, wx + 36.0, wz, 34.0, alt, alt + 225.0]


func is_target() -> bool:
	return state not in ["intro", "rendido"]


## Escudo de los emisores: mientras quede uno en pie, nada le hace daño.
func blindado() -> bool:
	for e: Variant in emisores:
		if is_instance_valid(e) and not (e as Emisor).roto:
			return true
	return false


func en_ventana() -> bool:
	return state in ["expuesto", "aturdido"]


func _pon(s: String) -> void:
	state = s
	_st_t = 0.0


func _process(delta: float) -> void:
	_t += delta
	_st_t += delta
	_flash = maxf(0.0, _flash - delta * 5.0)
	_rota = maxf(0.0, _rota - delta)
	stun = maxf(0.0, stun - delta)
	rig.flash = _flash
	rig.facing = facing
	if level == null or level.hal == null:
		return
	if state == "rendido":
		rig.set_pose({"lean": 0.22, "head": 0.4, "l_sh": 0.2, "l_el": 0.4, "r_sh": 0.35, "r_el": 0.5, "l_hip": 1.35, "l_knee": 1.5, "r_hip": -0.2, "r_knee": 1.7, "drop": 0.0}, 6.0)
	elif state == "intro" or level.cine.active or level.hal.state == "dead":
		rig.set_pose(POSES["idle"], 6.0)
		_vx = 0.0
	else:
		_piensa(delta, level.hal)
		wx = clampf(wx + _vx * delta, level.bounds.x + 70.0, level.bounds.y - 70.0)
	var alza: bool = state in ["acecho", "aviso"] and _rota <= 0.0
	rig.guard = move_toward(rig.guard, 1.0 if alza else 0.0, delta * 5.0)
	rig.guard_broken = _rota
	sync_pos()


func _piensa(delta: float, hal: Hal) -> void:
	match state:
		"acecho":
			_acecha(delta, hal)
		"aviso":
			_vx = move_toward(_vx, 0.0, 3000.0 * delta)
			facing = 1 if hal.wx > wx else -1
			rig.set_pose(POSES[{"lanza": "charge", "salva": "aim", "barrido": "raise", "artilleria": "raise"}[atk]], 14.0)
			if _st_t >= _aviso:
				_pon("ataque")
				_hecho = false
				_tiros = 0
		"ataque":
			_ataca(delta, hal)
		"expuesto":
			_vx = move_toward(_vx, 0.0, 2600.0 * delta)
			rig.set_pose(POSES["hurt"] if _st_t < 0.15 else POSES["idle"], 10.0)
			if _st_t > float(VENTANA[fase]):
				_pon("acecho")
		"aturdido":
			_vx = move_toward(_vx, 0.0, 2600.0 * delta)
			rig.set_pose(POSES["collapse"], 6.0)
			if stun <= 0.0:
				_pon("acecho")
		"golpeado":
			_vx = move_toward(_vx, 0.0, 1800.0 * delta)
			rig.set_pose(POSES["hurt"], 18.0)
			if stun <= 0.0:
				_pon("acecho")


func _acecha(delta: float, hal: Hal) -> void:
	facing = 1 if hal.wx > wx else -1
	var dist: float = absf(hal.wx - wx)
	var quiere: float = 340.0 if fase < 3 else 270.0
	var vel: float = 230.0 if fase < 3 else 300.0
	_vx = move_toward(_vx, clampf((hal.wx - facing * quiere - wx) * 3.0, -vel, vel), 1500.0 * delta)
	wz = move_toward(wz, hal.wz, 130.0 * delta)
	if absf(_vx) > 40.0:
		_paso += delta * 7.5 * signf(_vx) * facing
		var s: float = sin(_paso)
		var p: Dictionary = (POSES["guard"] as Dictionary).duplicate()
		p["l_hip"] = -s * 0.42
		p["r_hip"] = s * 0.42
		p["l_knee"] = 0.22 + maxf(0.0, s) * 0.65
		p["r_knee"] = 0.22 + maxf(0.0, -s) * 0.65
		rig.set_pose(p, 14.0)
	else:
		rig.set_pose(POSES["guard"], 10.0)
	_cd -= delta
	if _cd > 0.0:
		return
	if dist < 190.0 and hal.alt < 200.0:
		_avisa("barrido")
		return
	var que: String = CICLO[fase][_paso_ciclo % CICLO[fase].size()]
	_paso_ciclo += 1
	# con Hal en alto la lanza no llega: le tira
	_avisa("salva" if que == "lanza" and hal.alt > 230.0 else que)


func _avisa(que: String) -> void:
	atk = que
	_aviso = float(AVISO[que]) * (0.6 + Game.ai("reaction")) * (1.0 if fase < 3 else 0.82)
	_pon("aviso")
	level.telegraph(self, _aviso)


func _ataca(delta: float, hal: Hal) -> void:
	match atk:
		"lanza":
			rig.set_pose(POSES["charge"], 18.0)
			_vx = facing * 940.0
			if not _hecho and Actor.overlap([wx - 60.0, wx + 60.0, wz, 46.0, 0.0, 200.0], hal.box()):
				_hecho = true
				level.enemy_hits_hal(self, {"dmg": 15.0, "dir": facing, "x": wx})
			if _st_t > 0.55:
				_descubre()
		"salva":
			rig.set_pose(POSES["aim"], 14.0)
			facing = 1 if hal.wx > wx else -1
			if _tiros < 3 and _st_t >= _tiros * 0.17:
				var ade: float = Game.ai("aim")
				var de := Vector3(wx + facing * 90.0, wz, alt + 140.0)
				var a := Vector3(hal.wx + hal.vx * 0.3 * ade, hal.wz + hal.vz * 0.3 * ade, hal.alt + 100.0)
				level.spawn_projectile(1, de, (a - de).normalized() * 880.0, 7.0, {"radius": 13.0, "kind": "bolt"})
				Sfx.play("enemy_shot", -5.0, 0.05, 0.85)
				_tiros += 1
			if _st_t > 0.7:
				_descubre()
		"barrido":
			rig.set_pose(POSES["smash"], 20.0)
			if not _hecho:
				_hecho = true
				level.enemy_attack_box([wx - 230.0, wx + 230.0, wz, 80.0, 0.0, 230.0], self, {"dmg": 13.0, "dir": facing, "x": wx})
				level.burst("ring", wx, wz, 20.0, ROJO, 1.4)
				Sfx.play("slash", -3.0, 0.0, 0.7)
			if _st_t > 0.4:
				_descubre()
		"artilleria":
			rig.set_pose(POSES["raise"], 10.0)
			if not _hecho:
				_hecho = true
				# una sobre Hal y las demás a los lados: quedarse quieto es lo único que no vale
				level.strike_at(hal.wx, hal.wz, 0.95, 120.0, 12.0, ROJO)
				for k in (2 if fase < 3 else 4):
					var lado: float = 1.0 if k % 2 == 0 else -1.0
					var x: float = clampf(hal.wx + lado * (260.0 + 210.0 * (k / 2)), level.bounds.x + 80.0, level.bounds.y - 80.0)
					level.strike_at(x, clampf(hal.wz + randf_range(-60.0, 60.0), 20.0, DEPTH - 20.0), 1.15 + 0.16 * k, 110.0, 12.0, ROJO)
			if _st_t > 0.8:
				_descubre()


## Tras cada ataque baja la guardia un momento. En la fase 3, tras cada dos: el eslabón de en
## medio no se castiga, así que hay que aguantar el segundo.
func _descubre() -> void:
	if fase == 3 and atk != "barrido":
		_cadena += 1
		if _cadena < CADENA:
			_cd = 0.12
			_pon("acecho")
			return
	_cadena = 0
	_cd = Game.ai("cooldown") * (0.6 if fase < 3 else 0.4)
	_pon("expuesto")
	ventana.emit()


func take_hit(info: Dictionary) -> bool:
	# un disparo en vuelo no gana el duelo después de que Hal haya caído
	if not is_target() or level.hal.state == "dead":
		return false
	var dir: int = int(info.get("dir", 1))
	if bool(info.get("radial", false)):
		dir = 1 if wx > float(info.get("x", wx)) else -1
	if blindado():
		_rebota(dir, 1.4)
		level.say_once("blindado", "ANILLO", "Impacto nulo. Destruye antes los dos emisores.", 3.0)
		return true
	var fuerte: bool = bool(info.get("heavy", false))
	if state in ["acecho", "aviso"] and _rota <= 0.0 and dir != facing and level.hal.alt < 200.0:
		if bool(info.get("breaks_guard", false)) or (fuerte and int(info.get("c", 0)) == 5):
			_rota = 1.6
			_flash = 1.0
			stun = 1.6
			_pon("aturdido")
			Sfx.play("block", 0.0, 0.05, 0.6)
			level.burst("text", wx, wz, 270.0, Color(1.0, 0.92, 0.6), 0.9, "¡GUARDIA ROTA!")
			level.on_guard_broken()
			ventana.emit()
		else:
			_rebota(dir, 0.9)
			level.on_guard_blocked()
		return true
	hp -= float(info.get("dmg", 8.0)) * (EXTRA if en_ventana() else 1.0)
	_flash = 1.0
	level.burst("spark", wx, wz, alt + 130.0, Color(0.55, 1.0, 0.65), 1.0)
	_vx = dir * (150.0 if fuerte else 40.0)
	if fase == 1 and hp <= max_hp * FASE_2:
		_fase(2)
	elif fase == 2 and hp <= max_hp * FASE_3:
		_fase(3)
	elif hp <= 0.0:
		rinde()
	elif fuerte and state in ["acecho", "aviso"]:
		stun = 0.35
		_pon("golpeado")
	return true


func pulled(by: Actor) -> void:
	# pesa demasiado para arrastrarlo: el gancho le abre la guardia
	if state in ["acecho", "aviso"] and not blindado():
		facing = 1 if wx > by.wx else -1
		_rota = 1.0


func _rebota(dir: int, s: float) -> void:
	Sfx.play("block", -4.0, 0.08)
	level.burst("guard", wx - dir * 46.0, wz, 130.0, ROJO, s)


func _fase(n: int) -> void:
	fase = n
	# el daño de más no se salta la fase siguiente
	hp = maxf(hp, max_hp * (FASE_2 if n == 2 else FASE_3) - 4.0)
	_cd = 1.4
	_paso_ciclo = 0
	_cadena = 0
	_pon("acecho")
	level.burst("ring", wx, wz, 30.0, ROJO, 2.0)
	level.shake(6.0)
	if n == 2:
		for x: float in [level.bounds.x + 260.0, level.bounds.y - 260.0]:
			var e := Emisor.new()
			e.level = level
			e.jefe = self
			e.wx = x
			e.wz = 90.0
			e.alt = 250.0
			level.world.add_child(e)
			level._decor.append(e)
			level.targets.append(e)
			emisores.append(e)
	fase_nueva.emit(n)


func emisor_roto() -> void:
	if blindado() or state == "rendido":
		return
	stun = 4.2
	_pon("aturdido")
	level.burst("boom", wx, wz, 120.0, ROJO, 1.0)
	ventana.emit()


func rinde() -> void:
	hp = 0.0
	dead = true
	surrendered = true
	_vx = 0.0
	rig.surrender = true
	_pon("rendido")
	level.hitstop(0.1)
	level.burst("ring", wx, wz, 90.0, Color(0.5, 1.0, 0.7), 2.0)
	level.add_score("combat", 1500)
	rendido_ya.emit()


func _draw() -> void:
	super()
	if blindado():
		var c := Vector2(0, -112)
		RigBase.mancha(self, c, 150.0, Color(ROJO, 0.13 + 0.04 * sin(_t * 3.0)))
		draw_set_transform(c, 0.0, Vector2(0.74, 1.0))
		draw_arc(Vector2.ZERO, 150.0, 0.0, TAU, 6, Color(ROJO, 0.8), 4.0, true)
		draw_arc(Vector2.ZERO, 140.0, _t * 0.5, _t * 0.5 + TAU, 6, Color(1.0, 0.8, 0.76, 0.4), 2.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	elif en_ventana():
		# hueco abierto: marca en verde, la misma en todo el duelo
		var k: float = 0.5 + 0.5 * sin(_t * 12.0)
		var p := Vector2(0, -278 - 6.0 * k)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-17, -16), p + Vector2(17, -16), p + Vector2(0, 12)]), Color(0.55, 1.0, 0.72, 0.65 + 0.35 * k))


## Emisor del escudo del comandante: flota sobre un trípode y le manda energía.
class Emisor extends Actor:
	var jefe: ComandanteBoss
	var hp: float = 30.0
	var roto: bool = false
	var _flash: float = 0.0
	var _t: float = 0.0

	func _ready() -> void:
		shadow_r = 34.0
		sync_pos()

	func is_target() -> bool:
		return not roto

	func box() -> Array:
		return [wx - 48.0, wx + 48.0, wz, 130.0, alt - 60.0, alt + 60.0]

	func take_hit(info: Dictionary) -> bool:
		if roto:
			return false
		hp -= float(info.get("dmg", 8.0))
		_flash = 1.0
		level.burst("spark", wx, wz, alt, ROJO, 0.8)
		if hp <= 0.0:
			_rompe()
		return true

	func pulled(_por: Actor) -> void:
		if not roto:
			_rompe()

	func _rompe() -> void:
		roto = true
		level.targets.erase(self)
		level.burst("boom", wx, wz, alt, ROJO, 0.9)
		Sfx.play("explode", -6.0, 0.05, 1.2)
		level.add_score("constructs", 200)
		if is_instance_valid(jefe):
			jefe.emisor_roto()

	func _process(delta: float) -> void:
		_t += delta
		_flash = maxf(0.0, _flash - delta * 5.0)
		if roto:
			alt = maxf(20.0, alt - 600.0 * delta)
		sync_pos()

	func _draw() -> void:
		super()
		if not roto and is_instance_valid(jefe):
			var fin: Vector2 = (jefe.position + Vector2(0, -130) - position) / scale
			var pts := PackedVector2Array()
			for i in 13:
				var k: float = i / 12.0
				pts.append(fin * k + fin.orthogonal().normalized() * sin(k * PI) * 26.0 * sin(_t * 7.0 + k * 9.0))
			draw_polyline(pts, Color(ROJO, 0.28), 12.0, true)
			draw_polyline(pts, Color(1.0, 0.8, 0.76, 0.75), 3.0, true)
		var g: Color = Color("#4c586c").lerp(Color(1.7, 1.7, 1.7), _flash)
		draw_polygon(PackedVector2Array([Vector2(-30, -26), Vector2(0, -52), Vector2(30, -26), Vector2(30, 26), Vector2(0, 52), Vector2(-30, 26)]),
			PackedColorArray([g, g.lightened(0.2), g, g.darkened(0.5), g.darkened(0.7), g.darkened(0.5)]))
		RigBase.mancha(self, Vector2.ZERO, 34.0, Color(ROJO, 0.0 if roto else 0.5))
		draw_circle(Vector2.ZERO, 14.0, Color(0.15, 0.1, 0.1) if roto else Color(1.0, 0.75, 0.7))
		for s: float in [-1.0, 1.0]:
			draw_line(Vector2(s * 30, 10), Vector2(s * 58, 34), g.darkened(0.4), 7.0, true)
