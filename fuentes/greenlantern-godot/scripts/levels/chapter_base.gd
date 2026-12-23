class_name ChapterBase
extends LevelBase
## Base de los capítulos 3 a 8 (ver docs/CAPITULOS_03_08.md).
##
## Reúne lo que comparten: fases con nombre (`_ph_<fase>` las prepara y
## `_tk_<fase>` las actualiza cada fotograma), objetivos con condición
## (`goal`), cartelas de título y de cierre, personajes del Cuerpo (`npc`),
## y las mecánicas nuevas de la campaña:
##   Civ    civil o superviviente: atrapado, espera, sigue a Hal, a salvo
##   Strut  estructura dañada que se derrumba si Hal no la sostiene
##   Ward   algo que proteger (nave, motores, grupo de civiles) bajo fuego
##   Rival  Linterna al que hay que contener sin herirlo de gravedad
##   aliados que combaten a su aire (`ally_fight`)
##   recarga en la Batería (`battery_poi`) y gasto de voluntad (`hal.cost_mul`)

const C2 := preload("res://scripts/levels/cap02.gd")
## Último capítulo implementado: el botón «Capítulo N+1» de los resultados
## solo aparece hasta aquí (ver también PLAYABLE en title.gd).
const LAST_CHAPTER := 8

const BG_SPACE := 0
const BG_PLANET := 1
const BG_FAR := 2
const BG_NEAR := 3

var _decor: Array = []
var _npcs: Array = []
var civs: Array = []
var struts: Array = []
var wards: Array = []
var rivals: Array = []
var allies: Array = []           # Npc que combaten (ver ally_fight)
var _ally_t: Dictionary = {}
var _fliers: Node2D = null
var _goal_check: Callable = Callable()
var _goal_done: Callable = Callable()
var _talked: Dictionary = {}
var _hub_need: Array = []
var _hub_then: Callable = Callable()
var _end_card: CanvasLayer = null
var pois_total: int = 0
var pois_found: int = 0
var saved: int = 0
var lost: int = 0
var harsh_hits: int = 0          # golpes graves a compañeros (contención)
var safe_x: float = -1.0         # los civiles que cruzan safe_x quedan a salvo
var safe_left: bool = false      # zona segura a la izquierda (x < safe_x)
var sky_mode: String = "oa"


# ---------------------------------------------------------------- datos del capítulo

## Fases en orden. `next_phase` avanza; tras la última, `_end_chapter`.
func phases() -> Array:
	return []


func chapter_num() -> int:
	return 3


func chapter_title() -> String:
	return ""


func chapter_year() -> String:
	return "2007"


## Expedientes del Archivo que se desbloquean al completar el capítulo.
func files_seen() -> Array:
	return []


func results_info() -> Dictionary:
	var n: int = chapter_num()
	var nx: bool = n < LAST_CHAPTER
	return {"title": "CAPÍTULO %d COMPLETADO" % n, "sub": chapter_title().capitalize(), "key": "cap%d" % n,
		"replay": "res://scenes/Cap%02d.tscn" % n, "next": ("res://scenes/Cap%02d.tscn" % (n + 1)) if nx else "",
		"next_label": "Capítulo %d" % (n + 1), "next_mission": "cap%d" % (n + 1)}


func _bg_layers() -> Array:
	return [
		["res://assets/art/espacio.png", Vector2(0.04, 0.05), Vector2(-400, -900), Vector2(2048, 0), 1.9],
		["res://assets/art/planeta.png", Vector2(0.0, 0.0), Vector2(1300, 160), Vector2(0, 0), 0.5],
		["res://assets/art/oa_ciudad.png", Vector2(0.18, 0.25), Vector2(0, 40), Vector2(2400, 0), 1.0],
		["res://assets/art/oa_cerca.png", Vector2(0.38, 0.45), Vector2(0, 230), Vector2(2400, 0), 1.0, true],
	]


func _configure_hal(h: Hal) -> void:
	h.has_ring = true
	h.can_fly = true
	h.unlock_all()
	h.set_suited(true)
	h.max_alt = 700.0


func _setup() -> void:
	lines = {
		"will_empty": ["ANILLO", "Voluntad agotada. Recupérate antes de construir.", 2.6],
		"dead": ["ANILLO", "Constantes vitales críticas. Reiniciando la sección.", 2.4],
	}
	_cielo = CieloProfundo.new(self, _bg[BG_SPACE], _bg.slice(BG_FAR))   # antes: los Linternas pasan por delante
	_fliers = C2.Fliers.new()
	_fliers.z_index = -99
	add_child(_fliers)
	var key: String = "gl_cap%d_fase" % chapter_num()
	var ph: Array = phases()
	var first: String = String(ph[0]) if not ph.is_empty() else ""
	_start_phase(String(Game.get_meta(key, first)))
	if Game.has_meta(key):
		Game.remove_meta(key)


# ---------------------------------------------------------------- cielo y suelo

## "space"/"korugar_space": espacio con planeta; "oa"/"dusk"/"night": Oa;
## "korugar": cielo carmesí de Korugar; "inside": interior, sin cielo.
var _cielo: CieloProfundo = null


func sky(which: String) -> void:
	sky_mode = which
	match which:
		"space", "korugar_space", "hull":
			var kor: bool = which == "korugar_space"
			set_bg_visible(BG_SPACE, true)
			set_bg_visible(BG_PLANET, true)
			set_bg_visible(BG_FAR, false)
			set_bg_visible(BG_NEAR, false)
			tint_bg(BG_SPACE, Color(1.0, 0.8, 0.85) if kor else Color.WHITE)
			tint_bg(BG_PLANET, Color(1.0, 0.55, 0.45) if kor else Color.WHITE)
			RenderingServer.set_default_clear_color(Color(0.03, 0.01, 0.02) if kor else Color(0.01, 0.015, 0.03))
		"inside":
			for i in 4:
				set_bg_visible(i, false)
			RenderingServer.set_default_clear_color(Color(0.012, 0.016, 0.022))
		"korugar":
			set_bg_visible(BG_SPACE, true)
			set_bg_visible(BG_PLANET, false)
			set_bg_visible(BG_FAR, false)
			set_bg_visible(BG_NEAR, false)
			tint_bg(BG_SPACE, Color(1.0, 0.5, 0.42))
			RenderingServer.set_default_clear_color(Color(0.09, 0.02, 0.03))
		_:
			set_bg_visible(BG_SPACE, true)
			set_bg_visible(BG_PLANET, false)
			set_bg_visible(BG_FAR, true)
			set_bg_visible(BG_NEAR, true)
			var k: Color = {"oa": Color(0.75, 1.0, 0.85), "dusk": Color(0.62, 0.72, 0.86)}.get(which, Color(0.42, 0.52, 0.72))
			tint_bg(BG_SPACE, k)
			tint_bg(BG_FAR, Color.WHITE.lerp(k, 0.5))
			tint_bg(BG_NEAR, Color.WHITE.lerp(k, 0.6).darkened(0.1))
			RenderingServer.set_default_clear_color(Color(0.01, 0.04, 0.03) if which == "oa" else Color(0.01, 0.02, 0.04))
	if _fliers != null:
		_fliers.set("active", which in ["oa", "dusk"])
	if _cielo != null:
		_cielo.poner(which)


## El decorado puede imponer el suyo (ver `Ambiente`).
func perfil_ambiente() -> String:
	return {"oa": "oa_dia", "dusk": "oa_ocaso", "night": "oa_noche", "inside": "estacion", "hull": "casco", "korugar": "kor_calle"}.get(sky_mode, "")


func _floor_visible() -> bool:
	return not hal.guided and sky_mode not in ["space", "korugar_space"]


func _draw_ground(a: float, b: float, back: float, front: float) -> void:
	match sky_mode:
		"inside", "korugar", "hull":
			var ins: bool = sky_mode != "korugar"
			if ins:
				# metal con algo de luz al frente: el traje negro ya no se funde con el suelo
				var s0 := Color(0.085, 0.1, 0.118)
				var s1 := Color(0.145, 0.165, 0.188)
				_floor.draw_primitive(PackedVector2Array([Vector2(a, back), Vector2(b, back), Vector2(b, front), Vector2(a, front)]), PackedColorArray([s0, s0, s1, s1]), PackedVector2Array())
			else:
				_floor.draw_rect(Rect2(a, back, b - a, front - back), Color(0.16, 0.07, 0.07))
			var step: float = 160.0 if ins else 220.0
			# las juntas van inclinadas 45 px: la primera no asoma por el borde izquierdo
			var x: float = ceilf((a + 45.0) / step) * step
			while x < b:
				_floor.draw_line(Vector2(x, back), Vector2(x - 45.0, front), Color(0.4, 0.6, 0.7, 0.08) if ins else Color(1.0, 0.7, 0.4, 0.07), 2.0)
				x += step
			_floor.draw_rect(Rect2(a, front, b - a, 26), Color(0.03, 0.035, 0.04) if ins else Color(0.1, 0.04, 0.04))
			_floor.draw_line(Vector2(a, front), Vector2(b, front), Color(1.0, 0.6, 0.3, 0.35) if ins else Color(1.0, 0.82, 0.3, 0.5), 3.0)
		_:
			super._draw_ground(a, b, back, front)


# ---------------------------------------------------------------- fases

func _start_phase(p: String) -> void:
	phase = p
	phase_t = 0.0
	hud.objective = ""
	hud.prompt = ""
	hud.quita_pista()
	_goal_check = Callable()
	_goal_done = Callable()
	unlock_input()
	# cada sección empieza con Hal recuperado
	if hal.state != "dead":
		hal.heal_full()
	print("FASE cap%d: %s" % [chapter_num(), p])
	# música y ambiente de la fase (MapaMusical.FASES); la fase puede cambiarlos después
	Sfx.cue_fase(chapter_num(), p)
	if has_method("_ph_" + p):
		call("_ph_" + p)
	_floor.queue_redraw()


func next_phase() -> void:
	var ph: Array = phases()
	var i: int = ph.find(phase)
	if i < 0 or i + 1 >= ph.size():
		_end_chapter()
	else:
		_start_phase(String(ph[i + 1]))


func _phase_process(delta: float) -> void:
	_ally_process(delta)
	_companion_process(delta)
	_civ_process(delta)
	if hal.guided:
		run_guided()
	if has_method("_tk_" + phase):
		call("_tk_" + phase, delta)
	if not cine.active and _goal_check.is_valid() and bool(_goal_check.call()):
		var d: Callable = _goal_done
		_goal_check = Callable()
		_goal_done = Callable()
		if d.is_valid():
			d.call()


## Objetivo: muestra `text` y, cuando `check` devuelve true, llama a `then`.
func goal(text: String, check: Callable, then: Callable) -> void:
	hud.objective = text
	_goal_check = check
	_goal_done = then


## Objetivo con contador: «texto (n/total)»; se cumple al llegar a `total`.
func goal_n(text: String, count: Callable, total: int, then: Callable) -> void:
	_goal_text = text
	_goal_count = count
	_goal_total = total
	goal("%s (0/%d)" % [text, total], _goal_n_check, then)


var _goal_text: String = ""
var _goal_count: Callable = Callable()
var _goal_total: int = 0


func _goal_n_check() -> bool:
	var n: int = int(_goal_count.call())
	hud.objective = "%s (%d/%d)" % [_goal_text, mini(n, _goal_total), _goal_total]
	return n >= _goal_total


func trapped_left() -> int:
	var n: int = 0
	for c in civs:
		if is_instance_valid(c) and c.state == "trapped":
			n += 1
	return n


## Limpia lo que deja una fase: decorado, personajes, enemigos y objetos.
func clear_stage() -> void:
	fondo_min = 0.0
	clear_enemies()
	clear_guided_props()
	end_guided()
	for n in _decor + _npcs + civs + struts + wards + rivals:
		if is_instance_valid(n):
			n.queue_free()
	_decor.clear()
	_npcs.clear()
	_companions.clear()
	_reacts.clear()
	_leader = null
	_lead_frena = false
	hud.clear_comms(false)
	civs.clear()
	struts.clear()
	wards.clear()
	rivals.clear()
	allies.clear()
	_ally_t.clear()
	boss = null
	hud.boss = null
	for c in world.get_children():
		if c is Prop:
			interactables.erase(c)
			c.queue_free()
	pits = []
	field = Vector2(-1, -1)
	platforms.clear()
	targets.clear()
	walls.clear()
	safe_x = -1.0
	safe_left = false
	hal.cost_mul = 1.0
	hal.regen_mul = 1.0
	hal.rig.scale = Vector2.ONE   # un viaje lo encoge al alejarse (Viaje)


func place_hal(x: float, z: float, a: float = 0.0) -> void:
	_kill_hal_tween()
	hal.wx = x
	hal.wz = z
	hal.alt = a
	hal.facing = 1
	hal.reset_motion()
	cam.position.x = x + 200.0
	cam.reset_smoothing()


## Escenario estándar: limpia, pone el cielo, los límites y a Hal.
func stage(sky_: String, x1: float, hx: float = 500.0, hz: float = 150.0) -> void:
	clear_stage()
	sky(sky_)
	bounds = Vector2(0, x1)
	place_hal(hx, hz)


# ---------------------------------------------------------------- personajes

## Personaje del Cuerpo o civil: sinestro, kilowog, tomar_re, chp, arisia,
## katma, salaak, gnort, alien (Linterna anónimo: `especie`), civil.
func npc(kind: String, x: float, z: float, face: int = -1, opts: Dictionary = {}) -> Node2D:
	var n: C2.Npc = C2.Npc.new()
	n.level = self
	var r: LanternRig = LanternRig.de(kind)
	for k in opts.keys():
		r.set(k, opts[k])
	if kind == "civil":
		r.hand_col = r.skin
	n.rig = r
	n.wx = x
	n.wz = z
	n.facing = face
	n.shadow_r = {"kilowog": 56.0, "chp": 18.0, "gnort": 48.0}.get(kind, 40.0)
	if r.flota:
		n.shadow_alpha = 0.3   # en el aire: sombra pequeña y tenue, separada del cuerpo
	world.add_child(n)
	_npcs.append(n)
	return n


## Si la conversación activa es con un personaje que flota (Ch'p), o el punto lo pide
## («cartel_bajo»), el cartel baja para no taparlo.
func _update_interactables() -> void:
	super._update_interactables()
	var bajo: bool = _poi_near != null and bool(_poi_near.get_meta("cartel_bajo", false))
	if _poi_near != null:
		for n in _npcs:
			if is_instance_valid(n) and n.rig is LanternRig and (n.rig as LanternRig).flota \
					and absf(n.wx - _poi_near.wx) < 90.0:
				bajo = true
	hud.prompt_bajo = bajo


## Personaje que flota a `a` de altura (Linterna en vuelo).
func npc_fly(kind: String, x: float, z: float, a: float, face: int = -1, especie: String = "") -> Node2D:
	var n: C2.Npc = npc(kind, x, z, face, {} if especie == "" else {"especie": especie})
	n.alt = a
	n.hover = true
	n.pose = Hal.POSES["hover"]
	return n


## Guardianes en fila (vista frontal), flotando.
func guardians_row(x0: float, n: int = 5, alt_: float = 120.0) -> void:
	for i in n:
		var g: C2.Npc = C2.Npc.new()
		g.level = self
		var gr := GuardianRig.new()
		gr.elder = i == int(n / 2)
		g.rig = gr
		g.wx = x0 + i * 170.0
		g.wz = 6.0
		g.alt = alt_
		g.hover = true
		g.draw_shadow = false
		g.pose = {"lean": -0.05, "head": 0.05, "l_sh": 0.35, "l_el": 1.3, "r_sh": 0.4, "r_el": 1.35, "l_hip": 0.0, "l_knee": 0.0, "r_hip": 0.0, "r_knee": 0.0, "drop": 0.0}
		world.add_child(g)
		_npcs.append(g)


## Conversación con un personaje: POI que reproduce `steps` y marca `id`.
func talk_poi(id: String, x: float, z: float, label: String, steps: Array) -> void:
	var p := add_poi("talk_" + id, x, z, label)
	p.set_meta("look", "none")
	p.set_meta("steps", steps)


## Punto que observar o escanear (cuenta para Exploración).
func look_poi(id: String, x: float, z: float, label: String, steps: Array = []) -> void:
	var p := add_poi("look_" + id, x, z, label)
	p.set_meta("look", "glow")
	p.set_meta("steps", steps)
	pois_total += 1


func on_interact(id: String, p: Prop) -> void:
	if id.begins_with("talk_"):
		_talked[id.substr(5)] = true
		cine.play(p.get_meta("steps"), func() -> void: _hub_check())
		return
	if id.begins_with("look_"):
		_talked[id.substr(5)] = true
		pois_found += 1
		add_score("explore", 250)
		burst("ring", p.wx, p.wz, 0.0, Color(0.5, 1.0, 0.7), 0.6)
		var st: Array = p.get_meta("steps", [])
		if not st.is_empty():
			cine.play(st, func() -> void: _hub_check(), false)
		else:
			_hub_check()
		return
	if id.begins_with("brace_"):
		_brace(p)
		return
	if id.begins_with("free_"):
		_free_civ(p)
		return
	if id == "recarga":
		_recharge(p)
		return
	on_poi(id, p)


## POI propios de cada capítulo.
func on_poi(_id: String, _p: Prop) -> void:
	pass


## Paso que exige hablar con (o mirar) `ids`; después, `then`.
func hub_require(ids: Array, then: Callable) -> void:
	_hub_need = ids
	_hub_then = then


func _hub_check() -> void:
	if _hub_need.is_empty():
		return
	for k in _hub_need:
		if not _talked.has(k):
			return
	_hub_need = []
	var f: Callable = _hub_then
	_hub_then = Callable()
	if f.is_valid():
		f.call()


func talked_count(ids: Array) -> int:
	var n: int = 0
	for k in ids:
		if _talked.has(k):
			n += 1
	return n


# ---------------------------------------------------------------- energía

## Estación de recarga junto a la Batería: rellena la voluntad; vuelve a
## estar disponible a los pocos segundos.
func battery_poi(x: float, z: float) -> void:
	var p := add_poi("recarga", x, z, "Recargar el anillo")
	p.set_meta("look", "glow")


func _recharge(p: Prop) -> void:
	hal.will = hal.max_will
	burst("ring", hal.wx, hal.wz, 120.0, Color(0.5, 1.0, 0.7), 1.4)
	Sfx.play("construct", -4.0, 0.0, 1.4)
	say_once("recarga", "ANILLO", "Carga completa. Vínculo con la Batería Central: estable.", 2.6)
	var x: float = p.wx
	var z: float = p.wz
	var ph: String = phase
	get_tree().create_timer(6.0).timeout.connect(func() -> void:
		if is_inside_tree() and phase == ph:
			battery_poi(x, z))


# ---------------------------------------------------------------- rescate

## Civil: si `trapped`, Hal lo libera con una construcción (POI); después
## sigue a Hal hasta la zona segura (`safe_x`).
func add_civ(x: float, z: float, trapped: bool = false, holo: bool = false, skin: Color = Color("#c9a48a")) -> Civ:
	var c := Civ.new()
	c.level = self
	c.wx = x
	c.wz = z
	c.holo = holo
	c.state = "trapped" if trapped else "wait"
	var r := VecinoRig.new()
	r.skin = skin
	r.skin_dk = skin.darkened(0.35)
	r.hand_col = skin
	c.rig = r
	world.add_child(c)
	civs.append(c)
	if trapped:
		_civ_poi("free_%d" % civs.size(), c)
	return c


func _civ_poi(id: String, c: Civ) -> void:
	var p := add_poi(id, c.wx + 40.0, c.wz, "Liberar con una construcción")
	p.set_meta("look", "none")
	p.set_meta("civ", c)


func _free_civ(p: Prop) -> void:
	var c: Variant = p.get_meta("civ")
	# solo se libera a quien sigue atrapado (un derrumbe puede haberlo perdido)
	if c == null or not is_instance_valid(c) or c.state != "trapped":
		return
	if hal.will < 15.0 * hal.cost_mul:
		say("ANILLO", "Voluntad insuficiente para la palanca.", 2.0)
		_civ_poi(String(p.get_meta("id")), c)
		return
	hal.will -= 15.0 * hal.cost_mul
	burst("ring", c.wx, c.wz, 60.0, Color(0.5, 1.0, 0.7), 1.0)
	Sfx.play("construct", -4.0)
	add_score("constructs", 120)
	c.state = "wait"


func _civ_process(delta: float) -> void:
	for c in civs:
		if not is_instance_valid(c) or c.state in ["safe", "lost", "trapped"]:
			continue
		if c.state == "wait" and absf(c.wx - hal.wx) < 240.0 and hal.alt < 220.0:
			c.state = "follow"
			c.slot = _follow_count()
		if c.state == "follow":
			var tx: float = hal.wx - hal.facing * (90.0 + c.slot * 70.0)
			c.wx = move_toward(c.wx, tx, 320.0 * delta)
			c.wz = move_toward(c.wz, clampf(hal.wz + c.slot * 18.0, 0.0, DEPTH), 160.0 * delta)
			c.moving = absf(c.wx - tx) > 8.0
			if safe_x >= 0.0 and ((not safe_left and c.wx > safe_x) or (safe_left and c.wx < safe_x)):
				c.state = "safe"
				c.moving = false
				saved += 1
				add_score("objectives", 200)
				burst("ring", c.wx, c.wz, 40.0, Color(0.6, 1.0, 0.8), 0.8)


func _follow_count() -> int:
	var n: int = 0
	for c in civs:
		if is_instance_valid(c) and c.state == "follow":
			n += 1
	return n


## Civiles que aún no están a salvo (ni perdidos).
func civs_left() -> int:
	var n: int = 0
	for c in civs:
		if is_instance_valid(c) and c.state not in ["safe", "lost"]:
			n += 1
	return n


## Estructura dañada: aguanta `life` segundos; Hal la sostiene con una
## construcción (POI) gastando voluntad.
func add_strut(x: float, z: float, life: float, label: String = "Sostener la estructura") -> Strut:
	var s := Strut.new()
	s.level = self
	s.wx = x
	s.wz = z
	s.life = life
	s.left = life
	world.add_child(s)
	struts.append(s)
	_strut_poi("brace_%d" % struts.size(), s, label)
	return s


func _strut_poi(id: String, s: Strut, label: String) -> void:
	var p := add_poi(id, s.wx, s.wz + 30.0, label)
	p.set_meta("look", "none")
	p.set_meta("strut", s)


func _brace(p: Prop) -> void:
	var s: Variant = p.get_meta("strut")
	if s == null or not is_instance_valid(s) or s.fallen:
		return
	var cost: float = 25.0 * hal.cost_mul
	if hal.will < cost:
		say("ANILLO", "Voluntad insuficiente para un soporte.", 2.0)
		_strut_poi(String(p.get_meta("id")), s, String(p.get_meta("label")))
		return
	hal.will -= cost
	hal.will_delay = 1.2
	s.braced = true
	add_score("constructs", 250)
	burst("ring", s.wx, s.wz, 200.0, Color(0.5, 1.0, 0.7), 1.4)
	Sfx.play("construct", -2.0, 0.0, 0.8)


func on_strut_fallen(s: Strut) -> void:
	strike_at(s.wx, s.wz, 0.0, 220.0, 30.0, Color(1.0, 0.6, 0.3))
	shake(18.0)
	lost += 1
	for c in civs:
		if is_instance_valid(c) and c.state != "safe" and absf(c.wx - s.wx) < 220.0:
			c.state = "lost"
			c.visible = false
	for pr in interactables.duplicate():
		if not is_instance_valid(pr):
			continue
		var civ: Variant = pr.get_meta("civ", null)
		# el POI del puntal y el de «liberar» de los civiles que se han perdido
		if pr.get_meta("strut", null) == s or (civ != null and is_instance_valid(civ) and civ.state == "lost"):
			interactables.erase(pr)
			pr.queue_free()
	say("ANILLO", "Derrumbe. Sección comprometida.", 2.4)


func struts_braced() -> int:
	var n: int = 0
	for s in struts:
		if is_instance_valid(s) and s.braced:
			n += 1
	return n


func struts_fallen() -> int:
	var n: int = 0
	for s in struts:
		if is_instance_valid(s) and s.fallen:
			n += 1
	return n


func add_ward(x: float, z: float, a: float, kind: String, hp_: float = 100.0) -> Ward:
	var w := Ward.new()
	w.level = self
	w.wx = x
	w.wz = z
	w.alt = a
	w.kind = kind
	w.hp = hp_
	w.max_hp = hp_
	world.add_child(w)
	wards.append(w)
	return w


func on_ward_lost(_w: Ward) -> void:
	say("ANILLO", "Objetivo protegido perdido.", 2.0)
	on_hal_dead()


# ---------------------------------------------------------------- aliados

## Un Npc que combate: cada `every` segundos dispara al enemigo más cercano.
func ally_fight(n: Node2D, every: float = 2.4, dmg: float = 14.0) -> void:
	allies.append(n)
	_ally_t[n] = [every * randf_range(0.5, 1.0), every, dmg]


func _ally_process(delta: float) -> void:
	if cine.active:
		return
	for n in allies:
		if not is_instance_valid(n) or not _ally_t.has(n):
			continue
		var d: Array = _ally_t[n]
		d[0] = float(d[0]) - delta
		if float(d[0]) > 0.0:
			continue
		d[0] = float(d[1])
		var best: Enemy = null
		var bd: float = 1100.0
		for e in enemies:
			if is_instance_valid(e) and not e.dead and not e.surrendered:
				var dist: float = absf(e.wx - n.wx)
				if dist < bd:
					bd = dist
					best = e
		if best == null:
			continue
		n.set("facing", 1 if best.wx > n.wx else -1)
		# gesto de ataque: brazo extendido y el rayo sale de la mano del anillo
		var hand := wpos(n.wx + float(n.get("facing")) * 40.0, n.wz, n.alt + 120.0)
		var rg: Variant = n.get("rig")
		if rg is RigBase:
			# la pose acaba de pedirse: la mano aún está abajo, así que se mira dónde quedará
			(rg as RigBase).set_pose(Hal.POSES["cast"], 40.0)
			hand = world.to_local((rg as RigBase).joint_destino("r_hand", int(n.get("facing"))))
		npc_act(n, "cast", 0.55)
		if rg is RigBase:
			(rg as RigBase).blend_speed = 40.0
		var fx := Beam.new()
		fx.a = hand
		fx.b = wpos(best.wx, best.wz, best.alt + (0.0 if best is Drone else 90.0))   # el dron se ancla en su centro
		fx.col = Color(0.45, 1.0, 0.6)
		fx.contorno = rg is LanternRig and (rg as LanternRig).look == "sinestro"
		world.add_child(fx)
		Sfx.play("shot", -12.0, 0.1, 1.2)
		best.take_hit({"dmg": float(d[2]), "dir": int(n.get("facing")), "heavy": false})


## Rayo de luz entre dos puntos del mundo (x, z, altura); con `contorno`, borde oscuro
## para que destaque sobre fondos claros (los de Sinestro).
func beam(a: Vector3, b: Vector3, col: Color, contorno: bool = false) -> void:
	var fx := Beam.new()
	fx.a = Vector2(a.x, FLOOR_Y + a.y - a.z)
	fx.b = Vector2(b.x, FLOOR_Y + b.y - b.z)
	fx.col = col
	fx.contorno = contorno
	world.add_child(fx)
	Sfx.play("shot", -12.0, 0.1, 1.2)


## Enemigos reales (no simulados): sin interferencia de holograma y con el
## tinte de su bando.
func spawn_real(w: Array, tint: Color = Color.WHITE) -> void:
	var before: int = enemies.size()
	spawn_wave(w)
	for i in range(before, enemies.size()):
		var e: Enemy = enemies[i]
		var r: Variant = e.get("rig")
		if r != null and r is CanvasItem:
			(r as CanvasItem).modulate = tint
			if (r as Object).get("holo") != null:
				(r as Object).set("holo", 0.0)


func enemies_alive() -> int:
	var n: int = 0
	for e in enemies:
		if is_instance_valid(e) and not e.dead and not e.surrendered:
			n += 1
	return n


func add_rival(x: float, z: float, a: float, kind: String = "alien", opts: Dictionary = {}) -> Rival:
	var r := Rival.new()
	r.level = self
	r.wx = x
	r.wz = z
	r.alt = a
	var rig := LanternRig.new().setup(kind)
	for k in opts.keys():
		rig.set(k, opts[k])
	r.rig = rig
	world.add_child(r)
	rivals.append(r)
	targets.append(r)
	return r


func rivals_left() -> int:
	var n: int = 0
	for r in rivals:
		if is_instance_valid(r) and not r.contained:
			n += 1
	return n


func on_rival_harsh(_r: Rival) -> void:
	harsh_hits += 1
	say("HAL", "Cuidado... Es uno de los nuestros. Solo contenerlo.", 2.4)


# ---------------------------------------------------------------- cartelas

func title_card(big: String, mid: String, small: String) -> void:
	var card := CanvasLayer.new()
	card.layer = 40
	card.add_to_group(&"rotulo")
	card.add_to_group(&"rotulo_titulo")
	add_child(card)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.position = Vector2(-560, -170)
	v.custom_minimum_size = Vector2(1120, 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var velo := UI.velo(440.0, -30.0)
	velo.modulate.a = 0.0
	card.add_child(velo)
	card.add_child(v)
	for spec in [[big, 120, UI.GREEN], [mid, 38, Color(1.0, 0.97, 0.92)], [small, 26, Color(0.85, 1.0, 0.9)]]:
		var l := UI.label(String(spec[0]), int(spec[1]), spec[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	v.modulate.a = 0.0
	var tw := card.create_tween()   # muere con la cartela si se salta la escena
	tw.tween_property(v, "modulate:a", 1.0, 0.9)
	tw.parallel().tween_property(velo, "modulate:a", 1.0, 0.7)
	tw.tween_interval(2.2)
	tw.tween_property(v, "modulate:a", 0.0, 0.9)
	tw.parallel().tween_property(velo, "modulate:a", 0.0, 0.9)
	tw.tween_callback(func() -> void:
		if is_instance_valid(card):
			card.queue_free())


func chapter_card() -> void:
	title_card(chapter_year(), chapter_title(), "CAPÍTULO %d" % chapter_num())


func _end_chapter() -> void:
	if finished or _end_card != null:
		return
	lock_input(99.0)
	add_score("objectives", 800)
	var n: int = chapter_num()
	Game.progress["cap%d_done" % n] = true
	print("CAPITULO %d COMPLETADO" % n)
	var seen: Array = Game.progress.get("seen_files", [])
	for k in files_seen():
		if not seen.has(k):
			seen.append(k)
	Game.progress["seen_files"] = seen
	Game.save_game()
	_end_card = CanvasLayer.new()
	_end_card.layer = 40
	_end_card.add_to_group(&"rotulo")
	add_child(_end_card)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_card.add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.02, 0.01, 0.0)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.position = Vector2(-560, -150)
	v.custom_minimum_size = Vector2(1120, 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(v)
	for spec in [["GREEN LANTERN", 30, Color(0.85, 1.0, 0.9)], [chapter_title(), 64, UI.GREEN],
			["CAPÍTULO %d  ·  %s" % [n, chapter_year()], 30, Color(0.85, 1.0, 0.9)], [end_text(), 26, Color(0.85, 1.0, 0.9)]]:
		var l := UI.label(String(spec[0]), int(spec[1]), spec[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	v.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(dim, "color:a", 0.88, 1.2)
	tw.parallel().tween_property(v, "modulate:a", 1.0, 1.4)
	tw.tween_interval(3.0)
	tw.tween_property(v, "modulate:a", 0.0, 0.6)
	tw.tween_callback(func() -> void:
		_end_card.queue_free()
		finish())


func end_text() -> String:
	return "Capítulo completado"


# ---------------------------------------------------------------- decorado

func decor(n: Node2D, x: float, z_index_: int = -60) -> Node2D:
	n.position = Vector2(x, FLOOR_Y)
	n.z_index = z_index_
	world.add_child(n)
	_decor.append(n)
	return n


## Oa: la Batería al fondo (más cerca si `near`) y, opcional, un arco.
func oa_decor(battery_x: float = 2600.0, near: bool = false, gate_x: float = -1.0) -> void:
	var bt: C2.Battery = C2.Battery.new()
	bt.anchor_x = battery_x
	bt.par = 0.35 if near else 0.6
	bt.s = 0.95 if near else 0.82
	decor(bt, battery_x)
	if gate_x >= 0.0:
		decor(C2.Gate.new(), gate_x, -55)


# ---------------------------------------------------------------- derrota y pruebas

func retry_phase() -> void:
	super.retry_phase()
	_start_phase(phase)


## Pruebas automáticas: «matar» derrota a enemigos y contiene a los rivales;
## «cumplir» da por completado el objetivo actual; un nombre de fase salta a ella.
func debug_phase(p: String) -> void:
	if cine.active:
		cine.skip()
	if p == "matar":
		for e in enemies.duplicate():
			if is_instance_valid(e) and e is Enemy and not e.dead:
				e.guard_broken_t = 5.0
				e.take_hit({"dmg": 9999.0, "dir": 1, "knock": 300.0, "c": 0})
		for r in rivals:
			if is_instance_valid(r):
				r.contain()
		return
	if p == "avanza":
		# recorrido automático: derrota, cumple y deja que siga
		if _blacking:
			return
		debug_phase("matar")
		for c in civs:
			if is_instance_valid(c) and c.state not in ["safe", "lost"]:
				c.state = "safe"
		for s in struts:
			if is_instance_valid(s) and not s.fallen:
				s.braced = true
		if hal.guided:
			phase_t += 6.0
		_hub_need = []
		var hub: Callable = _hub_then
		_hub_then = Callable()
		if hub.is_valid():
			hub.call()
		elif not _goal_done.is_valid() and interactables.size() > 0 and not cine.active:
			var pr: Prop = interactables[0]
			interactables.erase(pr)
			on_interact(String(pr.get_meta("id")), pr)
		debug_phase("cumplir")
		return
	if p == "cumplir":
		if _goal_done.is_valid():
			var d: Callable = _goal_done
			_goal_check = Callable()
			_goal_done = Callable()
			d.call()
		return
	if p in phases():
		_start_phase(p)


func evaluation() -> Dictionary:
	var st: Dictionary = hal.stats
	var used: int = (st["constructs"] as Dictionary).size()
	var e := {}
	e["Combate"] = float(score["combat"]) / 2500.0 - float(st["dmg_taken"]) / 700.0
	e["Construcciones"] = float(used) / 6.0 * 0.6 + float(score["constructs"]) / 2500.0
	e["Exploración"] = float(pois_found) / maxf(1.0, pois_total)
	e["Rescate"] = float(saved) / maxf(1.0, saved + lost) - harsh_hits * 0.1
	e["Objetivos"] = clampf(1.0 - deaths * 0.15, 0.0, 1.0) * (1.0 if time_total < 1800.0 else 0.85)
	return e


# ---------------------------------------------------------------- transiciones con escena

var _blacking: bool = false

## Sale de la fase con una transición con escena (en lugar de un corte):
##   "walk": Hal y sus acompañantes salen andando del plano (la cámara se queda)
##   "fly":  despegan juntos y la cámara sube con ellos
##   "pan":  la cámara se aleja hacia el horizonte
## Después funde a negro con el rótulo del lugar siguiente (`caption`), monta
## la fase nueva en negro y vuelve a abrir. `then` sustituye a next_phase.
func leave(style: String = "walk", caption: String = "", then: Callable = Callable()) -> void:
	var done: Callable = then if then.is_valid() else next_phase
	var cx: float = cam.position.x
	var cy: float = cam.position.y
	var zm: float = cam.zoom.x
	var dir: int = hal.facing
	var steps: Array = []
	match style:
		"walk":
			steps.append(["cam", cx, cy, zm, 6.0])
			steps.append(["call", _walk_out.bind(dir)])
			steps.append(["wait", 1.8])
		"fly":
			steps.append(["call", _take_off])
			steps.append(["cam", cx + dir * 120.0, cy - 320.0, zm * 0.9, 0.55])
			steps.append(["wait", 1.6])
		_:
			steps.append(["cam", cx + dir * 560.0, cy - 200.0, zm * 0.82, 0.32])
			steps.append(["wait", 1.7])
	cine.play(steps, blackout.bind(done, caption))


func _walk_out(dir: int) -> void:
	hal.state = "free"
	hal.auto_x = hal.wx + dir * 800.0
	for c in _companions:
		var n: Variant = c[0]
		if is_instance_valid(n) and not bool(n.get("hover")):
			n.call("walk_to", hal.wx + dir * 640.0, 300.0)


## Hal y sus acompañantes despegan a la vez (puño en alto).
func _take_off() -> void:
	_kill_hal_tween()
	hal.state = "cutscene"
	hal.rig.set_pose(Hal.POSES["raise"], 8.0)
	var tw := create_tween().set_parallel(true)
	_hal_tw = tw
	tw.tween_property(hal, "alt", hal.alt + 1000.0, 1.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	burst("ring", hal.wx, hal.wz, hal.alt + 10.0, Color(0.5, 1.0, 0.7), 1.2)
	Sfx.play("construct", -8.0, 0.1, 1.3)
	var k: int = 0
	for c in _companions:
		var n: Variant = c[0]
		if not is_instance_valid(n):
			continue
		k += 1
		n.set("hover", true)
		(n.get("rig") as RigBase).set_pose(Hal.POSES["raise"], 8.0)
		tw.tween_property(n, "alt", float(n.get("alt")) + 1000.0, 1.9).set_delay(0.12 * k).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


var _hal_tw: Tween = null        # despegue o aterrizaje de Hal en curso


func _kill_hal_tween() -> void:
	if _hal_tw != null and _hal_tw.is_valid():
		_hal_tw.kill()
	_hal_tw = null


## Cierre de una prueba: Hal deja lo que tenía a medias (escudo, ataque,
## gancho) y baja planeando al suelo para la conversación, en vez de quedarse
## suspendido en la última pose de vuelo. Pensado como paso «call» de cine.
func land_hal(dur: float = 0.7) -> void:
	_kill_hal_tween()
	var was: String = hal.state
	hal.reset_motion()
	# si la cinemática tenía a Hal en modo escena, lo sigue estando
	if was == "cutscene":
		hal.state = "cutscene"
		hal.rig.set_pose(Hal.POSES["idle"], 6.0)
	if hal.alt <= 2.0:
		hal.alt = 0.0
		return
	var tw := create_tween()
	_hal_tw = tw
	tw.tween_property(hal, "alt", 0.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Fundido a negro largo: monta lo siguiente (`build`) a oscuras, con un
## rótulo del lugar, y vuelve a abrir despacio.
func blackout(build: Callable, caption: String = "", out_t: float = 0.7, hold: float = 0.55, in_t: float = 1.0) -> void:
	if _blacking:
		return
	_blacking = true
	if caption != "":
		hold = maxf(hold, 1.4)   # el rótulo se lee entero en negro y se va antes de abrir
	lock_input(out_t + hold + 0.3)
	var f: Variant = Game.get("_fade")
	var tw := create_tween()
	Game.toma_telon(tw)
	if f is ColorRect:
		tw.tween_property(f, "color:a", 1.0, out_t)
	else:
		tw.tween_interval(out_t)
	tw.tween_callback(func() -> void:
		_blacking = false
		build.call()
		_blacking = true
		if caption != "":
			_caption(caption, hold))
	tw.tween_interval(hold)
	if f is ColorRect:
		tw.tween_property(f, "color:a", 0.0, in_t)
	tw.tween_callback(func() -> void: _blacking = false)


func _caption(text: String, dur: float) -> void:
	var cl := CanvasLayer.new()
	cl.layer = 101
	add_child(cl)
	var l := UI.label(text, 30, Color(0.78, 1.0, 0.86))
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.modulate.a = 0.0
	cl.add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.25)
	tw.tween_interval(maxf(0.2, dur - 0.5))
	tw.tween_property(l, "modulate:a", 0.0, 0.25)
	tw.tween_callback(cl.queue_free)


# ---------------------------------------------------------------- acompañantes

var _companions: Array = []      # [npc, distancia]
var _reacts: Array = []          # [x, quién, texto, npc]
var _leader: Node2D = null       # abre camino en el vuelo guiado
var _lead_k: float = 0.0
var _lead_frena: bool = false    # el tramo guiado ya acabó, pero `_leader` aún vuela frenando

## El personaje acompaña a Hal: andando a su lado (o flotando si vuela).
func companion(n: Node2D, dist: float = 170.0) -> void:
	_companions.append([n, dist])


## Al pasar Hal cerca de `x`, `n` se gira, señala y comenta (`who`: `text`).
func react_at(x: float, who: String, text: String, n: Node2D = null) -> void:
	_reacts.append([x, who, text, n])


## En el vuelo guiado, `n` vuela por delante de Hal más deprisa y marca el
## rumbo pasando por los aros antes que él.
func lead_flight(n: Node2D) -> void:
	_leader = n
	_lead_k = 0.0
	n.set("hover", true)
	var tr := EstelaLinterna.new()
	tr.target = n
	# zona de vuelo: solo mientras dura el vuelo guiado (y su frenada) y `n` abre camino
	tr.zona = func() -> bool: return (hal.guided or _lead_frena) and _leader == n
	world.add_child(tr)
	_decor.append(tr)


func _companion_process(delta: float) -> void:
	if is_instance_valid(_leader) and hal.guided:
		_lead_k = minf(1.0, _lead_k + delta * 0.35)
		var lead: float = lerpf(-260.0, 820.0, _lead_k)
		_leader.wx = hal.guided_cam_x + lead
		var want: float = 380.0
		var best: float = INF
		for pr in world.get_children():
			if pr is Prop and (pr as Prop).kind == "ring" and (pr as Prop).wx > _leader.wx - 40.0 and (pr as Prop).wx < best:
				best = (pr as Prop).wx
				want = (pr as Prop).alt - 90.0
		_leader.alt = lerpf(_leader.alt, want, clampf(delta * 2.4, 0.0, 1.0))
		_leader.wz = lerpf(_leader.wz, hal.wz, clampf(delta * 2.0, 0.0, 1.0))
		var r: RigBase = _leader.get("rig")
		r.set_pose(Hal.POSES["fly"], 10.0)
		r.root_rot = lerpf(r.root_rot, 1.3, clampf(delta * 6.0, 0.0, 1.0))
		_leader.set("facing", 1)
	for c in _companions:
		var n: Variant = c[0]
		if not is_instance_valid(n) or n == _leader and hal.guided or n.has_meta("holding") or cine.active:
			continue
		var tx: float = hal.wx - hal.facing * float(c[1])
		if bool(n.get("hover")) or hal.alt > 180.0:
			n.set("hover", true)
			n.wx = lerpf(n.wx, tx, clampf(delta * 1.8, 0.0, 1.0))
			n.alt = lerpf(n.alt, maxf(hal.alt + 30.0, 140.0), clampf(delta * 1.4, 0.0, 1.0))
			n.set("facing", 1 if hal.wx > n.wx else -1)
			if hal.alt < 40.0 and n.alt < 170.0 and absf(n.wx - tx) < 60.0:
				# aterriza junto a Hal
				n.set("hover", false)
				var tw := create_tween()
				tw.tween_property(n, "alt", 0.0, 0.5)
				(n.get("rig") as RigBase).set_pose(Hal.POSES["idle"], 6.0)
		elif absf(tx - n.wx) > 150.0 and float(n.get("_walk_t")) <= 0.0:
			var sp: float = 340.0 if absf(tx - n.wx) < 700.0 else 640.0
			n.call("walk_to", tx, sp, 1 if hal.wx > tx else -1)
		n.wz = move_toward(n.wz, clampf(hal.wz - 50.0, 0.0, DEPTH), 90.0 * delta)
	if cine.active:
		return
	for r in _reacts.duplicate():
		if absf(hal.wx - float(r[0])) < 320.0:
			_reacts.erase(r)
			say(String(r[1]), String(r[2]), 3.2)
			var nn: Variant = r[3]
			if is_instance_valid(nn):
				nn.set("facing", 1 if float(r[0]) > nn.wx else -1)
				npc_act(nn, "point", 1.8)


## Poses de acción de los personajes (además de Hal.POSES).
const ACTS := {
	# sostener algo pesado sobre la cabeza: brazos arriba, piernas flexionadas
	"hold": {"lean": -0.1, "head": 0.28, "l_sh": 2.7, "l_el": 0.42, "r_sh": 2.92, "r_el": 0.36, "l_hip": -0.32, "l_knee": 0.55, "r_hip": 0.38, "r_knee": 0.45, "drop": 10.0},
	# empujar o abrir: los dos brazos al frente, cuerpo echado hacia delante
	"push": {"lean": 0.3, "head": -0.06, "l_sh": 1.45, "l_el": 0.2, "r_sh": 1.6, "r_el": 0.08, "l_hip": -0.45, "l_knee": 0.4, "r_hip": 0.55, "r_knee": 0.3, "drop": 7.0},
	"point": {"lean": 0.04, "head": -0.1, "l_sh": 0.14, "l_el": 0.35, "r_sh": 1.42, "r_el": 0.06, "l_hip": -0.12, "l_knee": 0.12, "r_hip": 0.2, "r_knee": 0.1, "drop": 0.0},
}


## Pone a `n` en la pose `act` (ACTS o Hal.POSES); con `dur` > 0 vuelve
## después a su pose de reposo.
func npc_act(n: Variant, act: String, dur: float = 0.0) -> void:
	if not is_instance_valid(n):
		return
	var p: Dictionary = ACTS.get(act, Hal.POSES.get(act, Hal.POSES["idle"]))
	var rig: RigBase = n.get("rig")
	if rig == null:
		return
	rig.set_pose(p, 12.0)
	if dur <= 0.0:
		return
	# el tween vive en el propio personaje: si se libera antes, no queda una
	# lambda colgando con una captura liberada
	(n as Node).create_tween().tween_interval(dur).finished.connect(func() -> void:
		if is_instance_valid(n) and not n.has_meta("holding"):
			var base: Dictionary = n.get("pose")
			if base.is_empty():
				base = Hal.POSES["hover"] if bool(n.get("hover")) else Hal.POSES["idle"]
			(n.get("rig") as RigBase).set_pose(base, 6.0))


## `n` sostiene una construcción con esfuerzo visible (tiembla, se inclina):
##   "pillar": columnas de luz de las manos al techo (sostener una sección)
##   "bubble": burbuja en `target` (contener una explosión)
##   "pry":    cuña de luz en `target` (abrir una compuerta)
## `prof` es la profundidad (wz) de lo que sujeta, para el orden de dibujo.
## Devuelve el efecto; `release_hold(n)` lo quita.
func hold_construct(n: Node2D, mode: String, target: Vector2 = Vector2.ZERO, size: float = 160.0, prof: float = 0.0) -> Node2D:
	release_hold(n)
	var fx := HoldFx.new()
	fx.who = n
	fx.mode = mode
	fx.target = target
	fx.size = size
	fx.prof = prof
	world.add_child(fx)
	_decor.append(fx)
	n.set_meta("holding", fx)
	return fx


func release_hold(n: Variant) -> void:
	if not is_instance_valid(n) or not n.has_meta("holding"):
		return
	var fx: Variant = n.get_meta("holding")
	n.remove_meta("holding")
	if is_instance_valid(fx):
		fx.call("fade_out")
	var base: Dictionary = n.get("pose")
	if base.is_empty():
		base = Hal.POSES["hover"] if bool(n.get("hover")) else Hal.POSES["idle"]
	(n.get("rig") as RigBase).set_pose(base, 5.0)


## Punto del mundo (coordenadas del nodo `world`) para (x, z, altura).
func wpos(x: float, z: float, a: float) -> Vector2:
	return Vector2(x, FLOOR_Y + z - a)


# ---------------------------------------------------------------- escaneo

## Zona de escaneo: Hal se queda dentro unos segundos mientras el anillo
## barre la zona; al completarse llama a `then`.
func scan_zone(x: float, z: float, secs: float, label: String, then: Callable) -> Node2D:
	var s := ScanZone.new()
	s.level = self
	s.wx = x
	s.wz = z
	s.secs = secs
	s.label = label
	s.then = then
	world.add_child(s)
	_decor.append(s)
	return s


# ---------------------------------------------------------------- clases

## Civil, superviviente u objetivo simulado (`holo`).
class Civ extends Actor:
	var rig: RigBase
	var state: String = "wait"      # trapped, wait, follow, safe, lost
	var slot: int = 0
	var holo: bool = false
	var moving: bool = false
	var facing: int = 1
	var _t: float = 0.0
	var _px: float = 0.0

	func _ready() -> void:
		add_child(rig)
		rig.set_pose(Hal.POSES["idle"], 100.0)
		rig.snap_pose()
		if holo:
			rig.modulate = Color(0.55, 1.0, 0.85, 0.75)
		_px = wx
		sync_pos()

	func _process(delta: float) -> void:
		_t += delta
		if absf(wx - _px) > 0.5:
			facing = 1 if wx > _px else -1
		_px = wx
		rig.facing = facing
		if state == "trapped":
			# agachado, cubriéndose
			rig.set_pose({"lean": 0.5, "head": 0.2, "l_sh": 2.0, "l_el": 1.6, "r_sh": 2.1, "r_el": 1.7, "l_hip": 1.3, "l_knee": 2.0, "r_hip": 1.1, "r_knee": 2.1, "drop": 30.0}, 8.0)
		elif moving:
			var s: float = sin(_t * 9.0)
			rig.set_pose({"lean": 0.12, "head": -0.04, "l_sh": -s * 0.5, "l_el": 0.5, "r_sh": s * 0.5, "r_el": 0.5,
				"l_hip": s * 0.5, "l_knee": maxf(0.0, -s) * 0.8 + 0.1, "r_hip": -s * 0.5, "r_knee": maxf(0.0, s) * 0.8 + 0.1, "drop": 0.0}, 14.0)
		else:
			rig.set_pose(Hal.POSES["idle"], 6.0)
		sync_pos()


## Estructura dañada (columna con viga) que se viene abajo si nadie la sostiene.
class Strut extends Actor:
	var life: float = 20.0
	var left: float = 20.0
	var active: bool = true
	var braced: bool = false
	var fallen: bool = false
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		if active and not braced and not fallen and not level.cine.active:
			left -= delta * (1.3 if Game.diff() >= 3 else 1.0)
			if left <= 0.0:
				fallen = true
				level.on_strut_fallen(self)
		sync_pos()
		queue_redraw()

	func _draw() -> void:
		var h: float = 420.0
		var k: float = clampf(left / maxf(1.0, life), 0.0, 1.0)
		if fallen:
			draw_colored_polygon(PackedVector2Array([Vector2(-120, 0), Vector2(140, 0), Vector2(90, -60), Vector2(-60, -80)]), Color(0.16, 0.15, 0.15))
			return
		var tilt: float = 0.03 if braced else (1.0 - k) * 0.12
		var top := Vector2(sin(tilt) * h, -cos(tilt) * h)
		draw_line(Vector2.ZERO, top, Color(0.22, 0.23, 0.26), 46.0)
		draw_line(Vector2(-12, 0), top + Vector2(-12, 0), Color(0.32, 0.33, 0.36), 8.0)
		for i in 3:
			var p: Vector2 = Vector2.ZERO.lerp(top, 0.3 + 0.2 * i)
			draw_polyline(PackedVector2Array([p + Vector2(-20, 0), p + Vector2(-4, -10), p + Vector2(8, 6), p + Vector2(22, -4)]), Color(1.0, 0.55, 0.25, 0.3 + (1.0 - k) * 0.6), 2.5)
		draw_line(top + Vector2(-160, 0), top + Vector2(160, 0), Color(0.2, 0.21, 0.24), 30.0)
		if braced:
			var c := Color(0.4, 1.0, 0.6, 0.55 + 0.1 * sin(_t * 4.0))
			draw_line(Vector2(-90, 0), top + Vector2(-60, 10), c, 14.0)
			draw_line(Vector2(90, 0), top + Vector2(60, 10), c, 14.0)
			draw_line(Vector2(-90, -h * 0.5), Vector2(90, -h * 0.5), c, 10.0)
		else:
			# tiempo que le queda
			draw_arc(top + Vector2(0, -50), 26.0, -PI * 0.5, -PI * 0.5 + TAU * k, 32, Color(1.0, 0.65 if k > 0.35 else 0.3, 0.25, 0.9), 6.0, true)


## Algo que proteger: nave civil, motores, grupo de civiles, edificio. Pierde
## integridad mientras haya enemigos cerca (menos con el escudo de Hal).
class Ward extends Actor:
	var kind: String = "ship"       # ship, engines, group, recruits, building
	var hp: float = 100.0
	var max_hp: float = 100.0
	var radius: float = 650.0
	var drain: float = 2.2
	var shield: float = 0.0         # 0..1 escudo de Hal
	var lost: bool = false
	var _t: float = 0.0

	var _people: Array = []

	func _ready() -> void:
		draw_shadow = kind in ["group", "recruits", "building"]
		shadow_r = 120.0
		if kind == "group":
			# grupo de civiles: personajes con ropa y piel variadas, agachados
			# si hay amenazas cerca
			var skins: Array = [Color("#c9a48a"), Color("#8a5a3c"), Color("#e0b89a"), Color("#9fc0a8")]
			for i in 4:
				var r := VecinoRig.new()
				r.skin = skins[i]
				r.skin_dk = (skins[i] as Color).darkened(0.35)
				r.dress(i + 1)
				r.position = Vector2(-95.0 + i * 62.0, float(i % 2) * 8.0)
				r.facing = -1 if i % 2 == 0 else 1
				add_child(r)
				r.set_pose(Hal.POSES["idle"], 100.0)
				r.snap_pose()
				_people.append(r)
		elif kind == "recruits":
			# reclutas del Cuerpo: se cubren, pero no se arrodillan
			var especies: Array = ["velada", "felino", "anfibio"]
			for i in 3:
				var r := LinternaRig.new()
				r.especie = especies[i]
				r.position = Vector2(-90.0 + i * 85.0, float(i % 2) * 10.0)
				add_child(r)
				r.set_pose(Hal.POSES["idle"], 100.0)
				r.snap_pose()
				_people.append(r)
		sync_pos()

	func _process(delta: float) -> void:
		_t += delta
		if not lost and not level.cine.active:
			var n: int = 0
			for e in level.enemies:
				if is_instance_valid(e) and not e.dead and not e.surrendered and absf(e.wx - wx) < radius:
					n += 1
			var k: float = (1.0 - shield * 0.8) * (0.7 + 0.15 * Game.diff())
			hp -= n * drain * k * delta
			for i in _people.size():
				var r: RigBase = _people[i]
				if n > 0 and kind == "recruits":
					r.set_pose(Hal.POSES["block"], 6.0)
				elif n > 0:
					r.set_pose({"lean": 0.5, "head": 0.25, "l_sh": 2.0, "l_el": 1.6, "r_sh": 2.1, "r_el": 1.7, "l_hip": 1.2, "l_knee": 1.9, "r_hip": 1.0, "r_knee": 2.0, "drop": 28.0}, 6.0)
				else:
					r.set_pose(Hal.POSES["idle"], 4.0)
			if hp <= 0.0:
				hp = 0.0
				lost = true
				level.on_ward_lost(self)
		sync_pos()
		queue_redraw()

	func _draw() -> void:
		match kind:
			"engines":
				# bloque de motores (se coloca junto a la popa de una nave)
				_chapa(PackedVector2Array([Vector2(-90, -70), Vector2(60, -58), Vector2(60, 58), Vector2(-90, 70)]))
				for j in 3:
					draw_rect(Rect2(-104, -60 + j * 44, 24, 32), Color("#12161c"))
					_tobera(Vector2(-104, -44 + j * 44), 19.0, j)
				if shield > 0.01:
					draw_arc(Vector2(-30, 0), 130.0, 0, TAU, 40, Color(0.4, 1.0, 0.6, 0.5 * shield + 0.1 * sin(_t * 5.0)), 8.0, true)
			"ship":
				for s: float in [-20.0, 20.0]:
					draw_rect(Rect2(-312, s - 13, 26, 26), Color("#12161c"))
					_tobera(Vector2(-312, s), 17.0, int(s))
				_chapa(PackedVector2Array([Vector2(-260, -40), Vector2(200, -60), Vector2(300, 0), Vector2(200, 60), Vector2(-260, 40), Vector2(-300, 0)]))
				# puente, bodegas y banda de transporte civil
				draw_polygon(PackedVector2Array([Vector2(206, -40), Vector2(262, -14), Vector2(252, 0), Vector2(196, -8)]), PackedColorArray([Color("#86b4d8"), Color("#2b4258"), Color("#101a26"), Color("#2b4258")]))
				for i in 6:
					var r := Rect2(-206 + i * 64, -22, 40, 16)
					draw_rect(r.grow(4.0), Color(0.05, 0.07, 0.1, 0.7))
					draw_rect(r, Color(1.0, 0.88, 0.62, 0.86))
					RigBase.mancha(self, r.get_center(), 34.0, Color(1.0, 0.82, 0.5, 0.16))
				draw_line(Vector2(-262, 20), Vector2(222, 26), Color(0.92, 0.94, 0.98, 0.5), 5.0, true)
				if shield > 0.01:
					draw_arc(Vector2(-280, 0), 110.0, 0, TAU, 40, Color(0.4, 1.0, 0.6, 0.5 * shield + 0.1 * sin(_t * 5.0)), 8.0, true)
			"building":
				draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.36, 1.36))   # a la escala de las fachadas
				_bloque()
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			_:
				pass
		var y: float = -140.0 if kind in ["ship", "engines"] else (-540.0 if kind == "building" else -230.0)
		draw_rect(Rect2(-100, y, 200, 12), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-98, y + 2, 196.0 * hp / max_hp, 8), Color(0.4, 1.0, 0.6) if hp > max_hp * 0.35 else Color(1.0, 0.5, 0.3))

	## Casco: lomo con la luz de la estrella, panza en sombra, planchas y filo.
	func _chapa(p: PackedVector2Array) -> void:
		var cols := PackedColorArray()
		for v: Vector2 in p:
			cols.append(Color("#98a5b4").lerp(Color("#232a35"), clampf((v.y + 60.0) / 110.0, 0.0, 1.0)))
		draw_polygon(p, cols)
		var x0: float = p[0].x
		var x1: float = p[1].x
		for i in range(1, 7):
			var x: float = lerpf(x0, x1, i / 7.0)
			draw_line(Vector2(x, -46), Vector2(x - 6, 42), Color(0.03, 0.05, 0.08, 0.3), 2.0, true)
		draw_line(p[0], p[1], Color(0.86, 0.94, 1.0, 0.8), 2.5, true)

	func _tobera(p: Vector2, r: float, i: int) -> void:
		var k: float = 1.0 if hp > 30.0 else 0.35
		RigBase.mancha(self, p + Vector2(-8, 0), r * 2.4, Color(0.4, 0.7, 1.0, 0.42 * k))
		var l: float = (58.0 + 9.0 * sin(_t * 23.0 + i)) * k
		var c := Color(0.72, 0.9, 1.0, 0.9 * k)
		draw_polygon(PackedVector2Array([p + Vector2(0, -r * 0.6), p + Vector2(-l, 0), p + Vector2(0, r * 0.6)]), PackedColorArray([c, Color(c, 0.0), c]))

	## Casa de vecinos: acero y ventanas, sin nada que la distinga de las demás.
	func _bloque() -> void:
		var arriba := Color("#39445a")
		var abajo := Color("#171c26")
		draw_primitive(PackedVector2Array([Vector2(-200, -360), Vector2(160, -360), Vector2(160, 0), Vector2(-200, 0)]), PackedColorArray([arriba, arriba, abajo, abajo]), PackedVector2Array())
		draw_primitive(PackedVector2Array([Vector2(160, -360), Vector2(204, -344), Vector2(204, 0), Vector2(160, 0)]), PackedColorArray([Color("#1a202c"), Color("#1a202c"), Color("#0c0f15"), Color("#0c0f15")]), PackedVector2Array())
		draw_rect(Rect2(-210, -374, 380, 16), Color("#5b6880"))
		for i in 4:
			for j in 3:
				var r := Rect2(-176 + i * 84, -326 + j * 104, 48, 58)
				draw_rect(r.grow(5.0), Color("#10141c"))
				if (i * 3 + j * 5) % 4 == 0:
					draw_rect(r, Color("#141a24"))
				else:
					draw_primitive(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([Color("#ffdca8"), Color("#ffdca8"), Color("#9a7650"), Color("#9a7650")]), PackedVector2Array())
				draw_line(Vector2(r.get_center().x, r.position.y), Vector2(r.get_center().x, r.end.y), Color("#10141c"), 4.0)
		draw_rect(Rect2(-204, -14, 410, 14), Color("#0b0e14"))


## Linterna al que Hal debe contener sin herirlo: lo persigue, dispara rayos
## débiles y, al agotar su resistencia, queda encerrado en una burbuja.
class Rival extends Actor:
	var rig: RigBase
	var hp: float = 60.0
	var max_hp: float = 60.0
	var contained: bool = false
	var facing: int = -1
	var flash: float = 0.0
	var _cd: float = 1.5
	var _t: float = 0.0

	func _ready() -> void:
		add_child(rig)
		rig.set_pose(Hal.POSES["hover"], 100.0)
		rig.snap_pose()
		draw_shadow = true
		shadow_r = 40.0
		sync_pos()

	func is_target() -> bool:
		return not contained

	func box() -> Array:
		return [wx - 30.0, wx + 30.0, wz, 60.0, alt, alt + 190.0]

	func take_hit(info: Dictionary) -> bool:
		if contained:
			return false
		var dmg: float = float(info.get("dmg", 8.0))
		flash = 1.0
		# golpe grave: mucha fuerza sobre un compañero ya debilitado
		if dmg >= 24.0 and hp < max_hp * 0.4:
			level.on_rival_harsh(self)
		hp -= dmg
		wx += float(info.get("dir", 1)) * 30.0
		level.burst("spark", wx, wz, alt + 110.0, Color(0.5, 1.0, 0.7), 0.6)
		if hp <= 0.0:
			contain()
		return true

	func contain() -> void:
		if contained:
			return
		contained = true
		level.targets.erase(self)
		level.add_score("combat", 300)
		level.burst("ring", wx, wz, alt + 100.0, Color(0.5, 1.0, 0.7), 1.2)
		Sfx.play("construct", -4.0, 0.0, 0.7)

	func _process(delta: float) -> void:
		_t += delta
		flash = maxf(0.0, flash - delta * 4.0)
		var hal: Actor = level.hal
		if contained:
			alt = move_toward(alt, 60.0, 120.0 * delta)
		elif not level.cine.active:
			facing = 1 if hal.wx > wx else -1
			var want_x: float = hal.wx - facing * 380.0
			wx = move_toward(wx, want_x, 260.0 * delta)
			wz = move_toward(wz, hal.wz, 120.0 * delta)
			alt = move_toward(alt, clampf(hal.alt + 40.0, 80.0, 520.0), 200.0 * delta)
			_cd -= delta
			if _cd <= 0.0:
				_cd = randf_range(1.8, 3.0) - 0.15 * Game.diff()
				level.beam(Vector3(wx, wz, alt + 120.0), Vector3(hal.wx, hal.wz, hal.alt + 100.0), Color(0.45, 1.0, 0.6))
				if absf(hal.wx - wx) < 900.0:
					hal.hurt({"dmg": 6.0 + Game.diff() * 1.5, "dir": facing, "x": wx})
		rig.facing = facing
		rig.modulate = Color(1.0, 1.0, 1.0).lerp(Color(1.6, 1.6, 1.6), flash)
		rig.root_offset = Vector2(0.0, sin(_t * 2.2) * 5.0)
		sync_pos()
		queue_redraw()

	func _draw() -> void:
		if contained:
			draw_circle(Vector2(0, -100), 120.0, Color(0.4, 1.0, 0.6, 0.25 + 0.08 * sin(_t * 3.0)))
			draw_arc(Vector2(0, -100), 120.0, 0, TAU, 40, Color(0.7, 1.0, 0.8, 0.8), 4.0, true)


## Rayo breve entre dos puntos.
class Beam extends Node2D:
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var col := Color.GREEN
	var contorno: bool = false
	var t: float = 0.0

	func _ready() -> void:
		z_index = 3000

	func _process(delta: float) -> void:
		t += delta
		if t > 0.3:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var k: float = 1.0 - t / 0.3
		draw_line(a, b, Color(col, 0.35 * k), 16.0 * k + 2.0, true)
		if contorno:
			draw_line(a, b, Color(HoldFx.CONTORNO, 0.9 * k), 13.0, true)
			draw_line(a, b, Color(HoldFx.VERDE, 0.95 * k), 8.0, true)
		draw_line(a, b, Color(0.9, 1.0, 0.92, 0.9 * k), 4.0, true)
		draw_circle(b, 14.0 * k + 4.0, Color(col, 0.6 * k))


## Interior de una estación espacial: paneles, luces de emergencia y ventanales.
class StationInterior extends Node2D:
	var length: float = 5000.0
	var dark: float = 0.6
	var t: float = 0.0

	## Para `Ambiente`: un foco de techo cada dos paneles y, entre ellos, el piloto de avería.
	func luces(cx: float) -> Array:
		var l: Array = []
		for i in range(int(floorf((cx - 1300.0) / 400.0)), int(ceilf((cx + 1300.0) / 400.0))):
			if posmod(i, 2) == 0:
				l.append([i * 400.0 + 190.0, 86.0, 0.8, Color(0.72, 0.86, 1.0), 700.0, 420.0])
			else:
				var on: bool = fmod(t + (i + 1) * 0.37, 1.6) < 0.9
				l.append([i * 400.0 + 190.0, 54.0, 0.7 if on else 0.16, Color(1.0, 0.52, 0.28), 0.0, 0.0])
		return l

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-400, -1500, length + 800, 1520), Color(0.04, 0.05, 0.06))
		var x: float = -400.0
		var i: int = 0
		while x < length + 400.0:
			# panel con luz de zócalo: abajo, donde están los personajes, el fondo es más
			# claro que sus trajes negros; hacia el techo se pierde en la sombra
			var alto := Color(0.075, 0.088, 0.108)
			var bajo := Color(0.235, 0.27, 0.31)
			draw_primitive(PackedVector2Array([Vector2(x, -1100), Vector2(x + 380, -1100), Vector2(x + 380, -20), Vector2(x, -20)]), PackedColorArray([alto, alto, bajo, bajo]), PackedVector2Array())
			draw_rect(Rect2(x + 10, -1090, 360, 6), Color(0.3, 0.4, 0.5, 0.3))
			draw_rect(Rect2(x + 24, -470, 332, 3), Color(0.55, 0.68, 0.8, 0.16))
			draw_rect(Rect2(x, -34, 380, 10), Color(0.62, 0.78, 0.9, 0.22))
			if i % 3 == 0:
				draw_rect(Rect2(x + 60, -900, 260, 300), Color(0.01, 0.01, 0.03))
				for s in 8:
					draw_circle(Vector2(x + 80 + (s * 37) % 240, -880 + (s * 71) % 260), 1.6, Color(1, 1, 1, 0.7))
			var on: bool = fmod(t + i * 0.37, 1.6) < 0.9
			RigBase.mancha(self, Vector2(x + 190, -1040), 62.0, Color(1.0, 0.45, 0.2, 0.34 if on else 0.06))
			draw_circle(Vector2(x + 190, -1040), 9.0, Color(1.0, 0.62, 0.36, 0.9 if on else 0.25))
			x += 400.0
			i += 1
		draw_rect(Rect2(-400, -1500, length + 800, 1520), Color(0, 0, 0, dark * 0.6))


## Sala de archivos de Oa: estanterías de cristales de memoria.
class Archive extends Node2D:
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-400, -1400, 4400, 1420), Color(0.02, 0.05, 0.05))
		for i in 18:
			var x: float = -300.0 + i * 240.0
			draw_rect(Rect2(x, -900, 160, 880), Color(0.04, 0.09, 0.08))
			for j in 9:
				var a: float = 0.15 + 0.15 * sin(t * 1.3 + i * 0.7 + j)
				draw_rect(Rect2(x + 20, -870 + j * 95, 120, 14), Color(0.4, 1.0, 0.6, a))


## Construcción sostenida por un personaje con esfuerzo visible (ver
## ChapterBase.hold_construct): el personaje tiembla y se inclina, y la luz
## sale de sus manos hacia lo que sostiene.
class HoldFx extends Node2D:
	const VERDE := Color(0.27, 0.95, 0.5)
	const CONTORNO := Color(0.0, 0.1, 0.05)
	## Altura de la placa de las columnas: justo bajo los ventanales, dentro del plano de juego.
	const ALTO_PLACA := 590.0

	var who: Node2D
	var prof: float = 0.0   # profundidad (wz) de lo que sujeta
	var mode: String = "pillar"
	var target := Vector2.ZERO
	var size: float = 160.0
	var t: float = 0.0
	var k: float = 0.0
	var _out: bool = false

	func _ready() -> void:
		_ordenar()

	## Orden por profundidad, como los personajes: por delante de quien lo sostiene y de lo
	## que sujeta, por detrás de quien pasa más cerca de la cámara.
	func _ordenar() -> void:
		var z: float = prof
		if is_instance_valid(who):
			z = maxf(z, float(who.get("wz")))
		z_index = clampi(int(z) + 11, -100, 4000)

	func fade_out() -> void:
		_out = true

	func _process(delta: float) -> void:
		t += delta
		k = move_toward(k, 0.0 if _out else 1.0, delta * (3.0 if _out else 2.2))
		if _out and k <= 0.0:
			queue_free()
			return
		if not is_instance_valid(who):
			_out = true
		elif not _out:
			var base: Dictionary = (ChapterBase.ACTS["push"] if mode == "pry" else ChapterBase.ACTS["hold"]).duplicate()
			# esfuerzo: temblor de brazos y respiración pesada
			var s: float = sin(t * 23.0) * 0.04 + sin(t * 3.1) * 0.06
			base["l_el"] = float(base["l_el"]) + s
			base["r_el"] = float(base["r_el"]) - s
			base["lean"] = float(base["lean"]) + sin(t * 2.3) * 0.05
			base["drop"] = float(base["drop"]) + 3.0 + sin(t * 2.3) * 3.0
			var rig: RigBase = who.get("rig")
			rig.set_pose(base, 18.0)
			rig.root_offset = Vector2(sin(t * 31.0) * 1.2, 0.0)
		_ordenar()
		queue_redraw()

	func _hands() -> Array:
		if not is_instance_valid(who):
			return []
		var rig: RigBase = who.get("rig")
		return [to_local(rig.joint_global("l_hand")), to_local(rig.joint_global("r_hand"))]

	## Trazo de luz sólida: halo suave, contorno oscuro que lo separa del fondo, cuerpo verde
	## y núcleo claro. Mezcla normal, sin aditivo: el brillo no se quema al solaparse.
	func _trazo(pts: PackedVector2Array, ancho: float) -> void:
		draw_polyline(pts, Color(VERDE, 0.10 * k), ancho + 26.0, true)
		draw_polyline(pts, Color(VERDE, 0.16 * k), ancho + 14.0, true)
		draw_polyline(pts, Color(CONTORNO, 0.9 * k), ancho + 6.0, true)
		draw_polyline(pts, Color(VERDE, (0.9 + 0.08 * sin(t * 6.0)) * k), ancho, true)
		draw_polyline(pts, Color(ConstructFx.CORE, 0.9 * k), maxf(1.5, ancho * 0.3), true)

	## Cuerpo translúcido: base oscura que apaga lo de detrás y luz verde encima.
	func _cuerpo(pts: PackedVector2Array, a: float = 1.0) -> void:
		draw_colored_polygon(pts, Color(CONTORNO, 0.42 * a * k))
		draw_colored_polygon(pts, Color(VERDE, 0.30 * a * k))

	func _forma(pts: PackedVector2Array, ancho: float) -> void:
		_cuerpo(pts)
		var borde := pts.duplicate()
		borde.append(pts[0])
		borde.append(pts[1])   # repite el primer lado: la esquina de cierre queda unida
		_trazo(borde, ancho)

	func _draw() -> void:
		var hs: Array = _hands()
		if hs.is_empty():
			return
		var mid: Vector2 = (hs[0] + hs[1]) * 0.5
		match mode:
			"pillar":
				# dos columnas que se abren hasta una placa, y de ella dos puntales al techo
				var top := Vector2(mid.x, Actor.FLOOR_Y - ALTO_PLACA)
				var izq: Vector2 = hs[0] if hs[0].x < hs[1].x else hs[1]
				var der: Vector2 = hs[1] if hs[0].x < hs[1].x else hs[0]
				_cuerpo(PackedVector2Array([izq + Vector2(-8, 0), der + Vector2(8, 0), top + Vector2(size, 0), top + Vector2(-size, 0)]), 0.7)
				for i in 4:
					var f: float = (float(i) + fmod(t * 0.8, 1.0)) / 4.0
					var y: float = lerpf(mid.y, top.y, f)
					var w: float = lerpf(8.0, size, f)
					draw_line(Vector2(mid.x - w, y), Vector2(mid.x + w, y), Color(ConstructFx.EDGE, 0.55 * k * sin(f * PI)), 3.0)
				for lado: float in [-1.0, 1.0]:
					var x: float = top.x + lado * size * 0.72
					_forma(PackedVector2Array([Vector2(x - 20, top.y - 26), Vector2(x - 20, top.y - 900), Vector2(x + 20, top.y - 900), Vector2(x + 20, top.y - 26)]), 4.0)
				_trazo(PackedVector2Array([izq, top + Vector2(-size, 0)]), 9.0)
				_trazo(PackedVector2Array([der, top + Vector2(size, 0)]), 9.0)
				_forma(PackedVector2Array([top + Vector2(-size - 30, -30), top + Vector2(size + 30, -30), top + Vector2(size + 30, 0), top + Vector2(-size - 30, 0)]), 5.0)
			"bubble":
				var r: float = size * (0.9 + 0.05 * sin(t * 9.0)) * k
				if r < 4.0:
					return
				for h: Vector2 in hs:
					_trazo(PackedVector2Array([h, target + (h - target).limit_length(r)]), 7.0)
				_cuerpo(_elipse(r, r), 0.8)
				# meridianos que giran: da volumen a la esfera sin taparla
				for i in 3:
					var giro: float = cos(t * 0.7 + i * PI / 3.0)
					draw_polyline(_elipse(r * absf(giro), r), Color(ConstructFx.EDGE, 0.4 * k), 2.5, true)
				draw_polyline(_elipse(r, r * 0.3), Color(ConstructFx.EDGE, 0.4 * k), 2.5, true)
				_trazo(_elipse(r, r), 9.0)
				draw_arc(target, r * 0.84, PI * 1.12, PI * 1.42, 14, Color(ConstructFx.CORE, 0.75 * k), 6.0, true)
			"pry":
				# cuña de luz que separa las hojas de la compuerta; los haces la empujan por
				# el canto que da a Sinestro
				var w: float = 26.0 + 30.0 * k
				var lado: float = signf(mid.x - target.x)
				var alto: Vector2 = target + Vector2(lado * lerpf(w, 6.0, 0.2), -size * 0.72)
				var bajo: Vector2 = target + Vector2(lado * lerpf(w, 6.0, 0.62), -size * 0.13)
				var arriba: Vector2 = hs[0] if hs[0].y < hs[1].y else hs[1]
				var abajo: Vector2 = hs[1] if hs[0].y < hs[1].y else hs[0]
				_trazo(PackedVector2Array([arriba, alto]), 7.0)
				_trazo(PackedVector2Array([abajo, bajo]), 7.0)
				_forma(PackedVector2Array([target + Vector2(-w, -size), target + Vector2(w, -size), target + Vector2(6, size * 0.4), target + Vector2(-6, size * 0.4)]), 6.0)
		for h: Vector2 in hs:
			draw_circle(h, 17.0 * k, Color(VERDE, 0.22 * k))
			draw_circle(h, 9.0 * k, Color(ConstructFx.CORE, 0.85 * k))

	func _elipse(rx: float, ry: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in 49:
			var a: float = TAU * float(i) / 48.0
			pts.append(target + Vector2(cos(a) * rx, sin(a) * ry))
		return pts


## Zona que el anillo escanea mientras Hal se queda dentro (ver scan_zone).
class ScanZone extends Actor:
	var secs: float = 2.5
	var label: String = ""
	var then: Callable
	var p: float = 0.0
	var done: bool = false
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		if done:
			modulate.a = move_toward(modulate.a, 0.0, delta * 1.5)
			if modulate.a <= 0.0:
				queue_free()
		else:
			var h: Actor = level.hal
			var inside: bool = absf(h.wx - wx) < 150.0 and absf(h.wz - wz) < 90.0 and h.alt < 260.0
			if inside and not level.cine.active:
				p = minf(1.0, p + delta / secs)
				level.hud.prompt = "Escaneando: %s" % label
				if p >= 1.0:
					done = true
					level.hud.prompt = ""
					level.burst("ring", wx, wz, 20.0, Color(0.5, 1.0, 0.7), 1.6)
					Sfx.play("ui_ok", -6.0)
					level.add_score("explore", 200)
					level.pois_found += 1
					if then.is_valid():
						then.call()
			else:
				p = maxf(0.0, p - delta * 0.25)
		sync_pos()
		queue_redraw()

	func _draw() -> void:
		var c := Color(0.4, 1.0, 0.6, 0.55)
		var pulse: float = 0.5 + 0.5 * sin(_t * 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.34))
		draw_arc(Vector2.ZERO, 150.0, 0.0, TAU, 48, Color(c, 0.25 + 0.2 * pulse), 4.0, true)
		draw_arc(Vector2.ZERO, 150.0, -PI * 0.5, -PI * 0.5 + TAU * p, 48, Color(0.85, 1.0, 0.9, 0.9), 9.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if p > 0.0 and not done:
			# barrido vertical
			var y: float = -fmod(_t * 420.0, 360.0)
			draw_line(Vector2(-150, y), Vector2(150, y), Color(0.6, 1.0, 0.75, 0.55), 3.0)
			draw_colored_polygon(PackedVector2Array([Vector2(-150, 0), Vector2(150, 0), Vector2(120, y), Vector2(-120, y)]), Color(0.4, 1.0, 0.6, 0.06))
		draw_colored_polygon(PackedVector2Array([Vector2(0, -330 - pulse * 10.0), Vector2(14, -306 - pulse * 10.0), Vector2(0, -282 - pulse * 10.0), Vector2(-14, -306 - pulse * 10.0)]), Color(c, 0.8))


## Estación espacial vista desde fuera: módulos, anillo habitable, paneles
## solares, antenas con balizas y un módulo exterior con una firma de energía
## extraña. `par` = parallax (0 = pegada al mundo, 0.9 = muy lejana en vuelo).
class StationHull extends Node2D:
	var length: float = 3600.0
	var par: float = 0.35
	var base_x: float = 0.0
	var anomaly_x: float = 2900.0
	var dmg_x: float = 1100.0
	## false: la fase la coloca a mano (aproximación en vuelo); `soltar` devuelve el parallax.
	var con_parallax: bool = true
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		var c: Camera2D = get_viewport().get_camera_2d()
		if c != null and con_parallax:
			position.x = base_x + c.position.x * par
		queue_redraw()

	## Vuelve al parallax normal desde donde está, sin salto (`cam_x`: cámara actual).
	func soltar(cam_x: float) -> void:
		base_x = position.x - cam_x * par
		con_parallax = true

	func _module(x: float, y: float, w: float, h: float, col: Color) -> void:
		# cilindro: brillo de la estrella arriba, sombra propia y rebote azul en la panza
		var tonos: Array = [[0.0, col.darkened(0.12)], [0.16, col.lightened(0.34)], [0.46, col.darkened(0.12)], [0.82, col.darkened(0.66)], [1.0, col.darkened(0.5).lerp(Color(0.2, 0.42, 0.62), 0.3)]]
		var r: float = h * 0.5
		for k in tonos.size() - 1:
			var k0: float = tonos[k][0]
			var k1: float = tonos[k + 1][0]
			for q in 4:
				# el casquete se curva dentro de cada franja
				var u0: float = lerpf(k0, k1, q / 4.0)
				var u1: float = lerpf(k0, k1, (q + 1) / 4.0)
				var e0: float = sqrt(maxf(0.0, 1.0 - pow(u0 * 2.0 - 1.0, 2.0))) * r
				var e1: float = sqrt(maxf(0.0, 1.0 - pow(u1 * 2.0 - 1.0, 2.0))) * r
				var c0: Color = (tonos[k][1] as Color).lerp(tonos[k + 1][1], q / 4.0)
				var c1: Color = (tonos[k][1] as Color).lerp(tonos[k + 1][1], (q + 1) / 4.0)
				draw_primitive(PackedVector2Array([Vector2(x - e0, y + h * u0), Vector2(x + w + e0, y + h * u0), Vector2(x + w + e1, y + h * u1), Vector2(x - e1, y + h * u1)]), PackedColorArray([c0, c0, c1, c1]), PackedVector2Array())
		for j in range(0, int(w / 130.0) + 1):
			draw_line(Vector2(x + j * 130.0, y + 3.0), Vector2(x + j * 130.0, y + h - 3.0), Color(0.02, 0.03, 0.05, 0.32), 3.0, true)
		var n: int = int(w / 46.0)
		for i in n:
			var lit: bool = (i * 7 + int(x)) % 5 != 0
			draw_rect(Rect2(x + 18.0 + i * 46.0, y + h * 0.42, 20, 10), Color(1.0, 0.86, 0.55, 0.75) if lit else Color(0.1, 0.12, 0.15))

	func _panel(x: float, y: float, w: float, h: float) -> void:
		draw_rect(Rect2(x, y, w, h), Color(0.1, 0.17, 0.3))
		var i: float = 0.0
		while i <= w:
			draw_line(Vector2(x + i, y), Vector2(x + i, y + h), Color(0.35, 0.5, 0.75, 0.6), 2.0)
			i += 36.0
		draw_line(Vector2(x, y + h * 0.5), Vector2(x + w, y + h * 0.5), Color(0.35, 0.5, 0.75, 0.6), 2.0)
		draw_rect(Rect2(x, y, w, h), Color(0.55, 0.6, 0.7), false, 2.0)

	func _draw() -> void:
		var y0: float = -520.0
		var hull := Color(0.42, 0.45, 0.5)
		var span: float = length * (1.0 - par) + 1400.0
		# espina central con celosía
		draw_rect(Rect2(-400, y0 - 30, span, 60), hull.darkened(0.35))
		var x: float = -400.0
		while x < span - 400.0:
			draw_line(Vector2(x, y0 - 30), Vector2(x + 60, y0 + 30), hull.darkened(0.1), 4.0)
			draw_line(Vector2(x + 60, y0 - 30), Vector2(x, y0 + 30), hull.darkened(0.1), 4.0)
			x += 60.0
		# anillo habitable (en perspectiva)
		var rc := Vector2(span * 0.35, y0 - 40)
		var pts := PackedVector2Array()
		for i in 49:
			var a: float = TAU * i / 48.0
			pts.append(rc + Vector2(cos(a) * 520.0, sin(a) * 170.0))
		draw_polyline(pts, hull.darkened(0.15), 34.0, true)
		draw_polyline(pts, hull.lightened(0.15), 6.0, true)
		for i in 12:
			var a: float = TAU * i / 12.0 + t * 0.05
			draw_circle(rc + Vector2(cos(a) * 520.0, sin(a) * 170.0), 5.0, Color(1.0, 0.86, 0.55, 0.8))
		draw_line(rc + Vector2(0, -170), rc + Vector2(0, 170), hull.darkened(0.2), 14.0)
		draw_line(rc + Vector2(-520, 0), rc + Vector2(520, 0), hull.darkened(0.2), 14.0)
		# módulos
		_module(-100.0, y0 - 110.0, 520.0, 130.0, hull)
		_module(700.0, y0 + 30.0, 380.0, 110.0, hull.darkened(0.06))
		_module(span * 0.55, y0 - 150.0, 640.0, 150.0, hull.lightened(0.04))
		# paneles solares
		for i in 3:
			_panel(span * 0.62 + i * 230.0, y0 - 470.0, 190.0, 150.0)
			draw_line(Vector2(span * 0.62 + i * 230.0 + 95.0, y0 - 320.0), Vector2(span * 0.62 + i * 230.0 + 95.0, y0 - 150.0), hull, 6.0)
		_panel(-380.0, y0 + 90.0, 240.0, 110.0)
		# antenas con baliza
		for ax in [220.0, span * 0.8]:
			draw_line(Vector2(ax, y0 - 110.0), Vector2(ax, y0 - 360.0), hull.lightened(0.2), 4.0)
			draw_arc(Vector2(ax, y0 - 360.0), 34.0, PI, TAU, 16, hull.lightened(0.2), 4.0)
			var on: bool = fmod(t + ax * 0.001, 1.4) < 0.25
			draw_circle(Vector2(ax, y0 - 372.0), 8.0, Color(1.0, 0.25, 0.2, 1.0 if on else 0.25))
		# daños: casco abierto con chispas
		var dx: float = dmg_x * (1.0 - par)
		draw_colored_polygon(PackedVector2Array([Vector2(dx - 60, y0 - 110), Vector2(dx + 40, y0 - 100), Vector2(dx + 70, y0 - 40), Vector2(dx - 20, y0 - 20), Vector2(dx - 80, y0 - 60)]), Color(0.06, 0.06, 0.08))
		if fmod(t, 0.9) < 0.12:
			draw_circle(Vector2(dx + randf_range(-40, 40), y0 - 60 + randf_range(-30, 30)), 6.0, Color(1.0, 0.75, 0.35))
		# módulo exterior con la firma de energía (la anomalía)
		var mx: float = anomaly_x * (1.0 - par)
		_module(mx - 160.0, y0 - 20.0, 320.0, 120.0, hull.darkened(0.12))
		var g: float = 0.5 + 0.5 * sin(t * 2.6)
		RigBase.mancha(self, Vector2(mx, y0 + 40.0), 110.0 + 24.0 * g, Color(0.75, 0.35, 1.0, 0.24 + 0.16 * g))
		RigBase.mancha(self, Vector2(mx, y0 + 40.0), 26.0, Color(0.85, 0.6, 1.0, 0.6 + 0.3 * g))


## Cubierta exterior de la estación: barandillas, focos y una compuerta.
class HullDeck extends Node2D:
	var length: float = 3600.0
	var hatch_x: float = 1900.0
	var hatch_open: float = 0.0
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var back: float = -8.0
		# barandilla del fondo
		draw_line(Vector2(0, back - 70), Vector2(length, back - 70), Color(0.55, 0.6, 0.66, 0.8), 5.0)
		draw_line(Vector2(0, back - 36), Vector2(length, back - 36), Color(0.45, 0.5, 0.56, 0.6), 3.0)
		var x: float = 0.0
		while x <= length:
			draw_line(Vector2(x, back), Vector2(x, back - 70), Color(0.5, 0.55, 0.6, 0.8), 6.0)
			var on: bool = fmod(t * 0.7 + x * 0.002, 2.0) < 1.0
			draw_circle(Vector2(x, back - 76), 5.0, Color(0.5, 1.0, 0.7, 0.8 if on else 0.3))
			x += 240.0
		# módulo con la compuerta de servicio
		var hx: float = hatch_x
		draw_rect(Rect2(hx - 260, back - 360, 520, 360), Color(0.3, 0.33, 0.38))
		draw_rect(Rect2(hx - 260, back - 360, 520, 40), Color(0.4, 0.43, 0.48))
		draw_rect(Rect2(hx - 90, back - 250, 180, 250), Color(0.05, 0.06, 0.08))
		var o: float = hatch_open * 86.0
		draw_rect(Rect2(hx - 90 - o, back - 250, 90, 250), Color(0.5, 0.53, 0.58))
		draw_rect(Rect2(hx + o, back - 250, 90, 250), Color(0.5, 0.53, 0.58))
		draw_line(Vector2(hx - 90 - o, back - 125), Vector2(hx - o, back - 125), Color(1.0, 0.75, 0.3, 0.8), 6.0)
		draw_line(Vector2(hx + o, back - 125), Vector2(hx + 90 + o, back - 125), Color(1.0, 0.75, 0.3, 0.8), 6.0)
		draw_circle(Vector2(hx, back - 290), 10.0, Color(1.0, 0.35, 0.25) if hatch_open < 0.5 else Color(0.4, 1.0, 0.6))


## Oscuridad de una zona sin energía: solo se ve alrededor de la luz del
## anillo de Hal y de las otras luces (`lights`: [nodo o Vector2, radio]).
## `dark` (0..1) baja al restablecer la energía.
class RingDark extends Node2D:
	var dark: float = 0.82
	var lights: Array = []
	var hal: Node2D
	const CELL := 110.0

	func _ready() -> void:
		z_index = 3200

	func _process(_delta: float) -> void:
		queue_redraw()

	func _lp(l: Variant) -> Vector2:
		if l is Vector2:
			return l
		var n: Node2D = l
		return Vector2(n.get("wx"), Actor.FLOOR_Y + float(n.get("wz")) - float(n.get("alt")) - 100.0)

	func _draw() -> void:
		if dark <= 0.02:
			return
		var c: Camera2D = get_viewport().get_camera_2d()
		if c == null:
			return
		var half: Vector2 = Vector2(1920, 1080) * 0.5 / c.zoom + Vector2(CELL, CELL)
		var o: Vector2 = c.get_screen_center_position() - half
		var src: Array = [[_lp(hal), 560.0]]
		for l in lights:
			if l[0] is Vector2 or is_instance_valid(l[0]):
				src.append([_lp(l[0]), float(l[1])])
		var nx: int = int(half.x * 2.0 / CELL) + 1
		var ny: int = int(half.y * 2.0 / CELL) + 1
		var al: Array = []
		for j in ny + 1:
			for i in nx + 1:
				var p: Vector2 = o + Vector2(i, j) * CELL
				var lit: float = 0.0
				for s in src:
					var d: float = p.distance_to(s[0]) / float(s[1])
					lit = maxf(lit, 1.0 - smoothstep(0.35, 1.0, d))
				al.append(dark * (1.0 - lit))
		for j in ny:
			for i in nx:
				var p: Vector2 = o + Vector2(i, j) * CELL
				var a0: float = al[j * (nx + 1) + i]
				var a1: float = al[j * (nx + 1) + i + 1]
				var a2: float = al[(j + 1) * (nx + 1) + i + 1]
				var a3: float = al[(j + 1) * (nx + 1) + i]
				if a0 + a1 + a2 + a3 < 0.01:
					continue
				draw_polygon(PackedVector2Array([p, p + Vector2(CELL, 0), p + Vector2(CELL, CELL), p + Vector2(0, CELL)]),
					PackedColorArray([Color(0, 0.005, 0.01, a0), Color(0, 0.005, 0.01, a1), Color(0, 0.005, 0.01, a2), Color(0, 0.005, 0.01, a3)]))
