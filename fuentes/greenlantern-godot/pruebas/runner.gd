extends Node
## Ejecutor de pruebas: abre una misión, simula entradas por guion y guarda
## capturas. Uso:
##   Godot --path . res://pruebas/Runner.tscn -- mision=sim guion=combate shots=DIR
##   Capítulo 1: escena=cap1 guion=capitulo | guion=prologo | guion=intro (los demás empiezan en el vuelo)
##   Aeródromo del Capítulo 1 por tramos: escena=cap1 guion=aerodromo (perf=2 para el perfil Bajo)
##   Shaders: escena=cap1 guion=visual fase=jefe (con ventana)
##   Retratos del Capítulo 1: escena=cap1 guion=retratos (estado de cada PNG y
##   una captura de cada uno en el diálogo y en la radio)
##   Capítulo 2: escena=cap2 guion=fase fase=llegada|camara|construcciones|circuito|combate|duelo|descanso|noche
##   o guion=capitulo2 (todas las fases seguidas, con capturas)
##   Capítulos 3-8: escena=cap3..cap8 guion=recorrido (todo el capítulo) | guion=fase fase=NOMBRE
##   Capítulo 3, vuelo de la prueba conjunta y llegada (escena=cap3 guion=conjunta)
##   Capítulo 4, llegada a la estación K-7 (escena=cap4 guion=aterrizaje)
##   Capítulo 4, constructos de Sinestro (escena=cap4 guion=constructos_sinestro)
##   Capítulo 4, Kilowog en el entrenamiento (escena=cap4 guion=entreno_kilowog)
##   Capítulo 3, ejercicios de Sinestro (escena=cap3 guion=sinestro_ajustes): cápsula
##   del desvío (amenaza, protección, daño), cuerda del GANCHO y aterrizaje de Hal
##   Menú principal (escena=title): guion=menu (teclado/mando) | guion=raton
##   Hoja de poses de Hal para SpriteFrames: guion=hoja_hal (assets/art/hal_hoja/)
##   Reparto de rigs con piezas (Hal, Linternas y Guardianes): guion=reparto shots=DIR
##   Constructos (ligero y fuerte de cada construcción, con capturas): guion=constructos
##   (sin_arte=1 dibuja los constructos con sus formas vectoriales, para comparar)
##   Retrato alternativo para comparar diseños: retrato=hal:C:/ruta/imagen.png (base y variantes)
## Sin ventana (--headless) solo comprueba que no haya errores de ejecución.

var args := {}
var level: Node
var t: float = 0.0
var shot_i: int = 0
## Guardar una captura cuesta ~0,12 s: ese tiempo no cuenta en el reloj del guion (si no,
## la siguiente captura se adelanta respecto al juego y cae antes de lo que se quería ver).
var _tras_captura: bool = false
var script_name: String = "combate"
var plan: Array = []
var plan_i: int = 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.split("=")
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	Game.mission = String(args.get("mision", "sim"))
	Game.settings["difficulty"] = int(args.get("dif", "1"))
	ConstructFx.solo_vector = args.get("sin_arte", "0") == "1"
	if args.has("retrato"):
		var r: PackedStringArray = String(args["retrato"]).split(":", true, 1)
		if r.size() != 2 or not Reparto.sustituir(r[0], r[1]):
			push_error("retrato: no se pudo cargar " + String(args["retrato"]))
	if args.has("perf"):
		# perfil de rendimiento forzado (0 alto, 1 medio, 2 bajo), p. ej. para ver las auras PNG
		Game.settings["perf"] = int(args["perf"])
	if args.has("touch"):
		Game.settings["touch"] = int(args["touch"])
		Game.settings["touch_tutorial_done"] = true
	script_name = String(args.get("guion", "combate"))
	# el Capítulo 1 empieza en el vuelo salvo en el guion de la introducción
	if script_name not in ["intro", "aerodromo"] and String(args.get("intro", "0")) != "1":
		Game.set_meta("gl_sin_intro", true)
	var scenes := {"title": "res://scenes/Title.tscn", "sim": "res://scenes/Sim.tscn", "cap1": "res://scenes/Cap01.tscn", "cap2": "res://scenes/Cap02.tscn"}
	for n in range(3, 9):
		scenes["cap%d" % n] = "res://scenes/Cap%02d.tscn" % n
	if script_name == "hoja_hal":
		# hoja de poses de Hal para SpriteFrames (sin misión): herramientas/hoja_hal.gd
		add_child.call_deferred((load("res://herramientas/hoja_hal.gd") as GDScript).new())
		return
	if script_name == "reparto":
		# Lanterns y Guardianes con piezas PNG en fila (revisión visual): herramientas/reparto_rigs.gd
		add_child.call_deferred((load("res://herramientas/reparto_rigs.gd") as GDScript).new())
		return
	var path: String = String(scenes.get(String(args.get("escena", "sim")), "res://scenes/Sim.tscn"))
	_boot.call_deferred(path)
	plan = _plan(script_name)


## El ejecutor no es la escena actual: así sobrevive a los cambios de escena.
func _boot(path: String) -> void:
	var sc: Node = (load(path) as PackedScene).instantiate()
	get_tree().root.add_child(sc)
	get_tree().current_scene = sc


func _plan(n: String) -> Array:
	# [tiempo, acción, pulsar(true)/soltar(false) | "shot" | "call:metodo"]
	match n:
		"combate":
			return [[1.0, "shot"], [1.2, "move_right", true], [2.4, "move_right", false], [2.5, "attack_light", true], [2.55, "attack_light", false],
				[2.7, "attack_light", true], [2.75, "attack_light", false], [2.8, "shot"], [3.0, "ascend", true], [3.6, "ascend", false], [3.7, "shot"],
				[3.8, "c2", true], [3.85, "c2", false], [4.0, "attack_heavy", true], [4.2, "shot"], [4.25, "attack_heavy", false],
				[4.5, "c1", true], [4.55, "c1", false], [4.6, "attack_heavy", true], [4.85, "shot"], [4.9, "attack_heavy", false],
				[5.5, "c4", true], [5.55, "c4", false], [5.6, "attack_light", true], [5.65, "attack_light", false], [5.7, "shot"],
				[6.0, "c3", true], [6.05, "c3", false], [6.1, "attack_heavy", true], [6.6, "shot"], [7.0, "attack_heavy", false],
				[7.2, "c6", true], [7.25, "c6", false], [7.3, "attack_heavy", true], [7.45, "shot"], [7.5, "attack_heavy", false],
				[8.5, "shot"], [9.0, "end"]]
		"escudo":
			# la cúpula en el suelo, cómo se cierra al despegar y la esfera en vuelo
			return [[0.5, "call:intocable"], [2.6, "shield", true], [3.1, "shot"], [3.2, "shield", false], [3.6, "ascend", true], [4.0, "shield", true], [4.08, "shot"], [4.2, "ascend", false],
				[4.9, "shot"], [5.0, "shield", false], [5.3, "descend", true], [5.5, "shield", true], [6.0, "shot"], [6.6, "end"]]
		"constructos":
			# las 6 construcciones, ligero y fuerte, con captura en el instante del golpe
			# Hal invulnerable: un disparo enemigo no interrumpe el ataque que se captura
			var pl: Array = [[0.5, "call:intocable"], [1.0, "move_right", true], [2.7, "move_right", false]]
			var tiro_fuerte := [0.42, 0.2, 0.35, 0.38, 0.22, 0.25]
			var tt: float = 3.0
			for k in 6:
				var c: String = "c%d" % (k + 1)
				# dos pulsaciones: si un disparo enemigo aturde a Hal, la segunda entra
				pl.append_array([[tt - 0.3, c, true], [tt - 0.25, c, false], [tt, c, true], [tt + 0.05, c, false]])
				var golpes: int = 3 if k == 0 else 1
				for g in golpes:
					var t0: float = tt + 0.15 + g * 0.42
					pl.append_array([[t0, "attack_light", true], [t0 + 0.05, "attack_light", false], [t0 + 0.12, "shot"]])
				var th: float = tt + 0.3 + golpes * 0.42
				# captura a mitad del gesto (anclaje a la mano) y en el golpe
				pl.append_array([[th, "attack_heavy", true], [th + tiro_fuerte[k] * 0.5, "shot"], [th + tiro_fuerte[k], "shot"], [th + 0.7, "attack_heavy", false]])
				tt = th + 1.6
			pl.append([tt + 0.5, "end"])
			return pl
		"fases":
			return [[0.5, "call:barrier"], [1.0, "shot"], [1.5, "call:arena_b"], [3.0, "shot"], [3.5, "call:guided"], [6.0, "shot"], [10.0, "shot"], [14.0, "shot"],
				[14.5, "call:boss"], [17.5, "shot"], [21.0, "shot"], [25.0, "shot"], [25.5, "call:win"], [27.0, "shot"], [28.0, "end"]]
		"capitulo":
			# Capítulo 1: una captura de cada fase (escena=cap1)
			return [[1.0, "shot"], [4.0, "shot"], [15.9, "shot"], [16.5, "call:desierto"], [17.2, "call:skip"], [17.6, "shot"],
				[17.8, "move_right", true], [19.6, "move_right", false], [19.8, "shot"], [20.5, "call:abin"], [23.5, "shot"], [27.0, "shot"],
				[28.0, "call:prueba"], [28.4, "call:skip"], [30.2, "shot"], [30.3, "attack_light", true], [30.35, "attack_light", false],
				[30.5, "attack_light", true], [30.55, "attack_light", false], [30.7, "shot"], [32.0, "call:jefe"], [33.5, "shot"],
				[34.0, "call:skip"], [36.0, "shot"], [37.0, "call:juramento"], [41.0, "shot"], [47.0, "shot"], [51.0, "shot"],
				[52.0, "call:vuelo"], [52.3, "call:skip"], [52.5, "ascend", true], [53.3, "ascend", false], [53.4, "move_right", true],
				[54.6, "shot"], [55.0, "move_right", false], [56.0, "call:ascenso"], [59.0, "shot"], [66.0, "shot"], [72.0, "shot"],
				[77.0, "shot"], [80.0, "end"]]
		"intro":
			# introducción del Capítulo 1 (2007, Hal sube al caza) sin saltar
			# el jugador camina hasta la escalerilla (auto) y sube con Interactuar
			var it: Array = [[9.4, "call:ir_caza"], [19.4, "call:embarcar"]]
			for i in 48:
				it.append([0.6 + i * 1.0, "shot"])
			for i in 22:
				it.append([19.5 + i * 0.2, "shot"])
			it.sort_custom(func(x, y): return float(x[0]) < float(y[0]))
			it.append([49.0, "end"])
			return it
		"aerodromo":
			# primera zona del Capítulo 1 por tramos (escena=cap1): una captura en cada parada
			var ae: Array = [[0.4, "call:skip"]]
			var paradas: Array = [330, 760, 1100, 1500, 1900, 2250, 2560, 2760, 3300]
			for i in paradas.size():
				ae.append([1.4 + i * 1.5, "call:hal_x_%d" % paradas[i]])
				ae.append([2.7 + i * 1.5, "shot"])
			ae.append([3.0 + paradas.size() * 1.5, "end"])
			return ae
		"juramento":
			# juramento sin saltar: transformación y retroceso de cámara
			var jp: Array = [[0.5, "call:juramento"]]
			for i in 30:
				jp.append([1.5 + i * 1.0, "shot"])
			jp.append([32.0, "end"])
			return jp
		"prologo":
			# recorrido completo del prólogo hasta el aterrizaje, sin saltos
			return [[3.0, "ascend", true], [3.5, "ascend", false], [20.0, "shot"], [34.0, "shot"], [40.0, "shot"], [52.0, "shot"],
				[53.0, "call:skip"], [54.0, "move_right", true], [58.0, "move_right", false], [58.5, "shot"], [60.0, "end"]]
		"prologo_fotos":
			# prólogo completo con capturas frecuentes (revisión visual del tramo del avión)
			var pp: Array = []
			for i in 24:
				pp.append([1.5 + i * 2.0, "shot"])
			# caída del caza: capturas seguidas
			for i in 26:
				pp.append([49.0 + i * 0.6, "shot"])
			pp.append([66.0, "end"])
			return pp
		"bajada":
			# caída del caza y Hal saliendo de la cabina (escena=cap1)
			var bj: Array = [[1.0, "call:aterrizar"]]
			for i in 60:
				bj.append([3.0 + i * 0.15, "shot"])
			bj.append([12.5, "end"])
			return bj
		"poses":
			# postura de Hal: reposo, caminando y guardia de combate (escena=cap1)
			return [[0.5, "call:desierto"], [0.8, "call:skip"], [2.0, "shot"], [2.2, "move_right", true], [2.7, "shot"], [2.85, "shot"],
				[3.0, "move_right", false], [3.5, "call:prueba"], [3.8, "call:skip"], [5.5, "shot"], [5.6, "attack_light", true],
				[5.65, "attack_light", false], [5.75, "shot"], [6.5, "end"]]
		"derrota":
			# fase=prueba|jefe: deja aparecer a los enemigos, los derrota y captura la secuencia
			return [[0.5, "call:" + String(args.get("fase", "prueba"))], [0.8, "call:skip"], [3.5, "shot"], [3.6, "call:matar"],
				[3.75, "shot"], [4.0, "shot"], [4.3, "shot"], [4.7, "shot"], [5.2, "shot"], [6.5, "shot"], [7.0, "end"]]
		"retratos":
			# hal_piloto, abin_sur, hal y kilowog en el cuadro de diálogo (152 px) y la radio (68 px)
			return [[0.3, "call:ret_estado"], [0.5, "call:desierto"], [0.8, "call:skip"],
				[1.2, "call:ret_HAL"], [2.4, "shot"], [2.6, "call:ret_ABIN SUR"], [3.8, "shot"],
				[4.0, "call:skip"], [4.2, "call:vuelo"], [4.5, "call:skip"],
				[5.0, "call:ret_HAL"], [6.2, "shot"], [6.4, "call:ret_KILOWOG"], [7.6, "shot"],
				[7.8, "call:skip"], [8.2, "call:ret_radio"], [9.4, "shot"], [10.0, "end"]]
		"abin":
			# escena de Abin Sur sin saltar: una captura por segundo
			var ab: Array = [[0.5, "call:abin"]]
			for i in 75:
				ab.append([2.0 + i * 1.0, "shot"])
			ab.append([78.0, "end"])
			return ab
		"titulo":
			return [[1.5, "shot"], [2.0, "end"]]
		"menu":
			# recorre el menú principal (escena=title) con eventos de navegación
			# reales (ui_*), como un teclado o un mando: secciones, entrar en el
			# contenido, moverse por él y volver
			return [[1.2, "shot"], [1.3, "ui:ui_right"], [1.4, "ui:ui_right"], [1.9, "shot"],
				[2.0, "ui:ui_cancel"], [2.1, "ui:ui_down"], [2.6, "shot"], [2.7, "ui:ui_down"], [2.8, "ui:ui_accept"], [3.3, "shot"],
				[3.4, "ui:ui_cancel"], [3.5, "ui:ui_down"], [3.6, "ui:ui_accept"], [3.7, "ui:ui_down"], [3.8, "ui:ui_down"], [4.3, "shot"],
				[4.4, "ui:ui_up"], [4.5, "ui:ui_right"], [4.6, "ui:ui_accept"], [5.1, "shot"],
				[5.2, "ui:ui_cancel"], [5.3, "ui:ui_down"], [5.4, "ui:ui_accept"], [5.5, "ui:ui_down"], [5.6, "ui:ui_down"], [5.7, "ui:ui_down"], [6.2, "shot"],
				[6.3, "ui:ui_cancel"], [6.4, "ui:ui_down"], [6.9, "shot"], [7.2, "end"]]
		"amarres":
			# Capítulo 5 (escena=cap5): los tres amarres de la Aurora, uno a uno, con la nave girando
			var am: Array = [[0.5, "call:estabilizar"], [1.0, "call:skip"], [1.2, "call:plano_nave"], [1.6, "shot"]]
			for i in 3:
				am.append([2.0 + i * 2.4, "call:amarre_%d" % i])
				for k in 4:
					am.append([2.25 + i * 2.4 + k * 0.55, "shot"])
			am.append([10.0, "end"])
			return am
		"recuerdos_borde":
			# Capítulo 5 (escena=cap5): el único cristal sin abrir queda fuera de cuadro (flecha en el borde)
			return [[0.5, "call:side_tomar_re"], [1.0, "call:skip"], [2.0, "call:recuerdo_1"], [2.1, "call:recuerdo_2"], [2.2, "call:fin_archivo"], [5.0, "shot"], [5.3, "end"]]
		"amarre_gancho":
			# Capítulo 5 (escena=cap5): Hal engancha el amarre izquierdo con sus controles y la nave recibe un golpe
			return [[0.5, "call:estabilizar"], [1.0, "call:skip"], [2.6, "call:ante_amarre"], [2.8, "c5", true], [2.9, "c5", false],
				[3.2, "attack_heavy", true], [3.5, "attack_heavy", false], [3.45, "shot"], [3.6, "shot"], [3.8, "shot"], [4.6, "shot"],
				[5.0, "call:golpe_nave"], [5.1, "shot"], [5.25, "shot"], [5.6, "end"]]
		"recuerdos":
			# Capítulo 5 (escena=cap5): los recuerdos de Abin Sur, con Hal andando de uno a otro
			return [[0.5, "call:side_tomar_re"], [1.0, "call:skip"], [2.6, "shot"], [2.7, "move_right", true], [4.1, "move_right", false], [4.3, "shot"],
				[4.4, "interact", true], [4.5, "interact", false], [5.6, "shot"], [5.7, "move_right", true], [8.2, "shot"], [10.2, "shot"],
				[12.6, "shot"], [12.7, "move_right", false], [12.8, "call:recuerdo_1"], [12.9, "call:recuerdo_2"], [14.5, "shot"], [15.0, "end"]]
		"viaje":
			# transición entre planetas (escena=cap5): planeta=CLAVE de Viaje.PLANETAS, a=FASE de llegada
			var vj: Array = [[0.5, "call:causa"], [1.0, "call:skip"], [2.0, "call:viaje"]]
			for i in 20:
				vj.append([2.2 + i * 0.6, "shot"])
			vj.append([14.2, "end"])
			return vj
		"flashback":
			# prólogo del Capítulo 5 (escena=cap5): los seis años, dos capturas de cada uno (ano=0..5 para uno solo)
			var fl: Array = [[0.4, "call:prologo"], [0.7, "call:hitos_solo"]]
			var tf: float = 1.0
			for i in (range(6) if not args.has("ano") else [int(args["ano"])]):
				fl.append([tf, "call:hito_%d" % i])
				fl.append([tf + 1.3, "shot"])
				fl.append([tf + 3.4, "shot"])
				tf += 3.6
			fl.append([tf, "end"])
			return fl
		"operaciones":
			# Archivo del Cuerpo → pestaña Operaciones (escena=title), con navegación ui_*
			return [[0.6, "call:expedientes"], [1.2, "ui:ui_down"], [1.3, "ui:ui_down"], [1.4, "ui:ui_down"], [1.5, "ui:ui_accept"], [1.9, "shot"],
				[2.0, "ui:ui_right"], [2.1, "ui:ui_right"], [2.2, "ui:ui_accept"], [2.8, "shot"], [2.9, "ui:ui_down"], [3.4, "shot"],
				[3.5, "ui:ui_down"], [3.6, "ui:ui_down"], [4.1, "shot"], [4.3, "end"]]
		"raton":
			# estados de ratón del menú (escena=title): encima de un elemento del
			# menú lateral y de una tarjeta de capítulo (el panel la previsualiza)
			return [[1.0, "mouse:300:503"], [1.6, "shot"], [1.7, "mouse:1067:745"], [2.3, "shot"], [2.6, "end"]]
		"capitulo2":
			# Capítulo 2: cada fase con su captura; el duelo acaba con Sinestro rindiendo a Hal (escena=cap2)
			var c2: Array = [[1.0, "shot"], [5.0, "shot"]]
			var tt: float = 6.0
			for f in ["llegada", "camara", "construcciones", "circuito", "combate", "duelo", "descanso", "noche"]:
				c2.append([tt, "call:" + f])
				c2.append([tt + 0.4, "call:skip"])
				c2.append([tt + 2.5, "shot"])
				if f == "duelo":
					c2.append([tt + 3.0, "call:rendir"])
					c2.append([tt + 3.5, "shot"])
				tt += 5.0
			c2.append([tt + 4.0, "shot"])
			c2.append([tt + 6.0, "end"])
			return c2
		"fase":
			# salta a la fase indicada con fase=NOMBRE y la deja correr unos segundos
			var fp: Array = [[0.5, "call:" + String(args.get("fase", "desierto"))], [2.0, "shot"], [6.0, "shot"], [12.0, "shot"], [18.0, "shot"], [float(args.get("dur", "8")), "end"]]
			if args.has("cada"):
				# cada=S: una captura cada S segundos (para seguir una cinemática con saltar=0)
				fp = [fp[0]]
				var tc: float = 1.5
				while tc < float(args.get("dur", "8")):
					fp.append([tc, "shot"])
					tc += float(args["cada"])
				fp.append([float(args.get("dur", "8")), "end"])
			if String(args.get("saltar", "1")) == "1":
				fp.insert(1, [1.0, "call:skip"])
			if args.has("x"):
				# x=N: lleva a Hal a ese punto de la fase (para ver a quien está más adelante)
				fp.insert(1, [1.3, "x:" + String(args["x"])])
				fp.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
			if args.has("luego"):
				# luego=ORDEN: a los 1,2 s manda otra orden de debug_phase (p. ej. luego=llamar en el Cap. 6)
				fp.insert(1, [1.2, "call:" + String(args["luego"])])
				fp.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
			return fp
		"tactil":
			return [[1.5, "shot"], [2.0, "end"]]
		"conjunta":
			# Capítulo 3 (escena=cap3): vuelo de la prueba conjunta por tramos y llegada a la estación
			return [[0.5, "call:conjunta"], [3.0, "shot"], [11.0, "shot"], [16.0, "shot"], [23.0, "shot"],
				[31.0, "shot"], [40.0, "shot"], [47.0, "shot"], [53.5, "shot"], [56.0, "shot"], [58.0, "end"]]
		"aterrizaje":
			# Capítulo 4 (escena=cap4): vuelo tras Sinestro, frenada, aterrizaje en la estación y primeros pasos
			var at: Array = [[0.5, "call:llegada"], [14.0, "shot"]]
			for i in 24:
				at.append([15.3 + i * 0.25, "shot"])
			at.append([float(args.get("dur", "26")), "end"])
			return at
		"entreno_kilowog":
			# Capítulo 4 (escena=cap4): Kilowog en su puesto y comentando mientras Hal entrena
			return [[0.5, "call:skip"], [1.2, "shot"], [4.0, "shield", true], [4.6, "shot"], [5.4, "shot"], [6.4, "shot"], [7.0, "shield", false],
				[7.2, "move_right", true], [9.0, "shot"], [9.4, "move_right", false], [9.6, "shot"], [10.0, "end"]]
		"constructos_sinestro":
			# Capítulo 4 (escena=cap4): columnas, burbuja, cuña de la compuerta blindada y de la escotilla
			return [[0.5, "call:evacuacion"], [2.4, "shot"], [3.0, "shot"],
				[3.5, "call:combate"], [3.8, "call:skip"], [4.4, "call:matar"], [6.2, "shot"], [7.0, "shot"],
				[8.8, "shot"], [9.0, "call:cooperacion"], [9.3, "call:skip"], [13.6, "shot"], [14.2, "shot"],
				[15.0, "call:llegada"], [15.3, "call:avanza"], [15.5, "call:avanza"], [15.7, "call:avanza"], [16.1, "call:skip"],
				[16.6, "call:cumplir"], [19.4, "shot"], [20.2, "shot"], [20.4, "end"]]
		"sinestro_ajustes":
			return [[0.5, "call:desvio"], [1.0, "call:skip"], [3.6, "shot"], [4.4, "shot"],
				[5.0, "call:capsula_protegida"], [5.05, "shot"], [5.2, "call:capsula_dano"], [5.6, "shot"],
				[7.0, "call:anclaje"], [7.5, "call:skip"], [10.0, "call:ante_resto"], [10.1, "c5", true], [10.15, "c5", false],
				[10.2, "attack_heavy", true], [10.27, "attack_heavy", false], [10.38, "shot"], [10.5, "shot"], [10.7, "shot"], [11.1, "shot"],
				[12.5, "shot"], [13.0, "call:hal_en_vuelo"], [13.3, "shot"], [13.4, "call:aterriza"], [14.4, "shot"], [14.6, "end"]]
		"recorrido":
			# Capítulos 3-8 (escena=capN): avanza solo por todas las fases
			# (salta cinemáticas, derrota enemigos y cumple objetivos) hasta el final
			var rc: Array = []
			var dur: float = float(args.get("dur", "150"))
			var tt2: float = 1.0
			while tt2 < dur:
				rc.append([tt2, "call:avanza"])
				if rc.size() % 5 == 1:   # una captura cada 6 s
					rc.append([tt2 + 0.3, "shot"])
				tt2 += 1.5
			rc.append([dur, "end"])
			return rc
		"visual":
			# shaders: cielo con centelleo, iris de transición y aviso de poca vida
			return [[0.5, "call:" + String(args.get("fase", "jefe"))], [0.8, "call:skip"], [2.0, "shot"], [2.6, "shot"],
				[2.8, "call:iris"], [2.9, "shot"], [3.0, "call:iris_fin"], [3.2, "call:vida_baja"], [4.5, "shot"], [5.0, "end"]]
	return [[5.0, "end"]]


func _process(delta: float) -> void:
	if _tras_captura:
		_tras_captura = false
		delta = minf(delta, 1.0 / 60.0)
	t += delta
	level = get_tree().current_scene
	while plan_i < plan.size() and t >= float(plan[plan_i][0]):
		var step: Array = plan[plan_i]
		plan_i += 1
		var act: String = step[1]
		if act == "shot":
			_shot()
		elif act == "end":
			print("RUNNER OK t=%.1f" % t)
			get_tree().quit()
		elif act.begins_with("call:"):
			_call(act.substr(5))
		elif act.begins_with("x:"):
			if level is LevelBase and level.hal != null:
				level.hal.wx = float(act.substr(2))
		elif act.begins_with("mouse:"):
			# movimiento del ratón a un punto del lienzo 1920x1080
			var p: PackedStringArray = act.split(":")
			var mm := InputEventMouseMotion.new()
			mm.position = get_viewport().get_final_transform() * Vector2(float(p[1]), float(p[2]))
			mm.global_position = mm.position
			Input.parse_input_event(mm)
		elif act.begins_with("ui:"):
			# pulsación de navegación de interfaz (llega a la GUI como un mando)
			for on in [true, false]:
				var ev := InputEventAction.new()
				ev.action = act.substr(3)
				ev.pressed = on
				Input.parse_input_event(ev)
		elif step.size() > 2:
			if step[2]:
				Input.action_press(act)
			else:
				Input.action_release(act)


func _call(what: String) -> void:
	if level == null:
		return
	match what:
		"intocable":
			if level.get("hal") != null:
				level.hal.invuln = 600.0
		"win":
			if level.has_method("finish"):
				level.finish()
		"skip":
			if level.get("cine") != null:
				level.cine.skip()
		"viaje":
			if not (level is ChapterBase):
				level._start_phase("viaje")   # el Capítulo 2 tiene su propio viaje
				return
			level.phase = "viaje"
			Viaje.rumbo_a(level, String(args.get("planeta", "oa")), [], level._start_phase.bind(String(args.get("a", "oa_plataforma"))), String(args.get("rotulo", "")))
		"hitos_solo":
			level.cine.play([["wait", 60.0]])
		"hito_0", "hito_1", "hito_2", "hito_3", "hito_4", "hito_5":
			level._hitos.mostrar(int(what.right(1)))
			level.cine.play([["wait", 0.7], ["line", "HAL", "Sinestro, a pensar antes de apuntar.", 60.0]])
		"recuerdo_0", "recuerdo_1", "recuerdo_2":
			level._abre_recuerdo(int(what.right(1)))
		"fin_archivo":
			level.place_hal(3200.0, 150.0, 0.0)
		"ante_amarre":
			level.place_hal(700.0, 150.0, 480.0)
		"golpe_nave":
			level._nave.golpe(5.0)
		"plano_nave":
			level.cine.play([["cam", 1600.0, 420.0, 0.74, 0.3], ["wait", 60.0]])
		"amarre_0", "amarre_1", "amarre_2":
			for n: Variant in level._decor:
				if is_instance_valid(n) and n is Entorno.Puzle:
					n.nodes[int(what.right(1))].turn_on()
		"expedientes":
			# la mitad recogidos, solo en memoria (guion=operaciones)
			Game.progress[Expedientes.CLAVE] = ["sector_2814", "estacion_k7", "luz_solida"]
		"iris":
			# congela la transición a medias para capturarla (iris=0..1)
			Game._fade.color.a = float(args.get("iris", "0.5"))
		"iris_fin":
			Game._fade.color.a = 0.0
		"matar":
			# derrota de golpe a todos los enemigos (revisión de la animación de derrota)
			for e in level.enemies.duplicate():
				if is_instance_valid(e) and not e.dead:
					e.guard_broken_t = 5.0
					e.take_hit({"dmg": 9999.0, "dir": 1, "knock": 300.0, "c": 0})
		"capsula_protegida":
			if is_instance_valid(level.pod):
				level.pod.guarded()
		"capsula_dano":
			if is_instance_valid(level.pod):
				level.pod.hit(60.0)
		"ante_resto":
			# coloca a Hal delante del resto libre más cercano para lanzar el GANCHO
			for sh in level.shards:
				if is_instance_valid(sh) and not sh.anchored:
					level.hal.wx = sh.wx - 320.0
					level.hal.wz = sh.wz
					level.hal.alt = maxf(0.0, sh.alt - 120.0)
					level.hal.facing = 1
					break
		"hal_en_vuelo":
			level.hal.alt = 420.0
			level.hal.vx = 600.0
		"aterriza":
			level.land_hal()
		"vida_baja":
			if level.get("hal") != null:
				level.hal.hp = level.hal.max_hp * 0.12
		"ret_estado":
			for k in ["hal_piloto", "hal", "abin_sur", "kilowog"]:
				var tx: Texture2D = Reparto.tex(k)
				print("RETRATO %s: %s" % [k, ("PENDIENTE" if tx == null else ("OK %dx%d" % [tx.get_width(), tx.get_height()]) + ("" if tx.get_size() == Vector2(512, 512) else " (debe ser 512x512)"))])
		"ret_radio":
			level.hud.clear_comms()
			level.hud.say("KILOWOG", "¡Arriba, Jordan! ¡Al circuito de vuelo!", 6.0)
		_ when what.begins_with("ret_"):
			# una línea larga en el cuadro de cinemática con el retrato de ese personaje
			var who: String = what.substr(4)
			level.cine.play([["line", who, "Revisión de retrato: %s." % Reparto.cast(level.hud.cast_key(who))["name"], 30.0]], Callable(), true)
		_:
			if level.has_method("debug_phase"):
				level.debug_phase(what)


func _shot() -> void:
	var dir: String = String(args.get("shots", ""))
	if dir == "" or DisplayServer.get_name() == "headless":
		shot_i += 1
		return
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(dir)
	img.convert(Image.FORMAT_RGB8)
	img.save_png("%s/%s_%02d.png" % [dir, script_name, shot_i])
	shot_i += 1
	_tras_captura = true
