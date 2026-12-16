extends Node
## Hoja de poses de Hal (traje de piezas PNG) renderizada con el rig del juego: celdas iguales,
## fondo transparente, sin halo ni rótulos y con los pies de Hal en el mismo punto de cada
## celda (sin saltos al cambiar de animación). Escribe en assets/art/hal_hoja/:
##   hoja_poses.png   la hoja (una fila por cada 8 poses, en el orden de ORDEN)
##   hoja_poses.tres  SpriteFrames: una animación por pose (región de la hoja)
##   hoja_poses.json  celda, pivote y orden, para recortar por script
## Uso (con ventana: en headless no se renderiza), desde el ejecutor de pruebas:
##   Godot_console.exe --path . res://pruebas/Runner.tscn -- guion=hoja_hal
## En Godot: AnimatedSprite2D con `sprite_frames` = hoja_poses.tres, `centered` = true y
## `offset` = OFFSET_SPRITE: el origen del nodo queda entre los pies.

const DIR := "res://assets/art/hal_hoja/"
const ORDEN := ["idle", "ready", "hover", "fly", "jab_r", "jab_l", "big", "raise", "slam", "slash_a",
	"slash_b", "cast", "aim", "thrust", "summon", "block", "hurt", "dodge", "kneel"]
const CELDA := Vector2i(440, 520)
const PIES := Vector2(230, 430)  # pivote: punto entre los pies, igual en todas las celdas
const ESCALA := 1.6
const COLUMNAS := 8
const OFFSET_SPRITE := Vector2(CELDA.x * 0.5 - PIES.x, CELDA.y * 0.5 - PIES.y)


func _ready() -> void:
	_hacer()


func _hacer() -> void:
	var vp := SubViewport.new()
	vp.size = CELDA
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var rig := HalRig.new()
	rig.position = PIES
	rig.scale = Vector2(ESCALA, ESCALA)
	rig.aura = 0.0  # sin halo: la hoja sale limpia
	vp.add_child(rig)
	var filas: int = ceili(float(ORDEN.size()) / COLUMNAS)
	var hoja := Image.create(CELDA.x * COLUMNAS, CELDA.y * filas, false, Image.FORMAT_RGBA8)
	var avisos: Array = []
	for i in ORDEN.size():
		var nombre: String = ORDEN[i]
		rig.set_pose(Hal.POSES[nombre], 100.0)
		rig.snap_pose()
		rig.ring_glow = 0.0
		for f in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img: Image = vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		var uso: Rect2i = img.get_used_rect()
		if uso.position.x <= 0 or uso.position.y <= 0 or uso.end.x >= CELDA.x or uso.end.y >= CELDA.y:
			avisos.append(nombre)
		hoja.blit_rect(img, Rect2i(Vector2i.ZERO, CELDA), Vector2i((i % COLUMNAS) * CELDA.x, (i / COLUMNAS) * CELDA.y))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	hoja.save_png(DIR + "hoja_poses.png")
	_guardar_frames()
	_guardar_json()
	print("hoja de Hal: %d poses, celda %s, pivote %s" % [ORDEN.size(), CELDA, PIES])
	if not avisos.is_empty():
		push_error("poses que tocan el borde de la celda: %s" % ", ".join(avisos))
	get_tree().quit(0 if avisos.is_empty() else 1)


func _guardar_frames() -> void:
	var t := "[gd_resource type=\"SpriteFrames\" load_steps=%d format=3]\n\n" % (ORDEN.size() + 2)
	t += "[ext_resource type=\"Texture2D\" path=\"%shoja_poses.png\" id=\"1\"]\n\n" % DIR
	var anims: Array = []
	for i in ORDEN.size():
		var x: int = (i % COLUMNAS) * CELDA.x
		var y: int = (i / COLUMNAS) * CELDA.y
		t += "[sub_resource type=\"AtlasTexture\" id=\"%s\"]\natlas = ExtResource(\"1\")\nregion = Rect2(%d, %d, %d, %d)\n\n" % [ORDEN[i], x, y, CELDA.x, CELDA.y]
		anims.append("{\n\"frames\": [{\n\"duration\": 1.0,\n\"texture\": SubResource(\"%s\")\n}],\n\"loop\": true,\n\"name\": &\"%s\",\n\"speed\": 5.0\n}" % [ORDEN[i], ORDEN[i]])
	t += "[resource]\nanimations = [%s]\n" % ", ".join(anims)
	var f := FileAccess.open(DIR + "hoja_poses.tres", FileAccess.WRITE)
	f.store_string(t)


func _guardar_json() -> void:
	var d := {"celda": [CELDA.x, CELDA.y], "pivote_pies": [PIES.x, PIES.y], "columnas": COLUMNAS,
		"offset_animatedsprite": [OFFSET_SPRITE.x, OFFSET_SPRITE.y], "escala_rig": ESCALA, "orden": ORDEN}
	var f := FileAccess.open(DIR + "hoja_poses.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(d, "\t"))
