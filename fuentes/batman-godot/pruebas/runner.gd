extends Node
const A7 := preload("res://scenes/chapters/chapter7_ace_art.gd")
## Lanzador de pruebas automáticas (no se exporta).
## Uso: Godot --path . res://pruebas/Runner.tscn -- escenario=3a|3b|3c|load shots=DIR escena=res://...
## Salta cinemáticas, recorre el guion llamando a la lógica real del nivel y
## (con ventana) guarda capturas en DIR.

var args: Dictionary = {}
var shots_dir: String = ""
var _shot_n: int = 0
var log_lines: Array = []


func _ready() -> void:
	if get_tree().current_scene == self:
		# copia persistente en la raíz: sobrevive a los cambios de escena
		var keeper: Node = (get_script() as Script).new()
		keeper.name = "RunnerPersist"
		get_tree().root.call_deferred("add_child", keeper)
		return
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	shots_dir = String(args.get("shots", ""))
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	var sc: String = String(args.get("escenario", "load"))
	# las pruebas no tocan la partida real de este equipo: se copia y se
	# restaura al final; todo abierto en memoria (nunca se guarda)
	var save_backup: PackedByteArray = FileAccess.get_file_as_bytes(CampaignManager.SAVE_PATH) if FileAccess.file_exists(CampaignManager.SAVE_PATH) else PackedByteArray()
	CampaignManager.dev_unlock_all = not sc in ["bloqueo", "cadena", "r3"]
	match sc:
		"bloqueo":
			await _run_bloqueo()
		"cadena":
			await _run_cadena()
		"3a":
			await _run_3a()
		"3b":
			await _run_3b()
		"3c":
			await _run_3c()
		"4a":
			await _run_4a()
		"tiempo":
			await _run_tiempo()
		"garra":
			await _run_garra()
		"retratos":
			# todo el reparto en CinePortrait (300 px) y en marco de expediente (136 px)
			var layer := CanvasLayer.new()
			get_tree().root.add_child(layer)
			var bgr := ColorRect.new()
			bgr.color = Color("#020305")
			bgr.size = Vector2(1920, 1080)
			layer.add_child(bgr)
			var ids := [["gordon", "neutral"], ["gordon", "serio"], ["cobblepot", "arrogante"], ["cobblepot", "ira"], ["alfred", "neutral"],
				["lucius", "neutral"], ["thomas", "neutral"], ["martha", "miedo"], ["bruce_civil", "dolor"], ["ducard", "feral"],
				["bruce_child", "llanto"], ["chill", "panico"], ["nygma", "ira"], ["gcpd", "neutral"], ["civil_f", "neutral"], ["batman", "neutral"]]
			for i in ids.size():
				var cp := CinePortrait.new()
				cp.position = Vector2(20 + (i % 8) * 236, 20 + (i / 8) * 250)
				cp.size = Vector2(224, 224)
				layer.add_child(cp)
				cp.setup(String(ids[i][0]), String(ids[i][1]), false, Color("#C9A24B"))
				cp.talking = i % 2 == 1
			var who_list := ["gordon", "cobblepot", "lucius", "thomas", "chill", "ducard", "nygma", "alfred"]
			for j in who_list.size():
				var fr: Control = UIKit.portrait_frame(String(who_list[j]), Vector2(136, 136), "neutral")
				fr.position = Vector2(40 + j * 220, 560)
				layer.add_child(fr)
			await _secs(0.9)
			await shot("retratos")
		"batrig":
			await _run_batrig()
		"batoscuro":
			await _run_batoscuro()
		"camara3b":
			await _run_camara3b()
		"rigs":
			# primer plano de los sprites de Cobblepot y Gordon (y Cobblepot con el paraguas abierto)
			var root := Node2D.new()
			var bg := ColorRect.new()
			bg.color = Color("#1c222b")
			bg.position = Vector2(-900, -600)
			bg.size = Vector2(1800, 1200)
			root.add_child(bg)
			var cam := Camera2D.new()
			cam.zoom = Vector2(2.6, 2.6)
			cam.position = Vector2(0, -110)
			root.add_child(cam)
			var looks := [["cobblepot", -200.0, 0.0], ["cobblepot", -60.0, 1.0], ["gordon", 90.0, 0.0], ["gordon", 220.0, 0.0]]
			var rigs_: Array = []
			for lk in looks:
				var rg := HumanRig.new()
				rg.look_id = String(lk[0])
				rg.position = Vector2(float(lk[1]), 0)
				rg.facing = -1 if rigs_.size() == 3 else 1
				root.add_child(rg)
				rg.setup(0, 1)
				rg.umbrella_open = float(lk[2])
				rigs_.append(rg)
			get_tree().root.add_child(root)
			cam.make_current()
			for rg in rigs_:
				(rg as HumanRig).set_pose(HumanRig.named_pose("upright"), 30.0)
				(rg as HumanRig).snap_pose()
			await _secs(0.6)
			await shot("rigs")
		"4b":
			await _run_4b()
		"cp4":
			await _run_cp4()
		"ia4b":
			await _run_ia4b()
		"bajar4a":
			await _run_bajar4a()
		"4c":
			await _run_4c()
		"5a":
			await _run_5a()
		"5b":
			await _run_5b()
		"5c":
			await _run_5c()
		"cap5":
			await _run_5a()
			await _run_5b(true)
			await _run_5c(true)
		"c5bajo":
			await _run_c5_low()
		"6a":
			await _run_6a()
		"6b":
			await _run_6b()
		"6c":
			await _run_6c()
		"cap6":
			await _run_6a()
			await _run_6b(true)
			await _run_6c(true)
		"5c6":
			# cierre del Capítulo 5 encadenado con el arranque del 6
			await _run_5c()
			var ok6: bool = await _wait_scene("res://scenes/chapters/Chapter6_Precinct.tscn", 30.0)
			_p("5C -> 6A automático: %s · capítulo=%d · parte=%d" % [str(ok6), CampaignManager.current_chapter, CampaignManager.current_part])
			if ok6:
				await _run_6a(true)
		"c6bajo":
			await _run_c6_low()
		"cp6":
			await _run_cp6()
		"7a":
			await _run_7a()
		"7b":
			await _run_7b()
		"7c":
			await _run_7c()
		"cap7":
			await _run_7a()
			await _run_7b(true)
			await _run_7c(true)
		"c7bajo":
			await _run_c7_low()
		"8a":
			await _run_8a()
		"8b":
			await _run_8b()
		"cap8":
			await _run_8a()
			await _run_8b(true)
		"creditos":
			await _run_creditos()
		"vitrina":
			await _run_vitrina()
		"mapa":
			await _run_mapa()
		"libre":
			await _run_libre()
		"c8perf":
			await _run_c8_perf()
		"cp7":
			await _run_cp7()
		"det7":
			await _run_det7()
		"ace7":
			# arquitectura de Ace Chemicals en gráficos Alto y Bajo
			for low in [false, true]:
				GameState.set_low_gfx(low)
				skip_cine = true
				GameState.flags.erase("ch7a_cp")
				CampaignManager.start_chapter(7, 0)
				await _wait_scene("res://scenes/chapters/Chapter7_Perimeter.tscn")
				await _wait_free()
				var La: Node = level()
				var pa: PlayerController = La.get("player")
				var tag: String = "bajo" if low else "alto"
				for spot in [Vector2(900.0, 0), Vector2(2000.0, 0), Vector2(4300.0, -824.0)]:
					pa.global_position = spot
					pa.velocity = Vector2.ZERO
					(La.get("camera") as Node).call("snap_to_target")
					await _secs(1.2)
					_p("ace7 %s x=%d fps=%d" % [tag, int(spot.x), Engine.get_frames_per_second()])
					await shot("ace7_%s_%d" % [tag, int(spot.x)])
					if spot.x > 4000.0 and not low:
						var hidden: Array = []
						for c in La.get("world").get_children():
							if c is A7.AcePlantLayer or c is A7.BatSignalSky:
								c.visible = false
								hidden.append(c)
						await _secs(1.5)
						_p("ace7 sin capas fps=%d draws=%d prims=%d proc=%.1fms" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0])
						for c in hidden:
							for ch in (c as Node).get_children():
								if ch is A7.PlantFX:
									_p("  PlantFX stacks=%d lamps=%d" % [ch.stacks.size(), ch.lamps.size()])
						for c in hidden:
							c.visible = true
						# solo lo animado oculto / solo lo estático oculto
						for mode in ["sin_fx", "sin_modulos"]:
							var toggled: Array = []
							for c in hidden:
								for ch in (c as Node).get_children():
									var is_fx: bool = ch is A7.PlantFX
									var hide_it: bool = is_fx if mode == "sin_fx" else (not is_fx)
									if hide_it and ch is CanvasItem:
										ch.visible = false
										toggled.append(ch)
							await _secs(1.5)
							_p("ace7 %s fps=%d draws=%d prims=%d proc=%.1fms" % [mode, Engine.get_frames_per_second(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0])
							for ch in toggled:
								ch.visible = true
				# 7B torre y 7C pasarela + puertas finales
				for part in [1, 2]:
					CampaignManager.start_chapter(7, part)
					var scn: String = "res://scenes/chapters/Chapter7_Tower.tscn" if part == 1 else "res://scenes/chapters/Chapter7_Showdown.tscn"
					await _wait_scene(scn)
					await _wait_free()
					var Lb: Node = level()
					var pb: PlayerController = Lb.get("player")
					var p0: Vector2 = pb.global_position
					var spots: Array = [p0, p0 + Vector2(1600.0, 0)] if part == 1 else [p0 + Vector2(900.0, 0)]
					for k in spots.size():
						pb.global_position = spots[k]
						pb.velocity = Vector2.ZERO
						(Lb.get("camera") as Node).call("snap_to_target")
						await _secs(1.0)
						_p("ace7 %s parte=%d fps=%d" % [tag, part, Engine.get_frames_per_second()])
						await shot("ace7_%s_p%d_%d" % [tag, part, k])
					if part == 2:
						var gx: float = 5000.0
						var cam: Camera2D = Lb.get("camera")
						cam.limit_right = int(gx + 1400.0)
						for l in Lb.get("gate_layers"):
							(l as Node2D).visible = true
						for e in get_tree().get_nodes_in_group("enemies"):
							(e as Node2D).visible = false
						pb.global_position = Vector2(gx + 300.0, 0)
						pb.velocity = Vector2.ZERO
						cam.call("snap_to_target")
						await _secs(1.2)
						_p("ace7 %s puertas fps=%d" % [tag, Engine.get_frames_per_second()])
						await shot("ace7_%s_puertas" % tag)
			GameState.set_low_gfx(false)
		"selector":
			# selector de capítulos de la portada: nivelado y sin cortes
			get_tree().change_scene_to_file("res://scenes/ui/Title.tscn")
			await _secs(2.0)
			var ts: Node = get_tree().current_scene
			var sel: ChapterSelector = ts.get("chapter_selector")
			var panel: Control = ts.get("chapters_panel")
			for k in [3, 6, 0]:
				sel.call("_select", k)
				await _secs(0.4)
				var play: Button = sel.get("_play")
				var r: Rect2 = play.get_global_rect()
				var vh: float = get_viewport().get_visible_rect().size.y
				_p("selector cap %d: panel y=%.0f alto=%.0f · botón y=%.0f–%.0f · margen inferior=%.0f · tooltip='%s'" % [k + 1, panel.position.y, panel.size.y, r.position.y, r.end.y, vh - r.end.y, (sel.get("_rows")[k] as Button).tooltip_text])
				await shot("selector_cap%d" % (k + 1))
		"garg7":
			# las tres gárgolas del 7A, ancladas a su chimenea
			skip_cine = true
			GameState.flags["ch7a_cp"] = 2
			_load_level("res://scenes/chapters/Chapter7_Perimeter.tscn")
			await _secs(2.0)
			await _wait_free()
			var L7: Node = level()
			var p7: PlayerController = L7.get("player")
			for e in get_tree().get_nodes_in_group("enemies"):
				(e as Node2D).visible = false
			var gs: Array = []
			for g in get_tree().get_nodes_in_group("perches"):
				if g is Gargoyle and (g as Gargoyle).style != "beam":
					gs.append(g)
			for g in gs:
				var gg: Gargoyle = g
				var roof: float = gg.global_position.y + gg.support
				_p("gárgola x=%.0f y=%.0f soporte=%.0f → base en y=%.0f" % [gg.global_position.x, gg.global_position.y, gg.support, roof])
				p7.global_position = Vector2(gg.global_position.x - 160.0, roof - 2.0)
				p7.velocity = Vector2.ZERO
				L7.get("camera").call("snap_to_target")
				await _secs(0.8)
				await shot("garg7_%d" % int(gg.global_position.x))
		"puerta7b":
			# compuerta «PASARELA CENTRAL» del 7B: limpia y sin nada por delante
			skip_cine = true
			_load_level("res://scenes/chapters/Chapter7_Tower.tscn")
			await _secs(2.0)
			await _wait_free()
			var LT: Node = level()
			var pt: PlayerController = LT.get("player")
			var door: Node2D = LT.get("exit_door")
			LT.get("door").call("open")
			pt.global_position = door.global_position + Vector2(240, -6)
			pt.velocity = Vector2.ZERO
			LT.get("camera").call("snap_to_target")
			await _secs(1.0)
			# qué se dibuja por delante de la compuerta (z mayor) y la cubre
			var dr := Rect2(door.global_position + Vector2(-130, -320), Vector2(260, 320))
			for n in LT.find_children("*", "CanvasItem", true, false):
				var ci: CanvasItem = n
				if ci == door or not ci.is_visible_in_tree() or not (ci is Node2D):
					continue
				var gp: Vector2 = (ci as Node2D).global_position
				if ci.z_index >= door.z_index and absf(gp.x - door.global_position.x) < 400.0 and gp.y > dr.position.y - 600.0 and gp.y < dr.end.y + 400.0:
					_p("cerca de la compuerta: %s (%s) z=%d pos=%s" % [ci.name, (ci.get_script().resource_path.get_file() if ci.get_script() else ci.get_class()), ci.z_index, str(gp)])
			await shot("puerta7b_cerrada")
			door.set("open", true)
			await _secs(0.3)
			await shot("puerta7b_abierta")
		"derribo7":
			await _run_derribo7()
		"perfiles":
			await _run_perfiles()
		"tactil":
			await _run_tactil()
		"tutorial_tactil":
			await _run_tutorial_tactil()
		"clip":
			await _run_clip(String(args.get("clip", "tejados")))
		"capa":
			await _run_capa()
		"qa":
			await _run_qa()
		"poses":
			await _run_poses()
		"enygma_tv":
			await _run_enygma_tv()
		"transicion":
			await _run_transicion()
		"traje":
			# primer plano del traje terminado (emblema PNG en el pecho)
			var root := Node2D.new()
			var bg := ColorRect.new()
			bg.color = Color("#2a313c")
			bg.position = Vector2(-600, -400)
			bg.size = Vector2(1200, 800)
			root.add_child(bg)
			var cam := Camera2D.new()
			cam.zoom = Vector2(4.0, 4.0)
			cam.position = Vector2(0, -95)
			root.add_child(cam)
			var rig := HeroRig.new()
			rig.facing = 1
			rig.build = 3
			root.add_child(rig)
			get_tree().root.add_child(root)
			cam.make_current()
			rig.set_pose({"lean": 0.0, "head": 0.05, "l_sh": 0.5, "l_el": 0.1, "r_sh": -0.5, "r_el": 0.12, "l_hip": 0.06, "l_knee": 0.02, "r_hip": -0.06, "r_knee": 0.02, "drop": 0.0})
			rig.snap_pose()
			await _secs(0.6)
			await shot("traje")
		"periodico":
			# Gotham Gazette con una cinemática activa: cerrar con Esc, con E y con clic
			var hud: Node = (load("res://scenes/ui/WayneTechHUD.tscn") as PackedScene).instantiate()
			get_tree().root.add_child(hud)
			CinematicManager.active = true
			var closed: Array = [0]
			hud.document_closed.connect(func() -> void: closed[0] += 1)
			for mode in ["esc", "e", "clic"]:
				hud.show_document("GOTHAM GAZETTE", "EDICIÓN DE NOCHE", ["Texto de prueba " + mode])
				await _secs(0.5)
				if mode == "clic":
					await shot("periodico")
					var btn: Button = null
					for n in hud.find_children("*", "Button", true, false):
						if (n as Button).text.begins_with("Dejar"):
							btn = n
					# coordenadas de ventana (el proyecto escala con canvas_items)
					var c: Vector2 = get_tree().root.get_final_transform() * btn.get_global_rect().get_center()
					var mv := InputEventMouseMotion.new()
					mv.position = c
					mv.global_position = c
					Input.parse_input_event(mv)
					await _secs(0.1)
					var hov: Control = get_viewport().gui_get_hovered_control()
					_p("bajo el ratón: %s" % (hov.get_class() + " " + str(hov.get_path()) if hov != null else "nada"))
					for pressed in [true, false]:
						var ev := InputEventMouseButton.new()
						ev.button_index = MOUSE_BUTTON_LEFT
						ev.pressed = pressed
						ev.position = c
						ev.global_position = c
						Input.parse_input_event(ev)
						await _secs(0.1)
				else:
					var k := InputEventKey.new()
					k.keycode = KEY_ESCAPE if mode == "esc" else KEY_E
					k.physical_keycode = k.keycode
					k.pressed = true
					Input.parse_input_event(k)
					await _secs(0.1)
					k = k.duplicate()
					k.pressed = false
					Input.parse_input_event(k)
				await _secs(0.4)
				_p("periódico cerrado con %s: %s (abierto=%s)" % [mode, str(closed[0]), str(hud._doc_open)])
			CinematicManager.active = false
		"r3":
			await _run_r3()
		"dialogo":
			# diálogos reales de un capítulo (marco dorado del retrato de Bruce / Batman)
			_load_level(String(args.get("escena", "res://scenes/chapters/Chapter3_WayneTower.tscn")))
			await _secs(3.0)
			var cam: Camera2D = GameState.camera
			if CinematicManager.active:
				await CinematicManager.finished
			skip_cine = false
			pace = 100.0
			CinematicManager.begin(cam)
			for who in ["BATMAN", "BRUCE_2012", "LUCIUS"]:
				CinematicManager.line(who, "El blindaje más grueso, justo detrás del emblema.", "serio")
				await _secs(1.8)
				await shot("dialogo_" + who.to_lower())
			CinematicManager.end()
		"menu":
			# menú principal con la campaña avanzada (solo en memoria: no toca la partida)
			CampaignManager.completed = [1, 2, 3, 4]
			CampaignManager.current_chapter = 5
			CampaignManager.current_part = 0
			CampaignManager.title_notice = "Capítulo 4 completado. Próximamente: " + CampaignManager.chapter_label(5) + " (en desarrollo)."
			get_tree().change_scene_to_file("res://scenes/ui/Title.tscn")
			await _secs(2.5)
			var ts: Node = get_tree().current_scene
			var cont: Button = (ts.get("menu") as Node).get_child(0)
			_p("continuar: '%s' deshabilitado=%s" % [cont.text, str(cont.disabled)])
			await shot("menu_inicio")
			var sel: Node = ts.get("chapter_selector")
			var rows: Array = sel.get("_rows")
			_p("capítulos jugables en la lista: %d · línea de desarrollo visible=%s" % [rows.size(), str((sel.find_child("DevLine", true, false) as Control).visible)])
			for i in [0, 2, 1, 3]:
				(rows[i] as Button).mouse_entered.emit()
				await _secs(0.25)
				_p("ratón sobre fila %d -> seleccionada=%d foco=%s sinopsis: %s" % [i, int(sel.get("_sel")), str((rows[i] as Button).has_focus()), (sel.get("_desc") as Label).text.left(46)])
			await shot("menu_capitulos")
			(menu_btn(ts, 3)).grab_focus()
			await _secs(0.4)
			await shot("menu_foco_config")
			sel.call("_show_tab", 1)
			await _secs(0.5)
			await shot("menu_misiones")
			sel.call("_show_tab", 0)
		"t67":
			# del final del Capítulo 6 a la primera imagen del 7A: tiempo con la pantalla en negro
			CampaignManager.completed = [1, 2, 3, 4, 5]
			GameState.flags.erase("ch7a_cp")
			CampaignManager.cover()
			var t0: int = Time.get_ticks_msec()
			CampaignManager.complete_chapter(6)
			var t_scene: float = -1.0
			var t_vis: float = -1.0
			var e: float = 0.0
			while e < 15.0:
				await get_tree().process_frame
				e += get_process_delta_time()
				var lv: Node = level()
				if t_scene < 0.0 and lv != null and lv.scene_file_path == "res://scenes/chapters/Chapter7_Perimeter.tscn":
					t_scene = (Time.get_ticks_msec() - t0) / 1000.0
				if t_scene >= 0.0 and float((CinematicManager.get("layer") as Node).get("fade").color.a) < 0.05 and float(CampaignManager.get("_fade").color.a) < 0.05:
					t_vis = (Time.get_ticks_msec() - t0) / 1000.0
					break
			_p("6->7: escena 7A cargada a %.2fs · imagen visible a %.2fs" % [t_scene, t_vis])
			await shot("t67_primera_imagen")
		"menu7":
			# menú tras completar el Capítulo 7 (solo en memoria): el 8 queda anunciado
			CampaignManager.completed = [1, 2, 3, 4, 5, 6, 7]
			CampaignManager.current_chapter = 8
			CampaignManager.current_part = 0
			CampaignManager.title_notice = "Capítulo 7 completado. Próximamente: " + CampaignManager.chapter_label(8) + " (en desarrollo)."
			get_tree().change_scene_to_file("res://scenes/ui/Title.tscn")
			await _secs(2.5)
			var ts7: Node = get_tree().current_scene
			await shot("menu7_inicio")
			var sel7: Node = ts7.get("chapter_selector")
			var rows7: Array = sel7.get("_rows")
			_p("capítulos jugables en la lista: %d · Cap. 7 jugable=%s · Cap. 8 jugable=%s" % [rows7.size(), str(CampaignManager.is_playable(7)), str(CampaignManager.is_playable(8))])
			(rows7[rows7.size() - 1] as Button).mouse_entered.emit()
			await _secs(0.4)
			_p("sinopsis última fila: %s" % (sel7.get("_desc") as Label).text.left(70))
			await shot("menu7_capitulos")
		"titulo":
			# pantalla de título: logo PNG e indicador de sonido
			get_tree().change_scene_to_file("res://scenes/ui/Title.tscn")
			await _secs(2.5)
			var ts: Node = get_tree().current_scene
			_p("sonido: %s" % (ts.get("sound_button") as Button).text)
			await shot("titulo")
			AudioManager.toggle_mute()
			_p("tras silenciar: %s" % AudioManager.status_text())
			AudioManager.toggle_mute()
			_p("tras reactivar: %s · buses mudos: %s" % [AudioManager.status_text(), str(AudioServer.is_bus_mute(0))])
			for p in [AudioManager._music_explore, AudioManager._rain]:
				var pl: AudioStreamPlayer = p
				_p("%s sonando=%s bucle=%s" % [pl.bus, str(pl.playing), str(pl.stream.get("loop") if pl.stream is AudioStreamOggVorbis else (pl.stream as AudioStreamWAV).loop_mode)])
		"hornear":
			# guarda en WAV los sonidos sintetizados por AudioManager (herramienta)
			var dir: String = String(args.get("dir", "user://hornear"))
			DirAccess.make_dir_recursive_absolute(dir)
			var e: float = 0.0
			while not AudioManager.ready_sounds and e < 60.0:
				await get_tree().process_frame
				e += get_process_delta_time()
			var n: int = 0
			for k in AudioManager.sfx.keys():
				var st = AudioManager.sfx[k]
				if st is AudioStreamWAV:
					(st as AudioStreamWAV).save_to_wav("%s/%s.wav" % [dir, k])
					n += 1
			_p("horneados %d sonidos en %s" % [n, dir])
		"combate":
			await _run_combate()
		"murcielagos":
			var root := Node2D.new()
			var bg := ColorRect.new()
			bg.color = Color("#141a22")
			bg.position = Vector2(-1200, -700)
			bg.size = Vector2(2400, 1400)
			root.add_child(bg)
			var cam := Camera2D.new()
			cam.zoom = Vector2(0.9, 0.9)
			root.add_child(cam)
			var sw: Node2D = (load("res://scenes/chapters/chapter2_batcave_wounded.gd") as GDScript).BatSwarm.new()
			root.add_child(sw)
			get_tree().root.add_child(root)
			cam.make_current()
			await _secs(1.4)
			await shot("bandada_1")
			await _secs(0.5)
			await shot("bandada_2")
		_:
			if args.has("bajo"):
				GameState.settings["gfx_profile"] = GameState.GFX_AULA if args["bajo"] == "1" else GameState.GFX_ALTO
				GameState.apply_settings()
			if args.has("perfil"):
				GameState.settings["gfx_profile"] = clampi(int(args["perfil"]), 0, 2)
				GameState.apply_settings()
			var esc: String = String(args.get("escena", "res://scenes/ui/Title.tscn"))
			if esc.begins_with("res://scenes/chapters/") or esc.begins_with("res://scenes/levels/"):
				_load_level(esc)
			else:
				get_tree().change_scene_to_file(esc)
			await _secs(float(args.get("t", "5")))
			await shot("load")
	_p("FIN DEL ESCENARIO " + sc)
	if save_backup.is_empty():
		if FileAccess.file_exists(CampaignManager.SAVE_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(CampaignManager.SAVE_PATH))
	else:
		var sf := FileAccess.open(CampaignManager.SAVE_PATH, FileAccess.WRITE)
		sf.store_buffer(save_backup)
		sf.close()
	AudioManager.quit_game()


## cadena: con el bloqueo real, completar cada capítulo (1-7) desbloquea y
## carga la primera escena del siguiente sin pantalla negra larga.
func _run_cadena() -> void:
	var CM = CampaignManager
	CM.reset_progress()
	CM.start_chapter(1)
	await _secs(1.0)
	for n in range(1, 8):
		var first: String = String((CM.chapter(n + 1)["parts"] as Array)[0][1])
		CM.cover()
		var t0: int = Time.get_ticks_msec()
		CM.complete_chapter(n)
		var ok: bool = await _wait_scene(first, 20.0)
		var t_vis: float = -1.0
		var e: float = 0.0
		while e < 12.0:
			await get_tree().process_frame
			e += get_process_delta_time()
			if float(CM.get("_fade").color.a) < 0.05:
				t_vis = (Time.get_ticks_msec() - t0) / 1000.0
				break
		_p("%d -> %d: escena=%s · desbloqueado=%s · imagen a %.2fs · siguiente bloqueado=%s" % [n, n + 1, str(ok), str(CM.is_unlocked(n + 1)), t_vis, str(n + 2 > 8 or not CM.is_unlocked(n + 2))])
		await _secs(1.5)
	_p("estado final: " + ", ".join(range(1, 9).map(func(k: int) -> String: return "%d=%s" % [k, CM.chapter_status(k)])))


## bloqueo: equipo nuevo -> solo el Capítulo 1; completar n abre n + 1; el 8
## abre el Modo Libre; el guardado en disco sobrevive a una recarga y «Borrar
## progreso local» lo deja todo como en un equipo nuevo.
func _run_bloqueo() -> void:
	var CM = CampaignManager
	CM.reset_progress()
	var sts: Array = []
	for n in range(1, 9):
		sts.append("%d=%s" % [n, CM.chapter_status(n)])
	_p("equipo nuevo: " + ", ".join(sts) + " · Modo Libre=" + str(CM.is_free_roam_unlocked()))
	CM.start_chapter(3)
	_p("lanzar Cap. 3 bloqueado -> capítulo actual=%d (esperado 0)" % CM.current_chapter)
	get_tree().change_scene_to_file("res://scenes/ui/Title.tscn")
	await _secs(2.5)
	var ts: Node = get_tree().current_scene
	var sel: Node = ts.get("chapter_selector")
	var rows: Array = sel.get("_rows")
	(rows[3] as Button).grab_focus()
	await _secs(0.3)
	var play: Button = sel.get("_play")
	_p("selector: %d filas · Cap. 4 -> botón '%s' deshabilitado=%s · %s" % [rows.size(), play.text, str(play.disabled), (sel.get("_desc") as Label).text])
	await shot("bloqueo_nuevo")
	# completar 1..7 a mano (sin cargar escenas): cada uno abre el siguiente
	for n in range(1, 8):
		CM.completed.append(n)
		CM.call("_unlock_after", n)
	CM.call("_save")
	CM.completed = []
	CM.unlocked_upto = 1
	CM.call("_load")
	sts = []
	for n in range(1, 9):
		sts.append("%d=%s" % [n, CM.chapter_status(n)])
	_p("tras completar 1-7 y recargar del disco: " + ", ".join(sts) + " · Modo Libre=" + str(CM.is_free_roam_unlocked()))
	CM.mark_story_complete()
	CM.completed = []
	CM.call("_load")
	_p("tras el Capítulo 8 y recargar: completados=%s · Modo Libre=%s" % [str(CM.completed), str(CM.is_free_roam_unlocked())])
	get_tree().change_scene_to_file("res://scenes/ui/Title.tscn")
	await _secs(2.5)
	await shot("bloqueo_completo")
	ts = get_tree().current_scene
	ts.call("_on_settings")
	await _secs(0.4)
	var reset: Button = null
	for b in (ts.get("settings_panel") as Node).find_children("*", "Button", true, false):
		if (b as Button).text == "Borrar progreso local":
			reset = b
	reset.pressed.emit()
	await _secs(0.4)
	await shot("bloqueo_confirmar")
	for b in (ts.get("settings_panel") as Node).find_children("*", "Button", true, false):
		if (b as Button).text == "Sí, borrar":
			(b as Button).pressed.emit()
	await _secs(2.5)
	CM.call("_load")
	sts = []
	for n in range(1, 9):
		sts.append("%d=%s" % [n, CM.chapter_status(n)])
	_p("tras borrar progreso: " + ", ".join(sts) + " · Modo Libre=%s · guardado=%s" % [str(CM.is_free_roam_unlocked()), str(FileAccess.file_exists(CM.SAVE_PATH))])
	await shot("bloqueo_borrado")


## finalcap3: cadena jab · cruzado · patada sin blindaje, KO del remate y
## hitstop solapado que respeta la cámara lenta de los QTE.
func _run_combate() -> void:
	_load_level("res://scenes/chapters/Chapter2_FirstPatrol.tscn")
	await _secs(2.0)
	await _wait_free(30.0)
	var p: Node2D = level().get("player")
	var en: Node2D = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if (e as Node).call("is_hittable"):
			en = e
			break
	if p == null or en == null:
		_p("sin jugador o enemigo")
		return
	p.global_position = en.global_position + Vector2(-110, 0)
	p.set("facing", 1)
	await _secs(0.1)
	var chain: Array = []
	var hp: Array = []
	for i in 3:
		p.call("_start_attack", false)
		chain.append(int(p.get("atk_chain")))
		_p("golpe %d: dist=%.0f st=%s objetivo=%s" % [i, absf(en.global_position.x - p.global_position.x), str(en.get("st")), str(p.get("atk_target") == en)])
		await _secs(0.1)
		_p("   +0.1s: dist=%.0f vel_en=%.0f estado_j=%d hecho=%s" % [absf(en.global_position.x - p.global_position.x), (en.get("velocity") as Vector2).x, int(p.get("state")), str(p.get("atk_hit_done"))])
		await _secs(0.3)
		hp.append(int(en.get("hp")))
	_p("cadena=%s hp=%s ko=%s" % [str(chain), str(hp), str(not en.call("is_hittable"))])
	await _secs(1.2)
	p.call("_start_attack", false)
	_p("cadena reiniciada tras la pausa: %d" % int(p.get("atk_chain")))
	GameState.set_time_base(0.35)
	GameState.hitstop(0.07)
	await get_tree().create_timer(0.03, true, false, true).timeout
	GameState.hitstop(0.035)
	_p("durante el hitstop: %.2f" % Engine.time_scale)
	await get_tree().create_timer(0.2, true, false, true).timeout
	_p("tras el hitstop en cámara lenta: %.2f (esperado 0.35)" % Engine.time_scale)
	GameState.set_time_base(1.0)
	_p("al salir de la cámara lenta: %.2f" % Engine.time_scale)


## revision3: desbloqueo progresivo, selector, atajo QA, expedientes y diálogo.
## Respeta la partida real: copia el guardado al empezar y lo restaura al final.
func _run_r3() -> void:
	var CM = CampaignManager
	var backup: PackedByteArray = FileAccess.get_file_as_bytes(CM.SAVE_PATH) if FileAccess.file_exists(CM.SAVE_PATH) else PackedByteArray()
	var st := [CM.current_chapter, CM.current_part, CM.completed.duplicate()]
	CM.completed = []
	var sts: Array = []
	for n in range(1, 9):
		sts.append("%d=%s" % [n, CM.chapter_status(n)])
	_p("partida nueva: " + ", ".join(sts))
	CM.completed = [1, 2]
	CM.unlocked_upto = 3
	CM.current_chapter = 3
	CM.current_part = 1
	get_tree().change_scene_to_file("res://scenes/ui/Title.tscn")
	await _secs(2.0)
	var ts: Node = get_tree().current_scene
	ts.call("_on_chapters")
	await _secs(0.6)
	await shot("r3_selector")
	ts.call("_on_chapters")
	ts.call("_on_settings")
	await _secs(0.6)
	await shot("r3_configuracion")
	var low0: bool = GameState.low_gfx()
	GameState.set_low_gfx(true)
	await _secs(0.3)
	_p("modo rendimiento desde la portada: low=%s" % str(GameState.low_gfx()))
	await shot("r3_configuracion_bajo")
	GameState.set_low_gfx(low0)
	# menú de pausa: expedientes y capítulos
	var pm: CanvasLayer = (load("res://scenes/ui/pause_menu.gd") as GDScript).new()
	get_tree().root.add_child(pm)
	await _secs(0.2)
	pm.call("open")
	pm.call("_show", "files")
	await _secs(0.6)
	await shot("r3_expedientes")
	pm.call("_show", "chapters")
	await _secs(0.5)
	await shot("r3_pausa_capitulos")
	pm.call("close")
	pm.queue_free()
	# diálogo con Batman
	# restaurar la partida real
	CM.current_chapter = st[0]
	CM.current_part = st[1]
	CM.completed = st[2]
	if backup.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CM.SAVE_PATH))
	else:
		var f := FileAccess.open(CM.SAVE_PATH, FileAccess.WRITE)
		f.store_buffer(backup)
		f.close()
	_p("guardado restaurado")


func _p(s: String) -> void:
	print("[PRUEBA] ", s)


## Toque simulado en coordenadas lógicas (las del lienzo 1920×1080 ampliado).
func _touch(index: int, logical: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.pressed = pressed
	ev.position = get_tree().root.get_final_transform() * logical
	Input.parse_input_event(ev)


func _drag(index: int, logical: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = index
	ev.position = get_tree().root.get_final_transform() * logical
	Input.parse_input_event(ev)


func _touch_btn(id: String) -> Vector2:
	var r: Dictionary = TouchControls.get("_rects")
	return (r[id] as Array)[0] if r.has(id) else Vector2(-1, -1)


## Controlador táctil: stick + salto a la vez (multitáctil), golpe sin que el
## clic emulado dispare otro, pausa, cinemática y modos Auto/Activado/Desactivado.
## Acepta movil=1 (ventana 19,5:9 como un móvil apaisado).
func _run_tactil() -> void:
	var keep: Dictionary = {"touch_mode": GameState.settings.get("touch_mode", 0), "touch_opacity": GameState.settings.get("touch_opacity", 0.6), "touch_size": GameState.settings.get("touch_size", 1.0), "touch_tutorial_done": GameState.settings.get("touch_tutorial_done", false)}
	if args.get("movil", "") == "1" and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(Vector2i(1560, 720))
		await _secs(0.5)
	TouchControls.set_mode(TouchControls.MODE_AUTO)
	# este escenario prueba el mando, no el tutorial (tiene el suyo: tutorial_tactil)
	GameState.settings["touch_tutorial_done"] = true
	# Configuración de la portada: el mando táctil cabe con el resto de ajustes
	get_tree().change_scene_to_file("res://scenes/ui/Title.tscn")
	await _secs(1.5)
	get_tree().current_scene.call("_on_settings")
	await _secs(0.6)
	_p("ajustes táctiles en la portada: %d" % get_tree().current_scene.find_children("*", "TouchSettings", true, false).size())
	await shot("tactil_portada_ajustes")
	_load_level(String(args.get("escena", "res://scenes/chapters/Chapter4_Docks.tscn")))
	await _secs(2.0)
	await _wait_free()
	var L: Node = level()
	var pl: Node2D = L.get("player")
	_p("Auto sin toques → visible=%s" % str(TouchControls.shown))
	# primer toque en una zona neutra: en Auto aparece el mando
	var vs: Vector2 = get_viewport().get_visible_rect().size
	_touch(5, Vector2(vs.x * 0.6, vs.y * 0.2), true)
	_touch(5, Vector2(vs.x * 0.6, vs.y * 0.2), false)
	await _secs(0.3)
	_p("tras un toque → visible=%s · clic en golpe=%s" % [str(TouchControls.shown), str(InputMap.action_get_events("attack_light").any(func(e: InputEvent) -> bool: return e is InputEventMouseButton))])
	await shot("tactil_mando")
	# stick a la derecha + salto con otro dedo a la vez
	var x0: float = pl.global_position.x
	var st := Vector2(vs.x * 0.15, vs.y * 0.8)
	_touch(0, st, true)
	await _secs(0.05)
	_drag(0, st + Vector2(200, 0))
	await _secs(0.4)
	_p("stick → move_right=%.2f run=%s vel.x=%.0f" % [Input.get_action_strength("move_right"), str(Input.is_action_pressed("run")), pl.get("velocity").x])
	_touch(1, _touch_btn("jump"), true)
	await _secs(0.12)
	_p("salto con el stick pulsado → vel.y=%.0f jump=%s" % [pl.get("velocity").y, str(Input.is_action_pressed("jump"))])
	await shot("tactil_multitouch")
	_touch(1, _touch_btn("jump"), false)
	await _secs(0.6)
	_touch(0, st, false)
	await _secs(0.3)
	_p("avance con el stick: %.0f px · move_right tras soltar=%.2f" % [pl.global_position.x - x0, Input.get_action_strength("move_right")])
	# stick abajo = agacharse
	_touch(0, st, true)
	_drag(0, st + Vector2(0, 200))
	await _secs(0.3)
	_p("stick abajo → agachado=%s" % str(pl.get("crouching")))
	_touch(0, st, false)
	await _secs(0.3)
	# golpe
	_touch(0, _touch_btn("attack"), true)
	await _secs(0.05)
	_p("golpe → estado=%d (0=normal) attack_light=%s" % [int(pl.get("state")), str(Input.is_action_pressed("attack_light"))])
	_touch(0, _touch_btn("attack"), false)
	await _secs(0.6)
	# sigilo fijo
	_touch(2, _touch_btn("sneak"), true)
	_touch(2, _touch_btn("sneak"), false)
	await _secs(0.3)
	_p("botón sigilo → agachado=%s" % str(pl.get("crouching")))
	_touch(2, _touch_btn("sneak"), true)
	_touch(2, _touch_btn("sneak"), false)
	await _secs(0.3)
	# pausa: el mando se oculta y suelta todo
	_touch(3, _touch_btn("pause"), true)
	await _secs(0.3)
	var pm: PauseMenu = L.get("pause_menu")
	_p("pausa → menú abierto=%s · mando visible=%s" % [str(pm.is_open), str(TouchControls.shown)])
	_touch(3, _touch_btn("pause"), false)
	pm.call("_show", "settings")
	await _secs(0.3)
	_p("ajustes táctiles en pausa: %d" % pm.find_children("*", "TouchSettings", true, false).size())
	await shot("tactil_pausa_ajustes")
	pm.close()
	await _secs(0.3)
	# teclado en Auto: el mando se retira
	var k := InputEventKey.new()
	k.physical_keycode = KEY_D
	k.pressed = true
	Input.parse_input_event(k)
	await _secs(0.2)
	k = k.duplicate()
	k.pressed = false
	Input.parse_input_event(k)
	await _secs(0.3)
	_p("teclado en Auto → visible=%s · clic en golpe=%s" % [str(TouchControls.shown), str(InputMap.action_get_events("attack_light").any(func(e: InputEvent) -> bool: return e is InputEventMouseButton))])
	TouchControls.set_mode(TouchControls.MODE_ON)
	await _secs(0.3)
	_p("Activado → visible=%s" % str(TouchControls.shown))
	GameState.settings["touch_opacity"] = 0.3
	GameState.settings["touch_size"] = 1.3
	GameState.save_settings()
	await _secs(0.3)
	await shot("tactil_grande_tenue")
	TouchControls.set_mode(TouchControls.MODE_OFF)
	await _secs(0.3)
	_p("Desactivado → visible=%s" % str(TouchControls.shown))
	for key in keep.keys():
		GameState.settings[key] = keep[key]
	GameState.save_settings()
	GameState.flush_settings()


## Mini tutorial táctil: aparece solo la primera vez, pausa el juego, señala
## cada control sin que la etiqueta lo tape, avanza con «Siguiente» o tocando
## el control, se guarda como visto y se puede repetir y saltar.
## Acepta movil=1 (ventana 19,5:9) y tablet=1 (4:3).
func _run_tutorial_tactil() -> void:
	var keep: Dictionary = {"touch_mode": GameState.settings.get("touch_mode", 0), "touch_tutorial_done": GameState.settings.get("touch_tutorial_done", false)}
	if DisplayServer.get_name() != "headless" and (args.get("movil", "") == "1" or args.get("tablet", "") == "1"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(Vector2i(1560, 720) if args.get("movil", "") == "1" else Vector2i(1024, 768))
		await _secs(0.5)
	GameState.settings["touch_tutorial_done"] = false
	TouchControls.set_mode(TouchControls.MODE_ON)
	_load_level(String(args.get("escena", "res://scenes/chapters/Chapter4_Docks.tscn")))
	await _secs(2.0)
	await _wait_free()
	await _secs(2.0)
	var tt: TouchTutorial = TouchControls.tutorial
	_p("tutorial activo=%s · pausa=%s · paso=%d" % [str(tt.active), str(get_tree().paused), tt.step])
	var total: int = TouchTutorial.STEPS.size()
	for i in total:
		await _secs(0.4)
		var box: Rect2 = Rect2(tt.get("_box").position, tt.get("_box").size)
		var vs: Vector2 = get_viewport().get_visible_rect().size
		var covers: bool = tt.call("_box_covers_targets", box, TouchControls.unit())
		var inside: bool = Rect2(Vector2.ZERO, vs).encloses(box)
		_p("paso %d/%d «%s» · etiqueta=%s · tapa el control=%s · dentro de pantalla=%s" % [i + 1, total, String(TouchTutorial.STEPS[i]["t"]), str(box), str(covers), str(inside)])
		await shot("tutorial_%02d" % (i + 1))
		if i % 3 == 0:
			# tocar el control señalado también avanza
			var c: Array = TouchControls.target_rect(String(TouchTutorial.STEPS[i]["ids"][0]))
			_touch(6, c[0], true)
			_touch(6, c[0], false)
		else:
			var nb: Button = tt.get("_next")
			var p: Vector2 = nb.get_global_rect().get_center()
			_touch(6, p, true)
			await _secs(0.05)
			_touch(6, p, false)
		await _secs(0.15)
		_p("   → paso=%d activo=%s" % [tt.step, str(tt.active)])
	_p("fin: activo=%s · pausa=%s · guardado=%s · mando=%s" % [str(tt.active), str(get_tree().paused), str(GameState.settings.get("touch_tutorial_done")), str(TouchControls.shown)])
	await _secs(2.0)
	_p("no se repite: activo=%s" % str(tt.active))
	# repetir desde Configuración y saltarlo
	TouchControls.restart_tutorial()
	await _secs(2.0)
	_p("repetir → activo=%s" % str(tt.active))
	var sp: Vector2 = (tt.get("_skip") as Button).get_global_rect().get_center()
	_touch(6, sp, true)
	await _secs(0.05)
	_touch(6, sp, false)
	await _secs(0.3)
	_p("saltar → activo=%s · pausa=%s · guardado=%s" % [str(tt.active), str(get_tree().paused), str(GameState.settings.get("touch_tutorial_done"))])
	for key in keep.keys():
		GameState.settings[key] = keep[key]
	TouchControls.set_mode(int(keep["touch_mode"]))
	GameState.flush_settings()


## Clips de vídeo para redes (YouTube Shorts / TikTok). Se graban con el
## Movie Maker de Godot:
##   Godot --path . --write-movie clip.avi --fixed-fps 30 --resolution 1920x1080 \
##     pruebas/Runner.tscn -- escenario=clip clip=tejados|detective|enygma|batcueva|movil
## Cada clip «juega» solo con acciones del InputMap y termina con quit.
func _run_clip(which: String) -> void:
	skip_cine = true
	GameState.heal_full()
	match which:
		"tejados":
			GameState.flags.erase("ch7a_cp")
			CampaignManager.start_chapter(7, 0)
			await _wait_scene("res://scenes/chapters/Chapter7_Perimeter.tscn")
			await _wait_free()
			var L: Node = level()
			var p: PlayerController = L.get("player")
			for e in L.get("yard") + L.get("snipers"):
				(e as Thug).knockout(true)
			_clip_cam(L)
			# Batgarra a los tejados, como en la partida
			p.global_position = Vector2(float(L.get("ROOF_X")) - 40.0, 0)
			p.facing = 1
			await _secs(1.0)
			await _grapple_chain(p, [1])
			p.global_position = Vector2(3790.0, -524.0)
			await _secs(0.3)
			await _grapple_chain(p, [1])
			await _secs(0.4)
			# planeo sobre el canal hasta el tercer tejado
			p.global_position = Vector2(4420.0, -824.0)
			p.facing = 1
			await _secs(0.4)
			await _hold_glide(p, "move_right", 3.5, 5350.0)
			await _secs(0.4)
			Input.action_press("crouch_stealth")
			await _hold(["move_right"], 2.2)
			Input.action_release("crouch_stealth")
			await _secs(0.8)
		"detective":
			GameState.flags.erase("ch7a_cp")
			CampaignManager.start_chapter(7, 0)
			await _wait_scene("res://scenes/chapters/Chapter7_Perimeter.tscn")
			await _wait_free()
			var L: Node = level()
			var p: PlayerController = L.get("player")
			for e in L.get("yard"):
				(e as Thug).knockout(true)
			_clip_cam(L)
			p.global_position = Vector2(1100.0, 0)
			p.facing = 1
			await _secs(1.5)
			GameState.set_detective(true)
			await _hold(["move_right"], 3.0)
			var cl: InteractableTypes.Clue = (L.get("clues") as Array)[0]
			p.global_position = cl.global_position + Vector2(-60, 0)
			await _secs(0.6)
			cl.interact(p)
			await _secs(3.0)
			await _hold(["move_right"], 2.0)
			GameState.set_detective(false)
			await _secs(1.0)
		"enygma":
			_load_level("res://scenes/chapters/Chapter5_Rotunda.tscn")
			await _secs(1.0)
			await _wait_free()
			var cam: Camera2D = level().get("camera")
			cam.set("manual", true)
			cam.zoom = Vector2.ONE * 0.9
			cam.global_position = Vector2(1100, -560)
			cam.reset_smoothing()
			for i in 120:   # travelling lento por las pantallas en verde
				cam.global_position.x += 6.0
				await get_tree().process_frame
			_load_level("res://scenes/chapters/Chapter6_Escape.tscn")
			await _secs(1.0)
			await _wait_free()
			var mon: Node2D = level().get("monitors")
			mon.set("mode", "face")
			mon.set("broken", 0.0)
			cam = level().get("camera")
			cam.set("manual", true)
			cam.global_position = mon.global_position + Vector2(0, -230)
			for i in 150:  # acercamiento al rostro de Enygma
				cam.zoom = Vector2.ONE * lerpf(1.0, 1.5, float(i) / 150.0)
				await get_tree().process_frame
		"batcueva":
			if not CampaignManager.is_completed(8):
				CampaignManager.completed.append(8)
			CampaignManager.start_free_roam()
			await _wait_scene("res://scenes/levels/FreeRoam.tscn")
			await _wait_free()
			var L: Node = level()
			_clip_cam(L)
			var pts: Dictionary = L.get("points")
			for k in ["escritorio", "retrato", "galeria", "vista"]:
				var p: PlayerController = L.get("player")
				p.global_position = Vector2((pts[k] as Node2D).global_position.x - 260.0, 0)
				p.facing = 1
				await _secs(0.3)
				await _hold(["move_right"], 1.6)
			# a la Batcueva por el reloj, como en el juego
			L.call("_travel", "cave")
			await _secs(2.5)
			await _wait_free()
			await _hold(["move_right"], 2.5)
			await _hold(["move_left"], 2.5)
		"movil":
			GameState.settings["touch_tutorial_done"] = true
			TouchControls.set_mode(TouchControls.MODE_ON)
			_load_level("res://scenes/chapters/Chapter4_Docks.tscn")
			await _secs(2.0)
			await _wait_free()
			var vs: Vector2 = get_viewport().get_visible_rect().size
			var st := Vector2(vs.x * 0.14, vs.y * 0.78)
			_touch(0, st, true)
			for i in 30:
				_drag(0, st + Vector2(6.0 * i, 0))
				await get_tree().process_frame
			await _secs(1.5)
			_touch(1, _touch_btn("jump"), true)
			await _secs(0.9)
			_touch(1, _touch_btn("jump"), false)
			await _secs(1.0)
			_touch(0, st, false)
			for id in ["attack", "attack", "heavy", "dodge", "detective"]:
				_touch(2, _touch_btn(id), true)
				await _secs(0.15)
				_touch(2, _touch_btn(id), false)
				await _secs(0.45)
			await _secs(1.5)
			_touch(2, _touch_btn("detective"), true)
			_touch(2, _touch_btn("detective"), false)
			await _secs(1.0)
			TouchControls.set_mode(TouchControls.MODE_AUTO)
		"combate":
			GameState.flags.erase("ch7a_cp")
			CampaignManager.start_chapter(7, 0)
			await _wait_scene("res://scenes/chapters/Chapter7_Perimeter.tscn")
			await _wait_free()
			var L: Node = level()
			var p: PlayerController = L.get("player")
			_clip_cam(L)
			var yard: Array = L.get("yard") + L.get("snipers")
			# todos los matones, en el claro entre la cisterna y el contenedor
			p.global_position = Vector2(1560.0, 0)
			p.facing = 1
			var xs := [1800.0, 1930.0, 2080.0, 1360.0 + 800.0, 1700.0, 2120.0, 1880.0]
			for i in yard.size():
				var th: Thug = yard[i]
				th.global_position = Vector2(xs[i], 0)
				th.set("detect", 1.0)
				th.call("_set_st", Thug.St.COMBAT)
			await _secs(0.6)
			await _fight_bot(p, 13.0)
		"duelo":
			CampaignManager.start_chapter(1, 1)
			await _wait_scene("res://scenes/chapters/Chapter1_RasTraining.tscn")
			await _wait_free()
			var L: Node = level()
			var p: PlayerController = L.get("player")
			L.set("stage", 2)
			_clip_cam(L)
			p.global_position = Vector2(float(L.get("DUEL_START")) + 40.0, 0)
			p.facing = 1
			await _secs(0.5)
			await _wait_free()
			await _fight_bot(p, 13.0)
		"pinguino":
			GameState.flags.erase("ch4b_cp")
			CampaignManager.start_chapter(4, 1)
			await _wait_scene("res://scenes/chapters/Chapter4_Cobblepot.tscn")
			await _wait_free()
			var L: Node = level()
			var p: PlayerController = L.get("player")
			_clip_cam(L)
			var boss: CobblepotBoss = L.get("boss")
			p.global_position = boss.global_position + Vector2(-380, 0)
			p.facing = 1
			await _secs(0.4)
			await _fight_bot(p, 13.0)
		"batmovil":
			CampaignManager.start_chapter(3, 2)
			await _wait_scene("res://scenes/chapters/Chapter3_BatmobileTest.tscn")
			await _wait_free()
			var L: Node = level()
			var car: Node2D = L.get("car")
			Input.action_press("move_right")
			var t: float = 0.0
			while t < 13.0 and not L.get("_done"):
				await get_tree().process_frame
				t += get_process_delta_time()
				_auto_cine()
				GameState.heal_full()
				var x: float = car.position.x
				var boost: bool = false
				for r in L.get("ramps"):
					if x > float(r[0]) - 900.0 and x < float(r[1]):
						boost = true
				for o in L.get("obstacles"):
					var ox: float = (o as Node2D).position.x
					if o.has_method("reset") and o.get("broken") == false and ox - x < 900.0 and ox - x > 0.0:
						boost = true
					if o.get("state") != null and o.get("t") != null:
						var stt: int = int(o.get("state"))
						if (stt == 1 or stt == 2) and absf(ox - x) < 900.0 and car.get("armor_cd") <= 0.0:
							await _tap("counter")
				if boost and float(car.get("energy")) > 5.0:
					Input.action_press("run")
				else:
					Input.action_release("run")
			Input.action_release("move_right")
			Input.action_release("run")
		"derribo":
			GameState.flags["ch7a_cp"] = 2
			_load_level("res://scenes/chapters/Chapter7_Perimeter.tscn")
			await _secs(2.0)
			await _wait_free()
			var L: Node = level()
			var pl: PlayerController = L.get("player")
			_clip_cam(L)
			var sn: Array = L.get("snipers")
			var garg: Gargoyle = null
			for g in get_tree().get_nodes_in_group("perches"):
				if g is Gargoyle and absf((g as Node2D).global_position.x - 4300.0) < 1.0:
					garg = g
			pl.perch_node = garg
			pl.global_position = garg.land_position()
			pl.call("_set_state", PlayerController.S.PERCH)
			await _secs(2.2)
			GameState.set_detective(true)
			await _secs(1.6)
			GameState.set_detective(false)
			await _secs(0.4)
			pl.call("_start_takedown", sn[0], true)
			await _secs(2.4)
			Input.action_press("crouch_stealth")
			await _hold(["move_right"], 2.6)
			Input.action_release("crouch_stealth")
			await _secs(1.5)
	_p("clip %s terminado" % which)


## Bot de combate para los clips: contraataca cuando un enemigo avisa,
## golpea al más cercano (contundente si está aturdido) y se mantiene con vida.
func _fight_bot(p: PlayerController, secs: float) -> void:
	var t: float = 0.0
	var n: int = 0
	while t < secs:
		GameState.heal_full()
		var best: Node2D = null
		var bd: float = INF
		var warn: bool = false
		for e in get_tree().get_nodes_in_group("enemies"):
			var en := e as Node2D
			if en == null or not en.visible or not en.has_method("is_hittable") or not en.call("is_hittable"):
				continue
			var d: float = absf(en.global_position.x - p.global_position.x) + absf(en.global_position.y - p.global_position.y) * 0.5
			if en.has_method("is_telegraphing") and en.call("is_telegraphing") and d < 420.0:
				warn = true
			if d < bd:
				bd = d
				best = en
		if best == null:
			await _secs(0.2)
			t += 0.2
			continue
		var dir: String = "move_right" if best.global_position.x > p.global_position.x else "move_left"
		if args.has("dbg"):
			_p("bot t=%.1f p=%s best=%s d=%.0f warn=%s st=%d" % [t, str(Vector2i(p.global_position)), str(Vector2i(best.global_position)), bd, str(warn), int(p.get("state"))])
		if warn:
			await _tap("counter")
			await _secs(0.25)
			t += 0.3
		elif bd > 170.0:
			Input.action_press(dir)
			await _secs(0.12)
			Input.action_release(dir)
			t += 0.13
		else:
			n += 1
			var stunned: bool = best.get("st") == Thug.St.STUNNED
			if n % 7 == 0 and p.call("can", "grapple") and bd > 120.0:
				await _tap("grapple")
			elif n % 9 == 0:
				await _tap("dodge")
			else:
				await _tap("attack_heavy" if (stunned or n % 4 == 0) else "attack_light")
			await _secs(0.2)
			t += 0.25


## Cámara más cerrada para vídeo vertical (Batman se ve grande al recortar).
func _clip_cam(L: Node) -> void:
	var cam: Camera2D = L.get("camera")
	if cam != null:
		cam.zoom = Vector2.ONE * float(args.get("zoom", "1.55"))


func _hold(actions: Array, t: float) -> void:
	for a in actions:
		Input.action_press(String(a))
	await _secs(t)
	for a in actions:
		Input.action_release(String(a))


func _secs(t: float) -> void:
	var e: float = 0.0
	while e < t:
		await get_tree().process_frame
		e += get_process_delta_time()
		_auto_cine()


## Salta cinemáticas y elige la primera opción.
var skip_cine: bool = true


## Con pace > 0 las líneas avanzan cada 'pace' segundos (para capturas).
var pace: float = 0.0
var _pace_t: float = 0.0


func _auto_cine() -> void:
	if not CinematicManager.active:
		return
	if pace > 0.0 and not skip_cine:
		_pace_t += get_process_delta_time()
		if _pace_t < pace:
			return
		_pace_t = 0.0
	if CinematicManager.get("_choosing"):
		CinematicManager.set("_advance", true)
	elif skip_cine and not CinematicManager.skipping:
		CinematicManager.call("_skip")
	else:
		CinematicManager.set("_advance", true)


func shot(name_: String) -> void:
	if shots_dir == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	_shot_n += 1
	img.save_png("%s/%02d_%s.png" % [shots_dir, _shot_n, name_])
	_p("captura " + name_)


func level() -> Node:
	var cs: Node = get_tree().current_scene
	if cs is RenderHost:
		return (cs as RenderHost).level
	return cs


## Carga un nivel como lo hace el juego: dentro del RenderHost.
func _load_level(path: String) -> void:
	RenderHost.pending_path = path
	get_tree().change_scene_to_file(RenderHost.SCENE)


func _wait_free(max_t: float = 20.0) -> void:
	var e: float = 0.0
	while (CinematicManager.active or level().get("busy")) and e < max_t:
		await get_tree().process_frame
		e += get_process_delta_time()
		_auto_cine()


func _wait_scene(path: String, max_t: float = 30.0) -> bool:
	var e: float = 0.0
	while e < max_t:
		await get_tree().process_frame
		e += get_process_delta_time()
		_auto_cine()
		if level() != null and level().scene_file_path == path:
			await _secs(0.5)
			return true
	_p("ERROR: no se llegó a " + path)
	return false


# ------------------------------------------------------------------ QA (revisión)

## Reproduce sin saltar las cinemáticas corregidas y saca capturas.
func _run_qa() -> void:
	skip_cine = false
	pace = 0.9
	# 2A · Gotham Gazette con scroll
	CampaignManager.start_chapter(2, 0)
	await _wait_scene("res://scenes/chapters/Chapter2_WayneManor.tscn")
	skip_cine = true
	await _wait_free()
	skip_cine = false
	var L: Node = level()
	L.call("_on_point", "periodico")
	await _secs(3.2)
	await shot("2a_gazette")
	var hud = L.get("hud")
	hud.call("_close_modal")
	hud.emit_signal("document_closed")
	await _wait_free(30.0)
	_p("gazette cerrada · busy=%s" % str(L.get("busy")))
	# Alfred caminando detrás de Bruce (seguimiento)
	var alfred: StoryActor = L.get("alfred")
	var pl: PlayerController = L.get("player")
	alfred.follow_target = pl
	Input.action_press("move_right")
	await _secs(0.6)
	_p("Alfred siguiendo: vel=%.0f pose=%s amp=%.2f" % [alfred.get("_measured_v"), alfred.pose_name, alfred.get("_amp")])
	await shot("2a_alfred_camina")
	Input.action_release("move_right")
	# 2B · extorsión e interrogatorio
	CampaignManager.start_chapter(2, 1)
	await _wait_scene("res://scenes/chapters/Chapter2_FirstPatrol.tscn")
	skip_cine = true
	await _wait_free()
	skip_cine = false
	L = level()
	pl = L.get("player")
	await shot("2b_disfraz")
	L.call("_on_lookouts_done")
	await _secs(0.5)
	await shot("2b_informante_agazapado")
	pl.global_position = Vector2(3700, 0)
	L.call("_play_interrogation")
	await _secs(2.5)
	await shot("2b_agarre")
	var e: float = 0.0
	for i in 7:
		await _secs(1.8)
		await shot("2b_interrogatorio_%d" % i)
	await _wait_free(40.0)
	pl.global_position = Vector2(4500, 0)
	L.set("stage", 2)
	L.call("_play_ambush")
	await _secs(2.2)
	await shot("2b_extorsion")
	await _wait_free(40.0)
	# 2C · murciélagos
	CampaignManager.start_chapter(2, 2)
	await _wait_scene("res://scenes/chapters/Chapter2_BatcaveWounded.tscn")
	skip_cine = true
	await _wait_free()
	skip_cine = false
	L = level()
	(L.get("player") as Node2D).global_position = Vector2(7800.0, 0)
	L.set("stage", 3)
	L.call("_play_closing")
	e = 0.0
	var found: bool = false
	while e < 90.0 and not found:
		await get_tree().process_frame
		e += get_process_delta_time()
		_auto_cine()
		for c in (L.get("world") as Node).get_children():
			if c.has_method("_bat"):
				found = true
	_p("bandada de murciélagos: %s" % str(found))
	# la prueba entra en el cierre sin pasar por la persecución: fija la cámara
	var cam: Camera2D = L.get("camera")
	cam.set("manual", true)
	cam.global_position = Vector2(7880.0, -560.0)
	cam.zoom = Vector2(0.9, 0.9)
	await _secs(0.6)
	await shot("2c_murcielagos")
	await _secs(1.0)
	await shot("2c_murcielagos_2")
	# 3B · montaje del traje
	CampaignManager.start_chapter(3, 1)
	await _wait_scene("res://scenes/chapters/Chapter3_AppliedSciences.tscn")
	skip_cine = true
	await _wait_free()
	skip_cine = false
	L = level()
	await shot("3b_arnes")
	L.call("_play_suit")
	var vault = L.get("vault")
	var b_prev: int = -1
	e = 0.0
	while e < 90.0 and (CinematicManager.active or L.get("busy")):
		await get_tree().process_frame
		e += get_process_delta_time()
		_auto_cine()
		var rig = vault.get("_rig")
		var b: int = int(rig.get("build")) if rig != null else -1
		if b != b_prev:
			b_prev = b
			_p("montaje del traje · fase %d" % b)
			await _secs(0.4)
			await shot("3b_montaje_%d" % b)
		if vault.get("_welding") and shots_dir != "" and int(e * 10) % 25 == 0:
			await shot("3b_soldadura")
	_p("traje montado: perfil=%s" % (L.get("player") as PlayerController).profile)
	await shot("3b_batman")
	pace = 0.0


# ------------------------------------------------------------------ 3A

func _run_3a() -> void:
	skip_cine = args.get("ver", "") == ""
	CampaignManager.start_chapter(3, 0)
	await _wait_scene("res://scenes/chapters/Chapter3_WayneTower.tscn")
	await _wait_free()
	await shot("3a_vestibulo")
	var L: Node = level()
	L.call("_play_reception")
	await _secs(0.2)
	await _wait_free()
	L.call("_play_elevator")
	await _secs(0.2)
	await _wait_free()
	await shot("3a_planta52")
	# escucha: acercarse agachado a la primera conversación
	var p: PlayerController = L.get("player")
	var talks: Array = L.get("talks")
	p.global_position = Vector2((talks[0] as Node2D).global_position.x - 200.0, -4)
	Input.action_press("crouch_stealth")
	for k in 13:
		await _secs(1.0)
		_p("  escucha t=%d prog=%.2f agachado=%s busy=%s activo=%s estado=%d" % [k, float(talks[0].get("progress")), str(p.crouching), str(L.get("busy")), str(talks[0].get("active")), p.state])
	Input.action_release("crouch_stealth")
	_p("escucha 1 terminada: %s · intel=%s" % [str((talks[0] as Node).get("finished")), str(L.get("intel"))])
	await shot("3a_escucha")
	for i in [1, 2]:
		(talks[i] as Node).set("progress", 0.999)
		p.global_position = Vector2((talks[i] as Node2D).global_position.x - 150.0, -4)
		Input.action_press("crouch_stealth")
		await _secs(0.6)
		Input.action_release("crouch_stealth")
	_p("intel total: %d" % (L.get("intel") as Dictionary).size())
	L.call("_play_meeting")
	await _secs(0.2)
	await _wait_free()
	L.call("_open_ledger")
	await _secs(1.0)
	var led: GhostLedger = L.get("_ledger")
	await shot("3a_contabilidad")
	# ronda 1: provocar un error (Fundación) y luego resolver
	_set_alloc(led, {"Fundación Wayne · Filantropía": 6.0})
	led.call("_execute")
	_p("ronda 1 tras error: alertas=%d mensaje=%s" % [led.strikes, led.message])
	await _secs(0.3)
	await shot("3a_alerta")
	_set_alloc(led, {"Defensa Aplicada · contrato cancelado": 3.0, "Patentes caducadas": 2.0, "Logística portuaria": 1.0})
	led.call("_execute")
	await _secs(7.0)
	_p("ronda actual: %d estado=%s" % [led.round_i, led.state])
	# ronda 2: Defensa/Patentes/Logística vigiladas (mitad): 1.5 + 1.5 + 1.0 + 0.5
	_set_alloc(led, {"Mantenimiento de la Torre Wayne": 1.5, "Becas · Universidad de Gotham": 1.5, "Defensa Aplicada · contrato cancelado": 1.0, "Patentes caducadas": 0.5})
	led.call("_execute")
	_p("ronda 2: estado=%s alertas=%d %s" % [led.state, led.strikes, led.message])
	await _secs(7.0)
	await shot("3a_ronda3")
	_set_alloc(led, {"Mantenimiento de la Torre Wayne": 1.5, "Defensa Aplicada · contrato cancelado": 3.0, "Patentes caducadas": 2.0,
		"Becas · Universidad de Gotham": 1.5, "Seguros marítimos · filial en las Islas Caimán": 4.0})
	led.call("_execute")
	_p("ronda 3: estado=%s alertas=%d" % [led.state, led.strikes])
	await _secs(7.0)
	await _secs(0.5)
	await _wait_free()
	L.call("_play_descent")
	var ok: bool = await _wait_scene("res://scenes/chapters/Chapter3_AppliedSciences.tscn")
	_p("3A -> 3B: " + str(ok) + " · parte guardada=" + str(CampaignManager.current_part))


func _set_alloc(led: GhostLedger, m: Dictionary) -> void:
	var accs: Array = led.rounds[led.round_i]["accounts"]
	for i in accs.size():
		led.alloc[i] = float(m.get(String(accs[i]["name"]), 0.0))


# ------------------------------------------------------------------ 3B

func _run_3b() -> void:
	skip_cine = args.get("ver", "") == ""
	CampaignManager.start_chapter(3, 1)
	await _wait_scene("res://scenes/chapters/Chapter3_AppliedSciences.tscn")
	await _wait_free()
	await shot("3b_inicio")
	var L: Node = level()
	L.call("_play_suit")
	await _secs(0.3)
	await _wait_free()
	var p: PlayerController = L.get("player")
	_p("perfil tras el traje: %s · rig=%s · blindaje=%.2f" % [p.profile, p.rig.get_class(), p.armor_mul])
	await _secs(1.0)
	await shot("3b_batman")
	# tramo 1: subir a la plataforma con la batgarra
	p.global_position = Vector2(1300, -4)
	p.facing = 1
	await _secs(0.4)
	Input.action_press("grapple")
	await _secs(0.1)
	Input.action_release("grapple")
	await _secs(1.4)
	_p("tras batgarra y=%.0f (plataforma a -560)" % p.global_position.y)
	await shot("3b_batgarra")
	L.call("_on_panel")
	await _secs(0.5)
	# tramo 2: batarangs contra los drones
	p.global_position = Vector2(2600, -4)
	p.facing = 1
	await _secs(1.0)
	for i in 6:
		Input.action_press("gadget_use")
		await _secs(0.1)
		Input.action_release("gadget_use")
		await _secs(0.9)
		p.global_position.x += 120.0
	var down: int = 0
	for d in L.get("drones"):
		if d.get("down"):
			down += 1
	_p("drones derribados con batarang: %d/3 · salud=%d" % [down, GameState.health])
	await shot("3b_drones")
	for d in L.get("drones"):
		if not d.get("down"):
			d.call("hit_by_disc", d.global_position, d.global_position)
	await _secs(3.0)
	# tramo 3: humo frente a los maniquíes armados
	p.global_position = Vector2(3900, -4)
	GameState.gadget_index = 1
	await _secs(0.5)
	Input.action_press("gadget_use")
	await _secs(0.1)
	Input.action_release("gadget_use")
	await _secs(2.0)
	await shot("3b_humo")
	for e in L.get("turret_droids"):
		(e as Thug).knockout(false)
	await _secs(1.0)
	# tramo 4: visión detective y muro
	p.global_position = Vector2(5600, -4)
	GameState.set_detective(true)
	await _secs(0.8)
	await shot("3b_detective")
	var ch: Node = L.get("_charge")
	_p("carga disponible con detective: " + str(ch.call("can_interact", p)))
	ch.call("interact", p)
	GameState.set_detective(false)
	await _secs(2.6)
	# tramo 5: combate real unos segundos y luego KO
	p.global_position = Vector2(6000, -4)
	for i in 10:
		Input.action_press("attack_light")
		await _secs(0.08)
		Input.action_release("attack_light")
		await _secs(0.25)
	await shot("3b_combate")
	for e in L.get("wave1"):
		(e as Thug).knockout(false)
	await _secs(2.5)
	_p("oleada 2: %d maniquíes" % (L.get("wave2") as Array).size())
	for e in L.get("wave2"):
		(e as Thug).knockout(false)
	var ok: bool = await _wait_scene("res://scenes/chapters/Chapter3_BatmobileTest.tscn", 40.0)
	_p("3B -> 3C: " + str(ok))


# ------------------------------------------------------------------ 3C

func _run_3c() -> void:
	skip_cine = args.get("ver", "") == ""
	CampaignManager.start_chapter(3, 2)
	await _wait_scene("res://scenes/chapters/Chapter3_BatmobileTest.tscn")
	await _wait_free()
	var L: Node = level()
	var car: Node2D = L.get("car")
	await shot("3c_salida")
	Input.action_press("move_right")
	var t: float = 0.0
	var fails: int = 0
	var was_failing: bool = false
	var next_shot: float = 3.0
	var last_x: float = 0.0
	while t < 240.0 and not L.get("_done"):
		await get_tree().process_frame
		var dt: float = get_process_delta_time()
		t += dt
		_auto_cine()
		var x: float = car.position.x
		# piloto automático: propulsor antes de rampas, vagones y escombros
		var boost: bool = false
		for r in L.get("ramps"):
			if x > float(r[0]) - 900.0 and x < float(r[1]):
				boost = true
			# inclinación del chasis a mitad de la rampa y en el aire
			if absf(x - (float(r[0]) + float(r[1])) * 0.5) < 25.0:
				_p("rampa x=%.0f · inclinación %.1f°" % [x, rad_to_deg(car.rotation)])
				await shot("3c_rampa")
			if absf(x - float(r[1]) - 300.0) < 25.0:
				_p("en el aire x=%.0f · inclinación %.1f° · vy=%.0f" % [x, rad_to_deg(car.rotation), float(car.get("vy"))])
		for o in L.get("obstacles"):
			var ox: float = (o as Node2D).position.x
			var cls: String = (o.get_script() as Script).resource_path + str(o)
			if o.has_method("reset") and o.get("broken") == false and ox - x < 900.0 and ox - x > 0.0:
				boost = true
			if o.get("state") != null and o.get("t") != null:
				var stt: int = int(o.get("state"))
				if (stt == 1 or stt == 2) and absf(ox - x) < 900.0 and car.get("armor_cd") <= 0.0:
					Input.action_press("counter")
		if boost and float(car.get("energy")) > 5.0:
			Input.action_press("run")
		else:
			Input.action_release("run")
		await get_tree().process_frame
		t += get_process_delta_time()
		Input.action_release("counter")
		var f: bool = L.get("_failing")
		if f and not was_failing:
			fails += 1
			_p("fallo en x=%.0f · salud=%d" % [x, GameState.health])
		was_failing = f
		if t > next_shot:
			next_shot += 9.0
			await shot("3c_conduccion")
		if t - last_x > 4.0:
			last_x = t
			_p("t=%.1f x=%.0f y=%.0f v=%.0f suelo=%s salud=%d energia=%.0f ts=%.2f fps=%d" % [t, x, car.position.y, float(car.get("vx")), str(car.get("on_ground")), GameState.health, float(car.get("energy")), Engine.time_scale, Engine.get_frames_per_second()])
	Input.action_release("move_right")
	Input.action_release("run")
	_p("3C terminado=%s · fallos=%d · x=%.0f · t=%.0f s" % [str(L.get("_done")), fails, car.position.x, t])
	skip_cine = false
	await _secs(3.0)
	await shot("3c_muelles")
	skip_cine = true
	var ok4: bool = await _wait_scene("res://scenes/chapters/Chapter4_Docks.tscn", 40.0)
	_p("capítulo completado: %s · enlaza con el Capítulo 4: %s" % [str(CampaignManager.is_completed(3)), str(ok4)])


# ------------------------------------------------------------------ Capítulo 4

## Pulsa el primer botón visible cuyo texto contenga 'needle'.
func _press(root: Node, needle: String) -> bool:
	for n in root.find_children("*", "Button", true, false):
		var b: Button = n
		if b.is_visible_in_tree() and needle in b.text:
			b.pressed.emit()
			return true
	return false


func _run_4a() -> void:
	skip_cine = args.get("ver", "") == ""
	CampaignManager.start_chapter(4, 0)
	await _wait_scene("res://scenes/chapters/Chapter4_Docks.tscn")
	await _wait_free()
	var L: Node = level()
	var p: PlayerController = L.get("player")
	await shot("4a_azotea")
	_p("4A etapa=%d · objetivo=%s" % [int(L.get("stage")), MissionManager.current_title])
	# la IA patrulla unos segundos con Batman en la azotea
	await _secs(4.0)
	var yard: Array = L.get("yard")
	for k in 3:
		var states: Array = []
		for e in yard:
			states.append("%d@%.0f" % [int((e as Thug).st), (e as Thug).global_position.x])
		_p("patio t=%d: %s · salud=%d" % [k, str(states), GameState.health])
		await _secs(3.0)
	# Batman baja al patio y se deja ver: prueba de la alarma y de la muerte
	p.global_position = Vector2(1180, 0)
	await _secs(5.0)
	_p("expuesto: alarma=%s salud=%d" % [str(L.get("_alarm")), GameState.health])
	await shot("4a_patio")
	p.global_position = Vector2(260, -430)
	await _secs(1.0)
	var fear0: float = GameState.fear_level
	for e in yard:
		(e as Thug).knockout(true)
		await _secs(0.35)
	await _secs(1.0)
	_p("patio despejado: etapa=%d miedo %.0f -> %.0f" % [int(L.get("stage")), fear0, GameState.fear_level])
	for c in L.get("clues"):
		var cl: InteractableTypes.Clue = c
		p.global_position = cl.global_position + Vector2(-60, 0)
		await _secs(0.3)
		cl.interact(p)
		await _secs(0.4)
	await shot("4a_pruebas")
	await _secs(2.8)
	await shot("4a_deduccion")
	var hud: Node = L.get("hud")
	_p("deducción incorrecta pulsada: %s" % str(_press(hud, "cuartel del ejército")))
	await _secs(3.2)
	_p("deducción correcta pulsada: %s" % str(_press(hud, "depósito de pruebas")))
	await _secs(0.3)
	await _wait_free()
	_p("tras la deducción: etapa=%d verja abierta=%s int=%d" % [int(L.get("stage")), str((L.get("gate") as SolidBlock).is_open), GameState.intelligence])
	p.global_position = Vector2(5640, 0)
	await _secs(1.5)
	var cg: Array = L.get("cranes_group")
	_p("grúas activas: %s" % str((cg[0] as Thug).is_physics_processing()))
	await shot("4a_gruas")
	for e in cg:
		(e as Thug).knockout(true)
		await _secs(0.3)
	await _secs(1.0)
	_p("grúas despejadas: etapa=%d" % int(L.get("stage")))
	var dp: StoryPoint = L.get("door_point")
	p.global_position = dp.global_position + Vector2(-40, 0)
	await _secs(0.3)
	dp.interact(p)
	var ok: bool = await _wait_scene("res://scenes/chapters/Chapter4_Cobblepot.tscn")
	_p("4A -> 4B: %s · parte=%d" % [str(ok), CampaignManager.current_part])


func _run_4b() -> void:
	skip_cine = args.get("ver", "") == ""
	CampaignManager.start_chapter(4, 1)
	await _wait_scene("res://scenes/chapters/Chapter4_Cobblepot.tscn")
	await _wait_free()
	var L: Node = level()
	var p: PlayerController = L.get("player")
	var boss: CobblepotBoss = L.get("boss")
	_p("checkpoint al empezar: %s" % str(GameState.flags.get("ch4b_cp")))
	await shot("4b_combate")
	# ---- FASE 1: unos segundos de IA libre (escudo, disparo disperso, estocada)
	for k in 8:
		await _secs(1.0)
		GameState.health = maxi(GameState.health, 60)
		if k == 3:
			await shot("4b_fase1")
	_p("fase1 IA: vida=%d escudo=%.1f ap=%d" % [boss.boss_hp, boss.shielding, boss.attack_phase])
	# escudo frontal: bloquea golpes y Batarangs
	p.global_position = boss.global_position + Vector2(-260, 0)
	p.facing = 1
	boss.attack_phase = 0
	boss._set_st(Thug.St.COMBAT)
	boss.facing = -1
	boss.shielding = 3.0
	var r1: String = boss.take_hit(1, "heavy", 1)
	var r2: String = boss.take_hit(1, "stun", 1)
	_p("escudo frontal: golpe=%s batarang=%s (esperado blocked/blocked)" % [r1, r2])
	# tirón de la Batgarra
	var hp0: int = boss.boss_hp
	_p("tirón posible=%s" % str(boss.can_be_grapple_pulled(p)))
	p.call("_try_grapple")
	_p("tras el tirón: aturdido=%s escudo=%.1f" % [str(boss.st == Thug.St.STUNNED), boss.shielding])
	boss.take_hit(1, "light", 1)
	boss.take_hit(1, "heavy", 1)
	_p("combo en la guardia abierta: %d -> %d" % [hp0, boss.boss_hp])
	await _secs(2.6)
	# ataque en picado desde las vigas
	hp0 = boss.boss_hp
	boss.begin_takedown(p)
	boss.knockout(true)
	_p("picado: %d -> %d · aturdido=%s" % [hp0, boss.boss_hp, str(boss.st == Thug.St.STUNNED)])
	while boss.phase == 1:
		boss.take_hit(1, "heavy", 1)
		await _secs(0.1)
	_p("FASE 2 con vida %d (%.0f %%) · checkpoint=%s" % [boss.boss_hp, 100.0 * boss.boss_hp / CobblepotBoss.MAX_BOSS_HP, str(GameState.flags.get("ch4b_cp"))])
	# ---- FASE 2: retirada a la pasarela, foco y dos escoltas
	await _secs(2.5)
	var esc: Array = L.get("escorts")
	_p("en la pasarela=%s y=%.0f · alcanzable desde el muelle=%s · foco=%s · escoltas=%d" % [str(boss.mode == "perch"), boss.global_position.y, str(boss.is_hittable()), str((L.get("searchlight") as Node).get("on")), esc.size()])
	p.global_position = Vector2(1500, 0)
	await _secs(2.0)
	await shot("4b_fase2_foco")
	# generador: Cobblepot sobre el charco
	boss.global_position.x = 2380.0
	var gen: Node2D = L.get("generator")
	hp0 = boss.boss_hp
	var a: Vector2 = gen.call("aim_point") + Vector2(-200, 0)
	gen.call("hit_by_disc", a, a + Vector2(400, 0))
	await _secs(1.0)
	_p("generador: %d -> %d · en el muelle=%s · aturdido=%s" % [hp0, boss.boss_hp, str(boss.mode == "ground"), str(boss.st == Thug.St.STUNNED)])
	await shot("4b_fase2_derribado")
	boss.take_hit(1, "heavy", 1)
	boss.take_hit(1, "heavy", 1)
	var wt: float = 0.0
	while boss.mode != "perch" and wt < 9.0:
		await _secs(0.25)
		wt += 0.25
	_p("vuelve a subir: %s (a los %.1f s)" % [str(boss.mode == "perch"), wt])
	# carga de la grúa: Cobblepot debajo y un escolta en el muelle
	await _secs(0.5)
	boss.global_position.x = 2560.0
	for e in esc:
		if is_instance_valid(e) and not (e as Thug).is_down():
			(e as Node2D).global_position.x = 2560.0
			break
	var ld: Node2D = L.get("crane_load")
	hp0 = boss.boss_hp
	var b: Vector2 = ld.global_position + Vector2(-300, -60)
	ld.call("hit_by_disc", b, b + Vector2(600, 0))
	await _secs(1.2)
	var downs: int = 0
	for e in esc:
		if is_instance_valid(e) and (e as Thug).is_down():
			downs += 1
	_p("carga de la grúa: %d -> %d · en el muelle=%s · escoltas aplastados=%d" % [hp0, boss.boss_hp, str(boss.mode == "ground"), downs])
	await shot("4b_carga")
	while boss.phase == 2:
		boss.take_hit(1, "heavy", 1)
		await _secs(0.1)
	_p("FASE 3 con vida %d (%.0f %%) · modo=%s" % [boss.boss_hp, 100.0 * boss.boss_hp / CobblepotBoss.MAX_BOSS_HP, boss.mode])
	for e in esc:
		if is_instance_valid(e) and not (e as Thug).is_down():
			(e as Thug).knockout(false)
	# ---- FASE 3: cuchilla (rojo) y lanzallamas (azul)
	await _secs(1.0)
	p.global_position = boss.global_position + Vector2(-150, 0)
	p.invuln = 0.0
	GameState.health = 100
	boss._set_st(Thug.St.COMBAT)
	boss.attack_phase = 21
	boss.attack_timer = 0.0
	boss.set("_stabs_left", 1)
	await _secs(0.25)
	await shot("4b_fase3_rojo")
	await _secs(0.6)
	_p("cuchilla sin esquivar: salud %d (esperado < 100) · contraatacable=%s" % [GameState.health, str(boss.is_telegraphing())])
	await _secs(1.5)
	GameState.health = 100
	p.invuln = 0.0
	p.global_position = boss.global_position + Vector2(-150, 0)
	boss._set_st(Thug.St.COMBAT)
	boss.attack_phase = 31
	boss.attack_timer = 0.0
	await _secs(0.3)
	await shot("4b_fase3_azul")
	_p("lanzallamas: contraatacable=%s" % str(boss.is_telegraphing()))
	p.counter_cd = 0.0
	p.call("_start_counter")
	await _secs(0.3)
	_p("contraataque al lanzallamas: aturdido=%s salud=%d" % [str(boss.st == Thug.St.STUNNED), GameState.health])
	while boss.boss_hp > 0:
		boss._set_st(Thug.St.STUNNED)
		boss.take_hit(1, "heavy", 1)
		await _secs(0.05)
	_p("jefe derrotado · etapa=%d · checkpoint borrado=%s" % [int(L.get("stage")), str(not GameState.flags.has("ch4b_cp"))])
	await get_tree().create_timer(1.0, true, false, true).timeout
	_p("velocidad tras la derrota de Cobblepot: %.2f (esperado 1.00)" % Engine.time_scale)
	pace = 0.9
	skip_cine = false
	await _secs(9.0)
	await shot("4b_remate")
	await _secs(12.0)
	await shot("4b_liberacion")
	await _secs(14.0)
	_p("Batman al final: pos=%s visible=%s pose=%s" % [str(p.global_position.round()), str(p.visible), p.cine_pose])
	await shot("4b_gordon_mira_arriba")
	skip_cine = true
	var ok: bool = await _wait_scene("res://scenes/chapters/Chapter4_GordonRooftop.tscn", 90.0)
	_p("4B -> 4C: %s" % str(ok))


## Bajar de la pasarela de la grúa al suelo del muelle (zona del generador).
func _run_bajar4a() -> void:
	skip_cine = true
	CampaignManager.start_chapter(4, 0)
	await _wait_scene("res://scenes/chapters/Chapter4_Docks.tscn")
	await _wait_free()
	var p: PlayerController = level().get("player")
	for e in get_tree().get_nodes_in_group("enemies"):
		(e as Node2D).process_mode = Node.PROCESS_MODE_DISABLED
	(level().get("hud") as Node).call("show_analysis", "Radio policial del puerto", "Una radio del GCPD sintonizada en la frecuencia del puerto. Última transmisión de la central: «Ignoren el aviso del teniente Gordon sobre el Muelle 14. Ninguna unidad al puerto». La policía no vigila a Cobblepot: le avisa.")
	await _secs(1.0)
	await shot("analisis_radio")
	for intento in ["andar", "abajo"]:
		p.global_position = Vector2(6380, -370)
		p.velocity = Vector2.ZERO
		await _secs(0.6)
		_p("%s · en la pasarela: pos=%s suelo=%s" % [intento, str(p.global_position.round()), str(p.is_on_floor())])
		await shot("bajar_" + intento + "_antes")
		if intento == "andar":
			Input.action_press("move_right")
			await _secs(1.2)
			Input.action_release("move_right")
		else:
			Input.action_press("move_down")
			await _secs(0.15)
			Input.action_release("move_down")
		await _secs(1.0)
		_p("%s · después: pos=%s estado=%d" % [intento, str(p.global_position.round()), p.state])
		await shot("bajar_" + intento + "_despues")


func menu_btn(ts: Node, i: int) -> Button:
	return (ts.get("menu") as Node).get_child(i)


## IA real del jefe en cada fase, con Batman quieto: cuenta escudos, disparos,
## estocadas, cuchilladas y llamaradas, y el daño recibido.
func _run_ia4b() -> void:
	skip_cine = true
	CampaignManager.start_chapter(4, 1)
	await _wait_scene("res://scenes/chapters/Chapter4_Cobblepot.tscn")
	await _wait_free()
	var L: Node = level()
	var p: PlayerController = L.get("player")
	var boss: CobblepotBoss = L.get("boss")
	for ph in [1, 2, 3]:
		if ph > 1:
			while boss.phase < ph:
				if boss.mode == "perch":
					boss.shock()      # derribado con el generador, como haría el jugador
					await _secs(0.8)
				boss._set_st(Thug.St.STUNNED)
				boss.take_hit(1, "heavy", 1)
				await _secs(0.05)
			await _secs(2.5)
		var seen := {}
		var dmg: int = 0
		var last_ap: int = -1
		var t: float = 0.0
		p.global_position = Vector2(boss.global_position.x - 380.0, 0) if ph != 2 else Vector2(1700, 0)
		while t < 14.0:
			GameState.health = 100
			await _secs(0.05)
			t += 0.05
			if not is_instance_valid(boss):
				_p("jefe liberado · escena=%s · etapa=%s · muertes=%s" % [get_tree().current_scene.scene_file_path if get_tree().current_scene else "?", str(L.get("stage")) if is_instance_valid(L) else "?", str(GameState.stats.get("deaths"))])
				return
			dmg += 100 - GameState.health
			if boss.attack_phase != last_ap:
				last_ap = boss.attack_phase
				seen[last_ap] = int(seen.get(last_ap, 0)) + 1
			if boss.shielding > 0.0:
				seen["escudo"] = 1
			if ph == 2 and boss.lit_target:
				seen["iluminado"] = 1
			if t > 7.0 and t < 7.1:
				await shot("ia4b_fase%d" % ph)
		_p("fase %d · modo=%s · ataques vistos=%s · daño a Batman=%d" % [ph, boss.mode, str(seen), dmg])


## Punto de control del jefe: morir en la fase 2 reanuda en la pasarela con la
## misma vida; y al «continuar» la partida se retoma también desde ahí.
func _run_cp4() -> void:
	skip_cine = true
	CampaignManager.start_chapter(4, 1)
	await _wait_scene("res://scenes/chapters/Chapter4_Cobblepot.tscn")
	await _wait_free()
	var L: Node = level()
	var p: PlayerController = L.get("player")
	var boss: CobblepotBoss = L.get("boss")
	while boss.phase < 2:
		boss._set_st(Thug.St.STUNNED)
		boss.take_hit(1, "heavy", 1)
		await _secs(0.05)
	var hp_cp: int = boss.boss_hp
	await _secs(2.0)
	_p("fase alcanzada=%d · vida del jefe en el punto de control=%d · guardado=%s" % [boss.phase, hp_cp, str(GameState.flags.get("ch4b_cp"))])
	GameState.health = 0
	p.call("_die")
	await _secs(6.0)
	var esc: int = 0
	for e in L.get("escorts"):
		if is_instance_valid(e):
			esc += 1
	_p("tras morir: fase=%d vida=%d (esperado %d) · pasarela=%s · escoltas=%d · Batman vivo=%s" % [boss.phase, boss.boss_hp, hp_cp, str(boss.mode == "perch"), esc, str(p.state != PlayerController.S.DEAD)])
	var ok1: bool = boss.phase == 2 and boss.boss_hp == hp_cp and boss.mode == "perch" and esc <= 2 and p.state != PlayerController.S.DEAD
	await shot("cp4_reintento")
	# continuar la partida: el nivel se recarga y retoma la fase 2
	CampaignManager.continue_campaign()
	await _wait_scene("res://scenes/chapters/Chapter4_Cobblepot.tscn")
	await _wait_free()
	await _secs(2.5)
	var L2: Node = level()
	var b2: CobblepotBoss = L2.get("boss")
	_p("continuar: fase=%d vida=%d pasarela=%s etapa=%d" % [b2.phase, b2.boss_hp, str(b2.mode == "perch"), int(L2.get("stage"))])
	var ok2: bool = b2.phase == 2 and b2.boss_hp == hp_cp and int(L2.get("stage")) == 1
	_p("CP4 %s" % ("OK" if ok1 and ok2 else "FALLO"))


func _run_4c() -> void:
	skip_cine = args.get("ver", "") == ""
	CampaignManager.start_chapter(4, 2)
	await _wait_scene("res://scenes/chapters/Chapter4_GordonRooftop.tscn")
	await _wait_free()
	var L: Node = level()
	var p: PlayerController = L.get("player")
	var heli: Node2D = L.get("heli")
	await shot("4c_tejados")
	# Batman se queda bajo el foco: debe volver al último tejado
	var cone: PackedVector2Array = heli.call("cone_global")
	var spotted0: int = int(L.get("_spotted_n"))
	for k in 30:
		cone = heli.call("cone_global")
		p.global_position = (cone[1] + cone[2]) * 0.5 + Vector2(0, -40)
		p.velocity = Vector2.ZERO
		await _secs(0.1)
		if int(L.get("_spotted_n")) > spotted0:
			break
	_p("foco: detectado=%s · vuelta a %s · pos=%s" % [str(int(L.get("_spotted_n")) > spotted0), str(L.get("_checkpoint")), str(p.global_position)])
	await _wait_free()
	p.global_position = Vector2(2700, -560)
	heli.position.x = 2900.0
	await _secs(0.6)
	await shot("4c_foco")
	p.global_position = Vector2(L.get("_checkpoint"))
	# llegada a la azotea de la comisaría
	skip_cine = false
	pace = 0.9
	p.global_position = Vector2(5100.0, -770)
	await _secs(7.5)
	await shot("4c_senal")
	await _secs(6.0)
	await shot("4c_gordon")
	await _secs(9.0)
	await shot("4c_pacto")
	skip_cine = true
	var e: float = 0.0
	while e < 60.0 and level() != null and level().scene_file_path != "res://scenes/ui/Title.tscn":
		await get_tree().process_frame
		e += get_process_delta_time()
		_auto_cine()
	_p("Capítulo 4 completado: %s · pacto=%s · aviso=%s" % [str(CampaignManager.is_completed(4)), str(GameState.flags.get("ch4_pacto", "")), CampaignManager.title_notice])


## Hitstops solapados con tirones de fotogramas: la escala de tiempo debe volver a 1.
func _run_tiempo() -> void:
	var stuck: int = 0
	for i in 40:
		GameState.hitstop(0.09, 0.06)
		if i % 3 == 0:
			GameState.hitstop(0.035)
		# tirón: un fotograma lento justo en mitad del hitstop
		await get_tree().process_frame
		OS.delay_msec(20 + (i * 7) % 60)
		var e: float = 0.0
		while e < 0.4:
			await get_tree().process_frame
			e += get_process_delta_time() / maxf(Engine.time_scale, 0.001)
		await get_tree().create_timer(0.3, true, false, true).timeout
		if Engine.time_scale < 0.99:
			stuck += 1
			_p("ATASCADO tras el golpe %d: time_scale=%.2f" % [i, Engine.time_scale])
			GameState.reset_time()
	_p("hitstops atascados: %d/40" % stuck)


## Batgarra frontal: recorre el puerto (4A) y la arena (4B) mirando a cada lado y
## comprueba que el anclaje elegido nunca está detrás de Batman; luego lanza
## la Batgarra de verdad y mide hacia dónde sale.
func _run_garra() -> void:
	skip_cine = true
	for part in [0, 1]:
		CampaignManager.start_chapter(4, part)
		await _wait_scene("res://scenes/chapters/Chapter4_Docks.tscn" if part == 0 else "res://scenes/chapters/Chapter4_Cobblepot.tscn")
		await _wait_free()
		var L: Node = level()
		var p: PlayerController = L.get("player")
		var anchors: int = get_tree().get_nodes_in_group("grapple_points").size()
		var checks: int = 0
		var found: int = 0
		var behind: int = 0
		var x: float = 200.0
		while x < 9000.0:
			for f in [1, -1]:
				for y in [0.0, -330.0]:
					p.global_position = Vector2(x, y)
					p.facing = f
					var g: Node2D = p._find_grapple_point()
					checks += 1
					if g != null:
						found += 1
						var dx: float = (g.call("land_position") as Vector2).x - x
						if dx * f < -p.GRAPPLE_ABOVE_TOL:
							behind += 1
			x += 60.0
		_p("garra parte %d: anclajes=%d comprobaciones=%d con objetivo=%d DETRÁS=%d" % [part, anchors, checks, found, behind])
		# disparo real: mirando a la izquierda junto a un anclaje que queda a la derecha
		var gp: Node2D = get_tree().get_nodes_in_group("grapple_points")[0]
		var lp: Vector2 = gp.call("land_position")
		p.global_position = Vector2(lp.x - 120.0, lp.y + 300.0)
		p.facing = -1
		await _secs(0.05)
		var tgt: Node2D = p._find_grapple_point()
		var x0: float = p.global_position.x
		p._try_grapple()
		await _secs(1.2)
		_p("  mirando a la izquierda con anclaje a la derecha: objetivo=%s · desplazamiento x=%.0f (no debe ser > +24)" % [
			("x=%.0f" % (tgt.call("land_position") as Vector2).x) if tgt != null else "ninguno", p.global_position.x - x0])
		p.facing = 1
		p.global_position = Vector2(lp.x - 120.0, lp.y + 300.0)
		p._set_state(PlayerController.S.NORMAL)
		await _secs(0.1)
		_p("  mirando a la derecha: retícula en %s" % (("x=%.0f" % (p.grapple_target.call("land_position") as Vector2).x) if p.grapple_target != null else "ninguno"))
		await shot("garra_%d" % part)


# ------------------------------------------------------------------ Capítulo 5

func _tap(action: String) -> void:
	Input.action_press(action)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(action)
	await get_tree().process_frame


## Modo Rendimiento en las tres escenas del Capítulo 5: sin sombras ni errores.
func _run_c5_low() -> void:
	var low0: bool = GameState.low_gfx()
	GameState.set_low_gfx(true)
	for sc in ["res://scenes/chapters/Chapter5_Batcave.tscn", "res://scenes/chapters/Chapter5_Museum.tscn", "res://scenes/chapters/Chapter5_Rotunda.tscn"]:
		get_tree().change_scene_to_file(sc)
		await _secs(2.5)
		var lights: int = 0
		var shadows: int = 0
		var parts: int = 0
		for n in get_tree().current_scene.find_children("*", "Light2D", true, false):
			lights += 1
			if (n as Light2D).shadow_enabled:
				shadows += 1
		for n in get_tree().current_scene.find_children("*", "CPUParticles2D", true, false):
			parts += (n as CPUParticles2D).amount
		_p("bajo %s: luces=%d sombras=%d partículas=%d fps=%d" % [sc.get_file(), lights, shadows, parts, Engine.get_frames_per_second()])
	GameState.set_low_gfx(low0)


func _run_5a() -> void:
	skip_cine = args.get("ver", "") == ""
	CampaignManager.start_chapter(5, 0)
	await _wait_scene("res://scenes/chapters/Chapter5_Batcave.tscn")
	await _wait_free()
	var L: Node = level()
	var p: PlayerController = L.get("player")
	_p("5A etapa=%d · objetivo=%s" % [int(L.get("stage")), MissionManager.current_detail])
	await shot("5a_cueva")
	var p0: Vector2 = p.global_position
	p.global_position = Vector2(float(L.get("CAR_X")) + 480.0, 0)
	await _secs(1.2)
	await shot("5a_batmovil")
	p.global_position = p0
	await _secs(0.4)
	GameState.set_detective(true)
	var br: Node2D = L.get("breaker")
	p.global_position = br.global_position + Vector2(-70, 0)
	await _secs(0.6)
	await shot("5a_cable_detective")
	GameState.set_detective(false)
	br.call("interact", p)
	await _secs(0.5)
	_p("servidor aislado: etapa=%d" % int(L.get("stage")))
	var term: Node2D = L.get("terminal")
	p.global_position = term.global_position + Vector2(-60, 0)
	await _secs(0.3)
	term.call("interact", p)
	await _secs(0.5)
	var ui: Control = L.get("trace_ui")
	_p("triangulación abierta: %s" % str(ui != null))
	await shot("5a_triangulacion")
	# rastreo completo: se pierde el triangulado
	ui.set("relay", 1)
	ui.set("trace", 0.999)
	await _secs(0.3)
	_p("rastreo completo -> repetidor=%d rastreo=%.2f" % [int(ui.get("relay")), float(ui.get("trace"))])
	for i in 3:
		var tgt: float = float((ui.get("RELAYS") as Array)[i]["freq"])
		ui.set("freq", tgt)
		Input.action_press("interact")
		await _secs(0.9)
		Input.action_release("interact")
		await _secs(0.2)
		_p("repetidor fijado: %d" % int(ui.get("relay")))
	await shot("5a_cifrado")
	ui.set("shift", 3)
	await _tap("interact")
	_p("clave incorrecta -> fase=%d" % int(ui.get("phase")))
	ui.set("shift", int(ui.get("KEY")))
	await _secs(0.2)
	await shot("5a_acertijo")
	await _tap("interact")
	await _secs(2.6)
	var hud: Node = L.get("hud")
	await shot("5a_deduccion")
	_p("deducción incorrecta: %s" % str(_press(hud, "Ayuntamiento")))
	await _secs(3.0)
	_p("deducción correcta: %s" % str(_press(hud, "Museo de Gotham")))
	var ok: bool = await _wait_scene("res://scenes/chapters/Chapter5_Museum.tscn", 60.0)
	_p("5A -> 5B: %s · parte=%d · int=%d" % [str(ok), CampaignManager.current_part, GameState.intelligence])


func _run_5b(chained: bool = false) -> void:
	skip_cine = args.get("ver", "") == ""
	if not chained:
		CampaignManager.start_chapter(5, 1)
		await _wait_scene("res://scenes/chapters/Chapter5_Museum.tscn")
	await _wait_free()
	var L: Node = level()
	var p: PlayerController = L.get("player")
	_p("5B etapa=%d · objetivo=%s" % [int(L.get("stage")), MissionManager.current_detail])
	await shot("5b_vestibulo")
	# tocar la barrera láser
	var hp0: int = GameState.health
	p.global_position = Vector2(1560.0, 0)
	await _secs(1.6)
	_p("láser: salud %d -> %d · x=%.0f" % [hp0, GameState.health, p.global_position.x])
	var fuse: Node2D = L.get("fuse")
	_p("fusible visible sin Visión Detective: %s" % str(fuse.call("is_hittable")))
	p.global_position = Vector2(1100.0, -560.0)
	GameState.set_detective(true)
	await _secs(0.5)
	await shot("5b_cable_fusible")
	_p("fusible revelado: %s" % str(fuse.call("is_hittable")))
	var c: Vector2 = fuse.call("aim_point")
	fuse.call("hit_by_disc", c - Vector2(80, 20), c + Vector2(80, 20))
	GameState.set_detective(false)
	await _secs(0.5)
	_p("láser apagado: %s · etapa=%d" % [str(not bool((L.get("lasers") as Node).get("active"))), int(L.get("stage"))])
	p.global_position = Vector2(1900.0, -330.0)
	await _secs(3.0)
	await shot("5b_galeria")
	for e in L.get("gallery"):
		(e as Thug).knockout(true)
		await _secs(0.3)
	await _secs(1.0)
	_p("galería despejada: etapa=%d" % int(L.get("stage")))
	p.global_position = Vector2(5600.0, 0)
	GameState.set_detective(true)
	await _secs(0.6)
	await shot("5b_interruptores")
	GameState.set_detective(false)
	for sw in L.get("switches"):
		var n: int = 0
		while not sw.call("aligned") and n < 4:
			var a: Vector2 = sw.call("aim_point")
			sw.call("hit_by_disc", a - Vector2(80, 0), a + Vector2(80, 0))
			n += 1
			await _secs(0.45)
	await _secs(0.5)
	await _wait_free()
	_p("compuerta abierta: %s · etapa=%d · oleada=%d" % [str((L.get("vault") as SolidBlock).is_open), int(L.get("stage")), (L.get("wave") as Array).size()])
	p.global_position = Vector2(7200.0, 0)
	await _secs(1.5)
	await shot("5b_oleada")
	for e in L.get("wave"):
		(e as Thug).knockout(false)
		await _secs(0.3)
	await _secs(1.0)
	_p("oleada reducida: etapa=%d" % int(L.get("stage")))
	var dp: StoryPoint = L.get("doors_point")
	p.global_position = dp.global_position + Vector2(-40, 0)
	await _secs(0.3)
	dp.interact(p)
	var ok: bool = await _wait_scene("res://scenes/chapters/Chapter5_Rotunda.tscn", 40.0)
	_p("5B -> 5C: %s · parte=%d" % [str(ok), CampaignManager.current_part])


func _run_5c(chained: bool = false) -> void:
	skip_cine = args.get("ver", "") == ""
	if not chained:
		CampaignManager.start_chapter(5, 2)
		await _wait_scene("res://scenes/chapters/Chapter5_Rotunda.tscn")
	await _wait_free()
	var L: Node = level()
	var p: PlayerController = L.get("player")
	_p("5C etapa=%d · objetivo=%s" % [int(L.get("stage")), MissionManager.current_detail])
	var w1: Array = L.get("wave1")
	for e in w1:
		(e as Thug).set_physics_process(false)
	var hp0: int = GameState.health
	p.global_position = Vector2(1600.0, 0)
	await _secs(3.5)
	await shot("5c_torretas")
	_p("torretas: salud %d -> %d" % [hp0, GameState.health])
	GameState.heal_full()
	# humo: las torretas no deben acertar
	var sm := SmokeCloud.new()
	sm.global_position = p.global_position + Vector2(0, -20)
	p.get_parent().add_child(sm)
	await _secs(0.4)
	var hp1: int = GameState.health
	await _secs(3.0)
	_p("en el humo: salud %d -> %d" % [hp1, GameState.health])
	# salida del lado derecho de la cabina con la Batgarra
	sm.queue_free()
	p.global_position = Vector2(3300.0, 0)
	p.set("facing", -1)
	await _secs(0.4)
	var route: Array = []
	for k in 3:
		var gp: Node2D = p.call("_find_grapple_point")
		if gp == null:
			break
		p.call("_try_grapple")
		await _secs(1.2)
		route.append(Vector2i(p.global_position))
		p.set("facing", -1)
	_p("ruta Batgarra desde la derecha: %s" % str(route))
	await shot("5c_salida_derecha")
	GameState.heal_full()
	p.global_position = Vector2(1600.0, 0)
	for e in w1:
		(e as Thug).set_physics_process(true)
		(e as Thug).knockout(false)
	for n in L.get("nodes1"):
		var t: float = 0.0
		while not n.call("is_open") and t < 6.0:
			await get_tree().process_frame
			t += get_process_delta_time()
		var a: Vector2 = n.call("aim_point")
		n.call("hit_by_disc", a - Vector2(80, 0), a + Vector2(80, 0))
		await _secs(0.3)
	await _secs(0.5)
	await _wait_free()
	_p("fase=%d tras los nodos de pared" % int(L.get("stage")))
	await _secs(2.5)
	await shot("5c_fase2")
	for e in L.get("wave2"):
		(e as Thug).knockout(false)
	var traps_hit: int = 0
	skip_cine = false
	pace = 0.7
	for n in L.get("nodes2"):
		p.global_position = Vector2((n as Node2D).global_position.x - 300.0, 0)
		p.facing = 1
		await _secs(0.4)
		_p("nodo colgante alcanzable con la Batgarra: %s" % str(n.call("can_be_grapple_pulled", p)))
		Input.action_press("grapple")
		await get_tree().process_frame
		await get_tree().process_frame
		Input.action_release("grapple")
		await _secs(0.6)
	_p("nodos colgantes destruidos: %s" % str([L.get("nodes2")[0].get("dead"), L.get("nodes2")[1].get("dead")]))
	await _secs(2.0)
	await shot("5c_cabina")
	await _secs(7.0)
	await shot("5c_interrogatorio")
	skip_cine = true
	var e2: float = 0.0
	while e2 < 60.0 and level() != null and not level().scene_file_path in ["res://scenes/ui/Title.tscn", "res://scenes/chapters/Chapter6_Precinct.tscn"]:
		await get_tree().process_frame
		e2 += get_process_delta_time()
		_auto_cine()
	_p("Capítulo 5 completado: %s · interrogatorio=%s · aviso=%s · doc=%s" % [str(CampaignManager.is_completed(5)), str(GameState.flags.get("ch5_interrogatorio", "")), CampaignManager.title_notice, str("doc_enygma" in GameState.documents)])


# ------------------------------------------------------------------ poses

## Primeros planos del jugador real: sigilo quieto, sigilo en marcha y planeo.
func _run_poses() -> void:
	skip_cine = true
	CampaignManager.start_chapter(5, 1)
	await _wait_scene("res://scenes/chapters/Chapter5_Museum.tscn")
	await _wait_free()
	var L: Node = level()
	var p: PlayerController = L.get("player")
	var cam: Camera2D = L.get("camera")
	_p("poses: cine=%s busy=%s estado=%d" % [str(CinematicManager.active), str(L.get("busy")), int(p.get("state"))])
	for e in get_tree().get_nodes_in_group("enemies"):
		(e as Node).set_physics_process(false)
	cam.set("manual", true)
	cam.limit_top = -100000
	cam.limit_left = -100000
	cam.limit_right = 100000
	cam.limit_bottom = 100000
	var follow := func(zoom: float) -> void:
		cam.zoom = Vector2.ONE * zoom
		cam.global_position = p.global_position + Vector2(0, -95)
		cam.reset_smoothing()
	p.facing = 1
	Input.action_press("crouch_stealth")
	for k in 40:
		await get_tree().process_frame
		follow.call(3.2)
	await shot("pose_sigilo_quieto")
	Input.action_press("move_right")
	for k in 22:
		await get_tree().process_frame
		follow.call(3.2)
	await shot("pose_sigilo_marcha")
	Input.action_release("move_right")
	Input.action_release("crouch_stealth")
	await _secs(0.3)
	# planeo: desde lo alto, con el salto mantenido
	for dirn in [1, -1]:
		p.global_position = p.global_position + Vector2(0, -600)
		p.velocity = Vector2(dirn * 300.0, 0.0)
		p.facing = dirn
		Input.action_press("jump")
		Input.action_press("move_right" if dirn > 0 else "move_left")
		for k in 50:
			await get_tree().process_frame
			follow.call(2.2)
		_p("planeo (%d): gliding=%s estado=%d" % [dirn, str(p.get("gliding")), int(p.get("state"))])
		await shot("pose_planeo_%s" % ("der" if dirn > 0 else "izq"))
		Input.action_release("jump")
		Input.action_release("move_right")
		Input.action_release("move_left")
		await _secs(1.5)


## Derrota de Enygma (5C) con fundidos reales: el jugador mantiene ←/→ y no
## debe moverse; se mide cuánto dura el negro hasta ver el Capítulo 6.
func _run_transicion() -> void:
	skip_cine = true
	CampaignManager.start_chapter(5, 2)
	await _wait_scene("res://scenes/chapters/Chapter5_Rotunda.tscn")
	await _wait_free()
	var L: Node = level()
	var p: PlayerController = L.get("player")
	for e in L.get("wave1"):
		(e as Thug).knockout(false)
	skip_cine = false
	pace = 0.15
	L.call("_play_final")
	await _secs(0.3)
	var x0: float = p.global_position.x
	var moved: float = 0.0
	var states: Dictionary = {}
	var t: float = 0.0
	var t_card: float = -1.0
	var t_cover: float = -1.0
	var t_seen: float = -1.0
	var lay: Node = CinematicManager.get("layer")
	var fade_cm: ColorRect = CampaignManager.get("_fade")
	var key: String = "move_left"
	while t < 90.0:
		# Batman intenta escapar durante toda la secuencia
		if int(t * 2.0) % 2 == 0:
			Input.action_release("move_right")
			key = "move_left"
		else:
			Input.action_release("move_left")
			key = "move_right"
		Input.action_press(key)
		await get_tree().process_frame
		t += get_process_delta_time()
		_auto_cine()
		if is_instance_valid(p) and t_cover < 0.0:
			if p.get("state") != PlayerController.S.LOCKED:
				states[int(p.get("state"))] = true
			# las teletransportaciones del guion no cuentan: solo el avance
			# entre fotogramas consecutivos sin corte de cámara
			var dx: float = absf(p.global_position.x - x0)
			if dx < 60.0:
				moved += dx
			x0 = p.global_position.x
		if t_card < 0.0 and float(lay.get("_card_goal")) > 0.5:
			t_card = t
		var cov: bool = bool(CampaignManager.call("is_covered")) if CampaignManager.has_method("is_covered") else (t_card >= 0.0 and fade_cm.color.a > 0.99)
		if t_cover < 0.0 and cov:
			t_cover = t
		if t_cover >= 0.0 and level() != null and level().scene_file_path == "res://scenes/chapters/Chapter6_Precinct.tscn":
			var fl: ColorRect = lay.get("fade")
			if fade_cm.color.a < 0.1 and fl.color.a < 0.1:
				t_seen = t
				break
	Input.action_release("move_left")
	Input.action_release("move_right")
	pace = 0.0
	_p("transicion: estados libres durante la secuencia=%s · desplazamiento=%.1f px" % [str(states.keys()), moved])
	_p("transicion: rótulo->tapado=%.2fs · tapado->Cap6 visible=%.2fs · rótulo->Cap6 visible=%.2fs" % [t_cover - t_card, t_seen - t_cover, t_seen - t_card])
	await shot("transicion_cap6")


## Rostro de Enygma en las pantallas de la Sala Central y en la guarida.
func _run_enygma_tv() -> void:
	skip_cine = true
	_load_level("res://scenes/chapters/Chapter5_Rotunda.tscn")
	await _secs(1.0)
	await _wait_free()
	var L: Node = level()
	var cam: Camera2D = L.get("camera")
	cam.set("manual", true)
	cam.zoom = Vector2.ONE * 0.9
	cam.global_position = Vector2(1500, -560)
	cam.reset_smoothing()
	await _secs(0.5)
	await shot("enygma_rotonda")
	_load_level("res://scenes/chapters/Chapter6_Escape.tscn")
	await _secs(1.0)
	await _wait_free()
	L = level()
	var mon: Node2D = L.get("monitors")
	mon.set("mode", "face")
	mon.set("broken", 0.0)
	cam = L.get("camera")
	cam.set("manual", true)
	cam.zoom = Vector2.ONE * 1.4
	cam.global_position = mon.global_position + Vector2(0, -230)
	cam.reset_smoothing()
	for k in 3:
		await _secs(0.45)
		await shot("enygma_guarida_%d" % k)


# ------------------------------------------------------------------ Capítulo 6

## Modo Rendimiento en las tres escenas del Capítulo 6: sin sombras ni errores.
func _run_c6_low() -> void:
	var low0: bool = GameState.low_gfx()
	GameState.set_low_gfx(true)
	for sc in ["res://scenes/chapters/Chapter6_Precinct.tscn", "res://scenes/chapters/Chapter6_Lair.tscn", "res://scenes/chapters/Chapter6_Escape.tscn"]:
		_load_level(sc)
		await _secs(2.5)
		var lights: int = 0
		var shadows: int = 0
		var parts: int = 0
		for n in level().find_children("*", "Light2D", true, false):
			lights += 1
			if (n as Light2D).shadow_enabled:
				shadows += 1
		for n in level().find_children("*", "CPUParticles2D", true, false):
			parts += (n as CPUParticles2D).amount
		_p("bajo %s: luces=%d sombras=%d partículas=%d fps=%d" % [sc.get_file(), lights, shadows, parts, Engine.get_frames_per_second()])
		await shot("c6bajo_" + sc.get_file().get_basename())
	GameState.set_low_gfx(low0)


## Encadena la Batgarra hacia los anclajes que el jugador ve delante.
func _grapple_chain(p: PlayerController, facings: Array) -> Array:
	var route: Array = []
	for f in facings:
		p.set("facing", int(f))
		await _secs(0.15)
		var gp: Node2D = p.call("_find_grapple_point")
		if gp == null:
			route.append("sin anclaje desde %s" % str(Vector2i(p.global_position)))
			break
		var hp: int = GameState.health
		p.call("_try_grapple")
		await _secs(1.3)
		route.append(Vector2i(p.global_position))
		if GameState.health < hp:
			route.append("golpe %d" % (hp - GameState.health))
	return route


func _run_6a(chained: bool = false) -> void:
	skip_cine = args.get("ver", "") == ""
	if not chained:
		GameState.flags.erase("ch6a_cp")
		CampaignManager.start_chapter(6, 0)
		await _wait_scene("res://scenes/chapters/Chapter6_Precinct.tscn")
	await _wait_free()
	var L: Node = level()
	var p: PlayerController = L.get("player")
	_p("6A etapa=%d · objetivo=%s" % [int(L.get("stage")), MissionManager.current_detail])
	await shot("6a_calderas")
	# la fibra robada en Visión Detective
	GameState.set_detective(true)
	p.global_position = Vector2(1900.0, 0)
	await _secs(0.8)
	await shot("6a_fibra")
	_p("fibra comentada: %s" % str(L.get("_fiber_seen")))
	GameState.set_detective(false)
	# sensor de proximidad: de pie lo dispara, agachado no
	var s0: Node2D = (L.get("sensors") as Array)[0]
	var hp0: int = GameState.health
	p.global_position = Vector2(s0.global_position.x, 0)
	await _secs(0.6)
	_p("sensor de pie: salud %d -> %d · x=%.0f" % [hp0, GameState.health, p.global_position.x])
	GameState.heal_full()
	s0.set("_cool", 0.0)
	p.global_position = Vector2(s0.global_position.x - 500.0, 0)
	Input.action_press("crouch_stealth")
	await _secs(0.4)
	p.global_position = Vector2(s0.global_position.x, 0)
	await _secs(0.6)
	_p("sensor agachado: salud=%d · agachado=%s" % [GameState.health, str(p.crouching)])
	Input.action_release("crouch_stealth")
	await _secs(0.3)
	# revelar el sensor y neutralizarlo con el Batarang
	p.global_position = Vector2(s0.global_position.x - 600.0, 0)
	GameState.set_detective(true)
	await _secs(0.4)
	await shot("6a_sensor_detective")
	_p("sensor revelado: %s" % str(s0.call("is_hittable")))
	var a0: Vector2 = s0.call("aim_point")
	s0.call("hit_by_disc", a0 - Vector2(80, 0), a0 + Vector2(80, 0))
	_p("sensor neutralizado: %s" % str(not bool(s0.get("active"))))
	# cerradura electrónica tras el panel
	var lock1: StoryPoint = L.get("lock1")
	_p("cerradura sin Visión Detective: %s" % str(lock1.can_interact(p)))
	p.global_position = lock1.global_position + Vector2(-40, 0)
	await _secs(0.3)
	_p("cerradura con Visión Detective: %s" % str(lock1.can_interact(p)))
	lock1.interact(p)
	GameState.set_detective(false)
	await _secs(0.8)
	_p("archivador abierto: etapa=%d · bloque abierto=%s" % [int(L.get("stage")), str((L.get("cabinet_block") as SolidBlock).is_open)])
	p.global_position = Vector2(4300.0, 0)
	await _secs(2.0)
	await shot("6a_estacion")
	for e in L.get("station"):
		(e as Thug).knockout(true)
		await _secs(0.3)
	await _secs(1.0)
	_p("estación despejada: etapa=%d · int=%d" % [int(L.get("stage")), GameState.intelligence])
	# relés ocultos: sin Visión Detective no se pueden apuntar
	var rs: Array = L.get("relays")
	_p("relé oculto apuntable sin Visión: %s" % str(rs[0].call("is_hittable")))
	p.global_position = Vector2(6400.0, 0)
	GameState.set_detective(true)
	await _secs(0.6)
	await shot("6a_reles")
	for r in rs:
		var c: Vector2 = r.call("aim_point")
		_p("relé revelado: %s" % str(r.call("is_hittable")))
		r.call("hit_by_disc", c - Vector2(80, 0), c + Vector2(80, 0))
		await _secs(0.3)
	GameState.set_detective(false)
	var lock2: StoryPoint = L.get("lock2")
	_p("compuerta habilitada: %s" % str(lock2.enabled))
	p.global_position = lock2.global_position + Vector2(-40, 0)
	await _secs(0.3)
	lock2.interact(p)
	await _secs(0.5)
	await _wait_free()
	_p("compuerta abierta: %s · etapa=%d" % [str((L.get("door") as SolidBlock).is_open), int(L.get("stage"))])
	await shot("6a_compuerta")
	var lp: StoryPoint = L.get("lair_point")
	p.global_position = lp.global_position + Vector2(-40, 0)
	await _secs(0.3)
	lp.interact(p)
	var ok: bool = await _wait_scene("res://scenes/chapters/Chapter6_Lair.tscn", 40.0)
	_p("6A -> 6B: %s · parte=%d" % [str(ok), CampaignManager.current_part])


func _run_6b(chained: bool = false) -> void:
	skip_cine = args.get("ver", "") == ""
	if not chained:
		GameState.flags.erase("ch6b_cp")
		CampaignManager.start_chapter(6, 1)
		await _wait_scene("res://scenes/chapters/Chapter6_Lair.tscn")
	await _wait_free()
	var L: Node = level()
	var p: PlayerController = L.get("player")
	_p("6B etapa=%d · objetivo=%s" % [int(L.get("stage")), MissionManager.current_detail])
	for g in L.get("guards"):
		(g as Thug).knockout(true)
	await _secs(0.5)
	await shot("6b_servidores")
	# la barrera descarga y devuelve atrás
	var hp0: int = GameState.health
	p.global_position = Vector2(float(L.get("BARRIER_X")) - 10.0, 0)
	await _secs(1.6)
	_p("barrera: salud %d -> %d · x=%.0f" % [hp0, GameState.health, p.global_position.x])
	GameState.heal_full()
	# Visión Detective: los circuitos
	p.global_position = Vector2(1500.0, 0)
	GameState.set_detective(true)
	await _secs(0.5)
	await shot("6b_circuitos")
	GameState.set_detective(false)
	var rs: Array = L.get("relays")
	# primero un señuelo (descarga), luego los dos buenos
	var decoy: Node2D = rs[0]
	var hp1: int = GameState.health
	var cd: Vector2 = decoy.call("aim_point")
	decoy.call("hit_by_disc", cd - Vector2(80, 0), cd + Vector2(80, 0))
	await _secs(0.8)
	_p("señuelo: salud %d -> %d" % [hp1, GameState.health])
	GameState.heal_full()
	for r in rs:
		if bool(r.get("feeds")):
			var c: Vector2 = r.call("aim_point")
			r.call("hit_by_disc", c - Vector2(80, 0), c + Vector2(80, 0))
			await _secs(0.3)
	await _secs(0.5)
	_p("barrera apagada: %s · etapa=%d · int=%d" % [str(not bool((L.get("barrier") as Node).get("active"))), int(L.get("stage")), GameState.intelligence])
	# el foso: tocar el suelo devuelve al borde
	p.global_position = Vector2(3200.0, 0)
	await _secs(1.4)
	_p("suelo electrificado: x=%.0f · salud=%d" % [p.global_position.x, GameState.health])
	GameState.heal_full()
	# ruta con la Batgarra
	p.global_position = Vector2(float(L.get("PIT_A_X")) - 120.0, 0)
	await _secs(0.5)
	var cols: Array = L.get("columns")
	var route: Array = []
	for i in 2:
		# como un jugador: esperar a que la columna siguiente se apague
		var col: Node2D = cols[i]
		var w: float = 0.0
		while int(col.call("phase")) != 2 and w < 5.0:
			await _secs(0.05)
			w += 0.05
		while int(col.call("phase")) == 2 and w < 8.0:
			await _secs(0.05)
			w += 0.05
		route += await _grapple_chain(p, [1])
	route.append("salud=%d" % GameState.health)
	_p("ruta Batgarra sobre el foso: %s" % str(route))
	await shot("6b_foso")
	GameState.heal_full()
	# del anclaje alto a la plataforma baja y tirón del bastidor
	p.global_position = Vector2(3820.0, -470.0)
	p.velocity = Vector2.ZERO
	await _secs(0.6)
	var rack: Node2D = L.get("rack")
	p.facing = 1
	_p("bastidor alcanzable con la Batgarra: %s · en suelo=%s · pos=%s" % [str(rack.call("can_be_grapple_pulled", p)), str(p.is_on_floor()), str(Vector2i(p.global_position))])
	await _tap("grapple")
	await _secs(2.0)
	_p("bastidor caído: %s · cortina activa=%s" % [str(rack.get("down")), str((L.get("curtain") as Node).get("active"))])
	await shot("6b_bastidor")
	GameState.heal_full()
	p.global_position = Vector2(4300.0, 0)
	await _secs(0.4)
	var hp2: int = GameState.health
	p.global_position = Vector2(5000.0, 0)
	await _secs(1.5)
	_p("suelo cortocircuitado: salud %d -> %d · etapa=%d" % [hp2, GameState.health, int(L.get("stage"))])
	await shot("6b_vigilancia")
	for e in L.get("watch_wave"):
		(e as Thug).knockout(false)
		await _secs(0.3)
	await _secs(1.0)
	_p("oleada reducida: etapa=%d" % int(L.get("stage")))
	# acertijo: primero mal, luego bien
	var rp: StoryPoint = L.get("riddle_point")
	var hud: Node = L.get("hud")
	p.global_position = rp.global_position + Vector2(-40, 0)
	await _secs(0.3)
	rp.interact(p)
	await _secs(0.8)
	await shot("6b_acertijo")
	_p("acertijo incorrecto: %s" % str(_press(hud, "Las calderas")))
	await _secs(3.0)
	_p("panel rehabilitado: %s" % str(rp.enabled))
	rp.interact(p)
	await _secs(0.8)
	_p("acertijo correcto: %s" % str(_press(hud, "El suelo de la comisaría")))
	await _secs(1.0)
	_p("bóveda abierta: %s · etapa=%d" % [str((L.get("vault") as SolidBlock).is_open), int(L.get("stage"))])
	var term: StoryPoint = L.get("terminal")
	p.global_position = term.global_position + Vector2(-40, 0)
	await _secs(0.3)
	term.interact(p)
	await _secs(0.6)
	var ui: Control = L.get("files_ui")
	_p("archivos abiertos: %s" % str(ui != null))
	await shot("6b_archivos")
	_p("cruce erróneo aceptado: %s" % str(ui.call("try_link", 0, 0)))
	var match_: Array = ui.get("MATCH")
	for i in 4:
		ui.call("try_link", i, int(match_[i]))
		await _secs(0.4)
	await shot("6b_archivos_resuelto")
	var ok: bool = await _wait_scene("res://scenes/chapters/Chapter6_Escape.tscn", 40.0)
	_p("6B -> 6C: %s · parte=%d · doc=%s" % [str(ok), CampaignManager.current_part, str("doc_contabilidad" in GameState.documents)])


func _run_6c(chained: bool = false) -> void:
	skip_cine = args.get("ver", "") == ""
	if not chained:
		GameState.flags.erase("ch6c_cp")
		CampaignManager.start_chapter(6, 2)
		await _wait_scene("res://scenes/chapters/Chapter6_Escape.tscn")
	await _wait_free()
	var L: Node = level()
	var p: PlayerController = L.get("player")
	_p("6C etapa=%d · respuesta=%s · tiempo=%.1f · objetivo=%s" % [int(L.get("stage")), str(GameState.flags.get("ch6_respuesta", "")), float(L.get("time_left")), MissionManager.current_detail])
	await shot("6c_huida")
	# la onda de explosiones avanza
	await _secs(5.0)
	_p("onda en x=%.0f · tiempo=%.1f" % [float(L.get("_blast_x")), float(L.get("time_left"))])
	# morir reinicia el tramo
	GameState.heal_full()
	GameState.apply_damage(9999)
	p.receive_attack(5, L.get("blast"), "melee")
	await _secs(4.5)
	_p("tras caer: tiempo=%.1f · x=%.0f · salud=%d" % [float(L.get("time_left")), p.global_position.x, GameState.health])
	# últimos 10 s: temblores, polvo, cascotes de decorado y pitidos
	L.set("time_left", 9.6)
	await _secs(1.6)
	_p("tensión final: barra caliente=%s · cascotes en escena=%d" % [str((L.get("timer_ui") as Node).get("hot_from")), _count_debris(L)])
	await shot("6c_tension")
	for d in get_tree().get_nodes_in_group("ch6_debris"):
		(d as Node).queue_free()
	L.set("time_left", float(L.get("TOTAL_TIME")))
	L.set("_blast_x", float(L.get("LEVEL_R")) + 200.0)
	L.set("_blast_wait", float(L.get("BLAST_DELAY")))
	p.global_position = Vector2(float(L.get("START_X")), 0)
	GameState.heal_full()
	await _secs(0.3)
	# recorrido completo con controles reales, cronometrado
	var run: Dictionary = await _bot_6c(L, p)
	_p("recorrido 6C: %s" % str(run))
	# el final: no saltarlo, para ver el golpe fingido
	skip_cine = false
	pace = 0.5
	await shot("6c_pozo")
	var e2: float = 0.0
	var punched: bool = false
	while e2 < 90.0 and level() != null and level().scene_file_path == "res://scenes/chapters/Chapter6_Escape.tscn":
		await get_tree().process_frame
		e2 += get_process_delta_time()
		_auto_cine()
		if not punched and p.cine_pose == "punch":
			punched = true
			await shot("6c_golpe_fingido")
	skip_cine = true
	pace = 0.0
	e2 = 0.0
	# el Capítulo 7 ya es jugable: la campaña enlaza directamente con Ace Chemicals
	var next_scene := "res://scenes/chapters/Chapter7_Perimeter.tscn"
	while e2 < 30.0 and (level() == null or level().scene_file_path != next_scene):
		await get_tree().process_frame
		e2 += get_process_delta_time()
		_auto_cine()
	_p("Capítulo 6 completado: %s · golpe fingido=%s · enlaza con el Capítulo 7=%s" % [str(CampaignManager.is_completed(6)), str(punched), str(level() != null and level().scene_file_path == next_scene and CampaignManager.current_chapter == 7)])


func _count_debris(L: Node) -> int:
	var n: int = 0
	for c in (L.get("world") as Node).get_children():
		if c.get_script() != null and c.has_method("falling"):
			n += 1
	return n



## Juega la huida del 6C con controles reales (carrera, saltos, deslizarse
## bajo las compuertas, Batgarra y Batarang a la rejilla) y devuelve parciales.
func _bot_6c(L: Node, p: PlayerController) -> Dictionary:
	var out: Dictionary = {}
	var el: float = 0.0
	var hits: int = 0
	var slides: int = 0
	var crates: Array = [5250.0, 4150.0]
	var gates: Array = []
	for g in L.get("gates"):
		gates.append((g as Node2D).global_position.x)
	var t_start: float = float(L.get("time_left"))
	var shot_slide: bool = false
	Input.action_press("move_left")
	Input.action_press("run")
	while el < 70.0 and int(L.get("stage")) == 1:
		await get_tree().process_frame
		el += get_process_delta_time()
		if GameState.health < GameState.max_health:
			hits += 1
			GameState.heal_full()
		var x: float = p.global_position.x
		if p.state == PlayerController.S.SLIDE:
			if not shot_slide:
				shot_slide = true
				await shot("6c_deslizamiento")
			continue
		var y: float = p.global_position.y
		# foso y derrumbe: Batgarra hacia el oeste hasta la pasarela alta
		var climbing: bool = x < float(L.get("LIVE_B")) + 90.0 and x > float(L.get("RUBBLE_X")) + 60.0 and y > float(L.get("UPPER_Y")) + 40.0
		if climbing and (p.state == PlayerController.S.PERCH or p.state == PlayerController.S.NORMAL and p.is_on_floor()):
			Input.action_release("move_left")
			Input.action_release("run")
			if not out.has("foso"):
				out["foso"] = "%.1fs" % (t_start - float(L.get("time_left")))
				out["batgarra"] = []
			(out["batgarra"] as Array).append_array(await _grapple_chain(p, [-1]))
			el += 1.45
			if p.global_position.y <= float(L.get("UPPER_Y")) + 40.0:
				out["pasarela"] = "%.1fs" % (t_start - float(L.get("time_left")))
				await shot("6c_pasarela")
				Input.action_press("move_left")
				Input.action_press("run")
			continue
		if not p.is_on_floor() or p.state != PlayerController.S.NORMAL:
			continue
		for gx in gates:
			if x - float(gx) > 110.0 and x - float(gx) < 230.0:
				slides += 1
				await _tap("crouch_stealth")
		for cx in crates:
			if x - float(cx) > 75.0 and x - float(cx) < 190.0:
				await _tap("jump")
	Input.action_release("move_left")
	Input.action_release("run")
	out["tramo1"] = "%.1fs" % (t_start - float(L.get("time_left")))
	out["llega_pozo_con"] = "%.1fs" % float(L.get("time_left"))
	out["deslizamientos"] = slides
	out["etapa"] = int(L.get("stage"))
	if int(L.get("stage")) != 2:
		out["atasco"] = Vector2i(p.global_position)
		return out
	var t_shaft: float = float(L.get("time_left"))
	# pozo: Batgarra de cornisa en cornisa (hacia donde haya anclaje) hasta arriba
	var up: Array = []
	var tries: int = 0
	var surf: float = float(L.get("SURFACE_Y"))
	while tries < 14 and int(L.get("stage")) == 2 and not (p.global_position.y <= surf + 6.0 and p.is_on_floor()):
		tries += 1
		if GameState.health < GameState.max_health:
			hits += 1
			GameState.heal_full()
		var dir: int = -1
		var best: float = 1e9
		for g in get_tree().get_nodes_in_group("grapple_points"):
			var gp: Vector2 = (g as Node2D).global_position
			var dd: float = gp.distance_to(p.global_position)
			if gp.y < p.global_position.y - 100.0 and dd < best:
				best = dd
				dir = 1 if gp.x > p.global_position.x else -1
		var r: Array = await _grapple_chain(p, [dir])
		up.append_array(r)
	out["pozo"] = up
	# Batarang al cierre de la rejilla
	p.set("facing", -1)
	GameState.gadget_index = 0
	await _secs(0.2)
	await _tap("gadget_use")
	await _secs(0.6)
	out["rejilla"] = bool((L.get("grate") as Node).get("open"))
	await shot("6c_rejilla")
	var t_end: float = float(L.get("time_left"))
	skip_cine = false
	pace = 0.5
	Input.action_press("move_left")
	var e3: float = 0.0
	while e3 < 8.0 and int(L.get("stage")) == 2:
		await get_tree().process_frame
		e3 += get_process_delta_time()
		t_end = float(L.get("time_left"))
	Input.action_release("move_left")
	out["tramo_pozo"] = "%.1fs" % (t_shaft - t_end)
	out["total"] = "%.1fs" % (t_start - t_end)
	out["golpes"] = hits
	out["margen"] = "%.1fs" % t_end
	out["etapa_final"] = int(L.get("stage"))
	out["t_inicio"] = t_start
	return out


# =================================================================== Capítulo 7

func _hold_glide(p: PlayerController, dir_action: String, secs: float, stop_x: float = INF) -> void:
	Input.action_press(dir_action)
	Input.action_press("run")
	await _secs(0.25)
	Input.action_press("jump")
	var e: float = 0.0
	var glided: bool = false
	while e < secs:
		await get_tree().process_frame
		e += get_process_delta_time()
		if p.get("gliding"):
			glided = true
		if e > 0.4 and p.is_on_floor():
			break
		if p.global_position.x > stop_x:
			Input.action_release("jump")
			Input.action_release(dir_action)
	Input.action_release("jump")
	Input.action_release(dir_action)
	Input.action_release("run")
	_p("planeo: planeó=%s · aterriza en %s" % [str(glided), str(Vector2i(p.global_position))])


func _run_7a(chained: bool = false) -> void:
	skip_cine = args.get("ver", "") == ""
	if not chained:
		GameState.flags.erase("ch7a_cp")
		CampaignManager.start_chapter(7, 0)
		await _wait_scene("res://scenes/chapters/Chapter7_Perimeter.tscn")
	await _wait_free()
	var L: Node = level()
	var p: PlayerController = L.get("player")
	_p("7A etapa=%d · objetivo=%s · lluvia=%d" % [int(L.get("stage")), MissionManager.current_detail, (L.get("weather") as Array).size()])
	await shot("7a_patio")
	# el foco del patio: plantarse en su haz da la alarma
	var s1: Node2D = (L.get("lights") as Array)[0]
	s1.set("_t", 0.0)
	s1.set("angle", PI * 0.5)
	s1.set("a_from", PI * 0.5)
	s1.set("a_to", PI * 0.5)
	p.global_position = Vector2(s1.global_position.x, 0)
	await _secs(1.4)
	_p("foco: alarma=%s · foco en alerta=%s" % [str(L.get("_alarm")), str(s1.call("is_alert"))])
	await shot("7a_foco")
	s1.set("a_from", deg_to_rad(55.0))
	s1.set("a_to", deg_to_rad(128.0))
	for e in L.get("yard"):
		(e as Thug).knockout(true)
	await _secs(0.5)
	GameState.heal_full()
	# las cuatro pistas con Visión Detective
	GameState.set_detective(true)
	for c in L.get("clues"):
		var cl: InteractableTypes.Clue = c
		p.global_position = cl.global_position + Vector2(-50, 0)
		await _secs(0.35)
		_p("pista %s interactuable=%s" % [cl.clue_id, str(cl.can_interact(p))])
		cl.interact(p)
		await _secs(0.5)
	await shot("7a_pistas")
	GameState.set_detective(false)
	await _secs(2.8)
	var hud: Node = L.get("hud")
	await shot("7a_deduccion")
	_p("deducción incorrecta: %s" % str(_press(hud, "Un robo")))
	await _secs(3.2)
	_p("deducción correcta: %s" % str(_press(hud, "La sobrecarga")))
	await _secs(0.5)
	await _wait_free(40.0)
	_p("tras deducir: etapa=%d · objetivo=%s · int=%d" % [int(L.get("stage")), MissionManager.current_detail, GameState.intelligence])
	# subida a los tejados con la Batgarra
	p.global_position = Vector2(float(L.get("ROOF_X")) - 40.0, 0)
	await _secs(0.4)
	var up: Array = await _grapple_chain(p, [1])
	p.global_position = Vector2(3790.0, -524.0)
	await _secs(0.3)
	up.append_array(await _grapple_chain(p, [1]))
	_p("Batgarra a los tejados: %s" % str(up))
	# planeo sobre el canal hasta el tercer tejado
	p.global_position = Vector2(4420.0, -824.0)
	p.facing = 1
	await _secs(0.3)
	await _hold_glide(p, "move_right", 3.5, 5350.0)
	await shot("7a_planeo")
	# caer al canal: quema y devuelve al último punto seguro
	var hp0: int = GameState.health
	p.global_position = Vector2(4800.0, -40.0)
	await _secs(1.2)
	_p("canal de vertidos: salud %d -> %d · vuelve a %s" % [hp0, GameState.health, str(Vector2i(p.global_position))])
	GameState.heal_full()
	# los francotiradores
	for e in L.get("snipers"):
		(e as Thug).knockout(true)
		await _secs(0.3)
	await _secs(1.0)
	_p("tejados despejados: etapa=%d · escotilla=%s" % [int(L.get("stage")), str((L.get("hatch") as StoryPoint).enabled)])
	p.global_position = Vector2(float(L.get("HATCH_X")) - 20.0, -1000.0)
	await _secs(0.4)
	await shot("7a_escotilla")
	(L.get("hatch") as StoryPoint).interact(p)
	var ok: bool = await _wait_scene("res://scenes/chapters/Chapter7_Tower.tscn", 40.0)
	_p("7A -> 7B: %s · parte=%d" % [str(ok), CampaignManager.current_part])


func _run_7b(chained: bool = false) -> void:
	skip_cine = args.get("ver", "") == ""
	if not chained:
		GameState.flags.erase("ch7b_cp")
		CampaignManager.start_chapter(7, 1)
		await _wait_scene("res://scenes/chapters/Chapter7_Tower.tscn")
	await _wait_free()
	var L: Node = level()
	var p: PlayerController = L.get("player")
	_p("7B etapa=%d · objetivo=%s" % [int(L.get("stage")), MissionManager.current_detail])
	await shot("7b_bombas")
	for e in L.get("guards"):
		(e as Thug).knockout(true)
		await _secs(0.25)
	await _secs(0.6)
	await _wait_free(40.0)
	_p("sobrecarga: etapa=%d · presión=%.2f · manómetro=%s" % [int(L.get("stage")), float(L.get("pressure")), str((L.get("gauge") as Control).visible)])
	# la subida completa con la Batgarra, de plataforma en plataforma
	p.global_position = Vector2(float(L.get("DOOR_X")) + 90.0, 0)
	await _secs(0.4)
	var route: Array = await _grapple_chain(p, [1])
	# de cada plataforma se camina hasta el borde y se lanza la Batgarra a la siguiente
	var tiers: Array = L.get("TIERS")
	var dirs := [1, 1, -1, -1, -1]
	for k in 5:
		var t: Array = tiers[k]
		var edge: float = float(t[0]) + float(t[2]) - 20.0 if dirs[k] > 0 else float(t[0]) + 20.0
		p.global_position = Vector2(edge, float(t[1]) - 4.0)
		p.velocity = Vector2.ZERO
		await _secs(0.3)
		route.append_array(await _grapple_chain(p, [dirs[k]]))
	_p("subida por la torre: %s" % str(route))
	GameState.heal_full()
	# Visión Detective sobre las tuberías
	p.global_position = Vector2(3200.0, -700.0)
	GameState.set_detective(true)
	await _secs(0.5)
	await shot("7b_tuberias")
	GameState.set_detective(false)
	# un señuelo dispara la presión
	var pr0: float = float(L.get("pressure"))
	var decoy: Node2D = null
	for v in L.get("valves"):
		if not v.get("real"):
			decoy = v
			break
	var a: Vector2 = decoy.global_position
	decoy.call("hit_by_disc", a - Vector2(60, 0), a + Vector2(60, 0))
	await _secs(0.3)
	_p("señuelo: presión %.2f -> %.2f" % [pr0, float(L.get("pressure"))])
	# una válvula real con un Batarang de verdad desde la plataforma 2
	var v1: Node2D = (L.get("valves") as Array)[0]
	p.global_position = Vector2(3150.0, -704.0)
	p.facing = -1
	GameState.gadget_index = 0
	await _secs(0.4)
	await _tap("gadget_use")
	await _secs(0.8)
	_p("Batarang a la válvula real: bloqueada=%s · presión=%.2f" % [str(v1.get("dead")), float(L.get("pressure"))])
	# exceso de presión: la sobrecarga se reinicia
	L.set("pressure", 0.995)
	await _secs(3.5)
	await _wait_free(10.0)
	_p("tras el exceso de presión: presión=%.2f · válvula 1 restaurada=%s · pos=%s" % [float(L.get("pressure")), str(not v1.get("dead")), str(Vector2i(p.global_position))])
	# las cuatro reales
	for v in L.get("valves"):
		if v.get("real"):
			var b: Vector2 = (v as Node2D).global_position
			v.call("hit_by_disc", b - Vector2(60, 0), b + Vector2(60, 0))
			await _secs(0.3)
	await _secs(0.6)
	_p("válvulas bloqueadas: etapa=%d · salida=%s" % [int(L.get("stage")), str((L.get("exit_point") as StoryPoint).enabled)])
	p.global_position = Vector2(float(L.get("EXIT_X")), float(L.get("EXIT_Y")))
	await _secs(0.4)
	await shot("7b_salida")
	(L.get("exit_point") as StoryPoint).interact(p)
	var ok: bool = await _wait_scene("res://scenes/chapters/Chapter7_Showdown.tscn", 40.0)
	_p("7B -> 7C: %s · parte=%d" % [str(ok), CampaignManager.current_part])


func _strike_7c(L: Node, p: PlayerController, final: bool = false) -> void:
	var t: float = 0.0
	while not (L.get("strike") as StoryPoint).enabled and t < 15.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		_auto_cine()
	p.global_position = Vector2(float(L.get("DAZE_X")) - 90.0, 0)
	await _secs(0.3)
	var sp: StoryPoint = L.get("strike")
	_p("golpe disponible=%s · alcance=%s" % [str(sp.enabled), str(sp.can_interact(p))])
	sp.interact(p)
	await _secs(0.35)
	await shot("7c_golpe_%d" % (int(L.get("hits"))))
	await _secs(0.15)
	if final:
		_p("impactos=%d · fase=%d" % [int(L.get("hits")), int(L.get("stage"))])
		return
	await _wait_free(30.0)
	_p("impactos=%d · fase=%d" % [int(L.get("hits")), int(L.get("stage"))])


func _run_7c(chained: bool = false) -> void:
	skip_cine = args.get("ver", "") == ""
	if not chained:
		GameState.flags.erase("ch7c_cp")
		CampaignManager.start_chapter(7, 2)
		await _wait_scene("res://scenes/chapters/Chapter7_Showdown.tscn")
	await _wait_free()
	var L: Node = level()
	var p: PlayerController = L.get("player")
	_p("7C fase=%d · objetivo=%s" % [int(L.get("stage")), MissionManager.current_detail])
	await shot("7c_fase1")
	for e in L.get("wave1"):
		(e as Thug).knockout(false)
	for n in L.get("nodes1"):
		var t: float = 0.0
		while not n.call("is_open") and t < 6.0:
			await get_tree().process_frame
			t += get_process_delta_time()
		var a: Vector2 = n.call("aim_point")
		n.call("hit_by_disc", a - Vector2(80, 0), a + Vector2(80, 0))
		await _secs(0.3)
	await _secs(0.4)
	await shot("7c_expuesto")
	await _strike_7c(L, p)
	await _secs(1.5)
	await shot("7c_fase2")
	for e in L.get("wave2"):
		(e as Thug).knockout(false)
	for n in L.get("nodes2"):
		p.global_position = Vector2((n as Node2D).global_position.x - 300.0, 0)
		p.facing = 1
		await _secs(0.4)
		_p("nodo colgante alcanzable con la Batgarra: %s" % str(n.call("can_be_grapple_pulled", p)))
		Input.action_press("grapple")
		await get_tree().process_frame
		await get_tree().process_frame
		Input.action_release("grapple")
		await _secs(0.6)
	await _secs(0.4)
	await _strike_7c(L, p)
	await _secs(1.0)
	await shot("7c_acertijo")
	# respuesta incorrecta: la emisión corre más
	var panels: Array = L.get("panels")
	var b0: float = float(L.get("_broadcast"))
	var wrong: Node2D = panels[0]
	wrong.call("hit_by_disc", wrong.global_position - Vector2(60, 0), wrong.global_position + Vector2(60, 0))
	await _secs(0.3)
	_p("respuesta incorrecta: emisión %.2f -> %.2f" % [b0, float(L.get("_broadcast"))])
	# la correcta, con un Batarang de verdad
	var right: Node2D = panels[1]
	p.global_position = Vector2(right.global_position.x - 260.0, 0)
	p.facing = 1
	GameState.gadget_index = 0
	await _secs(0.4)
	await _tap("gadget_use")
	await _secs(0.8)
	_p("Batarang a «UN SECRETO»: acertado=%s" % str(right.get("dead")))
	skip_cine = false
	pace = 0.15
	await _strike_7c(L, p, true)
	var e2: float = 0.0
	var gates_shot: bool = false
	var pinned_shot: bool = false
	while e2 < 120.0 and level() != null and level().scene_file_path == "res://scenes/chapters/Chapter7_Showdown.tscn":
		await get_tree().process_frame
		e2 += get_process_delta_time()
		_auto_cine()
		if not is_instance_valid(L):
			break
		var ny: Node2D = L.get("nygma")
		if not pinned_shot and is_instance_valid(ny) and ny.get("pose_name") == "pinned" and not CampaignManager.is_covered():
			pinned_shot = true
			await _secs(1.2)
			await shot("7c_acorralado")
		if not gates_shot and is_instance_valid(ny) and ny.get("pose_name") == "hands_back" and not CampaignManager.is_covered():
			gates_shot = true
			await _secs(1.5)
			await shot("7c_entrega")
	skip_cine = true
	pace = 0.0
	e2 = 0.0
	while e2 < 30.0 and (level() == null or level().scene_file_path != "res://scenes/ui/Title.tscn"):
		await get_tree().process_frame
		e2 += get_process_delta_time()
		_auto_cine()
	_p("Capítulo 7 completado: %s · final=%s · aviso=%s · doc=%s · en título=%s" % [str(CampaignManager.is_completed(7)), str(GameState.flags.get("ch7_final", "")), CampaignManager.title_notice, str("doc_ace_emision" in GameState.documents), str(level() != null and level().scene_file_path == "res://scenes/ui/Title.tscn")])


## Derribo desde gárgola en el 7A: con un francotirador disparando a mitad
## del derribo, interrumpido a la fuerza y sin Batman (red de seguridad), el
## secuaz siempre queda abatido y cuenta en el objetivo.
func _run_derribo7() -> void:
	skip_cine = true
	GameState.flags["ch7a_cp"] = 2
	_load_level("res://scenes/chapters/Chapter7_Perimeter.tscn")
	await _secs(2.0)
	await _wait_free()
	var L: Node = level()
	var pl: PlayerController = L.get("player")
	var sn: Array = L.get("snipers")
	var garg: Gargoyle = null
	for g in get_tree().get_nodes_in_group("perches"):
		if g is Gargoyle and absf((g as Node2D).global_position.x - 4300.0) < 1.0:
			garg = g
	# 1) desde la gárgola sobre el francotirador 1; otro le dispara a mitad
	var t1: Thug = sn[0]
	pl.perch_node = garg
	pl.global_position = garg.land_position()
	pl.call("_set_state", PlayerController.S.PERCH)
	await _secs(0.2)
	pl.call("_start_takedown", t1, true)
	await _secs(0.3)
	var hit: bool = pl.receive_attack(18, sn[1], "bullet")
	await _secs(0.8)
	_p("derribo desde gárgola + disparo a mitad: disparo aceptado=%s · abatido=%s · estado jugador=%d" % [str(hit), str(t1.is_down()), pl.state])
	# 2) derribo interrumpido a la fuerza (p. ej. una cinemática)
	var t2: Thug = sn[1]
	pl.global_position = t2.global_position + Vector2(-150, -300)
	pl.call("_start_takedown", t2, true)
	await _secs(0.2)
	pl.call("_set_state", PlayerController.S.HURT)
	await _secs(0.3)
	_p("derribo interrumpido: abatido=%s" % str(t2.is_down()))
	# 3) red de seguridad del enemigo: derribo empezado sin Batman
	var t3: Thug = sn[2]
	t3.begin_takedown(pl)
	await _secs(2.0)
	_p("derribo sin completar (red de seguridad): abatido=%s" % str(t3.is_down()))
	var t4: Thug = sn[3]
	t4.knockout(false)
	await _secs(0.5)
	_p("objetivo: '%s' · fase=%d" % [MissionManager.current_detail, int(L.get("stage"))])


## Tres perfiles gráficos en caliente desde el menú de pausa: resolución
## interna del mundo, luces, sombras, partículas, niebla, MSAA, HUD y control.
func _run_perfiles() -> void:
	var p0: int = GameState.gfx_profile()
	var manual0: bool = bool(GameState.settings.get("gfx_manual", false))
	_p("adaptador: '%s' (ahora: '%s') · software=%s · auto=%s" % [GameState.gpu_name, RenderingServer.get_video_adapter_name(), str(GameState.software_renderer), str(GameState.gfx_auto)])
	# autodetección simulada: rasterizadores por CPU y GPU real
	for adapter in ["llvmpipe (LLVM 15.0.7, 256 bits)", "ANGLE (Google, Vulkan 1.3.0 (SwiftShader Device (Subzero)), SwiftShader driver)", "Microsoft Basic Render Driver", "NVIDIA GeForce RTX 2060"]:
		GameState.settings["gfx_manual"] = false
		GameState.call("_autodetect_gfx", adapter)
		_p("autodetección '%s' → %s (auto=%s)" % [adapter, GameState.gfx_name(), str(GameState.gfx_auto)])
	GameState.settings["gfx_manual"] = true
	GameState.settings["gfx_profile"] = GameState.GFX_MEDIO
	GameState.call("_autodetect_gfx", "llvmpipe")
	_p("autodetección con elección manual (Medio) en llvmpipe → %s" % GameState.gfx_name())
	GameState.set_gfx_profile(GameState.GFX_ALTO, false)
	var sc: String = String(args.get("escena", "res://scenes/chapters/Chapter4_Docks.tscn"))
	_load_level(sc)
	await _secs(2.0)
	await _wait_free()
	var L: Node = level()
	var host: RenderHost = get_tree().current_scene as RenderHost
	var pm: PauseMenu = L.get("pause_menu")
	pm.open()
	await _secs(0.3)
	var toggles: Array = pm.find_children("*", "GraphicsToggle", true, false)
	_p("selectores en pausa: %d" % toggles.size())
	for k in 4:
		var p: int = GameState.gfx_profile()
		var lights_on: int = 0
		var shadows: int = 0
		var parts: int = 0
		var fog_vis: int = 0
		for n in L.find_children("*", "Light2D", true, false):
			if (n as Light2D).enabled:
				lights_on += 1
			if (n as Light2D).shadow_enabled:
				shadows += 1
		for n in L.find_children("*", "CPUParticles2D", true, false):
			parts += (n as CPUParticles2D).amount
		for n in get_tree().get_nodes_in_group("gfx_shaders"):
			if String(n.get_meta("gfx_shader", "")).ends_with("fog.gdshader") and (n as CanvasItem).visible:
				fog_vis += 1
		var hud: Node = L.get("hud")
		_p("perfil %s: mundo=%s luces=%d sombras=%d partículas=%d niebla=%d msaa=%d hud=%s texto='%s' fps=%d" % [GameState.gfx_name(), str(host.viewport.size), lights_on, shadows, parts, fog_vis, int(get_tree().root.msaa_2d), str(hud != null and is_instance_valid(hud) and hud.is_inside_tree()), (toggles[0] as Button).text.strip_edges() if toggles.size() > 0 else "-", Engine.get_frames_per_second()])
		await shot("perfil_%d_pausa" % p)
		if k < 3 and toggles.size() > 0:
			(toggles[0] as Button).pressed.emit()
			await _secs(0.4)
	pm.close()
	await _secs(0.3)
	var pl: PlayerController = L.get("player")
	var x0: float = pl.global_position.x
	Input.action_press("move_right")
	await _secs(0.6)
	Input.action_release("move_right")
	_p("control tras cambiar perfiles: pausa=%s avance=%.0f px" % [str(get_tree().paused), pl.global_position.x - x0])
	await shot("perfil_juego")
	GameState.settings["gfx_manual"] = manual0
	GameState.set_gfx_profile(p0, manual0)


## Física de la capa con FPS bajos: Batman cambia de sentido corriendo a
## 10, 15 y 60 FPS y la capa nunca supera su longitud anatómica.
func _run_capa() -> void:
	_load_level(String(args.get("escena", "res://scenes/chapters/Chapter4_Docks.tscn")))
	await _secs(2.0)
	await _wait_free()
	var pl: PlayerController = level().get("player")
	var rig: HeroRig = pl.rig as HeroRig
	if rig == null:
		_p("ERROR: el jugador no lleva HeroRig")
		return
	var limit: float = (HeroRig.CAPE_N - 1) * rig.max_segment_length + 0.01
	for fps in [10.0, 15.0, 20.0, 60.0]:
		var dt: float = 1.0 / fps
		var worst: float = 0.0
		var x: float = pl.global_position.x
		for f in int(fps * 4.0):
			# carrera de 520 px/s con cambio de sentido cada 0,7 s
			var dir: float = 1.0 if fmod(f * dt, 1.4) < 0.7 else -1.0
			x += dir * 520.0 * dt
			pl.global_position.x = x
			rig.facing = int(dir)
			rig.call("_update_extra", dt)
			worst = maxf(worst, rig.cape_length())
		_p("capa a %d FPS: longitud máx=%.1f px (límite %.1f) → %s" % [int(fps), worst, limit, "OK" if worst <= limit else "ESTIRADA"])
	await shot("capa")


## Modo Rendimiento en las tres escenas del Capítulo 7: sin sombras ni errores.
func _run_c7_low() -> void:
	var low0: bool = GameState.low_gfx()
	GameState.set_low_gfx(true)
	for sc in ["res://scenes/chapters/Chapter7_Perimeter.tscn", "res://scenes/chapters/Chapter7_Tower.tscn", "res://scenes/chapters/Chapter7_Showdown.tscn"]:
		_load_level(sc)
		await _secs(2.5)
		var lights: int = 0
		var shadows: int = 0
		var parts: int = 0
		for n in get_tree().current_scene.find_children("*", "Light2D", true, false):
			lights += 1
			if (n as Light2D).shadow_enabled:
				shadows += 1
		for n in get_tree().current_scene.find_children("*", "CPUParticles2D", true, false):
			parts += (n as CPUParticles2D).amount
		_p("bajo %s: luces=%d sombras=%d partículas=%d fps=%d" % [sc.get_file(), lights, shadows, parts, Engine.get_frames_per_second()])
	GameState.set_low_gfx(low0)


## Continuar desde cada punto de control del Capítulo 7.
func _run_cp7() -> void:
	skip_cine = true
	var cases := [["ch7a_cp", 2, 0, "res://scenes/chapters/Chapter7_Perimeter.tscn"], ["ch7a_cp", 3, 0, "res://scenes/chapters/Chapter7_Perimeter.tscn"],
		["ch7b_cp", 2, 1, "res://scenes/chapters/Chapter7_Tower.tscn"], ["ch7b_cp", 3, 1, "res://scenes/chapters/Chapter7_Tower.tscn"],
		["ch7c_cp", 1, 2, "res://scenes/chapters/Chapter7_Showdown.tscn"], ["ch7c_cp", 2, 2, "res://scenes/chapters/Chapter7_Showdown.tscn"],
		["ch7c_cp", 3, 2, "res://scenes/chapters/Chapter7_Showdown.tscn"]]
	for c in cases:
		CampaignManager.start_chapter(7, int(c[2]))
		await _wait_scene(String(c[3]))
		await _wait_free()
		GameState.flags[String(c[0])] = int(c[1])
		CampaignManager.save_checkpoint()
		var old: Node = level()
		CampaignManager.continue_campaign()
		var e: float = 0.0
		while e < 20.0 and (level() == null or level() == old):
			await get_tree().process_frame
			e += get_process_delta_time()
		await _secs(2.0)
		var L: Node = level()
		var p: Node2D = L.get("player")
		_p("%s=%d -> etapa=%d · pos=%s · objetivo=%s · cinemática=%s" % [String(c[0]), int(c[1]), int(L.get("stage")), str(Vector2i(p.global_position)), MissionManager.current_detail, str(CinematicManager.active)])
	for k in ["ch7a_cp", "ch7b_cp", "ch7c_cp"]:
		GameState.flags.erase(k)
	CampaignManager.save_checkpoint()

## Arreglos del Cap. 7: visor semántico, abatidos inertes, ácido y escalera de la salida.
func _run_det7() -> void:
	skip_cine = true
	GameState.flags.erase("ch7a_cp")
	CampaignManager.start_chapter(7, 0)
	await _wait_scene("res://scenes/chapters/Chapter7_Perimeter.tscn")
	await _wait_free()
	var L: Node = level()
	var p: PlayerController = L.get("player")
	var hud: Node = L.get("hud")
	# visor: capturas del patio con las pistas y el rastreo
	p.global_position = Vector2(1500.0, 0)
	GameState.set_detective(true)
	await _secs(0.8)
	_p("contador del visor: '%s'" % String(hud.get("det_counter")))
	await shot("det7_patio")
	p.global_position = Vector2(2400.0, 0)
	await _secs(0.6)
	await shot("det7_patio_cable")
	GameState.set_detective(false)
	# abatido: queda inerte y no se mueve aunque cambie la etapa
	var y1: Thug = (L.get("yard") as Array)[0]
	y1.knockout(false)
	await _secs(2.0)
	var pos0: Vector2 = y1.global_position
	_p("abatido: física activa=%s · KO=%s" % [str(y1.is_physics_processing()), str(y1.is_down())])
	# un enemigo en el canal de ácido queda eliminado al instante
	var s1: Thug = (L.get("snipers") as Array)[0]
	_p("francotiradores en sus azoteas: %s · activos=%s · límites x=[%d, %d]" % [str((L.get("snipers") as Array).map(func(t): return int(t.global_position.y))), str(s1.is_physics_processing()), int(s1.nav_min_x), int(s1.nav_max_x)])
	s1.global_position = Vector2(4700.0, -6.0)
	await _secs(1.0)
	_p("francotirador en el canal: abatido=%s · visible=%s" % [str(s1.is_down()), str(s1.visible)])
	# las pistas disparan la deducción y el cambio de etapa: el abatido sigue en su sitio
	for c in L.get("clues"):
		(c as InteractableTypes.Clue).interact(p)
	await _secs(3.0)
	_press(hud, "La sobrecarga")
	await _secs(0.5)
	await _wait_free(40.0)
	_p("tras las pistas: etapa=%d · abatido desplazado=%.1f px · física=%s" % [int(L.get("stage")), y1.global_position.distance_to(pos0), str(y1.is_physics_processing())])
	# 7B: la escalera metálica hasta la compuerta
	GameState.flags.erase("ch7b_cp")
	CampaignManager.start_chapter(7, 1)
	await _wait_scene("res://scenes/chapters/Chapter7_Tower.tscn")
	await _wait_free()
	L = level()
	p = L.get("player")
	for e in L.get("guards"):
		(e as Thug).knockout(true)
	await _secs(0.6)
	await _wait_free(40.0)
	p.global_position = Vector2(float(L.get("DOOR_X")) + 400.0, 0)
	GameState.set_detective(true)
	await _secs(0.6)
	await shot("det7_torre_visor")
	p.global_position = Vector2(3150.0, -704.0)
	await _secs(0.6)
	await shot("det7_valvulas")
	GameState.set_detective(false)
	p.global_position = Vector2(2700.0, -1754.0)
	p.velocity = Vector2.ZERO
	await _secs(0.4)
	Input.action_press("move_left")
	var e: float = 0.0
	while e < 8.0 and not (p.is_on_floor() and p.global_position.y <= -2040.0):
		if p.is_on_floor():
			await _tap("jump")
		await get_tree().process_frame
		e += get_process_delta_time()
	Input.action_release("move_left")
	await _secs(0.3)
	_p("escalera a la compuerta: llega=%s en %.1fs · pos=%s" % [str(p.global_position.y <= -2040.0), e, str(Vector2i(p.global_position))])
	for v in L.get("valves"):
		if v.get("real"):
			v.call("hit_by_disc", (v as Node2D).global_position - Vector2(60, 0), (v as Node2D).global_position + Vector2(60, 0))
	await _secs(0.6)
	p.global_position = Vector2(float(L.get("EXIT_X")) + 120.0, float(L.get("EXIT_Y")))
	await _secs(0.6)
	var ep: StoryPoint = L.get("exit_point")
	_p("compuerta: abierta=%s · alcanzable=%s" % [str((L.get("exit_door") as Node).get("open")), str(ep.can_interact(p))])
	await shot("det7_compuerta")
	# 7C: rastreo de los nodos hacia la cabina
	GameState.flags.erase("ch7c_cp")
	CampaignManager.start_chapter(7, 2)
	await _wait_scene("res://scenes/chapters/Chapter7_Showdown.tscn")
	await _wait_free()
	L = level()
	p = L.get("player")
	p.global_position = Vector2(1700.0, 0)
	GameState.set_detective(true)
	await _secs(0.8)
	await shot("det7_pasarela_visor")
	GameState.set_detective(false)

## Continuar desde cada punto de control del Capítulo 6.
func _run_cp6() -> void:
	skip_cine = true
	var cases := [["ch6a_cp", 2, 0, "res://scenes/chapters/Chapter6_Precinct.tscn"], ["ch6a_cp", 3, 0, "res://scenes/chapters/Chapter6_Precinct.tscn"],
		["ch6b_cp", 2, 1, "res://scenes/chapters/Chapter6_Lair.tscn"], ["ch6b_cp", 3, 1, "res://scenes/chapters/Chapter6_Lair.tscn"],
		["ch6b_cp", 4, 1, "res://scenes/chapters/Chapter6_Lair.tscn"], ["ch6c_cp", 1, 2, "res://scenes/chapters/Chapter6_Escape.tscn"],
		["ch6c_cp", 2, 2, "res://scenes/chapters/Chapter6_Escape.tscn"]]
	for c in cases:
		CampaignManager.start_chapter(6, int(c[2]))
		await _wait_scene(String(c[3]))
		await _wait_free()
		GameState.flags[String(c[0])] = int(c[1])
		CampaignManager.save_checkpoint()
		var old: Node = level()
		CampaignManager.continue_campaign()
		var e: float = 0.0
		while e < 20.0 and (level() == null or level() == old):
			await get_tree().process_frame
			e += get_process_delta_time()
		await _secs(2.0)
		await _wait_free(3.0)
		var L: Node = level()
		var p: PlayerController = L.get("player")
		_p("%s=%d -> etapa=%d · pos=%s · objetivo=%s · cinemática=%s" % [String(c[0]), int(c[1]), int(L.get("stage")), str(Vector2i(p.global_position)), MissionManager.current_detail, str(CinematicManager.active)])
		GameState.flags.erase(String(c[0]))


# =================================================================== Capítulo 8

func _run_8a() -> void:
	skip_cine = args.get("ver", "") == ""
	GameState.flags.erase("ch8a_cp")
	CampaignManager.start_chapter(8, 0)
	await _wait_scene("res://scenes/chapters/Chapter8_Epilogue.tscn")
	await _wait_free()
	var L: Node = level()
	var p: PlayerController = L.get("player")
	_p("8A etapa=%d · objetivo=%s · sin capucha=%s" % [int(L.get("stage")), MissionManager.current_detail, str((p.rig as HeroRig).unmasked)])
	await shot("8a_llegada")
	var pts: Dictionary = L.get("points")
	var cave: Dictionary = L.get("cave")
	# vitrina de trofeos
	p.global_position = Vector2((pts["vitrina"] as Node2D).global_position.x - 120.0, 0)
	await _secs(0.5)
	(pts["vitrina"] as StoryPoint).interact(p)
	await _secs(0.3)
	await _wait_free()
	_p("vitrina: módulo de Enygma colocado=%s · %s" % [str(cave["trophy"].get("module_in")), MissionManager.current_detail])
	await shot("8a_vitrina")
	# armería
	p.global_position = Vector2((pts["armeria"] as Node2D).global_position.x - 120.0, 0)
	await _secs(0.4)
	(pts["armeria"] as StoryPoint).interact(p)
	await _secs(0.3)
	await _wait_free()
	await shot("8a_armeria")
	# simulador: primero se aborta (integridad baja) y luego se completa
	var sim: CombatSimulator = L.get("sim")
	(pts["simulador"] as StoryPoint).interact(p)
	await _secs(0.3)
	await _wait_free()
	await _secs(1.2)
	_p("simulador activo=%s · ronda=%d · hologramas=%d" % [str(sim.active), sim.round_n, sim.foes.size()])
	await shot("8a_simulador")
	GameState.health = 10
	await _secs(0.4)
	_p("integridad baja -> abortada=%s · salud=%d · punto reactivado=%s" % [str(not sim.active), GameState.health, str((pts["simulador"] as StoryPoint).enabled)])
	(pts["simulador"] as StoryPoint).interact(p)
	await _secs(0.3)
	await _wait_free()
	for r in 2:
		var t: float = 0.0
		while sim.foes.is_empty() and t < 4.0:
			await _secs(0.1)
			t += 0.1
		for e in sim.foes:
			(e as Thug).knockout(false)
		await _secs(0.6)
		_p("ronda %d superada · activo=%s" % [r + 1, str(sim.active)])
	await _secs(0.5)
	_p("recorrido: vistos=%d · etapa=%d · objetivo=%s" % [(L.get("seen") as Dictionary).size(), int(L.get("stage")), MissionManager.current_detail])
	# Batcomputadora: el ego de Nygma y el cierre del expediente
	(pts["ordenador"] as StoryPoint).interact(p)
	await _secs(0.3)
	await _wait_free()
	var ui: Control = L.get("case_ui")
	_p("expediente abierto: %s" % str(ui != null))
	await shot("8a_expediente")
	if ui != null:
		ui.call("_seal", 0)
		await _secs(0.3)
		await shot("8a_sello")
		ui.call("solve")
	await _secs(1.6)
	var chained: bool = await _wait_scene("res://scenes/chapters/Chapter8_Dawn.tscn", 40.0)
	_p("8A -> 8B automático: %s · capítulo=%d · parte=%d" % [str(chained), CampaignManager.current_chapter, CampaignManager.current_part])


func _run_8b(chained: bool = false) -> void:
	skip_cine = args.get("ver", "") == ""
	if not chained:
		CampaignManager.start_chapter(8, 1)
		await _wait_scene("res://scenes/chapters/Chapter8_Dawn.tscn")
	await _wait_free()
	var L: Node = level()
	var p: PlayerController = L.get("player")
	_p("8B etapa=%d · objetivo=%s" % [int(L.get("stage")), MissionManager.current_detail])
	await shot("8b_estudio")
	var pp: StoryPoint = L.get("portrait_point")
	p.global_position = Vector2(pp.global_position.x - 80.0, 0)
	await _secs(0.4)
	pp.interact(p)
	await _secs(0.4)
	await _wait_free()
	await shot("8b_retrato")
	p.global_position = Vector2(float(ManorKit.LIBRARY_END) - 500.0, 0)
	await _secs(0.6)
	await shot("8b_biblioteca")
	p.global_position = Vector2(float(ManorKit.VISTA_X) + 600.0, 0)
	await _secs(0.5)
	Input.action_press("move_left")
	await _secs(0.8)
	Input.action_release("move_left")
	var e: float = 0.0
	var final_shot: bool = false
	while e < 90.0 and level() != null and level().scene_file_path == "res://scenes/chapters/Chapter8_Dawn.tscn":
		await get_tree().process_frame
		e += get_process_delta_time()
		_auto_cine()
		if not is_instance_valid(L):
			break
		if not final_shot and CinematicManager.get("_choosing"):
			final_shot = true
			await shot("8b_acertijo")
	var cs: CreditsScreen = await _wait_credits()
	# el guardado en disco ya debe tener la campaña completada ANTES de los créditos
	var cfg := ConfigFile.new()
	cfg.load(CampaignManager.SAVE_PATH)
	_p("guardado antes de los créditos: completados=%s · modo libre=%s" % [str(cfg.get_value("campana", "completed", [])), str(cfg.get_value("campana", "free_roam", false))])
	_p("Capítulo 8 completado: %s · acertijo=%s · Modo Libre=%s" % [str(CampaignManager.is_completed(8)), str(GameState.flags.get("ch8_acertijo", "-")), str(CampaignManager.is_free_roam_unlocked())])
	if cs == null:
		return
	await _secs(4.0)
	await shot("8b_creditos")
	cs.skip()
	await _secs(1.4)
	await shot("8b_eleccion")
	_p("panel tras la historia: %s" % str(_button_texts(cs)))
	if args.get("salida", "") == "menu":
		cs.choose_menu()
		await _secs(2.0)
		var ts: Node = get_tree().current_scene
		var cont_txt := ""
		if ts != null:
			for bt in ts.find_children("*", "Button", true, false):
				if String((bt as Button).text).begins_with("Continuar"):
					cont_txt = (bt as Button).text
		_p("salir al menú: en título=%s · '%s'" % [str(ts != null and ts.scene_file_path == "res://scenes/ui/Title.tscn"), cont_txt])
		await shot("8_titulo")
	else:
		cs.choose_free_roam()
		await _wait_scene("res://scenes/levels/FreeRoam.tscn")
		await _wait_free()
		var fr: Node = level()
		_p("permanecer en Modo Libre: zona=%s · inicio=%s · x=%d" % [str(fr.get("zone")), str(fr.get("start_zone")), int((fr.get("player") as Node2D).global_position.x)])
		await shot("8b_libre_cueva")


func _wait_credits(max_t: float = 20.0) -> CreditsScreen:
	var e: float = 0.0
	while e < max_t:
		await get_tree().process_frame
		e += get_process_delta_time()
		var cs: Node = get_tree().current_scene
		if cs is CreditsScreen:
			await _secs(0.4)
			return cs as CreditsScreen
	_p("ERROR: no se llegó a Credits.tscn")
	return null


func _button_texts(n: Node) -> Array:
	var out: Array = []
	for bt in n.find_children("*", "Button", true, false):
		if (bt as Button).visible:
			out.append((bt as Button).text)
	return out


## Vitrina NS-9: Bruce de pie junto al traje (escala 1:1) en la Batcueva.
func _run_vitrina() -> void:
	skip_cine = true
	if args.has("perfil"):
		GameState.settings["gfx_profile"] = clampi(int(args["perfil"]), 0, 2)
		GameState.apply_settings()
	if not CampaignManager.is_completed(8):
		CampaignManager.completed.append(8)
	CampaignManager.start_free_roam("cave")
	await _wait_scene("res://scenes/levels/FreeRoam.tscn")
	await _wait_free()
	var L: Node = level()
	var p: PlayerController = L.get("player")
	var case_: BatcaveKit.ArmoryCase = (L.get("cave") as Dictionary)["armory"]
	p.global_position = Vector2(case_.global_position.x - 150.0, 0)
	p.facing = 1
	await _secs(1.2)
	var tex_h: float = (case_.SUIT_SOLE_PX - case_.SUIT_TOP_PX) * case_.suit.scale.y
	_p("vitrina: traje visible=%s · altura del traje=%.1f px · suela en y=%.1f" % [str(case_.suit.visible), tex_h, case_.suit.position.y + case_.SUIT_SOLE_PX * case_.suit.scale.y])
	await shot("vitrina_bruce")
	p.global_position = Vector2(case_.global_position.x + 150.0, 0)
	p.facing = -1
	await _secs(0.8)
	await shot("vitrina_otro_lado")
	case_.set_suit(false)
	await _secs(0.4)
	await shot("vitrina_vacia")
	case_.set_suit(true)


## Mapa táctico de Gotham: punto azul en Modo Libre (cueva / mansión), en el
## Bat-Ordenador y en varios capítulos; fichas de Thomas y Martha Wayne.
func _run_mapa() -> void:
	skip_cine = true
	if not CampaignManager.is_completed(8):
		CampaignManager.completed.append(8)
	CampaignManager.start_free_roam("cave")
	await _wait_scene("res://scenes/levels/FreeRoam.tscn")
	await _wait_free()
	var L: Node = level()
	var pm: PauseMenu = L.get("pause_menu")
	pm.open()
	await _secs(0.6)
	var maps: Array = pm.find_children("*", "GothamMap", true, false)
	var m: GothamMap = maps[0] if not maps.is_empty() else null
	_p("mapa en pausa=%s · ubicación=%s · punto=%s" % [str(m != null), m.here_label if m else "-", String(GothamMap.POIS[m.here][0]) if m and m.here >= 0 else "-"])
	await shot("mapa_libre_cueva")
	m.focus_poi(GothamMap.index_of("ace"))
	await _secs(0.3)
	await shot("mapa_ficha_ace")
	pm.close()
	await _secs(0.3)
	L.call("_set_zone", "manor", false)
	await _secs(0.3)
	_p("mansión -> %s" % str(GothamMap.current_spot()))
	# Bat-Ordenador: fichas y mapa
	L.call("_set_zone", "cave", false)
	await _secs(0.3)
	var pts: Dictionary = L.get("points")
	var p: PlayerController = L.get("player")
	p.global_position = Vector2((pts["ordenador"] as Node2D).global_position.x - 60.0, 0)
	(pts["ordenador"] as StoryPoint).interact(p)
	await _secs(0.6)
	var term: Node = L.get("terminal")
	term.call("show_tab", 1)
	await _secs(0.4)
	var names: Array = GameState.CHARACTERS.keys()
	_p("fichas=%d · thomas=%s · martha=%s" % [names.size(), str(names.has("Thomas Wayne")), str(names.has("Martha Wayne"))])
	term.call("_show_character", names.find("Martha Wayne"))
	await _secs(0.4)
	await shot("fichas_martha")
	term.call("_show_character", names.find("Thomas Wayne"))
	await _secs(0.3)
	await shot("fichas_thomas")
	term.call("show_tab", 3)
	await _secs(0.5)
	await shot("batordenador_mapa")
	term.call("close")
	await _secs(0.3)
	# capítulos
	for cp in [[1, 0], [1, 1], [4, 0], [7, 0]]:
		CampaignManager.start_chapter(cp[0], cp[1])
		await _secs(2.5)
		await _wait_free()
		var CL: Node = level()
		var cpm: PauseMenu = CL.get("pause_menu") if CL != null else null
		_p("cap %d.%d -> %s" % [cp[0], cp[1], str(GothamMap.current_spot())])
		if cpm != null:
			cpm.open()
			await _secs(0.5)
			await shot("mapa_cap%d_%d" % [cp[0], cp[1]])
			cpm.close()
			await _secs(0.2)


func _run_creditos() -> void:
	await _secs(1.0)
	CampaignManager.show_credits(false)
	var cs: CreditsScreen = await _wait_credits()
	if cs == null:
		return
	cs.skip()
	await _secs(1.4)
	await shot("creditos_menu")
	_p("créditos desde la portada: %s" % str(_button_texts(cs)))
	cs.choose_menu()
	await _secs(2.0)
	var ts: Node = get_tree().current_scene
	_p("volver al menú: en título=%s" % str(ts != null and ts.scene_file_path == "res://scenes/ui/Title.tscn"))
	var has_btn: bool = false
	if ts != null:
		for bt in ts.find_children("*", "Button", true, false):
			has_btn = has_btn or (bt as Button).text == "Créditos"
	_p("botón Créditos en la portada: %s" % str(has_btn))


func _run_libre() -> void:
	skip_cine = true
	if not CampaignManager.is_completed(8):
		CampaignManager.completed.append(8)
	CampaignManager.start_free_roam()
	await _wait_scene("res://scenes/levels/FreeRoam.tscn")
	await _wait_free()
	var L: Node = level()
	var pts: Dictionary = L.get("points")
	var p: PlayerController = L.get("player")
	_p("Modo Libre: zona=%s · identidad=%s · expedientes=%d/%d" % [L.get("zone"), L.get("identity"), GameState.documents.size(), GameState.DOCUMENTS.size()])
	await shot("libre_estudio")
	# recorrido por la mansión
	for k in ["escritorio", "vestidor", "retrato", "alfred", "galeria", "viaje", "familia", "vista"]:
		if k == "vestidor":
			continue
		p = L.get("player")
		p.global_position = Vector2((pts[k] as Node2D).global_position.x - 90.0, 0)
		p.facing = 1
		await _secs(0.5)
		if k in ["retrato", "alfred", "vista", "familia"]:
			(pts[k] as StoryPoint).interact(p)
			await _secs(0.2)
			if k == "alfred" or k == "retrato":
				var t0: float = 0.0
				while CinematicManager.active and t0 < 2.0:
					await get_tree().process_frame
					t0 += get_process_delta_time()
				await shot("libre_" + k)
				await _wait_free()
			else:
				await _secs(0.4)
		await shot("libre_" + k + "_zona")
	_p("lluvia en la terraza visible=%s" % str((L.get("rain") as CPUParticles2D).visible))
	# Alfred: las líneas rotan
	var a0: int = int(L.get("_alfred_i"))
	(pts["alfred"] as StoryPoint).interact(L.get("player"))
	await _wait_free()
	_p("Alfred: conversación %d -> %d" % [a0, int(L.get("_alfred_i"))])
	# bajar a la Batcueva por el reloj
	p = L.get("player")
	p.global_position = Vector2((pts["reloj"] as Node2D).global_position.x - 60.0, 0)
	await _secs(0.3)
	(pts["reloj"] as StoryPoint).interact(p)
	await _secs(1.6)
	_p("reloj -> zona=%s · x=%.0f · límites cámara %d..%d" % [L.get("zone"), (L.get("player") as Node2D).global_position.x, int((L.get("camera") as Camera2D).limit_left), int((L.get("camera") as Camera2D).limit_right)])
	await shot("libre_cueva")
	# Bat-Ordenador
	p = L.get("player")
	p.global_position = Vector2((pts["ordenador"] as Node2D).global_position.x - 60.0, 0)
	await _secs(0.4)
	(pts["ordenador"] as StoryPoint).interact(p)
	await _secs(0.6)
	var term: Node = L.get("terminal")
	_p("Bat-Ordenador abierto=%s" % str(term != null))
	await shot("libre_batordenador_capitulos")
	term.call("show_tab", 1)
	await _secs(0.5)
	await shot("libre_batordenador_personajes")
	term.call("_show_character", 8)
	await _secs(0.3)
	await shot("libre_batordenador_nygma")
	term.call("show_tab", 2)
	await _secs(0.4)
	await shot("libre_batordenador_casos")
	term.call("close")
	await _secs(0.3)
	_p("Bat-Ordenador cerrado=%s · control=%s" % [str(L.get("terminal") == null), str(not bool(L.get("busy")))])
	# armería: ponerse el traje
	p = L.get("player")
	p.global_position = Vector2((pts["armeria"] as Node2D).global_position.x - 60.0, 0)
	await _secs(0.3)
	(pts["armeria"] as StoryPoint).interact(p)
	await _secs(1.0)
	p = L.get("player")
	_p("armería -> identidad=%s · perfil=%s · gadgets=%s" % [L.get("identity"), p.profile, str(GameState.usable_gadgets)])
	await shot("libre_traje")
	# simulador
	(pts["simulador"] as StoryPoint).interact(p)
	await _secs(1.4)
	var sim: CombatSimulator = L.get("sim")
	await shot("libre_simulador")
	for r in 3:
		var t: float = 0.0
		while sim.foes.is_empty() and t < 4.0:
			await _secs(0.1)
			t += 0.1
		for e in sim.foes:
			(e as Thug).knockout(false)
		await _secs(0.6)
	_p("simulador libre completado: activo=%s · punto=%s" % [str(sim.active), str((pts["simulador"] as StoryPoint).enabled)])
	# subir a la mansión como Batman y volver a cambiar de identidad
	p = L.get("player")
	p.global_position = Vector2((pts["ascensor"] as Node2D).global_position.x - 40.0, 0)
	await _secs(0.3)
	(pts["ascensor"] as StoryPoint).interact(p)
	await _secs(2.0)
	_p("ascensor -> zona=%s" % L.get("zone"))
	p = L.get("player")
	p.global_position = Vector2((pts["vestidor"] as Node2D).global_position.x - 40.0, 0)
	await _secs(0.3)
	(pts["vestidor"] as StoryPoint).interact(p)
	await _secs(1.0)
	_p("vestidor -> identidad=%s" % L.get("identity"))
	await shot("libre_bruce_vuelta")
	# rejugar un capítulo desde el Bat-Ordenador
	p = L.get("player")
	p.global_position = Vector2((pts["reloj"] as Node2D).global_position.x - 60.0, 0)
	(pts["reloj"] as StoryPoint).interact(p)
	await _secs(1.6)
	p = L.get("player")
	p.global_position = Vector2((pts["ordenador"] as Node2D).global_position.x - 60.0, 0)
	await _secs(0.3)
	(pts["ordenador"] as StoryPoint).interact(p)
	await _secs(0.4)
	(L.get("terminal") as Node).emit_signal("chapter_chosen", 3)
	var ok: bool = await _wait_scene("res://scenes/chapters/Chapter3_WayneTower.tscn", 20.0)
	_p("rejugar Capítulo 3 desde el Bat-Ordenador: %s" % str(ok))


## Rendimiento: Capítulo 8 y Modo Libre en los tres perfiles (con ventana).
func _run_c8_perf() -> void:
	var p0: int = GameState.gfx_profile()
	var manual0: bool = bool(GameState.settings.get("gfx_manual", false))
	if not CampaignManager.is_completed(8):
		CampaignManager.completed.append(8)
	skip_cine = true
	for prof in [GameState.GFX_ALTO, GameState.GFX_MEDIO, GameState.GFX_AULA]:
		GameState.set_gfx_profile(prof, false)
		for sc in ["res://scenes/chapters/Chapter8_Epilogue.tscn", "res://scenes/chapters/Chapter8_Dawn.tscn", "res://scenes/levels/FreeRoam.tscn"]:
			_load_level(sc)
			await _secs(1.5)
			await _wait_free()
			var L: Node = level()
			var pl: PlayerController = L.get("player")
			var xs: Array = [pl.global_position.x]
			if sc.ends_with("FreeRoam.tscn"):
				xs = [600.0, 2400.0, 4200.0, 6300.0]
			var worst: float = 999.0
			var sum: float = 0.0
			var n: int = 0
			for x in xs:
				pl = L.get("player")
				pl.global_position = Vector2(float(x), 0)
				await _secs(1.2)
				var f: float = Engine.get_frames_per_second()
				worst = minf(worst, f)
				sum += f
				n += 1
			if sc.ends_with("FreeRoam.tscn"):
				L.call("_travel", "cave")
				await _secs(1.6)
				for x in [12300.0, 13600.0, 14600.0, 15400.0]:
					pl = L.get("player")
					pl.global_position = Vector2(x, 0)
					await _secs(1.2)
					var f2: float = Engine.get_frames_per_second()
					worst = minf(worst, f2)
					sum += f2
					n += 1
			var lights: int = 0
			for l in L.find_children("*", "Light2D", true, false):
				if (l as Light2D).enabled:
					lights += 1
			_p("perfil %s · %s · fps medio %.0f · peor %.0f · luces activas %d" % [GameState.gfx_name(), sc.get_file().get_basename(), sum / maxf(1.0, float(n)), worst, lights])
			await shot("perf_%d_%s" % [prof, sc.get_file().get_basename()])
	GameState.settings["gfx_manual"] = manual0
	GameState.set_gfx_profile(p0, manual0)


## Traje definitivo en el Batman jugable: fila de HeroRig en las poses de
## animación (reposo, guardia, caminar, correr, sigilo, planeo, puñetazo,
## batgarra) y las 4 fases de montaje del Capítulo 3B, sobre fondo neutro.
## Acepta perfil=0|1|2 (Alto, Medio, Aula).
func _run_batrig() -> void:
	if args.has("perfil"):
		GameState.settings["gfx_profile"] = clampi(int(args["perfil"]), 0, 2)
		GameState.apply_settings()
	var root := Node2D.new()
	var bg := ColorRect.new()
	bg.color = Color("#1c222b")
	bg.position = Vector2(-2000, -1200)
	bg.size = Vector2(4000, 2400)
	root.add_child(bg)
	var floor_ := ColorRect.new()
	floor_.color = Color("#0d1015")
	floor_.position = Vector2(-2000, 0)
	floor_.size = Vector2(4000, 400)
	root.add_child(floor_)
	var cam := Camera2D.new()
	cam.zoom = Vector2(1.25, 1.25)
	cam.position = Vector2(0, -200)
	root.add_child(cam)
	var poses := [
		{"lean": 0.05, "head": -0.02, "l_sh": -0.12, "l_el": 0.3, "r_sh": 0.1, "r_el": 0.4, "l_hip": 0.1, "l_knee": 0.12, "r_hip": -0.08, "r_knee": 0.08, "drop": 0.0},
		{"lean": 0.2, "head": -0.1, "l_sh": 0.55, "l_el": 1.9, "r_sh": 0.35, "r_el": 2.1, "l_hip": 0.38, "l_knee": 0.5, "r_hip": -0.28, "r_knee": 0.35, "drop": 0.0},
		{"lean": 0.1, "head": -0.05, "l_sh": -0.32, "l_el": 0.4, "r_sh": 0.32, "r_el": 0.4, "l_hip": 0.43, "l_knee": 0.1, "r_hip": -0.33, "r_knee": 0.55, "drop": 0.0},
		{"lean": 0.3, "head": -0.15, "l_sh": -0.72, "l_el": 1.4, "r_sh": 0.72, "r_el": 1.4, "l_hip": 0.92, "l_knee": 0.25, "r_hip": -0.62, "r_knee": 0.81, "drop": 0.0},
		{"lean": 0.78, "head": -0.53, "l_sh": -0.63, "l_el": 0.25, "r_sh": -0.1, "r_el": 0.2, "l_hip": 0.75, "l_knee": 2.15, "r_hip": 1.1, "r_knee": 2.2, "drop": 0.0},
		{"lean": 1.3, "head": -0.78, "l_sh": -3.85, "l_el": 0.3, "r_sh": -3.05, "r_el": 0.2, "l_hip": -1.15, "l_knee": 0.25, "r_hip": -1.3, "r_knee": 0.1, "drop": -60.0},
		{"lean": 0.32, "r_sh": 1.55, "r_el": 0.05, "l_sh": 0.35, "l_el": 1.9, "l_hip": 0.5, "l_knee": 0.45, "r_hip": -0.35, "r_knee": 0.25},
		{"lean": 0.08, "head": -0.3, "r_sh": 2.5, "r_el": 0.45, "l_sh": -0.5, "l_el": 0.7, "l_hip": 0.4, "l_knee": 0.6, "r_hip": -0.05, "r_knee": 0.3},
		{"lean": -0.05, "head": 0.0, "r_sh": 2.55, "r_el": 1.0, "l_sh": 0.6, "l_el": 1.4, "l_hip": 0.4, "l_knee": 0.5, "r_hip": -0.3, "r_knee": 0.3},
	]
	var rigs_: Array = []
	for i in poses.size():
		var rg := HeroRig.new()
		rg.position = Vector2(-760 + i * 190, 0)
		rg.facing = 1
		if i == 4:
			rg.crouch = 1.0
		if i == 5:
			rg.glide = 1.0
		root.add_child(rg)
		rg.set_pose(poses[i], 30.0)
		rg.snap_pose()
		rigs_.append(rg)
	get_tree().root.add_child(root)
	cam.make_current()
	await _secs(1.5)
	await shot("batrig_poses")
	# fases de montaje del Capítulo 3B y Batman de espaldas
	for i in rigs_.size():
		var rg: HeroRig = rigs_[i]
		if i < 4:
			rg.build = i
			rg.reset_cape()
			rg.set_pose(poses[0], 30.0)
			rg.snap_pose()
		elif i == 4:
			rg.facing = -1
	await _secs(1.2)
	await shot("batrig_montaje")
	cam.zoom = Vector2(3.2, 3.2)
	cam.position = Vector2(-760 + 3 * 190 + 6, -110)
	await _secs(0.3)
	await shot("batrig_detalle")
	root.queue_free()


## Lectura del traje en escenarios oscuros (muelles con lluvia, Ace Chemicals):
## Batman corriendo y agachado en cada perfil gráfico (Alto, Medio, Aula).
func _run_batoscuro() -> void:
	for sc in ["res://scenes/chapters/Chapter4_Docks.tscn", "res://scenes/chapters/Chapter7_Perimeter.tscn"]:
		for prof in [0, 1, 2]:
			GameState.settings["gfx_profile"] = prof
			GameState.apply_settings()
			_load_level(sc)
			await _secs(2.0)
			await _wait_free()
			var pl: PlayerController = level().get("player")
			Input.action_press("run")
			Input.action_press("move_right")
			await _secs(0.9)
			var tag: String = "%s_p%d" % [sc.get_file().get_basename().to_lower(), prof]
			_p("%s fps=%d" % [tag, Engine.get_frames_per_second()])
			await shot(tag + "_corre")
			Input.action_release("run")
			Input.action_release("move_right")
			if prof == 0:
				Input.action_press("crouch_stealth")
				await _secs(0.8)
				await shot(tag + "_sigilo")
				Input.action_release("crouch_stealth")
			await _secs(0.2)


## Cámara acorazada de Lucius (3B): maniquí y planos del traje definitivo en
## cada fase del montaje, con el barrido de pintura a medias.
func _run_camara3b() -> void:
	skip_cine = true
	CampaignManager.start_chapter(3, 1)
	await _wait_scene("res://scenes/chapters/Chapter3_AppliedSciences.tscn")
	await _wait_free()
	var L: Node = level()
	var vault = L.get("vault")
	var cam: Camera2D = L.get("camera")
	cam.set("manual", true)
	cam.global_position = vault.global_position + Vector2(-20, -300)
	cam.zoom = Vector2(1.6, 1.6)
	vault.open = true
	for b in [0, 2]:
		vault.set_build(b)
		await _secs(1.4)
		await shot("camara3b_fase%d" % b)
	vault.set("_scan", 0.5)
	await _secs(0.2)
	await shot("camara3b_pintura")
	vault.set("_scan", -1.0)
	vault.set_build(3)
	await _secs(1.0)
	await shot("camara3b_terminado")
