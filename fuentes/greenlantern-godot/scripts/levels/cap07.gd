extends ChapterBase
## CAPÍTULO 7 · ORDEN ABSOLUTO (2012, Oa y espacio de Korugar).
## Ver docs/CAPITULOS_03_08.md.
##
## Hal lleva a Oa las pruebas de Korugar y descubre que la inacción de los
## Guardianes ante avisos previos es parte del problema. Sin jefe: el foco es
## la investigación y un rescate no letal (la patrulla de Linternas se
## contiene, no se derrota; `harsh_hits` cuenta los golpes graves y el juicio
## lo menciona).
##
## 1 audiencia → 2 hub (Cuerpo dividido) → 3 archivos («La memoria del Cuerpo»)
## 4 respuesta (Sinestro) → 5 «Nadie se queda atrás»: alcanzar → proteger →
##   motores → inhabilitar → patrulla → evacuar
## 6 juicio → 7 problema → 8 final

const C6 := preload("res://scripts/levels/cap06.gd")
const KOR := Color(1.0, 0.82, 0.55)

var ship: Node2D = null
var engines: Node2D = null


func phases() -> Array:
	return ["audiencia", "hub", "archivos", "respuesta", "alcanzar", "proteger", "motores", "inhabilitar", "patrulla", "evacuar", "juicio", "problema", "final"]


func chapter_num() -> int:
	return 7


func chapter_title() -> String:
	return "ORDEN ABSOLUTO"


func chapter_year() -> String:
	return "2012"


func files_seen() -> Array:
	return ["tomar_re", "salaak", "arisia", "chp"]


func end_text() -> String:
	return "Fin del capítulo 7"


func _chamber(kilowog: bool = false) -> void:
	stage("night", 2000, 420.0, 190.0)
	var ch: Node2D = C2.Chamber.new()
	decor(ch, 0.0, -60)
	ch.position = Vector2.ZERO
	guardians_row(660.0, 5, 300.0)
	if kilowog:
		npc("kilowog", 200.0, 120.0, 1)


# ---------------------------------------------------------------- 1. el regreso a Oa

func _ph_audiencia() -> void:
	_chamber()
	cine.play([
		["cam", 1000.0, 400.0, 0.8, 1.0],
		["call", chapter_card],
		["wait", 2.4],
		["walk", 860.0],
		["line", "HAL", "Testimonios, registros de detenciones, órdenes militares y la manipulación de las emisiones. Todo de Korugar. Todo firmado por Sinestro."],
		["line", "INVESTIGADOR", "Sinestro es uno de los agentes más veteranos del Cuerpo. Una acusación así exige investigar antes de actuar."],
		["line", "TRADICIONALISTA", "La estabilidad de un mundo no se juzga solo desde quienes protestan contra su gobierno."],
		["line", "HAL", "Ni desde quienes ya no pueden protestar."],
		["line", "REFORMISTA", "Las pruebas que trae merecen algo más que nuestra desconfianza."],
		["line", "ANCIANO", "Basta. Abriremos una investigación. Hasta que concluya, tienes prohibido volver a Korugar."],
		["fade", 0.9],
	], next_phase)


# ---------------------------------------------------------------- 2. un Cuerpo dividido

func _ph_hub() -> void:
	stage("oa", 4200, 400.0, 150.0)
	oa_decor(2200.0)
	npc("kilowog", 900.0, 60.0, -1)
	npc("tomar_re", 1600.0, 160.0, -1)
	npc("arisia", 2300.0, 80.0, -1)
	npc("chp", 2900.0, 200.0, -1)
	npc("salaak", 3600.0, 120.0, -1)
	talk_poi("kilowog", 860.0, 90.0, "Hablar con Kilowog", [
		["line", "KILOWOG", "Te creo, chico. Pero no basta con tener razón: hay que saber convencer."],
		["line", "KILOWOG", "Y no les regales una sanción. Si te apartan, nadie hablará por Korugar."],
	])
	talk_poi("tomar_re", 1560.0, 190.0, "Hablar con Tomar-Re", [
		["line", "TOMAR-RE", "He leído los informes antiguos de Korugar antes de que lleguen al Consejo. Hay fechas que no cuadran."],
		["line", "TOMAR-RE", "Y párrafos que alguien ha retocado. Ven al archivo cuando puedas."],
	])
	talk_poi("arisia", 2260.0, 110.0, "Hablar con Arisia", [
		["line", "ARISIA", "¿Cómo puede el Cuerpo tolerar algo así? ¿Investigar? ¡Hay gente en celdas ahora mismo!"],
		["line", "HAL", "Por eso no pienso soltarlo."],
		["line", "ARISIA", "Si necesitas a alguien, cuenta conmigo, Hal."],
	])
	talk_poi("chp", 2860.0, 230.0, "Hablar con Ch'p", [
		["line", "CH'P", "Tienes la cara de quien no ha dormido en tres ciclos."],
		["line", "HAL", "Cuatro."],
		["line", "CH'P", "Toma. Una nuez. No arregla nada... pero ayuda un poco."],
	])
	talk_poi("salaak", 3560.0, 150.0, "Hablar con Salaak", [
		["line", "SALAAK", "Si el Cuerpo se salta sus procedimientos cuando le conviene, pierde la legitimidad para exigírselos a nadie."],
		["line", "HAL", "¿Y si los procedimientos dejan a la gente atrás?"],
		["line", "SALAAK", "Entonces se cambian. Desde dentro. No a puñetazos, Jordan."],
	])
	cine.play([["cam", 700.0, 470.0, 0.95, 1.2], ["line", "HAL", "Todo Oa lo sabe ya. Y no todos piensan igual."], ["cam_free"]], func() -> void: hud.hint("walk"))
	hud.objective = "Escucha al Cuerpo · Tomar-Re te espera"
	hub_require(["kilowog", "tomar_re", "salaak"], func() -> void: cine.play([["fade", 0.8]], next_phase))


# ---------------------------------------------------------------- 3. los archivos desaparecidos

func _ph_archivos() -> void:
	stage("night", 4200, 300.0, 150.0)
	decor(Archive.new(), 0.0, -70)
	var tr: Node2D = npc("tomar_re", 500.0, 120.0, 1)
	tr.call("walk_to", 900.0, 200.0)
	title_card("LA MEMORIA DEL CUERPO", "Misión principal", "ARCHIVO DE OA")
	look_poi("informes", 1200.0, 120.0, "Revisar los informes antiguos", [["line", "ANILLO", "Informes de Korugar: 31 alertas en doce años. 19 archivadas sin respuesta."]])
	look_poi("testimonios", 1800.0, 200.0, "Contrastar los testimonios", [["line", "TOMAR-RE", "Los mismos nombres de desaparecidos que trajiste tú. Algunos, de hace ocho años."]])
	look_poi("registros", 2400.0, 80.0, "Recuperar los registros incompletos", [["line", "ANILLO", "Registros truncados. Datos recuperados del duplicado de seguridad."]])
	look_poi("ordenes", 3000.0, 180.0, "Rastrear las órdenes de operaciones", [["line", "ANILLO", "Medidas excepcionales en Korugar: notificadas al Consejo. Acuse de recibo: sí."]])
	look_poi("reclasificar", 3700.0, 120.0, "Descubrir quién reclasificó los documentos", [
		["line", "ANILLO", "Reclasificación autorizada por el Consejo de los Guardianes. Motivo: «estabilidad del sector»."],
		["line", "HAL", "Lo sabían. Todo este tiempo."],
		["line", "TOMAR-RE", "Lo sabían... y decidieron no intervenir. Eso no lo hace menos grave, Hal. Lo hace más."],
	])
	goal_n("Investiga los archivos con Tomar-Re", talked_count.bind(["informes", "testimonios", "registros", "ordenes", "reclasificar"]), 5, func() -> void: cine.play([["fade", 0.8]], next_phase))


# ---------------------------------------------------------------- 4. la respuesta de Sinestro

func _ph_respuesta() -> void:
	_chamber()
	var holo: Node2D = npc("sinestro", 1250.0, 120.0, -1)
	holo.modulate = Color(0.6, 1.0, 0.75, 0.6)
	cine.play([
		["cam", 1050.0, 400.0, 0.85, 1.0],
		["line", "SINESTRO", "Guardianes. Mis medidas evitaron otra guerra civil. Millones de vidas lo atestiguan."],
		["line", "SINESTRO", "Hal Jordan entró en mi mundo sin contexto ni permiso. Ha confundido orden con opresión."],
		["line", "ANCIANO", "Tu respuesta consta en el expediente, Sinestro."],
		["fade", 0.8],
		["call", _palace_private],
		["wait", 0.8],
		["line", "OFICIAL", "Gobernador. ¿Le preocupa la investigación?"],
		["line", "SINESTRO", "Me decepciona. Le enseñé todo lo que sé... y no ha entendido nada."],
		["line", "SINESTRO", "Yo hago lo que otros no se atreven a hacer. Para proteger a mi gente. Alguien tiene que hacerlo."],
		["fade", 0.9],
	], next_phase)


func _palace_private() -> void:
	clear_stage()
	sky("night")
	bounds = Vector2(0, 2400)
	var pal: Node2D = C6.Palace.new()
	decor(pal, 0.0, -60)
	pal.position = Vector2.ZERO
	npc("sinestro", 1200.0, 160.0, 1)
	npc("civil", 800.0, 120.0, 1, {"skin": Color("#c4566e"), "skin_dk": Color("#7a3444")})
	hal.rig.visible = false
	hal.wx = 300.0
	cine.cam_target = Vector2(1050.0, 440.0)


# ---------------------------------------------------------------- 5. «nadie se queda atrás»

## 1/5 Alcanzar la nave antes de que pierda los sistemas.
func _ph_alcanzar() -> void:
	stage("korugar_space", 3000, 300.0, 150.0)
	cine.play([
		["line", "SALAAK", "Alerta: nave civil korugariana interceptada. Korugar la declara terrorista."],
		["line", "TRADICIONALISTA", "Ningún Linterna intervendrá. Esperad a que concluya la investigación."],
		["line", "HAL", "A bordo hay familias. Esperar es dejarlas morir."],
		["line", "ARISIA", "Hal... si vas, es desobediencia directa."],
		["line", "HAL", "Lo sé."],
	], _alcanzar_go)


func _alcanzar_go() -> void:
	title_card("NADIE SE QUEDA ATRÁS", "Misión principal", "ESPACIO DE KORUGAR")
	var events: Array = []
	var ev := func(t: float, f: Callable) -> void: events.append([t, f])
	ev.call(0.6, func() -> void: say("ANILLO", "Sistemas de la nave al 40 %. Y bajando.", 2.4))
	for i in 6:
		ev.call(1.6 + i * 2.0, spawn_ring.bind(300.0 + float((i * 97) % 240)))
	for i in 3:
		ev.call(3.0 + i * 3.6, spawn_mine.bind(320.0 + float((i * 53) % 200)))
	ev.call(14.0, func() -> void:
		if phase == "alcanzar":
			end_guided()
			clear_guided_props()
			next_phase())
	begin_guided(24000.0, events, 400.0)
	hud.objective = "Alcanza la nave civil"
	hud.hint("guided")


## 2/5 Protegerla del fuego de las patrullas.
func _ph_proteger() -> void:
	stage("korugar_space", 3400, 900.0, 150.0)
	hal.alt = 320.0
	ship = add_ward(1500.0, 120.0, 260.0, "ship", 130.0)
	spawn_real([["drone", 2500, 80, 320], ["drone", 2700, 200, 420], ["drone", 300, 140, 300], ["drone", 2600, 120, 260]], KOR)
	goal("Protege la nave del fuego korugariano", func() -> bool: return enemies_alive() == 0, func() -> void:
		cine.play([["line", "PILOTO", "¡Los motores! Si nos dan otra vez, se acabó."]], next_phase))


## 3/5 Escudo alrededor de los motores: se levanta en el punto de anclaje y
## hay que mantenerlo mientras llega la segunda patrulla.
func _ph_motores() -> void:
	stage("korugar_space", 3400, 1100.0, 150.0)
	hal.alt = 320.0
	ship = add_ward(1500.0, 120.0, 260.0, "ship", 110.0)
	engines = add_ward(1150.0, 121.0, 260.0, "engines", 80.0)
	var p := add_poi("escudo", 1150.0, 150.0, "Levantar un escudo sobre los motores")
	p.set_meta("look", "glow")
	hud.objective = "Levanta un escudo sobre los motores"


func on_poi(id: String, _p: Prop) -> void:
	if id != "escudo" or phase != "motores":
		return
	var cost: float = 30.0 * hal.cost_mul
	if hal.will < cost:
		say("ANILLO", "Voluntad insuficiente.", 1.6)
		var p := add_poi("escudo", 1150.0, 150.0, "Levantar un escudo sobre los motores")
		p.set_meta("look", "glow")
		return
	hal.will -= cost
	engines.set("shield", 0.85)
	ship.set("shield", 0.4)
	burst("ring", 1150.0, 121.0, 260.0, Color(0.4, 1.0, 0.6), 3.0)
	Sfx.play("construct", -2.0)
	add_score("constructs", 400)
	say("HAL", "Escudo arriba. Que vengan.", 2.0)
	spawn_real([["drone", 2600, 60, 300], ["drone", 2800, 200, 380], ["drone", 200, 120, 340], ["drone", 2500, 160, 440], ["drone", 2900, 100, 260]], KOR)
	goal("Mantén el escudo de los motores", func() -> bool: return enemies_alive() == 0, next_phase)


## 4/5 Inhabilitar las armas de los cañoneros sin destruir las naves: los
## blindados se rinden al perder la guardia; nada de golpes finales.
func _ph_inhabilitar() -> void:
	stage("hull", 3400, 900.0, 150.0)
	ship = add_ward(500.0, 200.0, 0.0, "ship", 110.0)
	cine.play([
		["line", "HAL", "Abordaje en la cubierta. Son soldados korugarianos cumpliendo órdenes."],
		["line", "HAL", "Les quito las armas. Nada más."],
	], func() -> void:
		spawn_real([["infantry", 2000, 60], ["infantry", 2200, 200], ["heavy", 2400, 120], ["infantry", 2600, 160]], KOR)
		goal("Inhabilita a los asaltantes", func() -> bool: return enemies_alive() == 0, func() -> void: cine.play([["line", "ANILLO", "Firmas de anillo aproximándose. Linternas Verdes."]], next_phase)))


## Patrulla de Linternas enviada a frenar a Hal: se contiene, no se derrota.
func _ph_patrulla() -> void:
	stage("korugar_space", 3200, 900.0, 150.0)
	hal.alt = 320.0
	ship = add_ward(500.0, 160.0, 260.0, "ship", 110.0)
	ship.set("drain", 0.0)
	cine.play([
		["line", "LINTERNA", "Hal Jordan. Orden de los Guardianes: retírate y acompáñanos a Oa."],
		["line", "HAL", "Cuando esa gente esté a salvo. Ni un segundo antes."],
		["line", "LINTERNA", "Entonces tendremos que detenerte."],
		["line", "HAL", "Son compañeros. Solo cumplen órdenes. Contenerlos, nada más."],
	], func() -> void:
		add_rival(2200.0, 80.0, 320.0)
		add_rival(2500.0, 200.0, 400.0)
		add_rival(2800.0, 140.0, 280.0)
		goal_n("Contén a la patrulla sin herirla", func() -> int: return 3 - rivals_left(), 3, next_phase))


## 5/5 Evacuar a los civiles a la nave de rescate.
func _ph_evacuar() -> void:
	stage("hull", 3200, 2600.0, 150.0)
	add_ward(600.0, 200.0, 0.0, "ship", 100.0).set("drain", 0.0)
	safe_x = 900.0
	safe_left = true
	for x in [2600.0, 2750.0, 2900.0, 3050.0]:
		add_civ(x, randf_range(60.0, 220.0), false, false, Color("#c4566e"))
	hal.facing = -1
	goal_n("Evacua a los civiles", func() -> int: return 4 - civs_left(), 4, func() -> void:
		cine.play([
			["line", "PILOTO", "Todos a bordo. Linterna... gracias. Nadie más vino."],
			["line", "HAL", "Ahora id lejos de Korugar."],
			["line", "ANILLO", "Orden directa de los Guardianes: preséntate en Oa de inmediato."],
			["fade", 0.9],
		], next_phase))


# ---------------------------------------------------------------- 6-8. juicio, problema y final

func _ph_juicio() -> void:
	_chamber(true)
	var harm: String = "Contuviste a tus compañeros sin herirlos. Eso consta a tu favor." if harsh_hits == 0 else "Usaste el anillo contra tus compañeros con más fuerza de la necesaria. Eso también consta."
	cine.play([
		["cam", 1000.0, 400.0, 0.8, 1.0],
		["walk", 860.0],
		["line", "TRADICIONALISTA", "Hal Jordan. Insubordinación. Interferencia en un mundo bajo investigación. Uso del anillo contra miembros del Cuerpo."],
		["line", "MEDIADOR", harm],
		["line", "ANCIANO", "El rescate fue un éxito. No te expulsaremos. Quedas bajo supervisión y sin permiso para intervenciones no autorizadas."],
		["fade", 0.8],
		["call", func() -> void:
			clear_stage()
			stage("dusk", 2400, 900.0, 150.0)
			oa_decor(1700.0, true)
			npc("kilowog", 1250.0, 80.0, -1)],
		["wait", 0.6],
		["line", "KILOWOG", "¡¿Supervisión?! ¡Salvaste a una nave entera mientras ellos «investigaban»!"],
		["line", "KILOWOG", "...Pero escúchame, chico: cabeza fría. No les des la excusa para apartarte."],
		["fade", 0.8],
	], next_phase)


func _ph_problema() -> void:
	stage("night", 3000, 900.0, 150.0)
	decor(Archive.new(), 0.0, -70)
	npc("tomar_re", 1250.0, 120.0, -1)
	cine.play([
		["cam", 1100.0, 460.0, 1.0, 1.2],
		["line", "TOMAR-RE", "Lo he confirmado. Las alertas sobre Korugar llegan de hace años. Pasadas por alto, o clasificadas aparte."],
		["line", "HAL", "Entonces no es solo Sinestro. Es también el Consejo que miró hacia otro lado."],
		["line", "TOMAR-RE", "Ten cuidado con decir eso en voz alta, Hal. Aunque sea verdad."],
		["fade", 0.8],
		["call", _palace_private],
		["wait", 0.6],
		["line", "OFICIAL", "Gobernador, ¿reforzamos la seguridad tras la fuga de la nave?"],
		["line", "SINESTRO", "No. Nada de gestos de miedo. Los Guardianes acabarán respaldándome. Siempre lo hacen."],
		["fade", 0.9],
	], next_phase)


func _ph_final() -> void:
	stage("dusk", 2800, 1000.0, 150.0)
	oa_decor(1800.0, true)
	npc("kilowog", 1300.0, 80.0, -1)
	cine.play([
		["cam", 1200.0, 460.0, 1.05, 1.2],
		["line", "HAL", "Llevan milenios decidiendo por todo el universo, Kilowog. Y aun así se equivocan."],
		["line", "KILOWOG", "Todos nos equivocamos, chico. La diferencia está en quién paga el error."],
		["line", "SALAAK", "Comunicado del Consejo: la investigación sobre Korugar continúa. Todos los agentes mantienen sus puestos."],
		["line", "KILOWOG", "Todos. Incluido él."],
		["cam", 1050.0, 420.0, 1.5, 0.5],
		["wait", 1.4],
		["line", "HAL", "Obedecer no siempre es hacer lo correcto."],
		["wait", 1.8],
		["fade", 1.2],
	], _end_chapter)
