extends Control
## Menú principal de GREEN LANTERN (2012):
## 1. Campaña · 2. Modo libre · 3. Desafíos · 4. Archivo del Cuerpo · 5. Opciones
## La estructura, el fondo y los componentes vienen del kit res://universo_ui
## (ver universo_ui/README.md); aquí solo están los datos y las secciones.

const FILES := [
	{"name": "Hal Jordan", "key": "hal", "sub": "Green Lantern · Sector 2814", "cast": "Chris Pine", "text": "Piloto de pruebas humano elegido por el anillo de Abin Sur. Impulsivo, creativo con el anillo y leal hasta el final. Llega a Oa en 2007 para empezar su formación.", "lock": false},
	{"name": "Abin Sur", "key": "abin_sur", "sub": "Green Lantern · Sector 2814", "text": "Veterano del Cuerpo y guardián del Sector 2814. Herido de muerte en una emboscada en el espacio, se estrelló en la Tierra. Su anillo buscó a alguien capaz de superar un gran miedo y eligió a Hal Jordan.", "lock": true, "req": "cap1_done"},
	{"name": "Kilowog", "key": "kilowog", "sub": "Instructor del Cuerpo", "text": "Veterano de Bolovax Vik y responsable de convertir reclutas en Linternas. Exigente en el entrenamiento, leal fuera de él. A los novatos los llama «poozer».", "lock": false},
	{"name": "Sinestro", "key": "sinestro", "sub": "Green Lantern · Korugar", "cast": "Mark Strong", "text": "Disciplinado, perfeccionista y respetado como uno de los mejores Linternas del Cuerpo. Mentor de Hal Jordan en Oa.", "lock": false},
	{"name": "Tomar-Re", "key": "tomar_re", "sub": "Consejero veterano", "text": "Reflexivo y paciente. Prefiere entender un problema antes de golpearlo. Aliado cercano de Hal.", "lock": false},
	{"name": "Salaak", "key": "salaak", "sub": "Coordinación operativa de Oa", "text": "Metódico y fiel al protocolo. Asigna patrullas y operaciones desde Oa, y choca a menudo con la improvisación de Hal.", "lock": false},
	{"name": "Los Guardianes", "key": "guardianes", "sub": "Guardianes del Universo", "text": "Dirigen el Cuerpo desde la Cámara de los Guardianes, en Oa. Cinco voces destacan entre ellos: Reformista, Tradicionalista, Pragmático, Investigador y Mediador.", "lock": false},
	{"name": "Arisia Rrab", "key": "arisia", "sub": "Green Lantern · Sector 2815", "text": "Joven, brillante y decidida a hacerse un nombre propio en el Cuerpo, lejos de la sombra de su familia. Se une a la historia en 2012.", "lock": true, "req": "cap5_done"},
	{"name": "Ch'p", "key": "chp", "sub": "Green Lantern · H'lven", "text": "Pequeño, ágil y con un humor a prueba de crisis. Se cuela donde nadie más cabe y nunca deja atrás a los más vulnerables.", "lock": true, "req": "cap5_done"},
	{"name": "Katma Tui", "key": "katma_tui", "sub": "Green Lantern · Korugar", "text": "Korugariana como Sinestro, pero con otra idea de su mundo. Ayuda a Hal a ver lo que la calma de Korugar esconde. Ayuda, pero no gobierna.", "lock": true, "req": "cap5_done"},
	{"name": "G'nort", "key": "gnort", "sub": "Green Lantern", "text": "Torpe, entusiasta y de buen corazón. Sueña con su gran misión y, cuando llega el momento, no falla.", "lock": true, "req": "cap5_done"},
]
const TECH := [
	["Voluntad", "El anillo", "La energía del anillo nace de la voluntad de su portador. Cada construcción la consume; se recupera con calma y con cada golpe certero."],
	["Puño · Martillo", "Construcción", "Golpes rápidos encadenados. El ataque pesado crea un martillo que rompe guardias, blindajes y barreras."],
	["Espada", "Construcción", "Cortes muy rápidos y una estocada larga. Más eficaz contra enemigos ágiles como los drones."],
	["Escudo", "Construcción", "Golpe de escudo que aturde. Mantén el pesado para levantar una cúpula que bloquea y devuelve disparos; al soltarla tras un bloqueo, contraataca."],
	["Cañón", "Construcción", "Disparos de energía con puntería asistida y una ráfaga cargada que explota en área."],
	["Plataforma · Gancho", "Construcción", "Crea apoyos temporales para cruzar donde no se puede volar. El pesado lanza un gancho que atrae al enemigo."],
	["Propulsor", "Construcción", "Construcción de vehículo: embestida rápida y un avión de luz que arrasa en línea recta."],
	["Batería Central", "Oa", "El corazón de Oa. Recarga los anillos del Cuerpo y domina el horizonte del planeta."],
]
## Capítulos implementados (1..PLAYABLE); el resto se ve bloqueado.
const PLAYABLE := 8
## [título, año, lugar, adelanto sin destripes]
const CHAPTERS := [
	["El último vuelo", "2007", "La Tierra", "Un vuelo de pruebas, una nave caída en el desierto y un anillo que elige a Hal Jordan."],
	["Voluntad es poder", "2007", "Oa", "El viaje al centro del universo, los Guardianes, el entrenamiento con Kilowog y un duelo con Sinestro."],
	["Bienvenido a Oa", "2007", "Oa", "El planeta de los Guardianes y un Cuerpo que no espera a un humano."],
	["El maestro y el alumno", "2007", "Oa", "Entrenamiento bajo la tutela de Sinestro, el Linterna más respetado del Cuerpo."],
	["El guardián del sector", "2012", "Sector 2814", "Cinco años después, Hal patrulla su sector junto a un reparto que ha crecido."],
	["El mundo de Sinestro", "2012", "Korugar", "Un viaje a Korugar, el planeta que Sinestro protege."],
	["Orden absoluto", "2012", "Korugar", "Cuatrocientos doce desaparecidos y un planeta que ha aprendido a no preguntar."],
	["La caída del orden", "2012", "Korugar", "El Cuerpo se divide. Nada volverá a ser igual."],
	["La caída de Oa", "2012", "Oa", "El Cuerpo, frente a su hora más frágil."],
	["El universo de antimateria", "2012", "Qward", "Más allá de la frontera, donde se forja el miedo."],
	["La luz contra el miedo", "2012", "Oa", "La batalla por el corazón del Cuerpo."],
	["El último juramento", "2012", "Oa", "El cierre de la campaña. Abre el Modo libre."],
]

## PNG opcionales (con transparencia) que se pueden colocar a mano; si faltan,
## se usa el respaldo. Lista completa en docs/IMAGENES_MENU.md.
const UI_LOGO := "res://assets/ui/gl_logo.png"        # emblema (cuadrado) o logotipo ancho
const ICON_DIR := "res://assets/ui/icons/%s.png"

@onready var shell: UMenuShell = $MenuShell
var _archive_tab: String = "files"
var _archive_md: UMasterDetail
var _opt_title: Label
var _opt_desc: Label


func _ready() -> void:
	_setup_backdrop()
	var logo: Texture2D = _optional(UI_LOGO)
	var wide: bool = logo != null and logo.get_width() > logo.get_height() * 1.6
	if logo != null and not wide:
		shell.set_brand("DC Universe  ·  Fase 1", "Green Lantern", "2012  ·  DCU NV  ·  Sector 2814", logo, null, false)
		shell.brand_emblem.custom_minimum_size = Vector2(124, 124)   # insignia: a la altura del bloque de texto
	else:
		shell.set_brand("DC Universe  ·  Fase 1", "Green Lantern", "2012  ·  DCU NV  ·  Sector 2814", load("res://assets/art/simbolo.png"), logo)
	shell.add_section("campana", "Campaña", _build_campaign, {"icon": _optional(ICON_DIR % "campana")})
	shell.add_section("libre", "Modo libre", _build_free, {"icon": _optional(ICON_DIR % "libre"), "locked": not _campaign_done()})
	shell.add_section("desafios", "Desafíos", _build_challenges, {"icon": _optional(ICON_DIR % "desafios")})
	shell.add_section("archivo", "Archivo del Cuerpo", _build_archive, {"icon": _optional(ICON_DIR % "archivo")})
	shell.add_section("opciones", "Opciones", _build_options, {"icon": _optional(ICON_DIR % "opciones")})
	if OS.has_feature("web"):
		shell.add_exit("Volver al Hub", func() -> void: JavaScriptBridge.eval("window.location.href='../../index.html'"))
	elif not OS.has_feature("mobile"):
		shell.add_exit("Salir", func() -> void: get_tree().quit())
	shell.set_footer("Prototipo v%s  ·  proyecto fan sin ánimo de lucro" % Game.version())
	shell.open(0)
	Sfx.music("musica_menu")
	Sfx.ambient("")


func _setup_backdrop() -> void:
	var bd: UBackdrop = shell.backdrop
	bd.particles = int(70.0 * Game.fx_mul())
	bd.add_layer(load("res://assets/art/espacio.png"), 0.12)
	bd.add_prop(load("res://assets/art/planeta.png"), Vector2(0.9, 0.1), 0.26, 0.3, Color(1, 1, 1, 0.8), 0.0, 5.0)
	bd.add_layer(load("res://assets/art/oa_lejos.png"), 0.45, "floor", 20.0)
	bd.add_layer(load("res://assets/art/oa_cerca.png"), 0.85, "floor", 110.0)
	var s := UKit.style()
	bd.add_light(Vector2(0.7, 0.78), 0.62, UKit.with_alpha(s.accent, 0.2), 0.6, 0.5)   # resplandor de la ciudad
	bd.add_light(Vector2(0.09, 0.15), 0.32, UKit.with_alpha(s.accent, 0.16), 0.1, 0.7)  # tras el emblema
	bd.add_light(Vector2(0.9, 0.1), 0.3, UKit.with_alpha(s.accent_bright, 0.07), 0.3, 0.3)


func _optional(path: String) -> Texture2D:
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


func _campaign_done() -> bool:
	return bool(Game.progress.get("campaign_done", false))


func _best(key: String) -> Dictionary:
	return (Game.progress["best"] as Dictionary).get(key, {})


func _rank_chips(key: String) -> Array:
	var b := _best(key)
	if b.is_empty():
		return ["Sin completar"]
	return ["Rango %s" % b["rank"], "Récord %s" % _thousands(int(b.get("score", 0)))]


func _thousands(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out


func _rank_tag(key: String) -> String:
	var b := _best(key)
	return "" if b.is_empty() else String(b["rank"])


# ---------------------------------------------------------------- secciones

func _build_campaign(page: VBoxContainer) -> Control:
	var items: Array = []
	for i in CHAPTERS.size():
		var c: Array = CHAPTERS[i]
		# jugables: el 1 y cada capítulo implementado con el anterior completado
		var playable: bool = i == 0 or (i < PLAYABLE and bool(Game.progress.get("cap%d_done" % i, false)))
		var key: String = "cap%d" % (i + 1)
		var hero := {"eyebrow": "Capítulo %d  ·  %s  ·  %s" % [i + 1, c[1], c[2]], "title": c[0], "body": c[3], "watermark": "%02d" % (i + 1),
			"chips": _rank_chips(key) if playable else [c[1], c[2]],
			"lock_text": "Completa el capítulo %d" % i}
		items.append({"number": "%02d" % (i + 1), "title": c[0], "locked": not playable, "tag": _rank_tag(key) if playable else "",
			"action": _launch.bind(key) if playable else Callable(), "hero": hero})
	var sc := UShowcase.new()
	page.add_child(sc)
	sc.setup(items, 6, "Capítulos  ·  2007 → 2012", 322.0, 118.0, 0)
	return sc.first_focus()


func _build_free(page: VBoxContainer) -> Control:
	var done: bool = _campaign_done()
	var lock := "Completa el capítulo 12"
	var cta := "Explorar"
	var items: Array = [
		{"number": "01", "title": "Oa en reconstrucción", "locked": not done, "hero": {"eyebrow": "Modo libre  ·  Oa", "title": "Oa en reconstrucción", "lock_text": lock, "cta_text": cta, "chips": ["Centro de operaciones"],
			"body": "Recorre la Batería Central, el Centro de entrenamiento y la Plataforma de patrullaje. Los Linternas siguen sus propias rutinas entre misiones."}},
		{"number": "02", "title": "Patrullas del Sector 2814", "locked": not done, "hero": {"eyebrow": "Modo libre  ·  Sector 2814", "title": "Patrullas", "lock_text": lock, "cta_text": cta, "chips": ["6 sistemas", "6 tipos de operación"],
			"body": "Contratos desde Oa e incidencias espontáneas: rescate, interceptación, investigación, protección, contención y cooperación."}},
		{"number": "03", "title": "La reconstrucción de Korugar", "locked": not done, "hero": {"eyebrow": "Modo libre  ·  Korugar", "title": "Korugar", "lock_text": lock, "cta_text": cta, "chips": ["Reconstrucción civil"],
			"body": "Un proceso gradual y ciudadano tras el régimen. Katma Tui ayuda, pero son los korugarianos quienes deciden su futuro."}},
		{"number": "04", "title": "Historias de los Linternas", "locked": not done, "hero": {"eyebrow": "Modo libre  ·  El Cuerpo", "title": "Historias personales", "lock_text": lock, "cta_text": cta, "chips": ["Kilowog", "Arisia", "Ch'p", "G'nort"],
			"body": "Misiones opcionales de los compañeros de Hal, con cruces entre ellos y desafíos propios."}},
	]
	var sc := UShowcase.new()
	page.add_child(sc)
	sc.setup(items, 4, "Contenido del Modo libre", 322.0, 118.0, 0)
	return sc.first_focus()


func _build_challenges(page: VBoxContainer) -> Control:
	var items: Array = [
		{"number": "01", "title": "Circuito de vuelo", "tag": _rank_tag("vuelo"), "action": _launch.bind("vuelo"),
			"hero": {"eyebrow": "Desafío  ·  Simulador de Oa", "title": "Circuito de vuelo", "watermark": "01", "chips": ["Vuelo guiado"] + _rank_chips("vuelo"),
				"body": "Anillos, minas y formaciones de interceptores: persecución, cerco, dispersión y concentración."}},
		{"number": "02", "title": "Coloso de entrenamiento", "tag": _rank_tag("coloso"), "action": _launch.bind("coloso"),
			"hero": {"eyebrow": "Desafío  ·  Simulador de Oa", "title": "Coloso de entrenamiento", "watermark": "02", "chips": ["Jefe"] + _rank_chips("coloso"),
				"body": "Jefe por componentes: reactor, núcleo de antimateria y una IA que se adapta a la construcción que más daño le hace."}},
		{"number": "03", "title": "Desafíos de construcciones", "locked": true,
			"hero": {"eyebrow": "Desafío  ·  Próximamente", "title": "Construcciones", "watermark": "03", "lock_text": "Próximamente", "chips": ["Tiempo límite"],
				"body": "Retos con una sola construcción del anillo y tiempo límite."}},
	]
	var sc := UShowcase.new()
	page.add_child(sc)
	sc.setup(items, 3, "Simulador de Oa", 322.0, 118.0, 0)
	return sc.first_focus()


func _build_archive(page: VBoxContainer) -> Control:
	var tabs := UTabs.new()
	tabs.setup([["Expedientes", "files"], ["Tecnología", "tech"], ["Sectores", "", false], ["Operaciones", "ops"],
		["Rankings", "", false], ["Historia", "", false], ["Clasificados", "", false]], _archive_tab)
	page.add_child(tabs)
	var gap := Control.new()
	gap.custom_minimum_size.y = 26
	page.add_child(gap)
	_archive_md = _archive_detail(page)
	tabs.changed.connect(func(id: String) -> void:
		_archive_tab = id
		page.remove_child(_archive_md)
		_archive_md.queue_free()
		_archive_md = _archive_detail(page)
		shell.rewire(tabs.button_for(id)))
	return tabs.button_for(_archive_tab)


func _archive_detail(page: VBoxContainer) -> UMasterDetail:
	var items: Array = []
	if _archive_tab == "files":
		for f in FILES:
			var locked: bool = bool(f["lock"]) and not (f.has("req") and bool(Game.progress.get(f["req"], false)))
			var key: String = String(f["key"])
			var nm: String = String(f["name"])
			var chips: Array = []
			if f.has("cast") and not locked:
				chips.append("Reparto: %s" % f["cast"])
			items.append({"title": nm, "caption": String(f["sub"]), "locked": locked,
				"thumb": func() -> Control: return PortraitFrame.make(key, nm, 64.0, locked),
				"hero": {"eyebrow": String(f["sub"]), "title": nm, "chips": chips, "lock_text": "Se desbloquea durante la campaña",
					"body": "" if locked else String(f["text"]),
					"art_make": func() -> Control: return PortraitFrame.make(key, nm, 220.0, locked)}})
	elif _archive_tab == "ops":
		# expedientes que se recogen jugando (Capítulo 5 en adelante)
		for e: Dictionary in Expedientes.LISTA:
			var falta: bool = not Expedientes.tiene(String(e["id"]))
			items.append({"title": e["titulo"], "caption": e["sub"], "locked": falta,
				"hero": {"eyebrow": e["sub"], "title": e["titulo"], "lock_text": Expedientes.LUGAR[int(e["cap"])],
					"body": "" if falta else String(e["texto"])}})
	else:
		for t in TECH:
			items.append({"title": t[0], "caption": t[1], "hero": {"eyebrow": "Tecnología  ·  %s" % t[1], "title": t[0], "body": t[2]}})
	var md := UMasterDetail.new()
	page.add_child(md)
	md.setup(items, 400.0, 84.0, 0)
	return md


func _build_options(page: VBoxContainer) -> Control:
	var s: Dictionary = Game.settings
	var apply := func() -> void:
		Game.save_game()
		Game.apply_settings()
	var rows: Array = []
	rows.append(UOptionRow.cycle("Dificultad", func() -> String: return Game.DIFFICULTIES[int(s["difficulty"])], func(d: int) -> void:
		var top: int = 5 if Game.absolute_unlocked() else 4
		s["difficulty"] = posmod(int(s["difficulty"]) + d, top)
		apply.call(), "Más dificultad = enemigos más listos, agresivos y coordinados, no más resistentes. «Voluntad absoluta» se desbloquea al completar la campaña."))
	rows.append(UOptionRow.cycle("Rendimiento", func() -> String: return Game.perf_label(), func(d: int) -> void:
		s["perf"] = posmod(int(s["perf"]) + 1 + d, 4) - 1
		apply.call(), "Automático elige según el equipo. «Bajo» reduce partículas y efectos para gráficos integrados o navegadores modestos."))
	rows.append(UOptionRow.cycle("Controles táctiles", func() -> String: return ["Automático", "Ocultos", "Visibles"][int(s["touch"]) + 1], func(d: int) -> void:
		s["touch"] = posmod(int(s["touch"]) + 1 + d, 3) - 1
		apply.call(), "Automático los muestra al tocar la pantalla."))
	rows.append(_slider_row("Opacidad táctil", "touch_opacity", 0.15, 1.0, "Transparencia del mando táctil en pantalla."))
	rows.append(_slider_row("Música", "music", 0.0, 1.0, "Volumen de la música."))
	rows.append(_slider_row("Efectos", "sfx", 0.0, 1.0, "Volumen de los efectos de sonido."))
	if not OS.has_feature("web") and not OS.has_feature("mobile"):
		rows.append(UOptionRow.cycle("Pantalla completa", func() -> String: return "Sí" if s["fullscreen"] else "No", func(_d: int) -> void:
			s["fullscreen"] = not bool(s["fullscreen"])
			apply.call(), "Alterna entre ventana y pantalla completa."))
	rows.append(UOptionRow.button_row("Repetir tutorial táctil", func() -> void:
		s["touch_tutorial_done"] = false
		Game.save_game()
		_opt_desc.text = "Listo: el tutorial táctil se mostrará en la próxima partida.", "Vuelve a mostrar el tutorial de los controles táctiles en la próxima partida."))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 56)
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(hb)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 2)
	list.custom_minimum_size.x = 660
	hb.add_child(list)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 12)
	hb.add_child(side)
	side.add_child(UKit.label("AJUSTE", "caps", 16, UKit.style().accent_bright))
	_opt_title = UKit.label("", "display", 38)
	_opt_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(_opt_title)
	_opt_desc = UKit.label("", "body", 21, UKit.style().text_dim)
	_opt_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_opt_desc.add_theme_constant_override("line_spacing", 6)
	side.add_child(_opt_desc)
	side.add_child(UKit.label("Se guardan en este dispositivo.", "body", 16, UKit.style().text_faint))
	for r in rows:
		var row: UOptionRow = r
		row.previewed.connect(func() -> void:
			_opt_title.text = row.label_text.to_upper()
			_opt_desc.text = row.description)
		list.add_child(row)
	_opt_title.text = (rows[0] as UOptionRow).label_text.to_upper()
	_opt_desc.text = (rows[0] as UOptionRow).description
	return rows[0]


func _slider_row(label: String, key: String, lo: float, hi: float, desc: String) -> UOptionRow:
	return UOptionRow.slider(label, func() -> float: return inverse_lerp(lo, hi, float(Game.settings[key])), func(v: float) -> void:
		Game.settings[key] = lerpf(lo, hi, v)
		Game.apply_settings()
		Game.save_game(), desc)


func _launch(mission: String) -> void:
	Game.mission = mission
	var scenes := {}
	for n in range(1, PLAYABLE + 1):
		scenes["cap%d" % n] = "res://scenes/Cap%02d.tscn" % n
	Game.go(scenes.get(mission, "res://scenes/Sim.tscn"))
