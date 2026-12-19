extends Node
## Revisión visual del reparto con piezas PNG: Hal, los Green Lantern de `LanternRig` y los
## dos Guardianes en fila sobre fondo oscuro, en reposo, en guardia, en vuelo y en el perfil
## Bajo (auras PNG). Guarda una captura por pose en `shots` y sale.
## Uso (con ventana: en headless no se renderiza), desde el ejecutor de pruebas:
##   Godot_console.exe --path . res://pruebas/Runner.tscn -- guion=reparto shots=DIR
## Con `solo=LOOK` dibuja ese personaje grande en las poses de `POSES_SOLO`, en fila; con
## `separadas=1`, además, una captura por pose sin las vecinas (`solo_LOOK_POSE.png`), para
## revisar brazos extendidos que en la fila entran en la celda de al lado.

const LOOKS := ["sinestro", "kilowog", "tomar_re", "salaak", "arisia", "katma", "chp", "gnort"]
const POSES := ["idle", "jab_r", "hover"]
const ESCALA := 1.5
const POSES_SOLO := ["idle", "ready", "jab_r", "big", "slam", "fly", "kneel"]
const ESCALA_SOLO := 2.0
var escala_solo: float = ESCALA_SOLO

var dir: String = ""
var solo: String = ""
var separadas: bool = false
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
	var fondo := ColorRect.new()
	fondo.color = Color(0.07, 0.09, 0.12)
	fondo.size = Vector2(1920, 1080)
	add_child(fondo)
	if solo != "":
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
	var poses: Array = POSES_SOLO.filter(func(p: String) -> bool: return Hal.POSES.has(p))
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


func _rig_solo(pose: String, pos: Vector2) -> RigBase:
	var r: RigBase = HalRig.new() if solo == "hal" else LanternRig.new().setup(solo)
	r.position = pos
	r.scale = Vector2(escala_solo, escala_solo)
	add_child(r)
	r.set_pose(Hal.POSES[pose], 100.0)
	r.snap_pose()
	return r


func _captura(nombre: String) -> void:
	for f in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	if dir != "":
		DirAccess.make_dir_recursive_absolute(dir)
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, nombre])
