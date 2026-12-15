extends CanvasLayer
## Resultados de la misión: evaluación híbrida (combate, construcciones,
## exploración, vuelo y objetivos), rango global y puntuación.

var level: Node


func _ready() -> void:
	layer = 45
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UI.theme()
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.03, 0.02, 0.0)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	create_tween().tween_property(dim, "color:a", 0.82, 0.6)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(900, 0)
	center.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	pc.add_child(v)
	var info_d: Dictionary = level.results_info()
	v.add_child(UI.label(String(info_d["title"]), 44, UI.GREEN))
	v.add_child(UI.label("%s · Dificultad: %s" % [String(info_d["sub"]), Game.DIFFICULTIES[Game.diff()]], 20, UI.DIM, true))
	var ev: Dictionary = level.evaluation()
	var sum: float = 0.0
	var i: int = 0
	for k in ev.keys():
		var val: float = clampf(float(ev[k]), 0.0, 1.0)
		sum += val
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 20)
		var l := UI.label(k, 28)
		l.custom_minimum_size = Vector2(330, 0)
		row.add_child(l)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(360, 18)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var fill := StyleBoxFlat.new()
		fill.bg_color = UI.GREEN
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(0.05, 0.18, 0.1)
		bar.add_theme_stylebox_override("fill", fill)
		bar.add_theme_stylebox_override("background", bg)
		bar.max_value = 1.0
		bar.value = 0.0
		row.add_child(bar)
		create_tween().tween_property(bar, "value", val, 0.6).set_delay(0.4 + i * 0.25)
		row.add_child(UI.label(level.rank_of(val), 34, Color(1, 1, 1)))
		v.add_child(row)
		i += 1
	var avg: float = sum / maxf(1.0, ev.size())
	var rank: String = level.rank_of(avg)
	var total: int = level.total_score()
	var improved: bool = Game.record_result(String(info_d["key"]), rank, total)
	if Game.mission == "sim" and not bool(Game.progress.get("proto_done", false)):
		Game.progress["proto_done"] = true
		Game.save_game()
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 40)
	var big := UI.label(rank, 120, UI.GREEN)
	hb.add_child(big)
	var info := VBoxContainer.new()
	info.add_child(UI.label("RANGO", 22, UI.DIM, true))
	info.add_child(UI.label("%d puntos%s" % [total, "  ·  ¡nuevo récord!" if improved else ""], 30))
	var mins: int = int(level.time_total) / 60
	info.add_child(UI.label("%d:%02d  ·  combo máx. x%d  ·  %d neutralizados" % [mins, int(level.time_total) % 60, level.combo_best, level.kills], 22, UI.DIM, true))
	hb.add_child(info)
	v.add_child(hb)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 20)
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	var first: Button = null
	if String(info_d.get("next", "")) != "":
		var nx := UI.button(String(info_d.get("next_label", "Continuar")), func() -> void:
			if info_d.has("next_mission"):
				Game.mission = String(info_d["next_mission"])
			Game.go(String(info_d["next"])))
		nx.custom_minimum_size.x = 300
		btns.add_child(nx)
		first = nx
	var replay: String = String(info_d["replay"])
	var again := UI.button("Repetir", func() -> void: Game.go(replay))
	again.custom_minimum_size.x = 300
	btns.add_child(again)
	if first == null:
		first = again
	var menu := UI.button("Menú principal", func() -> void: Game.go("res://scenes/Title.tscn"))
	menu.custom_minimum_size.x = 360
	btns.add_child(menu)
	v.add_child(btns)
	first.grab_focus.call_deferred()
