class_name KorugarBase
extends ChapterBase
## Base de los capítulos que transcurren en Korugar (6 y 7): decorado de la capital, suelo,
## vecinos y soldados, combate con Katma y los soldados de uniforme, planos y fundidos.
## Cada capítulo pone sus fases; lo que solo usa uno, vive en él.

const D := preload("res://scripts/levels/cap06_decorado.gd")
const KOR_SKIN := Color("#c4566e")
const FRIO := Vigilancia.FRIO
## Soldado en su puesto: el arma, hacia el suelo.
const FIRMES := {"lean": 0.0, "head": 0.0, "l_sh": 0.35, "l_el": 0.75, "r_sh": 0.2, "r_el": 0.35, "l_hip": -0.12, "l_knee": 0.06, "r_hip": 0.14, "r_knee": 0.06, "drop": 0.0}

var katma: Node2D = null
var suelo: String = "calle"
var red: Vigilancia.Red = null
var _charlas: Array = []            # conversaciones que callan al pasar un soldado
var _aliada: Aliado = null          # Katma peleando
var _escuadra: Escuadra = null


func clear_stage() -> void:
	super.clear_stage()
	katma = null
	red = null
	_aliada = null
	_escuadra = null
	_charlas.clear()
	hal.rig.visible = true


func _configure_hal(h: Hal) -> void:
	super._configure_hal(h)
	h.veterano = true

# ---------------------------------------------------------------- escenario

## Exterior de la capital. `hora`: 0 tarde · 1 anochecer · 2 noche.
func korugar(x1: float, hx: float, hora: int, alto: float = 1.0) -> D.Ciudad:
	stage("korugar", x1, hx, 150.0)
	set_bg_visible(BG_SPACE, false)      # el cielo lo pinta la ciudad
	suelo = "calle"
	var c := D.Ciudad.new()
	c.hora = hora
	c.alto = alto
	decor(c, 0.0, -70)
	return c


func calle(x1: float, hx: float, hora: int, cierre: bool = false) -> void:
	korugar(x1, hx, hora)
	var c := D.Calle.new()
	c.hora = hora
	c.cierre = cierre
	decor(c, 0.0, -58)


func interior(sala: Node2D, x1: float, hx: float) -> void:
	stage("inside", x1, hx, 150.0)
	suelo = "metal"
	decor(sala, 0.0, -70)


## Plano de conversación: los pies quedan por encima de la caja de diálogo.
func _plano(x: float, zoom: float, vel: float) -> Array:
	return ["cam", x, 850.0 - 285.0 / zoom, zoom, vel]


func perfil_ambiente() -> String:
	if sky_mode == "inside":
		return "kor_refugio" if suelo == "tierra" else "kor_sala"
	return "kor_" + suelo if sky_mode == "korugar" else super.perfil_ambiente()


func _bounds_color() -> Color:
	return Color(0.78, 0.86, 1.0)


func _draw_under(x0: float, x1: float, front: float) -> void:
	_floor.draw_rect(Rect2(x0, front, x1 - x0, 700), D.ACERO_0)


func _draw_ground(a: float, b: float, back: float, front: float) -> void:
	D.Pinta.suelo(_floor, suelo, a, b, back, front, cam.get_screen_center_position().x)

# ---------------------------------------------------------------- ritmo

## Fundido corto; la entrada queda bloqueada hasta que se ve la escena nueva.
## Si el anterior aún se está abriendo (escena saltada nada más empezar), espera su turno:
## `blackout` descartaría este y la fase no avanzaría.
func _fundido(monta: Callable, rotulo: String = "") -> void:
	if _blacking:
		var f: String = phase
		var tw := create_tween()
		tw.tween_interval(0.1)
		tw.tween_callback(func() -> void:
			if phase == f:
				_fundido(monta, rotulo))
		return
	blackout(func() -> void:
		monta.call()
		lock_input(1.1), rotulo, 0.4, 0.5, 0.6)


## Deja terminar la frase en curso antes de la escena (una cinemática corta la radio).
func _tras_la_radio(escena: Callable) -> void:
	goal(hud.objective, func() -> bool: return hud.radio_libre(), escena)


## Alarma de una zona vigilada: aviso, fundido y vuelta al último punto.
func _alerta(aviso: String, vuelve: Callable) -> void:
	Sfx.play("alarm", -4.0)
	say("SOLDADO", aviso, 2.4)
	var r: Vigilancia.Red = red
	_fundido(func() -> void:
		vuelve.call()
		if is_instance_valid(r):
			r.reinicia())


func _telon() -> void:
	var t := Viaje.Telon.new()
	add_child(t)
	t.cerrar(2.4)


## Lo guarda en el Archivo del Cuerpo. Repetir el capítulo no lo duplica.
func _guarda_expediente(id: String, p: Prop) -> void:
	Expedientes.recoger(id)
	pois_found += 1
	add_score("explore", 250)
	burst("ring", p.wx, p.wz, 40.0, D.VERDE, 1.0)
	Sfx.play("ring", -4.0, 0.0, 0.9)
	p.queue_free()

# ---------------------------------------------------------------- personajes

func vecino(x: float, z: float, mira: int, ropa: int = 0) -> Node2D:
	var n: Node2D = npc("civil", x, z, mira, {"skin": KOR_SKIN, "skin_dk": KOR_SKIN.darkened(0.4)})
	(n.get("rig") as LanternRig).dress(ropa)
	return n


## Soldado de ambiente: no combate.
func militar(x: float, z: float, mira: int, guardia: bool = false) -> Node2D:
	var n: C2.Npc = C2.Npc.new()
	n.level = self
	var r: SoldierRig = GuardiaSinestro.Rig.new() if guardia else SoldierRig.new()
	r.size_mul = 1.2 if guardia else 1.1
	r.modulate = FRIO
	r.uniforme_korugar()
	n.rig = r
	n.pose = FIRMES
	n.wx = x
	n.wz = z
	n.facing = mira
	world.add_child(n)
	_npcs.append(n)
	return n


func _charla(gente: Array, lineas: Array) -> void:
	_charlas.append(Hub.charla(self, gente, lineas, 520.0))


func _katma_a(x: float, a: float, dur: float) -> void:
	if not is_instance_valid(katma):
		return
	katma.set("hover", a > 0.0)
	katma.set("facing", 1 if hal.wx > x else -1)
	var r: RigBase = katma.get("rig")
	r.root_rot = 0.0
	r.set_pose(Hal.POSES["hover" if a > 0.0 else "idle"], 8.0)
	var tw := katma.create_tween().set_parallel(true)
	tw.tween_property(katma, "wx", x, dur).set_trans(Tween.TRANS_SINE)
	tw.tween_property(katma, "alt", a, dur).set_trans(Tween.TRANS_SINE)


func _katma_se_va() -> void:
	if not is_instance_valid(katma):
		return
	katma.set("hover", true)
	katma.set("facing", -1)
	var r: RigBase = katma.get("rig")
	r.set_pose(Hal.POSES["fly"], 9.0)
	var tw := katma.create_tween().set_parallel(true)
	tw.tween_property(r, "root_rot", -1.1, 0.4)
	tw.tween_property(katma, "wx", katma.get("wx") - 1700.0, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(katma, "alt", 520.0, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	burst("ring", katma.get("wx"), katma.get("wz"), 20.0, D.VERDE, 1.2)
	Sfx.play("whoosh", -3.0, 0.0, 0.9)


## Sinestro en luz verde: la llamada es de anillo a anillo.
func _holograma() -> void:
	var s: Node2D = npc("sinestro", 1420.0, 140.0, -1)
	(s.get("rig") as CanvasItem).modulate = Color(0.55, 1.35, 0.8, 0.0)
	s.set("draw_shadow", false)
	s.create_tween().tween_property(s.get("rig"), "modulate:a", 0.72, 0.8)
	burst("ring", 1420.0, 140.0, 100.0, D.VERDE, 1.6)
	Sfx.play("ring", -3.0, 0.0, 0.7)
	hal.facing = 1
	_npcs[-1].set_meta("holograma", true)


func _apaga_holograma() -> void:
	for n: Variant in _npcs:
		if is_instance_valid(n) and n.has_meta("holograma"):
			n.create_tween().tween_property(n.get("rig"), "modulate:a", 0.0, 0.5)

# ---------------------------------------------------------------- combate

func make_enemy(e: Array) -> Enemy:
	match String(e[0]):
		"guardia":
			return GuardiaSinestro.new()
		"infantry", "heavy":
			var s := SoldadoKorugar.new()
			s.kind = String(e[0])
			return s
	return super.make_enemy(e)


## Lo que cae del cielo (sin autor) también lo para la cúpula de Katma.
func enemy_attack_box(hb: Array, src: Variant, info: Dictionary) -> void:
	if src == null and is_instance_valid(_aliada) and _aliada.cubre_a(hal) and Actor.overlap(hb, hal.box()):
		burst("guard", hal.wx, hal.wz, hal.alt + 230.0, D.VERDE, 1.2)
		Sfx.play("block", -4.0, 0.05, 1.1)
		return
	super.enemy_attack_box(hb, src, info)


## Cada maniobra se explica una vez, cuando aparece.
func _canta_maniobra(que: String) -> void:
	match que:
		"cruzado":
			say_once("man_cruzado", "KATMA TUI", "¡Fuego cruzado! ¡Fuera de la línea roja!", 2.2)
		"supresion":
			say_once("man_supresion", "SOLDADO", "¡A la otra Linterna! ¡Que no se mueva!", 2.0)


## Lo que ya venía de camino (artillería, pasadas, disparos sueltos) no hiere en una escena:
## Hal no puede moverse, y caer tras rendir al comandante obligaría a repetir el duelo.
func _process(delta: float) -> void:
	super(delta)
	if cine.active:
		hal.invuln = maxf(hal.invuln, 0.3)


## Las armas de Korugar disparan en carmín.
func spawn_projectile(team: int, from: Vector3, vel: Vector3, dmg: float, opts: Dictionary = {}) -> Projectile:
	var p: Projectile = super.spawn_projectile(team, from, vel, dmg, opts)
	p.tono = Color(1.0, 0.42, 0.34)
	return p


func _on_enemy_spawned(en: Enemy) -> void:
	if en.rig != null:
		en.rig.uniforme_korugar()
	elif en is Drone:
		(en as Drone).uniforme_korugar()


## Cortina de cierre que cae a la vista. En el duelo hay una en cada extremo.
func _cierra_calle(x: float, de_golpe: bool = false) -> void:
	var c := Impulso.Cortina.new()
	c.level = self
	c.wx = x
	world.add_child(c)
	_decor.append(c)
	if de_golpe:
		return
	c.cae()
	shake(7.0)
	Sfx.play("alarm", -10.0, 0.0, 0.8)
