extends ChapterBase
## CAPÍTULO 6 · EL MUNDO DE SINESTRO (2012, Korugar). Ver docs/CAPITULOS_03_08.md.
##
## Hal descubre que Sinestro gobierna Korugar con el miedo, convencido de que
## la estabilidad exige sacrificar la libertad. Sinestro es un líder sereno y
## firme, no un villano desquiciado. Katma Tui ayuda, pero no gobierna.
## Enemigos: fuerzas de seguridad korugarianas (sin jefe tradicional).
##
## 1 anomalia (órbita) → 2 llegada (ciudad, con Katma)
## 3 distritos: central («Una ciudad perfecta») → residencial → industrial →
##   comunicaciones («Voces silenciadas») → restringido («Los que faltan») →
##   archivo («La verdad enterrada», infiltración con cámaras)
## 4 palacio → 5 huida → persecucion → 6 final

const KOR_SKIN := Color("#c4566e")

var katma: Node2D = null
var city: Node2D = null
var cams: Array = []
var _spotted: bool = false
var _sub: int = 0


func phases() -> Array:
	return ["anomalia", "llegada", "central", "residencial", "industrial", "comunicaciones", "restringido", "archivo", "palacio", "huida", "persecucion", "final"]


func chapter_num() -> int:
	return 6


func chapter_title() -> String:
	return "EL MUNDO DE SINESTRO"


func chapter_year() -> String:
	return "2012"


func files_seen() -> Array:
	return ["katma_tui", "sinestro"]


func end_text() -> String:
	return "Fin del capítulo 6"


func clear_stage() -> void:
	super.clear_stage()
	for c in cams:
		if is_instance_valid(c):
			c.queue_free()
	cams.clear()
	city = null
	katma = null


## Escenario urbano de Korugar con la ciudad al fondo.
func korugar(x1: float, hx: float = 400.0, mood: float = 0.0) -> void:
	stage("korugar", x1, hx, 150.0)
	city = KorugarCity.new()
	city.set("length", x1)
	city.set("mood", mood)
	decor(city, 0.0, -70)


func citizen(x: float, z: float, face: int = -1) -> Node2D:
	return npc("civil", x, z, face, {"skin": KOR_SKIN, "skin_dk": KOR_SKIN.darkened(0.4)})


# ---------------------------------------------------------------- 1. la anomalía

func _ph_anomalia() -> void:
	stage("korugar_space", 3000, 300.0, 150.0)
	var events: Array = []
	var ev := func(t: float, f: Callable) -> void: events.append([t, f])
	ev.call(0.4, func() -> void: say("GUARDIANES", "Investiga la anomalía energética. No intervengas en asuntos políticos locales.", 3.4))
	ev.call(4.2, func() -> void: say("HAL", "Entendido. Solo la anomalía.", 2.0))
	for i in 5:
		ev.call(2.0 + i * 2.2, spawn_ring.bind(300.0 + float((i * 89) % 220)))
	ev.call(8.0, func() -> void: say("ANILLO", "Registros incompletos. Movimientos militares sin notificar al Cuerpo.", 3.0))
	ev.call(13.0, _orbital)
	begin_guided(26000.0, events, 400.0)
	hud.objective = "Rumbo a Korugar"
	hud.hint("guided")


## Estructura de vigilancia orbital: exigen identificación y acosan a una
## nave civil.
func _orbital() -> void:
	if phase != "anomalia" or not hal.guided:
		return
	end_guided()
	clear_guided_props()
	bounds = Vector2(0, 3200)
	place_hal(600.0, 150.0, 340.0)
	var ship: Node2D = add_ward(1600.0, 120.0, 300.0, "ship", 100.0)
	cine.play([
		["line", "CONTROL ORBITAL", "Linterna no autorizado. Identifíquese bajo autoridad korugariana."],
		["line", "HAL", "Hal Jordan, Green Lantern del Sector 2814. Investigo una anomalía por orden de Oa."],
		["line", "CONTROL ORBITAL", "Oa no tiene autoridad en Korugar. Fin de la comunicación."],
		["line", "PILOTO", "¡Ayuda! ¡Solo transportamos medicinas!"],
		["line", "HAL", "...Pues sí que es «solo la anomalía»."],
	], func() -> void:
		spawn_real([["drone", 2400, 80, 320], ["drone", 2600, 200, 420], ["drone", 2800, 140, 280]])
		goal("Protege la nave civil de la patrulla", func() -> bool: return enemies_alive() == 0, func() -> void:
			ship.set("hp", ship.get("max_hp"))
			cine.play([["line", "PILOTO", "Gracias... Pero ahora sabrán que nos has ayudado. Ten cuidado ahí abajo."], ["fade", 0.9]], next_phase)))


# ---------------------------------------------------------------- 2. bienvenido a Korugar

func _ph_llegada() -> void:
	korugar(3600, 500.0)
	for x in [1100.0, 1300.0, 2200.0, 2900.0]:
		citizen(x, randf_range(60.0, 220.0))
	spawn_real([["infantry", 1800, 40]])
	for e in enemies:
		e.set_process(false)
	katma = npc("katma", 900.0, 120.0, -1)
	cine.play([
		["cam", 900.0, 460.0, 0.9, 1.2],
		["call", chapter_card],
		["wait", 2.4],
		["line", "HAL", "Calles limpias, todo en su sitio... Nadie levanta la vista."],
		["line", "KATMA TUI", "Hal. Sabía que vendrías algún día."],
		["line", "KATMA TUI", "La calma y la eficiencia tienen un precio. Críticos que desaparecen. Protestas disueltas. Medios controlados."],
		["line", "KATMA TUI", "No confundas un planeta tranquilo con un planeta libre."],
		["line", "HAL", "Enséñamelo. Con pruebas."],
		["fade", 0.8],
	], next_phase)


# ---------------------------------------------------------------- 3. lo que nadie puede decir

## Distrito central · «Una ciudad perfecta»: una desaparición «aislada».
func _ph_central() -> void:
	korugar(3800, 400.0)
	katma = npc("katma", 250.0, 100.0, 1)
	citizen(1200.0, 160.0)
	citizen(2400.0, 80.0, 1)
	title_card("DISTRITO CENTRAL", "Una ciudad perfecta", "KORUGAR")
	look_poi("cartel", 900.0, 120.0, "Leer el aviso de búsqueda", [["line", "ANILLO", "«Varn Del, profesor. Ausente desde hace 12 días». El aviso se retiró a las 3 horas."]])
	talk_poi("vecino", 1160.0, 190.0, "Hablar con el vecino", [["line", "KORUGARIANO", "¿Varn? No... No conocía a ningún Varn. Disculpe, tengo prisa."], ["line", "KATMA TUI", "Lo conocía. Daba clase a su hija."]])
	look_poi("discurso", 2000.0, 140.0, "Ver la grabación del discurso", [["line", "ANILLO", "Varn Del criticó en público la nueva ley de seguridad. Dos días después, desapareció."]])
	talk_poi("tendera", 2360.0, 110.0, "Hablar con la tendera", [["line", "KORUGARIANA", "Antes había ladrones en este barrio. Ahora no. Yo duermo tranquila."], ["line", "HAL", "No todos piensan igual aquí."], ["line", "KATMA TUI", "No. Eso es lo que lo hace tan difícil."]])
	goal_n("Investiga la desaparición", talked_count.bind(["cartel", "vecino", "discurso", "tendera"]), 4, func() -> void: cine.play([["fade", 0.7]], next_phase))


func _ph_residencial() -> void:
	korugar(3600, 400.0, 0.3)
	katma = npc("katma", 250.0, 100.0, 1)
	title_card("BARRIOS RESIDENCIALES", "Vigilancia", "KORUGAR")
	for x in [1000.0, 1800.0, 2600.0]:
		citizen(x, randf_range(80.0, 220.0))
	look_poi("toque", 1200.0, 120.0, "Leer el toque de queda", [["line", "ANILLO", "Reuniones de más de tres personas: prohibidas tras el ocaso."]])
	look_poi("camaras", 2000.0, 180.0, "Contar las cámaras", [["line", "HAL", "Una en cada portal. Y en cada ventana que da a la calle."]])
	look_poi("silencio", 2800.0, 90.0, "Escuchar el barrio", [["line", "KATMA TUI", "¿Lo oyes? Nada. Ni música, ni discusiones. Nadie se arriesga."]])
	goal_n("Recorre los barrios", talked_count.bind(["toque", "camaras", "silencio"]), 3, func() -> void: cine.play([["fade", 0.7]], next_phase))


func _ph_industrial() -> void:
	korugar(3600, 400.0, 0.5)
	katma = npc("katma", 250.0, 100.0, 1)
	title_card("ZONA INDUSTRIAL", "Producción militar", "KORUGAR")
	look_poi("fabrica", 1200.0, 120.0, "Observar la fábrica", [["line", "ANILLO", "Producción de blindados y drones de patrulla. Volumen: muy superior a una fuerza de defensa."]])
	look_poi("planos", 2200.0, 180.0, "Escanear los planos", [["line", "ANILLO", "Diseños de contención de... anillos de poder."], ["line", "HAL", "¿Armas contra Linternas? ¿Aquí?"], ["line", "KATMA TUI", "Contra los que no obedezcan, Hal. Sean quienes sean."]])
	look_poi("obreros", 3000.0, 90.0, "Hablar con los obreros", [["line", "KORUGARIANO", "Turnos dobles. Nadie se queja. Quejarse es... caro."]])
	goal_n("Investiga la zona industrial", talked_count.bind(["fabrica", "planos", "obreros"]), 3, func() -> void: cine.play([["fade", 0.7]], next_phase))


## Distrito de comunicaciones · «Voces silenciadas»: recuperar los archivos
## que prueban la manipulación mientras la seguridad llega.
func _ph_comunicaciones() -> void:
	korugar(3800, 400.0, 0.5)
	katma = npc("katma", 250.0, 100.0, 1)
	title_card("DISTRITO DE COMUNICACIONES", "Voces silenciadas", "KORUGAR")
	var g := add_ward(900.0, 200.0, 0.0, "group", 100.0)
	g.set("drain", 1.6)
	look_poi("arch1", 1500.0, 120.0, "Recuperar el archivo de emisiones", [["line", "ANILLO", "Emisiones originales frente a las emitidas: 40 % de los testimonios eliminados."]])
	look_poi("arch2", 2300.0, 200.0, "Recuperar la lista de censura", [["line", "ANILLO", "Lista de periodistas vetados. Algunos, marcados como «reubicados»."]])
	look_poi("arch3", 3100.0, 100.0, "Recuperar las órdenes de emisión", [["line", "ANILLO", "Firmadas por la oficina del gobernador."]])
	_sub = 0
	goal_n("Recupera los archivos y protege a los ciudadanos", talked_count.bind(["arch1", "arch2", "arch3"]), 3, _com_defend)


func _tk_comunicaciones(_d: float) -> void:
	if cine.active or _sub > 0:
		return
	if talked_count(["arch1", "arch2", "arch3"]) >= 1 and enemies.is_empty():
		_sub = 1
		say("KATMA TUI", "¡Seguridad! Protege a los que nos han ayudado.", 2.4)
		spawn_real([["infantry", 2600, 60], ["infantry", 200, 200], ["heavy", 2800, 140]])


func _com_defend() -> void:
	goal("Protege a los ciudadanos", func() -> bool: return enemies_alive() == 0, func() -> void:
		cine.play([["line", "KATMA TUI", "Con esto, nadie podrá decir que eran rumores."], ["fade", 0.7]], next_phase))


## Sector restringido · «Los que faltan»: el centro de detención. Katma
## frena una liberación impulsiva para evitar represalias contra las familias.
func _ph_restringido() -> void:
	korugar(3400, 400.0, 0.8)
	katma = npc("katma", 250.0, 100.0, 1)
	title_card("SECTOR RESTRINGIDO", "Los que faltan", "KORUGAR")
	var b: Node2D = add_ward(2600.0, 60.0, 0.0, "building", 100.0)
	b.set("drain", 0.0)
	look_poi("registro", 1300.0, 150.0, "Escanear los registros de entrada", [["line", "ANILLO", "212 detenidos. Ningún juicio registrado."]])
	look_poi("familias", 1900.0, 210.0, "Hablar con las familias", [["line", "KORUGARIANA", "Mi hermano entró hace un mes. Nadie nos dice nada. Si preguntamos, nos quitan el permiso de trabajo."]])
	add_poi("liberar", 2500.0, 180.0, "Liberar a los detenidos").set_meta("look", "glow")
	hud.objective = "Localiza el centro de detención"


func on_poi(id: String, p: Prop) -> void:
	match id:
		"liberar":
			cine.play([
				["line", "HAL", "Los saco de ahí. Ahora."],
				["call", func() -> void: katma.call("walk_to", hal.wx - 120.0, 500.0, 1)],
				["wait", 0.8],
				["line", "KATMA TUI", "¡No! Si los liberas hoy, mañana detendrán a sus familias. A todas."],
				["line", "KATMA TUI", "Necesitamos pruebas que nadie pueda negar. Y llevarlas a Oa. Esa es la única forma de sacarlos a todos."],
				["line", "HAL", "...Odio que tengas razón."],
				["fade", 0.7],
			], next_phase)
		"desactivar":
			var c: Variant = p.get_meta("cam")
			if is_instance_valid(c):
				c.set("off", true)
				add_score("explore", 200)
				Sfx.play("ui_ok", -6.0)


## Archivo gubernamental · «La verdad enterrada»: infiltración. Las cámaras
## barren el suelo; si ven a Hal, la sección empieza de nuevo. Se desactivan
## por detrás.
func _ph_archivo() -> void:
	stage("inside", 4400, 300.0, 150.0)
	var ar: Node2D = Archive.new()
	decor(ar, 0.0, -70)
	ar.modulate = Color(1.0, 0.75, 0.6)
	katma = npc("katma", 120.0, 100.0, 1)
	title_card("ARCHIVO DEL GOBIERNO", "La verdad enterrada", "KORUGAR")
	_spotted = false
	for i in 4:
		var c := VisionCam.new()
		c.level = self
		c.wx = 1000.0 + i * 800.0
		c.alt = 520.0
		c.speed = 0.9 + 0.2 * i + 0.15 * Game.diff()
		c.phase0 = i * 1.3
		world.add_child(c)
		cams.append(c)
		var p := add_poi("desactivar", c.wx - 260.0, 150.0, "Desactivar la cámara por detrás")
		p.set_meta("look", "none")
		p.set_meta("cam", c)
	look_poi("pruebas", 4100.0, 150.0, "Copiar las órdenes de seguridad", [
		["line", "ANILLO", "Órdenes de uso de fuerzas de seguridad contra la oposición. Firmadas: Thaal Sinestro."],
		["line", "HAL", "...Sinestro."],
	])
	cine.play([["line", "KATMA TUI", "Las cámaras barren el suelo. Si te ven, darán la alarma. Por detrás no miran."], ["call", func() -> void: hud.hint("walk")]], func() -> void:
		goal("Infíltrate en el archivo sin que te vean", func() -> bool: return _talked.has("pruebas"), func() -> void:
			cine.play([["line", "KATMA TUI", "Ya lo tenemos. Vámonos antes de que..."], ["line", "CONTROL", "Linterna Jordan. El gobernador desea verle. Ahora."]], next_phase)))


func spotted() -> void:
	if _spotted or cine.active:
		return
	_spotted = true
	Sfx.play("alarm", -2.0)
	say("ANILLO", "Detectado. Alarma activada.", 1.8)
	Game.flash_fade(0.8)
	get_tree().create_timer(0.6).timeout.connect(func() -> void:
		if is_inside_tree() and phase == "archivo":
			place_hal(300.0, 150.0)
			_spotted = false)


# ---------------------------------------------------------------- 4. el hombre al que admiraba

func _ph_palacio() -> void:
	stage("night", 2400, 500.0, 190.0)
	var pal: Node2D = Palace.new()
	decor(pal, 0.0, -60)
	pal.position = Vector2.ZERO
	var sn: Node2D = npc("sinestro", 1500.0, 80.0, -1)
	cine.play([
		["cam", 1100.0, 440.0, 0.9, 1.0],
		["walk", 1000.0],
		["line", "SINESTRO", "Hal. Has venido a mi mundo sin avisar. Podría haber enviado un ejército. Prefiero hablar."],
		["line", "SINESTRO", "Mira por esa ventana. Hace veinte años esta ciudad ardía: guerra de facciones, hambre, saqueos."],
		["line", "SINESTRO", "Los Guardianes enviaron informes. Recomendaciones. Paciencia. Mientras, morían miles."],
		["line", "SINESTRO", "Yo hice lo que ellos no se atrevieron. Hoy no hay hambre. No hay guerra. Hay orden."],
		["line", "HAL", "Hay gente que desaparece por decir lo que piensa."],
		["line", "SINESTRO", "Hay gente que siembra el caos que yo tuve que apagar."],
		["line", "HAL", "El miedo no es justicia, Sinestro. Tú me enseñaste que la voluntad está para proteger a los demás. No para aplastarlos."],
		["line", "SINESTRO", "Eso es exactamente lo que hago, Hal. Protegerlos. Incluso de sí mismos."],
		["wait", 1.0],
		["line", "SINESTRO", "Vuelve a Oa. Y no vuelvas a interferir en el gobierno de Korugar."],
		["call", func() -> void: sn.set("facing", 1)],
		["fade", 0.9],
	], next_phase)


# ---------------------------------------------------------------- 5. una elección imposible

func _ph_huida() -> void:
	korugar(4200, 600.0, 1.0)
	katma = npc("katma", 450.0, 140.0, 1)
	var grp: Node2D = add_ward(700.0, 220.0, 0.0, "group", 110.0)
	grp.set("drain", 1.8)
	for x in [1600.0, 2600.0, 3500.0]:
		var g := add_prop("generator", x, 40.0, 0.0)
		g.hp = 40.0
		g.modulate = Color(1.0, 0.85, 0.4)
	cine.play([
		["line", "CONTROL", "Linterna Jordan, Katma Tui: quedan detenidos por espionaje contra el gobierno de Korugar."],
		["line", "KATMA TUI", "Saben lo de las pruebas. Y vienen a por los que nos ayudaron."],
		["line", "HAL", "Nadie se queda atrás."],
	], _huida_go)


func _huida_go() -> void:
	spawn_real([["infantry", 1500, 60], ["infantry", 1700, 200], ["heavy", 1900, 120], ["drone", 1400, 160, 340]])
	goal("Protege a Katma y a los civiles · destruye la vigilancia", func() -> bool: return enemies_alive() == 0 and _gens_left() == 0, _huida_w2)


func _huida_w2() -> void:
	spawn_real([["heavy", 3000, 80], ["infantry", 3200, 200], ["infantry", 200, 140], ["drone", 2800, 120, 360]])
	goal("Resiste a la segunda unidad", func() -> bool: return enemies_alive() == 0, func() -> void:
		cine.play([["line", "KATMA TUI", "La nave de extracción está en el puerto este. ¡Vuela, Hal!"]], next_phase))


func _gens_left() -> int:
	var n: int = 0
	for p in world.get_children():
		if p is Prop and (p as Prop).kind == "generator" and not (p as Prop).dead:
			n += 1
	return n


func on_generator_down(_g: Prop) -> void:
	add_score("explore", 200)
	Sfx.play("explode", -4.0)


func _ph_persecucion() -> void:
	stage("korugar", 3000, 300.0, 150.0)
	city = KorugarCity.new()
	city.set("length", 40000.0)
	city.set("mood", 1.0)
	decor(city, 0.0, -70)
	var events: Array = []
	var ev := func(t: float, f: Callable) -> void: events.append([t, f])
	ev.call(0.4, func() -> void: say("ANILLO", "Persecución: interceptores korugarianos.", 2.2))
	for i in 6:
		ev.call(1.5 + i * 2.2, spawn_mine.bind(260.0 + float((i * 97) % 260)))
	ev.call(3.0, spawn_formation.bind("line", 3))
	ev.call(9.0, spawn_formation.bind("v", 3))
	for i in 4:
		ev.call(2.4 + i * 3.0, spawn_ring.bind(320.0 + float((i * 61) % 180)))
	ev.call(16.0, _extraccion)
	begin_guided(30000.0, events, 400.0)
	hud.objective = "Escapa por la ciudad"
	hud.hint("guided")
	Sfx.music("musica_combate")


func _extraccion() -> void:
	if phase != "persecucion":
		return
	end_guided()
	clear_enemies()
	clear_guided_props()
	bounds = Vector2(29000.0, 32000.0)
	place_hal(29400.0, 150.0, 200.0)
	katma = npc("katma", 30200.0, 180.0, -1)
	var sh: Node2D = add_ward(30500.0, 200.0, 0.0, "ship", 120.0)
	sh.set("shield", 0.3)
	spawn_real([["drone", 31400, 80, 320], ["drone", 31600, 200, 400], ["infantry", 31500, 140], ["heavy", 31700, 100]])
	goal("Defiende la nave de extracción", func() -> bool: return enemies_alive() == 0, func() -> void:
		cine.play([
			["line", "KATMA TUI", "Me quedo, Hal. Alguien tiene que seguir ayudando desde dentro."],
			["line", "HAL", "Te detendrán."],
			["line", "KATMA TUI", "Lo intentarán. Llévate las pruebas a Oa. Haz que escuchen."],
			["fade", 0.9],
		], next_phase))


# ---------------------------------------------------------------- 6. final

func _ph_final() -> void:
	stage("korugar_space", 2400, 900.0, 150.0)
	hal.alt = 320.0
	hal.state = "cutscene"
	cine.play([
		["cam", 1000.0, 420.0, 1.0, 1.0],
		["line", "ANILLO", "Reproduciendo: discurso del gobernador de Korugar."],
		["line", "SINESTRO", "Seguridad. Sacrificio. Unidad. Esto es lo que nos separa del abismo del que salimos.", "serio"],
		["line", "SINESTRO", "Algunos os dirán que sois menos libres. Yo os digo: estáis vivos.", "serio"],
		["line", "HAL", "Para."],
		["wait", 1.4],
		["fade", 0.8],
		["call", _window_scene],
		["wait", 1.0],
		["line", "OFICIAL", "Gobernador. Jordan ha escapado con datos clasificados."],
		["wait", 1.0],
		["line", "SINESTRO", "Entonces los Guardianes tendrán que escuchar nuestra versión de los acontecimientos."],
		["wait", 1.6],
	], _end_chapter)


func _window_scene() -> void:
	clear_stage()
	sky("night")
	bounds = Vector2(0, 2400)
	var pal: Node2D = Palace.new()
	decor(pal, 0.0, -60)
	pal.position = Vector2.ZERO
	var sn: Node2D = npc("sinestro", 1200.0, 160.0, 1)
	sn.set("facing", 1)
	hal.rig.visible = false
	hal.wx = 400.0
	cine.cam_target = Vector2(1250.0, 440.0)


# ---------------------------------------------------------------- clases

## Cámara de vigilancia: barre el suelo con un cono; si Hal (a pie o volando
## bajo) entra en él, salta la alarma. `off` = desactivada.
class VisionCam extends Actor:
	var speed: float = 1.0
	var phase0: float = 0.0
	var off: bool = false
	var _t: float = 0.0
	var span := Vector2.ZERO

	func _process(delta: float) -> void:
		_t += delta
		var c: float = wx + sin(_t * speed + phase0) * 420.0
		span = Vector2(c - 140.0, c + 140.0)
		if not off and not level.cine.active:
			var h: Actor = level.hal
			if h.alt < 320.0 and h.wx > span.x and h.wx < span.y:
				level.spotted()
		sync_pos()
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-30, -20, 60, 40), Color(0.15, 0.15, 0.18))
		draw_circle(Vector2(20, 0), 10.0, Color(1.0, 0.3, 0.2) if not off else Color(0.3, 0.3, 0.3))
		if off:
			return
		var a: float = alt
		var poly := PackedVector2Array([Vector2(0, 10), Vector2(span.x - wx, a), Vector2(span.y - wx, a)])
		draw_colored_polygon(poly, Color(1.0, 0.85, 0.3, 0.14))
		draw_line(Vector2(span.x - wx, a), Vector2(span.y - wx, a), Color(1.0, 0.85, 0.3, 0.5), 4.0)


## Palacio del gobierno de Korugar: sala alta, columnas negras con vetas
## doradas y un gran ventanal sobre la ciudad.
class Palace extends Node2D:
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var y0: float = Actor.FLOOR_Y
		draw_rect(Rect2(-600, y0 - 1600, 3600, 1620), Color(0.07, 0.03, 0.04))
		# ventanal con la ciudad de noche
		draw_rect(Rect2(700, y0 - 1100, 900, 700), Color(0.12, 0.03, 0.05))
		for i in 12:
			var bx: float = 720.0 + i * 74.0
			var h: float = 200.0 + float((i * 131) % 5) * 70.0
			draw_rect(Rect2(bx, y0 - 400 - h, 50, h), Color(0.22, 0.06, 0.08))
			draw_rect(Rect2(bx + 18, y0 - 380 - h, 12, 10), Color(1.0, 0.8, 0.4, 0.5))
		draw_rect(Rect2(700, y0 - 1100, 900, 700), Color(0.9, 0.7, 0.3, 0.6), false, 6.0)
		for c in [-200.0, 300.0, 1900.0, 2400.0]:
			draw_rect(Rect2(c, y0 - 1300, 110, 1300), Color(0.05, 0.04, 0.05))
			draw_rect(Rect2(c + 48, y0 - 1300, 14, 1300), Color(1.0, 0.8, 0.3, 0.25))
		# emblema del gobierno
		draw_arc(Vector2(1150, y0 - 1250), 70.0, 0, TAU, 32, Color(1.0, 0.82, 0.3, 0.8), 8.0, true)
		draw_line(Vector2(1080, y0 - 1250), Vector2(1220, y0 - 1250), Color(1.0, 0.82, 0.3, 0.8), 7.0)
