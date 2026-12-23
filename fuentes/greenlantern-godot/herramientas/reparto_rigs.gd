extends Node
## Revisión visual del reparto con piezas PNG: Hal, los Green Lantern de `LanternRig` y los
## dos Guardianes en fila sobre fondo oscuro, en reposo, en guardia, en vuelo y en el perfil
## Bajo (auras PNG). Guarda una captura por pose en `shots` y sale.
## Uso (con ventana: en headless no se renderiza), desde el ejecutor de pruebas:
##   Godot_console.exe --path . res://pruebas/Runner.tscn -- guion=reparto shots=DIR
## Con `solo=LOOK` dibuja ese personaje grande en las poses de `POSES_SOLO`, en fila; con
## `separadas=1`, además, una captura por pose sin las vecinas (`solo_LOOK_POSE.png`), para
## revisar brazos extendidos que en la fila entran en la celda de al lado.

## Con `comparar=1`, Hal, Sinestro, Hal piloto y Abin Sur, uno por fila, en las poses de
## `POSES_COMPARAR` y sobre su línea de suelo; imprime además la auditoría de cada pose: punto
## más bajo respecto al suelo y alto total, en unidades (vale también con --headless).
const COMPARAR := ["hal", "sinestro", "hal_piloto", "abin_sur"]
const POSES_COMPARAR := ["idle", "ready", "jab_r", "jab_l", "big", "fly", "hover", "block", "hurt", "kneel", "down", "sentado", "ofrece", "muere"]

const LOOKS := ["sinestro", "kilowog", "tomar_re", "salaak", "arisia", "katma", "chp", "gnort"]
const POSES := ["idle", "jab_r", "hover"]
const ESCALA := 1.5
const POSES_SOLO := ["idle", "ready", "jab_r", "big", "slam", "fly", "kneel"]
const POSES_TROPA := ["idle", "aim", "guard", "raise", "smash", "charge", "hurt", "collapse", "surrender"]
const RENDIDO := {"lean": 0.22, "head": 0.4, "l_sh": 0.2, "l_el": 0.4, "r_sh": 0.35, "r_el": 0.5, "l_hip": 1.35, "l_knee": 1.5, "r_hip": -0.2, "r_knee": 1.7, "drop": 0.0}   # `ComandanteBoss` al rendirse
const ESCALA_SOLO := 2.0
## Los de `LanternRig.ARTICULA`: el paso de `NPC.walk_to` en cuatro momentos y, en Kilowog, la puntería del cañón (Capítulo 2).
const PASO := {"paso_1": 0.0, "paso_2": 1.0, "paso_3": 0.4, "paso_4": -1.0}
const CANON_KW := {"lean": 0.14, "head": -0.04, "l_sh": 1.0, "l_el": 0.3, "r_sh": 1.1, "r_el": 0.12, "l_hip": -0.3, "l_knee": 0.75, "r_hip": 0.12, "r_knee": 0.5, "drop": 0.0}
var escala_solo: float = ESCALA_SOLO

var dir: String = ""
var solo: String = ""
var separadas: bool = false
var comparar: bool = false
var rigs: Array = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shots="):
			dir = a.substr(6)
		elif a.begins_with("solo="):
			solo = a.substr(5)
		elif a.begins_with("escala="):
			escala_solo = float(a.substr(7))
		elif a == "separadas=1":
			separadas = true
		elif a == "comparar=1":
			comparar = true
	var fondo := ColorRect.new()
	fondo.color = Color(0.07, 0.09, 0.12)
	fondo.size = Vector2(1920, 1080)
	add_child(fondo)
	if comparar:
		_hacer_comparar.call_deferred()
		return
	if solo == "comensales":
		_hornear_comensales.call_deferred()
		return
	if solo == "operadores":
		_hornear_operadores.call_deferred()
		return
	if solo == "drones":
		_hacer_drones.call_deferred()
		return
	elif solo == "cuerpo":
		_hacer_cuerpo.call_deferred()
		return
	elif solo == "vecinos":
		_hacer_vecinos.call_deferred()
		return
	elif solo != "":
		_hacer_solo.call_deferred()
		return
	var x: float = 110.0
	_poner(HalRig.new(), x)
	for look in LOOKS:
		x += 180.0
		_poner(LanternRig.new().setup(look), x)
	for elder in [false, true]:
		x += 150.0
		var g := GuardianRig.new()
		g.elder = elder
		g.position = Vector2(x, 900)
		g.scale = Vector2(ESCALA, ESCALA)
		add_child(g)
	_hacer.call_deferred()


func _poner(r: RigBase, x: float) -> void:
	r.position = Vector2(x, 900)
	r.scale = Vector2(ESCALA, ESCALA)
	add_child(r)
	rigs.append(r)


func _hacer() -> void:
	for perf in [0, 2]:
		Game.settings["perf"] = perf
		for p in POSES:
			if perf == 2 and p != "idle":
				continue
			for r in rigs:
				r.set_pose(Hal.POSES[p], 100.0)
				r.snap_pose()
			for f in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			if dir != "":
				var img: Image = get_viewport().get_texture().get_image()
				DirAccess.make_dir_recursive_absolute(dir)
				img.save_png("%s/reparto_%s_perf%d.png" % [dir, p, perf])
	print("RUNNER OK reparto")
	get_tree().quit()


func _hacer_solo() -> void:
	var tropa: bool = solo in ["soldado", "soldado_pesado", "guardia", "dren", "orvak"]   # las poses de `Enemy`
	var poses: Array = (["idle", "aim", "guard", "smash", "charge", "hurt", "rendido"] if solo == "dren" else ["idle", "aim", "guard", "raise", "smash", "charge", "hurt", "collapse", "rendido"] if solo == "orvak" else POSES_TROPA) if tropa else POSES_SOLO.filter(func(p: String) -> bool: return Hal.POSES.has(p))
	if solo in LanternRig.ARTICULA:
		poses = poses + ["hover"] + (["canon"] if solo == "kilowog" else []) + PASO.keys()
	var paso: float = 1920.0 / poses.size()
	var fila: Array = []
	for i in poses.size():
		fila.append(_rig_solo(poses[i], Vector2(paso * (i + 0.5), 1000)))
	await _captura("solo_%s" % solo)
	if separadas:
		for r: Node in fila:
			r.queue_free()
		for p: String in poses:
			var r: RigBase = _rig_solo(p, Vector2(960, 1000))
			await _captura("solo_%s_%s" % [solo, p])
			r.queue_free()
	print("RUNNER OK reparto solo=%s %s" % [solo, poses])
	get_tree().quit()


## Los seis de `VecinoRig.GENTE`: de pie, andando, cubriéndose y con pieles de otros mundos.
func _hacer_vecinos() -> void:
	var pieles: Array = [Color("#c9a48a"), Color("#8a5a3c"), Color("#e0b89a"), Color("#9fc0a8"), Color("#a8b8d0"), Color("#c9a48a")]
	for toma: String in ["idle", "paso_1", "paso_2", "paso_4", "cubre", "otros"]:
		var fila: Array = []
		for i in VecinoRig.GENTE.size():
			var r := VecinoRig.new()
			r.skin = pieles[i] if toma == "otros" else KorugarBase.KOR_SKIN
			r.dress(i)
			r.position = Vector2(170.0 + i * 316.0, 1000)
			r.scale = Vector2.ONE * escala_solo * 1.6
			add_child(r)
			var s: float = PASO.get(toma, 0.0)
			if PASO.has(toma):
				r.set_pose(_paso(s), 100.0)
			elif toma == "cubre":
				r.set_pose({"lean": 0.5, "head": 0.25, "l_sh": 2.0, "l_el": 1.6, "r_sh": 2.1, "r_el": 1.7, "l_hip": 1.2, "l_knee": 1.9, "r_hip": 1.0, "r_knee": 2.0, "drop": 28.0}, 100.0)
			else:
				r.set_pose(Hal.POSES["idle"], 100.0)
			r.snap_pose()
			fila.append(r)
		await _captura("vecinos_%s" % toma)
		for r: Node in fila:
			r.queue_free()
	print("RUNNER OK reparto solo=vecinos")
	get_tree().quit()


## Los Linternas anónimos de Oa, en fila: de pie, andando, en vuelo y en guardia.
func _hacer_cuerpo() -> void:
	for toma: String in ["idle", "paso_1", "paso_4", "hover", "fly", "aim", "block", "raise"]:
		var fila: Array = []
		var x: float = 120.0
		for e: String in LinternaRig.ESPECIES:
			var r := LinternaRig.new()
			r.especie = e
			if e == "velada":
				r.uniforme = "tunica"
				r.postura = "cristal"
			r.position = Vector2(x, 860)
			r.scale = Vector2.ONE * escala_solo * 1.3
			x += 210.0
			add_child(r)
			r.set_pose(_paso(PASO[toma]) if PASO.has(toma) else Hal.POSES[toma], 100.0)
			r.snap_pose()
			fila.append(r)
		await _captura("cuerpo_%s" % toma)
		for r: Node in fila:
			r.queue_free()
	print("RUNNER OK reparto solo=cuerpo")
	get_tree().quit()


## Hoja de los operadores del centro de coordinación (Capítulo 3): las nueve especies sentadas, tres
## gestos (dos de teclear y uno mirando al mapa) y, en la última columna, la consola y la silla vacía.
## Necesita ventana. Salida: `Operadores.HOJA`; al cambiar piezas de `LinternaRig`, volver a hornear.
func _hornear_operadores() -> void:
	var C: int = Operadores.CELDA
	var k: float = Operadores.CELDA / Operadores.UNIDADES
	var n: int = LinternaRig.ESPECIES.size()
	var vp := SubViewport.new()
	vp.size = Vector2i(C * (n + 1), C * 3)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	for f in 3:
		for i in n + 1:
			var p := Node2D.new()
			p.position = Vector2(i * C, f * C) + Operadores.ORIGEN * k
			p.scale = Vector2(k, k)
			vp.add_child(p)
			if i == n:
				if f < 2:
					_pieza_suelta(p, "consola" if f == 0 else "silla")
				continue
			_pieza_suelta(p, "silla")
			var r := LinternaRig.new()
			r.especie = LinternaRig.ESPECIES.keys()[i]
			if r.uniforme == "tunica":
				r.uniforme = "clasico"   # el faldón no se sienta
			r.contra_on = false
			r.aura = 0.0
			r.cull_offscreen = false
			p.add_child(r)
			r.set_pose(Operadores.POSES[f], 100.0)
			r.snap_pose()
			r._compute_joints()
			r.position = -(r.body_xf * (r.J["pelvis"] as Vector2))
			var pies: float = maxf((r.body_xf * (r.J["l_foot"] as Vector2)).y, (r.body_xf * (r.J["r_foot"] as Vector2)).y)
			r.position.y -= maxf(0.0, r.position.y + pies - Operadores.SUELO)   # los altos, más arriba en la silla
			r.set_process(false)
	await _guardar_hoja(vp, Operadores.HOJA)
	print("RUNNER OK reparto solo=operadores")
	get_tree().quit()


## Hoja de los comedores de Korugar (Capítulos 6 y 7): los seis vecinos sentados y de pie, la mesa y el
## taburete. Igual que la de operadores: volver a hornear si cambian sus piezas.
func _hornear_comensales() -> void:
	var C: int = Comensales.CELDA
	var k: float = Comensales.CELDA / Comensales.UNIDADES
	var n: int = VecinoRig.GENTE.size()
	var vp := SubViewport.new()
	vp.size = Vector2i(C * (n + 1), C * Comensales.FILAS)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	for f in Comensales.FILAS:
		for i in n + 1:
			var caja := Control.new()   # cada celda recorta lo suyo (las piernas de los que están de pie)
			caja.position = Vector2(i * C, f * C)
			caja.size = Vector2(C, C)
			caja.clip_contents = true
			vp.add_child(caja)
			var p := Node2D.new()
			p.position = Comensales.ORIGEN * k
			p.scale = Vector2(k, k)
			caja.add_child(p)
			if i == n:
				if f < 2:
					_pieza_suelta(p, "mesa" if f == 0 else "taburete", PiezasVecinos.CARPETA, PiezasVecinos.ANCLAS)
				continue
			var sentado: bool = f < Comensales.POSES.size()
			if sentado:
				_pieza_suelta(p, "taburete", PiezasVecinos.CARPETA, PiezasVecinos.ANCLAS)
			var r := VecinoRig.new()
			r.skin = KorugarBase.KOR_SKIN
			r.dress(i)
			r.contra_on = false
			r.cull_offscreen = false
			r._sentado = 1.0 if sentado else 0.0
			p.add_child(r)
			var pose: Dictionary = Hal.POSES["idle"]
			if sentado:
				pose = (Comensales.POSES[f] as Dictionary).merged(Comensales.PIERNAS)
			r.set_pose(pose, 100.0)
			r.snap_pose()
			r._compute_joints()
			r.position = -(r.body_xf * (r.J["pelvis"] as Vector2))
			if sentado:
				var pies: float = maxf((r.body_xf * (r.J["l_foot"] as Vector2)).y, (r.body_xf * (r.J["r_foot"] as Vector2)).y)
				r.position.y -= maxf(0.0, r.position.y + pies - Comensales.SUELO)
				if f < 2:   # lo que tiene en la mano, delante del guante
					var m: Vector2 = r.position + r.body_xf * ((r.J["r_hand"] as Vector2) + _brazo_corrido(r))
					var q := Node2D.new()
					q.position = m + (Vector2(5.0, -4.0) if f == 1 else Vector2(3.0, 0.0))
					q.rotation = -0.5 if f == 1 else 0.35
					p.add_child(q)
					_pieza_suelta(q, "taza" if f == 1 else "cuchara", PiezasVecinos.CARPETA, PiezasVecinos.ANCLAS)
			r.set_process(false)
	await _guardar_hoja(vp, Comensales.HOJA)
	print("RUNNER OK reparto solo=comensales")
	get_tree().quit()


## Lo que `VecinoRig` corre el brazo cercano respecto al esqueleto.
func _brazo_corrido(r: VecinoRig) -> Vector2:
	return (r.J["fwd"] as Vector2) * VecinoRig.HOMBRO_R * float(r._g[2]) - (r.J["up"] as Vector2) * 3.0


func _guardar_hoja(vp: SubViewport, ruta: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	var d: PackedByteArray = img.get_data()
	for i in range(0, d.size(), 4):   # la vista guarda el color ya multiplicado por el alfa
		var a: int = d[i + 3]
		if a > 0 and a < 255:
			for c in 3:
				d[i + c] = mini(255, d[i + c] * 255 / a)
	Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, d).save_png(ruta)


func _pieza_suelta(p: Node2D, part: String, dir: String = PiezasCuerpo.CARPETA, anclas: Dictionary = PiezasCuerpo.ANCLAS) -> void:
	var s := Sprite2D.new()
	s.texture = RigBase.sprite(dir + part + ".png")
	s.centered = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var a: Array = anclas[part]
	var largo: float = {"taza": 6.0, "cuchara": 10.0}.get(part, 40.0)
	var e: float = largo / (a[1] as Vector2).distance_to(a[0])
	s.scale = Vector2(e, e)
	s.position = -(a[0] as Vector2) * e
	p.add_child(s)


func _paso(s: float) -> Dictionary:
	return {"lean": 0.08, "head": -0.04, "l_sh": -s * 0.4, "l_el": 0.4, "r_sh": s * 0.4, "r_el": 0.4, "l_hip": s * 0.45,
		"l_knee": maxf(0.0, -s) * 0.7 + 0.1, "r_hip": -s * 0.45, "r_knee": maxf(0.0, s) * 0.7 + 0.1, "drop": 0.0}


func _rig_solo(pose: String, pos: Vector2) -> RigBase:
	var r: RigBase = _nuevo(solo)
	r.position = pos
	r.scale = Vector2(escala_solo, escala_solo)
	add_child(r)
	if r is SoldierRig:
		(r as SoldierRig).surrender = pose in ["surrender", "rendido"]
		if r is GuardiaSinestro.Rig:
			var g := r as GuardiaSinestro.Rig
			g.guard = 1.0 if pose == "guard" and not g.general else 0.0
			if g.general:
				g.surrender = false
				g.rifle = pose != "rendido"
				g.calor = 1.0 if pose in ["guard", "collapse"] else 0.0
		r.set_pose(RENDIDO if pose == "rendido" else Enemy.POSES[pose], 100.0)
	else:
		var s: float = PASO.get(pose, 0.0)
		if PASO.has(pose):
			r.set_pose(_paso(s), 100.0)
		elif pose == "canon":
			(r as LanternRig).altura_actor = 200.0
			(r as LanternRig).cannon_k = 1.0
			r.set_pose(CANON_KW, 100.0)
		else:
			r.set_pose(Hal.POSES[pose], 100.0)
		if pose == "fly" and separadas:   # como en el juego: tumbado hacia delante
			r.root_rot = 1.3
	r.snap_pose()
	return r


## Los dos drones de Korugar en sus estados: vuelo, carga, disparo, golpe y caída; ronda, visto y apagado.
func _hacer_drones() -> void:
	const E := {"lado": 1.0, "incl": 0.0, "punteria": 0.35, "carga": 0.0, "retro": 0.0, "golpe": 0.0, "luz": 1.0, "alfa": 1.0, "t": 0.4}
	var est: Array = [{"incl": 0.2}, {"carga": 1.0}, {"retro": 1.0, "punteria": 0.9}, {"golpe": 0.8, "luz": 0.45, "incl": -0.2}, {"luz": 0.0, "incl": -0.7, "lado": -1.0}]
	for i in est.size():
		var n := Node2D.new()
		n.position = Vector2(1920.0 * (i + 0.5) / est.size(), 640.0)
		n.scale = Vector2.ONE * escala_solo * 1.6
		n.draw.connect(func() -> void: DronKorugar.combate(n, E.merged(est[i], true)))
		add_child(n)
	for i in 3:
		var v := Node2D.new()
		v.position = Vector2(1920.0 * (i + 0.5) / 3.0, 910.0)
		v.scale = Vector2.ONE * escala_solo * 1.6
		var haz: Color = Vigilancia.ROJO if i == 1 else Vigilancia.AMBAR
		v.draw.connect(func() -> void: DronKorugar.vigilancia(v, [0.13, 0.0, 0.4][i], PI * 0.5, haz, 0.0 if i == 2 else 1.0, 0.0, 0.65))
		add_child(v)
	await _captura("solo_drones")
	print("RUNNER OK reparto solo=drones")
	get_tree().quit()


func _hacer_comparar() -> void:
	var paso: float = 1920.0 / 7.0
	for tanda in 2:
		var nodos: Array = []
		var poses: Array = POSES_COMPARAR.slice(tanda * 7, tanda * 7 + 7)
		for f in COMPARAR.size():
			var y: float = 250.0 + f * 270.0
			var suelo := ColorRect.new()
			suelo.color = Color(0.45, 0.5, 0.58)
			suelo.position = Vector2(0, y)
			suelo.size = Vector2(1920, 1)
			add_child(suelo)
			nodos.append(suelo)
			for i in poses.size():
				var r: HalRig = _nuevo(COMPARAR[f])
				r.position = Vector2(paso * (i + 0.45), y)
				r.scale = Vector2(1.35, 1.35)
				add_child(r)
				if poses[i] == "fly":  # en el aire y tumbado, como en Hal._animate
					r.position.y -= 60.0
					r.root_rot = 1.25
				var p: Dictionary = AbinRig.POSES[poses[i]] if AbinRig.POSES.has(poses[i]) else Hal.POSES[poses[i]]
				r.set_pose(p, 100.0)
				r.snap_pose()
				r._compute_joints()
				nodos.append(r)
				var m: Vector2 = _medir(r)
				print("AUDIT %-10s %-8s bajo_suelo %6.1f  alto %6.1f" % [COMPARAR[f], poses[i], m.y, m.y - m.x])
		await _captura("comparar_%d" % tanda)
		for n: Node in nodos:
			n.queue_free()
	print("RUNNER OK reparto comparar")
	get_tree().quit()


## (y más alta, y más baja) de los píxeles opacos de sus piezas, en unidades (0 = suelo).
func _medir(r: HalRig) -> Vector2:
	var out := Vector2(INF, -INF)
	var ropa: String = "" if r.suited else HalRig.ROPA
	for e: Array in r.piezas_colocadas():
		var t: Texture2D = r._tex_pieza(e[0]) if ropa == "" else RigBase.sprite("res://assets/art/%s/%s.png" % [ropa, e[0]])
		var img: Image = t.get_image()
		if img.is_compressed():
			img.decompress()
		var xf: Transform2D = r._xf_pieza(e[0], e[1], e[2], ropa)
		for py in range(0, img.get_height(), 3):
			for px in range(0, img.get_width(), 3):
				if img.get_pixel(px, py).a > 0.5:
					var y: float = (xf * Vector2(px, py)).y
					out = Vector2(minf(out.x, y), maxf(out.y, y))
	return out


## `hal`, `hal_piloto` (sin traje), `abin_sur` o un look de `LanternRig`.
func _nuevo(quien: String) -> RigBase:
	match quien:
		"guardia", "dren", "orvak":
			var g := GuardiaSinestro.Rig.new()
			g.mando = quien != "guardia"
			g.general = quien == "orvak"
			g.heavy = true
			return g
		"soldado", "soldado_pesado":
			var s := SoldierRig.new()
			s.heavy = quien == "soldado_pesado"
			s.guard = 1.0 if s.heavy else 0.0
			s.uniforme_korugar()
			s.modulate = Vigilancia.FRIO
			return s
		"hal":
			return HalRig.new()
		"hal_piloto":
			var h := HalRig.new()
			h.suited = false
			h.wears_ring = false
			return h
		"abin_sur":
			return AbinRig.new()
	return LanternRig.new().setup(quien)


func _captura(nombre: String) -> void:
	for f in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	if dir != "":
		DirAccess.make_dir_recursive_absolute(dir)
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, nombre])
