extends ChapterBase
## CAPÍTULO 5 · EL GUARDIÁN DEL SECTOR (2012). Ver docs/CAPITULOS_03_08.md.
##
## Cinco años después: Hal es un Linterna veterano. Aparece el reparto de 2012
## (Tomar-Re, Ch'p, Arisia, Katma Tui, Salaak, G'nort) sin desfiles
## obligatorios. Sinestro es un mentor admirado y cercano: nada de Korugar
## todavía. John Stewart no aparece.
##
## I   patrulla (saqueadores contra un transporte)
## II  hub (Oa 2012; Salaak asigna la operación)
## III «Frontera en peligro»: investigacion → rescate → tecnologia → resolucion
## IV-V companeros (charlas y 7 historias opcionales: side_<id>)
## VI  sinestro → VII destino (rumbo a Korugar)

const SIDES := ["kilowog", "tomar_re", "arisia", "chp", "katma", "salaak", "gnort"]
const RAIDERS := Color(1.0, 0.72, 0.6)

var kilowog: Node2D = null
var tomar: Node2D = null
var chp: Node2D = null
var _sub: int = 0
var ship: Node2D = null


func phases() -> Array:
	return ["patrulla", "hub", "investigacion", "rescate", "tecnologia", "resolucion", "companeros", "sinestro", "destino"]


func chapter_num() -> int:
	return 5


func chapter_title() -> String:
	return "EL GUARDIÁN DEL SECTOR"


func chapter_year() -> String:
	return "2012"


func files_seen() -> Array:
	return ["tomar_re", "salaak", "arisia", "chp", "katma_tui", "gnort"]


func _team(x: float, fly: bool = false) -> void:
	if fly:
		kilowog = npc_fly("kilowog", x, 40.0, 240.0, 1)
		tomar = npc_fly("tomar_re", x - 200.0, 160.0, 300.0, 1)
		chp = npc_fly("chp", x + 120.0, 220.0, 200.0, 1)
	else:
		kilowog = npc("kilowog", x, 40.0, 1)
		tomar = npc("tomar_re", x - 200.0, 160.0, 1)
		chp = npc("chp", x + 120.0, 220.0, 1)


# ---------------------------------------------------------------- I. cinco años después

func _ph_patrulla() -> void:
	stage("space", 3400, 900.0, 150.0)
	hal.alt = 320.0
	ship = add_ward(1500.0, 120.0, 260.0, "ship", 120.0)
	cine.play([
		["cam", 1300.0, 420.0, 0.85, 1.2],
		["call", chapter_card],
		["wait", 2.4],
		["line", "ANILLO", "Sector 2814. Señal de socorro: transporte civil bajo ataque."],
		["line", "HAL", "Cinco años y siguen sin aprender a no meterse en mi sector."],
		["cam_free"],
	], _patrulla_go)


func _patrulla_go() -> void:
	spawn_real([["drone", 2300, 60, 320], ["drone", 2500, 200, 420], ["drone", 2700, 120, 260], ["drone", 600, 140, 380]], RAIDERS)
	goal("Protege el transporte de los saqueadores", func() -> bool: return enemies_alive() == 0, _patrulla_wave2)


func _patrulla_wave2() -> void:
	spawn_real([["drone", 2600, 80, 300], ["drone", 2800, 200, 400], ["drone", 300, 100, 340], ["drone", 2400, 160, 460]], RAIDERS)
	say("HAL", "Segunda tanda. Qué entusiastas.", 2.0)
	goal("Protege el transporte de los saqueadores", func() -> bool: return enemies_alive() == 0, _patrulla_end)


func _patrulla_end() -> void:
	cine.play([
		["line", "PILOTO", "¡Gracias, Linterna! Pensábamos que no llegaba nadie."],
		["line", "HAL", "En este sector siempre llega alguien. Buen viaje."],
		["line", "SALAAK", "Jordan. Oa te convoca para una operación conjunta. Preséntate en coordinación. Sin desvíos."],
		["line", "HAL", "¿Yo? ¿Desviarme? Salaak, me ofendes."],
		["fade", 0.9],
	], next_phase)


# ---------------------------------------------------------------- II. el Cuerpo de Linternas Verdes

func _ph_hub() -> void:
	stage("oa", 5200, 400.0, 150.0)
	oa_decor(2600.0)
	kilowog = npc("kilowog", 900.0, 60.0, -1)
	npc("tomar_re", 1500.0, 160.0, -1)
	npc("chp", 1650.0, 200.0, -1)
	npc("arisia", 2300.0, 80.0, -1)
	npc("katma", 2900.0, 180.0, 1)
	npc("gnort", 3400.0, 60.0, -1)
	npc("salaak", 4300.0, 120.0, -1)
	npc("sinestro", 3800.0, 220.0, -1)
	talk_poi("kilowog", 860.0, 90.0, "Hablar con Kilowog", [
		["line", "KILOWOG", "¡Jordan! Cinco años y sigues entrando en Oa como si fuera tu taberna."],
		["line", "HAL", "Es que lo es. Solo que sin bebida."],
		["line", "KILOWOG", "¡Ja! Algunas cosas no cambian."],
	])
	talk_poi("tomar_re", 1460.0, 190.0, "Hablar con Tomar-Re", [
		["line", "TOMAR-RE", "Hal. Leí tu informe del transporte. Eficaz. Algo... ruidoso."],
		["line", "HAL", "Funciona, ¿no?"],
		["line", "TOMAR-RE", "Funciona. Pero entender el problema antes de golpearlo evita muchos ruidos."],
	])
	talk_poi("chp", 1640.0, 230.0, "Hablar con Ch'p", [
		["line", "CH'P", "¡Hal! ¿Has visto mi nueva construcción? ¡Una nuez del tamaño de una luna!"],
		["line", "HAL", "Impresionante. ¿Y qué haces con ella?"],
		["line", "CH'P", "Asustar a los piratas. ¡Funciona mejor de lo que crees!"],
	])
	talk_poi("arisia", 2260.0, 110.0, "Hablar con Arisia", [
		["line", "ARISIA", "Jordan. Me han asignado apoyo en el sector 2815. Vecinos."],
		["line", "ARISIA", "Y antes de que lo digas: no, no me lo ha conseguido mi familia."],
		["line", "HAL", "No iba a decirlo. Iba a decir bienvenida."],
	])
	talk_poi("katma", 2860.0, 210.0, "Hablar con Katma Tui", [
		["line", "KATMA TUI", "Hal Jordan. Sinestro habla bien de ti. Eso no pasa a menudo."],
		["line", "HAL", "¿Le conoces bien?"],
		["line", "KATMA TUI", "Somos del mismo mundo. Eso no siempre significa lo mismo."],
	])
	talk_poi("gnort", 3360.0, 90.0, "Hablar con G'nort", [
		["line", "G'NORT", "¡Hal! ¡Hoy he patrullado mi sector entero sin perderme! Bueno, casi entero."],
		["line", "HAL", "Eso es un progreso, G'nort."],
		["line", "G'NORT", "¡Lo sé! Un día de estos me dan una misión de verdad. Ya verás."],
	])
	talk_poi("salaak", 4260.0, 150.0, "Presentarse ante Salaak", [
		["line", "SALAAK", "Jordan. Desapariciones y ataques en una ruta comercial del límite exterior."],
		["line", "SALAAK", "Operación conjunta: Kilowog, Tomar-Re, Ch'p y tú. Coordinas en el terreno. Según procedimiento."],
		["line", "HAL", "¿Desde cuándo me dejas coordinar algo?"],
		["line", "SALAAK", "Desde que Tomar-Re me lo pidió por escrito. Tres veces. No me hagas arrepentirme."],
	])
	cine.play([["cam", 700.0, 470.0, 0.95, 1.2], ["line", "HAL", "Oa. Cinco años y todavía impresiona."], ["cam_free"]], func() -> void: hud.hint("walk"))
	hud.objective = "Recorre Oa · preséntate ante Salaak"
	hub_require(["salaak"], func() -> void: cine.play([["fade", 0.8]], next_phase))


# ---------------------------------------------------------------- III. «frontera en peligro»

## 1. Investigación: restos de naves; Tomar-Re dirige, Ch'p rastrea,
## Kilowog asegura el perímetro y Hal coordina.
func _ph_investigacion() -> void:
	stage("hull", 3800, 400.0, 150.0)
	_team(300.0)
	tomar.call("walk_to", 1100.0, 260.0)
	chp.call("walk_to", 2100.0, 300.0)
	kilowog.call("walk_to", 3200.0, 260.0)
	look_poi("casco", 1100.0, 150.0, "Analizar los daños del casco", [["line", "TOMAR-RE", "Cortes limpios. No buscaban destruir la nave, sino abrirla."]])
	look_poi("rastro", 2100.0, 220.0, "Seguir el rastro con Ch'p", [["line", "CH'P", "¡Aquí! Por este conducto se arrastraron supervivientes. Huelen a miedo... y a aceite."]])
	look_poi("senal", 2700.0, 100.0, "Localizar señales de vida", [["line", "ANILLO", "Señales de vida: transporte averiado a 40 000 kilómetros."]])
	look_poi("reconstruir", 3300.0, 180.0, "Reconstruir los hechos con el anillo", [
		["line", "ANILLO", "Reconstrucción: emboscada coordinada. Armas diseñadas para interferir en anillos de poder."],
		["line", "KILOWOG", "¿Armas contra Linternas? Esto no es un grupo de piratas cualquiera."],
		["line", "TOMAR-RE", "No saquemos conclusiones. Primero, los supervivientes."],
	])
	cine.play([["cam", 900.0, 460.0, 0.9, 1.2], ["line", "TOMAR-RE", "Despacio, Hal. Los restos cuentan la historia si se les escucha."], ["cam_free"]], func() -> void:
		goal_n("Investiga los restos", talked_count.bind(["casco", "rastro", "senal", "reconstruir"]), 4, func() -> void: cine.play([["fade", 0.8]], next_phase)))


## 2. Rescate: proteger el transporte mientras cada uno hace lo suyo.
func _ph_rescate() -> void:
	stage("hull", 3600, 1400.0, 150.0)
	ship = add_ward(900.0, 200.0, 0.0, "ship", 140.0)
	_team(1100.0)
	ally_fight(kilowog, 2.6, 14.0)
	ally_fight(chp, 2.0, 6.0)
	ship.set("shield", 0.5)
	cine.play([
		["line", "KILOWOG", "¡Yo me quedo con los grandes!"],
		["line", "TOMAR-RE", "Levanto defensas sobre el transporte. Hal, la estructura de babor cede."],
		["line", "CH'P", "¡Yo me cuelo por los huecos y saco a los de dentro!"],
	], _rescate_go)


func _rescate_go() -> void:
	add_strut(1700.0, 120.0, 30.0)
	spawn_real([["infantry", 2600, 60], ["heavy", 2800, 160], ["infantry", 3000, 220], ["drone", 2400, 120, 340]], RAIDERS)
	_sub = 1
	goal("Protege el transporte · oleada 1/2", func() -> bool: return enemies_alive() == 0, _rescate_w2)


func _rescate_w2() -> void:
	spawn_real([["heavy", 2700, 80], ["infantry", 2900, 200], ["drone", 2500, 160, 380], ["drone", 300, 100, 320], ["infantry", 200, 140]], RAIDERS)
	goal("Protege el transporte · oleada 2/2", func() -> bool: return enemies_alive() == 0, func() -> void:
		cine.play([["line", "CH'P", "¡Todos los de dentro están bien! Y uno me ha dado una galleta."], ["fade", 0.8]], next_phase))


## 3. Enfrentamiento: tecnología hostil contra Linternas (campos que impiden
## volar y encarecen las construcciones).
func _ph_tecnologia() -> void:
	stage("hull", 4200, 400.0, 150.0)
	_team(250.0)
	ally_fight(kilowog, 3.0, 12.0)
	ally_fight(tomar, 3.4, 8.0)
	field = Vector2(1300.0, 2900.0)
	var g1 := add_prop("generator", 1900.0, 60.0, 0.0)
	var g2 := add_prop("generator", 2600.0, 200.0, 0.0)
	g1.hp = 60.0
	g2.hp = 60.0
	cine.play([
		["line", "ANILLO", "Advertencia: campo de interferencia. Vuelo inhibido. Coste de construcción aumentado."],
		["line", "TOMAR-RE", "Lo que temía. Alguien ha estudiado cómo funcionan nuestros anillos."],
		["line", "HAL", "Pues vamos a darles una lección práctica."],
	], func() -> void:
		spawn_real([["heavy", 2200, 100], ["infantry", 2500, 200], ["infantry", 2800, 60]], RAIDERS)
		goal("Desactiva los generadores de interferencia", func() -> bool: return field.x < 0.0, _tec_after))


func _tec_after() -> void:
	field = Vector2(-1, -1)
	spawn_real([["heavy", 3400, 100], ["drone", 3300, 160, 380], ["drone", 3600, 60, 300], ["infantry", 3700, 200]], RAIDERS)
	goal("Derrota a los atacantes", func() -> bool: return enemies_alive() == 0, func() -> void: next_phase())


func _tk_tecnologia(_d: float) -> void:
	hal.cost_mul = 1.6 if (field.x >= 0.0 and hal.wx > field.x and hal.wx < field.y) else 1.0


func on_generator_down(g: Prop) -> void:
	add_score("explore", 250)
	add_score("constructs", 120)
	Sfx.play("explode", -4.0)
	var alive: int = 0
	for p in world.get_children():
		if p is Prop and (p as Prop).kind == "generator" and not (p as Prop).dead and p != g:
			alive += 1
	if alive == 0:
		field = Vector2(-1, -1)
		say("ANILLO", "Interferencia eliminada.", 2.0)


## 4. Resolución: evacuar a los supervivientes y cerrar el incidente.
func _ph_resolucion() -> void:
	stage("hull", 3200, 2600.0, 150.0)
	_team(2400.0)
	ship = add_ward(500.0, 200.0, 0.0, "ship", 100.0)
	safe_x = 800.0
	safe_left = true
	for x in [2700.0, 2850.0, 3000.0]:
		add_civ(x, randf_range(60.0, 220.0), false, false, Color("#a8b8d0"))
	hal.facing = -1
	goal_n("Evacua a los supervivientes a la nave", func() -> int: return 3 - civs_left(), 3, func() -> void:
		cine.play([
			["line", "TOMAR-RE", "Incidente cerrado. Pero esas armas... Quiero saber quién las fabricó."],
			["line", "KILOWOG", "Primero, a Oa. Luego jugáis a detectives."],
			["line", "CH'P", "¡Yo invito a las nueces!"],
			["fade", 0.9],
		], next_phase))


# ---------------------------------------------------------------- IV-V. compañeros e historias

func _ph_companeros() -> void:
	stage("dusk", 5200, 400.0, 150.0)
	oa_decor(2600.0)
	var spots := {"kilowog": 900.0, "tomar_re": 1500.0, "arisia": 2100.0, "chp": 2700.0, "katma": 3300.0, "salaak": 3900.0, "gnort": 4500.0}
	add_poi("continuar", 5000.0, 150.0, "Ir a ver a Sinestro").set_meta("look", "glow")
	var done: Array = Game.progress.get("cap5_side", [])
	for k in SIDES:
		var x: float = float(spots[k])
		npc(k, x, 80.0, -1)
		talk_poi("m_" + k, x - 40.0, 110.0, "Hablar con %s" % Reparto.cast(_who(k))["name"], _moment(k))
		if not done.has(k):
			var p := add_poi("side_" + k, x + 60.0, 200.0, "Historia: %s" % _side_name(k))
			p.set_meta("look", "glow")
	hud.objective = "Habla con tus compañeros · historias opcionales · después, Sinestro"


func _who(k: String) -> String:
	return {"kilowog": "KILOWOG", "tomar_re": "TOMAR-RE", "arisia": "ARISIA", "chp": "CH'P", "katma": "KATMA TUI", "salaak": "SALAAK", "gnort": "G'NORT"}[k]


func _side_name(k: String) -> String:
	return {"kilowog": "El peso de enseñar", "tomar_re": "Lo que dejamos sin investigar", "arisia": "Mi propio nombre",
		"chp": "El tamaño de un héroe", "katma": "Una patria dividida", "salaak": "La norma y la realidad", "gnort": "El momento decisivo"}[k]


func _moment(k: String) -> Array:
	match k:
		"kilowog":
			return [["line", "KILOWOG", "¿Te acuerdas de tu primer día? «¿Poozer?». ¡Ja! Mírate ahora."], ["line", "HAL", "Sigo sin saber qué significa exactamente."], ["line", "KILOWOG", "Significa que has cambiado, chico. Para bien."]]
		"tomar_re":
			return [["line", "TOMAR-RE", "¿Hasta dónde debe intervenir el Cuerpo en otras civilizaciones, Hal?"], ["line", "HAL", "Hasta donde haga falta para que nadie salga herido."], ["line", "TOMAR-RE", "¿Y quién decide cuánto hace falta? Esa es la pregunta difícil."]]
		"arisia":
			return [["line", "ARISIA", "Todos me miran como «la hija de». Quiero que me miren como Arisia."], ["line", "HAL", "Entonces haz lo que hiciste hoy en el 2815. Eso lo hiciste tú."]]
		"chp":
			return [["line", "CH'P", "¿Sabes qué es lo mejor de ser pequeño? ¡Que nadie te ve venir!"], ["line", "HAL", "Te he visto venir. Por las migas de nuez."], ["line", "CH'P", "...Tengo que mejorar eso."]]
		"katma":
			return [["line", "KATMA TUI", "Korugar es un mundo ordenado. Muy ordenado."], ["line", "HAL", "¿Eso es bueno?"], ["line", "KATMA TUI", "Depende de a quién le preguntes. Y de si puede contestar."]]
		"salaak":
			return [["line", "SALAAK", "Mil sectores pidiendo ayuda a la vez, Jordan. Sin procedimientos, esto sería el caos."], ["line", "HAL", "Y con demasiados, la ayuda llega tarde."], ["line", "SALAAK", "...Por eso existimos los dos, supongo."]]
		_:
			return [["line", "G'NORT", "¿Crees que algún día seré un Linterna de los buenos, Hal?"], ["line", "HAL", "Ya lo eres, G'nort. Solo te falta creértelo."]]


func on_poi(id: String, _p: Prop) -> void:
	if id == "continuar":
		Game.flash_fade(0.8)
		_start_phase("sinestro")
	elif id.begins_with("side_"):
		Game.flash_fade(0.8)
		_start_phase(id)


func _side_done(k: String) -> void:
	var done: Array = Game.progress.get("cap5_side", [])
	if not done.has(k):
		done.append(k)
	Game.progress["cap5_side"] = done
	Game.save_game()
	add_score("objectives", 400)
	cine.play([["fade", 0.8]], func() -> void: _start_phase("companeros"))


## Kilowog · «El peso de enseñar»: proteger a reclutas en una simulación.
func _ph_side_kilowog() -> void:
	stage("oa", 3000, 700.0, 150.0)
	oa_decor(1600.0)
	var kw: Node2D = npc("kilowog", 400.0, 40.0, 1)
	add_ward(500.0, 200.0, 0.0, "group", 100.0)
	ally_fight(kw, 3.0, 10.0)
	cine.play([
		["line", "KILOWOG", "Mi instructor se llamaba Ermey. Duro como una roca. Lo odié dos años."],
		["line", "KILOWOG", "Luego vi morir a reclutas que nadie había preparado. Desde entonces entiendo por qué apretaba."],
		["line", "KILOWOG", "Hoy los reclutas son ellos. Que no les toque ni un disparo."],
	], func() -> void:
		spawn_wave([["infantry", 2000, 60], ["infantry", 2200, 200], ["heavy", 2400, 120], ["drone", 1800, 150, 340], ["infantry", 100, 100]])
		goal("Protege a los reclutas", func() -> bool: return enemies_alive() == 0, _side_done.bind("kilowog")))


## Tomar-Re · «Lo que dejamos sin investigar»: informes archivados a medias.
func _ph_side_tomar_re() -> void:
	stage("night", 3400, 400.0, 150.0)
	decor(Archive.new(), 0.0, -70)
	npc("tomar_re", 700.0, 80.0, -1)
	look_poi("inf1", 1100.0, 120.0, "Revisar el informe 2814-A", [["line", "TOMAR-RE", "Cerrado por «falta de recursos». Nadie volvió a abrirlo."]])
	look_poi("inf2", 1800.0, 200.0, "Contrastar los testimonios", [["line", "HAL", "Tres testigos, tres versiones. Y nadie preguntó por qué."]])
	look_poi("inf3", 2500.0, 80.0, "Reconstruir la ruta", [["line", "ANILLO", "La ruta coincide con las desapariciones de hoy."]])
	look_poi("inf4", 3000.0, 180.0, "Conclusión", [
		["line", "TOMAR-RE", "Cumplimos órdenes y archivamos. A veces cumplir órdenes no basta, Hal."],
		["line", "HAL", "Entonces lo abrimos de nuevo."],
	])
	goal_n("Investiga los informes archivados", talked_count.bind(["inf1", "inf2", "inf3", "inf4"]), 4, _side_done.bind("tomar_re"))


## Arisia · «Mi propio nombre»: vuelo de precisión y rescate.
func _ph_side_arisia() -> void:
	stage("space", 3000, 400.0, 150.0)
	var events: Array = []
	var ev := func(t: float, f: Callable) -> void: events.append([t, f])
	ev.call(0.4, func() -> void: say("ARISIA", "Sígueme si puedes, veterano. Esto lo diseñé yo.", 2.6))
	for i in 8:
		ev.call(1.4 + i * 1.8, spawn_ring.bind(280.0 + float((i * 113) % 260)))
	for i in 4:
		ev.call(4.0 + i * 3.4, spawn_mine.bind(300.0 + float((i * 71) % 200)))
	ev.call(17.0, func() -> void:
		end_guided()
		cine.play([["line", "ARISIA", "No está mal, Jordan. Y lo he montado sola. Sin apellidos de por medio."], ["line", "HAL", "Se nota. Es endiablado."]], _side_done.bind("arisia")))
	begin_guided(22000.0, events, 400.0)
	hud.objective = "Sigue a Arisia"


## Ch'p · «El tamaño de un héroe»: infiltración en espacios estrechos.
func _ph_side_chp() -> void:
	stage("inside", 3600, 400.0, 150.0)
	var st: Node2D = StationInterior.new()
	st.set("length", 3600.0)
	st.set("dark", 0.75)
	decor(st, 0.0, -70)
	npc("chp", 600.0, 200.0, 1)
	field = Vector2(900.0, 3000.0)
	for x in [1400.0, 2100.0, 2800.0]:
		var g := add_prop("generator", x, 120.0, 0.0)
		g.hp = 40.0
	cine.play([
		["line", "CH'P", "Los huecos son mi especialidad... pero ahí dentro está muy oscuro. Y es muy estrecho. Y..."],
		["line", "HAL", "Yo te cubro desde aquí. Tú apaga lo que yo no alcanzo."],
		["line", "CH'P", "Vale. Pequeño, pero valiente. Pequeño, pero valiente..."],
	], func() -> void:
		spawn_wave([["drone", 1800, 120, 300], ["drone", 2500, 200, 340]])
		goal("Apaga los generadores con Ch'p", func() -> bool: return field.x < 0.0, _side_done.bind("chp")))


## Katma Tui · «Una patria dividida»: primeras noticias de Korugar.
func _ph_side_katma() -> void:
	stage("night", 2600, 600.0, 150.0)
	oa_decor(1500.0, true)
	npc("katma", 1000.0, 120.0, -1)
	look_poi("noticias", 1500.0, 160.0, "Escuchar las noticias de Korugar", [["line", "ANILLO", "Korugar: cero incidentes este ciclo. Cero protestas. Cero."]])
	talk_poi("katma_talk", 960.0, 150.0, "Hablar con Katma Tui", [
		["line", "KATMA TUI", "Cero protestas en un planeta entero. ¿Te parece normal, Hal?"],
		["line", "HAL", "Me parece... tranquilo."],
		["line", "KATMA TUI", "Tranquilo. Sí. Esa es la palabra que usan."],
		["line", "HAL", "Sinestro protege Korugar. Si hubiera algo, lo sabría."],
		["line", "KATMA TUI", "Respeto lo que piensas de él. Solo te pido que algún día mires por ti mismo."],
	])
	hub_require(["noticias", "katma_talk"], _side_done.bind("katma"))
	hud.objective = "Escucha a Katma Tui"


## Salaak · «La norma y la realidad»: el procedimiento contra el reloj.
func _ph_side_salaak() -> void:
	stage("inside", 3200, 400.0, 150.0)
	var st: Node2D = StationInterior.new()
	st.set("length", 3200.0)
	decor(st, 0.0, -70)
	safe_x = 500.0
	safe_left = true
	cine.play([
		["line", "SALAAK", "Jordan, el protocolo exige esperar autorización del sector antes de entrar."],
		["line", "HAL", "La estructura no va a esperar a tu autorización."],
		["line", "SALAAK", "...Autorización concedida. Procedimiento de urgencia. Que conste en acta."],
	], func() -> void:
		add_strut(1400.0, 100.0, 24.0)
		add_civ(1900.0, 180.0, true)
		add_civ(2400.0, 90.0, true)
		goal_n("Rescata a los atrapados", func() -> int: return 2 - civs_left(), 2, func() -> void:
			cine.play([["line", "SALAAK", "Todos fuera. Y en el tiempo. Redactaré el informe... con algunas omisiones."]], _side_done.bind("salaak"))))


## G'nort · «El momento decisivo».
func _ph_side_gnort() -> void:
	stage("hull", 3000, 600.0, 150.0)
	var gn: Node2D = npc("gnort", 400.0, 100.0, 1)
	ally_fight(gn, 2.2, 10.0)
	cine.play([
		["line", "G'NORT", "¡Hal! Una misión de verdad. Yo... no la estropearé. Seguramente."],
	], func() -> void:
		spawn_real([["heavy", 2000, 80], ["infantry", 2200, 200], ["infantry", 2400, 120]], RAIDERS)
		goal("Derrota a los piratas con G'nort", func() -> bool: return enemies_alive() == 0, func() -> void:
			cine.play([
				["line", "G'NORT", "¡Lo he visto! ¡Ese iba a dispararte por la espalda y lo he parado yo!"],
				["line", "HAL", "Lo has hecho, G'nort. Me has salvado."],
				["line", "G'NORT", "...¿De verdad? ¡Guau!"],
			], _side_done.bind("gnort"))))


# ---------------------------------------------------------------- VI-VII. un Cuerpo, muchas voluntades

func _ph_sinestro() -> void:
	stage("dusk", 2800, 1000.0, 150.0)
	oa_decor(1800.0, true)
	npc("sinestro", 1350.0, 80.0, -1)
	cine.play([
		["cam", 1200.0, 460.0, 1.05, 1.2],
		["line", "SINESTRO", "Hal. Me han contado lo de la ruta exterior. Coordinaste a tres Linternas veteranos sin perder a nadie."],
		["line", "HAL", "Tuve buenos maestros."],
		["line", "SINESTRO", "Tuviste un maestro exigente. El resto lo pusiste tú."],
		["line", "SINESTRO", "Hace cinco años no habría apostado por ti. Hoy te confiaría mi sector."],
		["line", "HAL", "Viniendo de ti, eso es casi un abrazo."],
		["line", "SINESTRO", "No tientes a la suerte."],
		["fade", 0.8],
	], next_phase)


func _ph_destino() -> void:
	stage("night", 2800, 1000.0, 150.0)
	oa_decor(2000.0, true)
	npc("salaak", 700.0, 60.0, 1)
	npc("sinestro", 1350.0, 100.0, -1)
	cine.play([
		["cam", 1100.0, 460.0, 1.0, 1.2],
		["line", "SALAAK", "Nueva orden de los Guardianes, Jordan: investigar sucesos en el sector de Korugar. Rutinario."],
		["line", "HAL", "¿Korugar? Es tu mundo, Sinestro."],
		["line", "SINESTRO", "Lo es. Y lo encontrarás en orden."],
		["line", "SINESTRO", "Un consejo: observa, escucha y comprende antes de actuar. Korugar no es la Tierra."],
		["line", "HAL", "Observar, escuchar, comprender. Lo intentaré."],
		["call", func() -> void:
			hal.state = "cutscene"
			var tw := create_tween()
			tw.tween_property(hal, "alt", 900.0, 2.4).set_trans(Tween.TRANS_SINE)],
		["cam", 1400.0, 200.0, 0.7, 0.4],
		["wait", 2.8],
	], _end_chapter)


func end_text() -> String:
	return "Fin del capítulo 5"


func debug_phase(p: String) -> void:
	if p.begins_with("side_"):
		if cine.active:
			cine.skip()
		_start_phase(p)
		return
	if p == "avanza" and phase == "companeros" and not cine.active:
		on_poi("continuar", null)
		return
	super.debug_phase(p)
