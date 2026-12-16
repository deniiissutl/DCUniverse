class_name BusesAudio
extends RefCounted
## Buses de audio del juego. Se crean por código (idempotente) para no depender de
## un default_bus_layout.tres editado a mano:
##   Master ─┬─ Música    (control «Música» de los ajustes)
##           └─ SFX       (control «Efectos»)
##                ├─ UI       (pitidos de menús y avisos, «ui_*»)
##                └─ Ambiente (fondos en bucle de cada lugar)
## UI y Ambiente cuelgan de SFX para que el control de efectos los incluya.

const MUSICA := &"Música"
const SFX := &"SFX"
const UI := &"UI"
const AMBIENTE := &"Ambiente"

## Bus → bus al que envía. El orden importa: un bus debe existir antes que sus hijos.
const RED := [[MUSICA, &"Master"], [SFX, &"Master"], [UI, SFX], [AMBIENTE, SFX]]


static func preparar() -> void:
	for par: Array in RED:
		var nombre: StringName = par[0]
		var i: int = AudioServer.get_bus_index(nombre)
		if i < 0:
			AudioServer.add_bus()
			i = AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, nombre)
		AudioServer.set_bus_send(i, par[1])


## Volumen lineal (0..1) de un bus; 0 lo silencia del todo.
static func volumen(nombre: StringName, lineal: float) -> void:
	var i: int = AudioServer.get_bus_index(nombre)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, lineal)))
		AudioServer.set_bus_mute(i, lineal <= 0.001)
