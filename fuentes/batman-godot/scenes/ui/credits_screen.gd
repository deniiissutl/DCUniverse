class_name CreditsScreen
extends Control
## Credits.tscn: créditos finales y, al terminar (o al saltarlos), panel de
## decisión. Tras completar el Capítulo 8 ofrece «Permanecer en Modo Libre» o
## «Salir al menú principal»; desde la portada solo «Volver al menú».
## El modo lo fija CampaignManager.show_credits(after_story).

const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")
const PANEL_BG := Color("#07080B")

var after_story: bool = false
var roll: CreditsRoll
var panel: Control
var free_button: Button
var menu_button: Button
var _chosen: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UIKit.theme()
	after_story = CampaignManager.credits_after_story
	GameState.in_level = false
	get_tree().paused = false
	var bg := ColorRect.new()
	bg.color = Color("#020305")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	AudioManager.set_music_state("explore")
	roll = CreditsRoll.new()
	add_child(roll)
	roll.finished.connect(_show_choice)


## Salta los créditos y muestra el panel (también lo usan las pruebas).
func skip() -> void:
	if is_instance_valid(roll):
		roll.skip()


func _show_choice() -> void:
	if is_instance_valid(roll):
		roll.queue_free()
		roll = null
	panel = Control.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.modulate.a = 0.0
	add_child(panel)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(center)
	var box := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = PANEL_BG
	st.border_color = GOLD
	st.set_border_width_all(2)
	st.set_content_margin_all(56.0)
	st.shadow_color = Color(0, 0, 0, 0.6)
	st.shadow_size = 24
	box.add_theme_stylebox_override("panel", st)
	box.custom_minimum_size = Vector2(980, 0)
	center.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(v)
	var logo: TextureRect = UIKit.logo(Vector2(150, 76), GOLD)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(logo)
	var title_text: String = "HISTORIA COMPLETADA · MODO LIBRE DESBLOQUEADO" if after_story else "BATMAN: BEGINS"
	var t: Label = UIKit.label(title_text, 34, GOLD, UIKit.title_font())
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var sub_text: String = "Puedes explorar libremente la Batcueva y la Mansión Wayne, consultar los expedientes y rejugar cualquier capítulo desde el Bat-Ordenador." \
		if after_story else "Gracias por jugar."
	var s: Label = UIKit.label(sub_text, 20, Color(0.78, 0.81, 0.85))
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.custom_minimum_size = Vector2(840, 0)
	v.add_child(s)
	var line := ColorRect.new()
	line.color = Color(GOLD.r, GOLD.g, GOLD.b, 0.35)
	line.custom_minimum_size = Vector2(0, 1)
	v.add_child(line)
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	if after_story:
		free_button = _make_button("PERMANECER EN MODO LIBRE", true)
		free_button.pressed.connect(choose_free_roam)
		row.add_child(free_button)
		menu_button = _make_button("SALIR AL MENÚ PRINCIPAL", false)
	else:
		menu_button = _make_button("VOLVER AL MENÚ", true)
	menu_button.pressed.connect(choose_menu)
	row.add_child(menu_button)
	var legal: Label = UIKit.label("Juego fan sin ánimo de lucro, inspirado en Batman Begins y The Batman. Batman © DC Comics / Warner Bros. Discovery.", 14, Color(STEEL.r, STEEL.g, STEEL.b, 0.6))
	legal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	legal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	legal.custom_minimum_size = Vector2(840, 0)
	v.add_child(legal)
	create_tween().tween_property(panel, "modulate:a", 1.0, 0.5)
	(free_button if free_button != null else menu_button).call_deferred("grab_focus")


func _make_button(text: String, primary: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(460, 60 if primary else 50)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_override("font", UIKit.bold_font())
	b.add_theme_font_size_override("font_size", 20 if primary else 17)
	for state in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(2)
		var lit: bool = state != "normal"
		if primary:
			sb.bg_color = GOLD.lightened(0.12) if lit else GOLD
			sb.border_color = Color(1, 0.92, 0.7, 0.9) if lit else GOLD.darkened(0.2)
			sb.set_border_width_all(2 if lit else 1)
		else:
			sb.bg_color = Color(0.56, 0.7, 0.77, 0.1) if lit else Color(0, 0, 0, 0)
			sb.border_color = Color(STEEL.r, STEEL.g, STEEL.b, 0.7 if lit else 0.3)
			sb.set_border_width_all(1)
		b.add_theme_stylebox_override(state, sb)
	var fg: Color = Color("#07080B") if primary else Color(0.72, 0.77, 0.82)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, fg if primary else (Color(0.92, 0.94, 0.96) if c != "font_color" else fg))
	b.focus_entered.connect(func() -> void: AudioManager.play("ui_move", Vector2.INF, -12.0, 0.0))
	return b


## «Permanecer en Modo Libre»: la Mansión y la Batcueva, empezando en la cueva.
func choose_free_roam() -> void:
	if _chosen:
		return
	_chosen = true
	AudioManager.play("ui_select", Vector2.INF, -6.0, 0.0)
	CampaignManager.start_free_roam("cave")


## «Salir al menú principal» / «Volver al menú».
func choose_menu() -> void:
	if _chosen:
		return
	_chosen = true
	AudioManager.play("ui_select", Vector2.INF, -6.0, 0.0)
	CampaignManager.goto(CampaignManager.TITLE_SCENE)
