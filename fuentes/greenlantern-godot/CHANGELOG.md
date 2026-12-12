# Changelog — Green Lantern (2012)

## 0.2.1 — Estabilidad, radio y shaders (desarrollo)
- Corregido: el cañón, el gancho y la ayuda de apuntado fallaban contra las piezas del Coloso (`SCRIPT ERROR` al fijar una pieza como objetivo).
- Radio: las comunicaciones y pistas ya no se pierden durante las cinemáticas; al empezar una cinemática o al reintentar se descartan las pendientes, para que no se cuelen líneas de otra fase (p. ej. la Torre en el desierto).
- Pistas de controles con su versión de mando (martillo, plataforma, vuelo guiado, escudo, propulsor) y línea del Anillo según el dispositivo.
- Shaders ligeros (aptos para Web y móvil): centelleo de estrellas en los cielos, viñeta con aviso de poca vida y transición de iris con aro verde. Los dos primeros se omiten en el perfil Bajo.
- Pruebas automáticas de lógica (`pruebas/Tests.tscn`): combate, daño y reintento, radio y cinemáticas, habilidades por fase del Capítulo 1, límites del mapa y errores de script.
- `herramientas/preparar_retrato.py`: recorte, escalado y máscara circular para retratos hechos fuera.
- Limpieza de variables sin uso; el atajo de pruebas a la fase «ascenso» deja a Hal como en partida.

## 0.2.0 — Capítulo 1: El último vuelo (desarrollo)
- Capítulo 1 jugable de principio a fin: vuelo de pruebas en el caza, aterrizaje forzoso, exploración del desierto de noche, Abin Sur y el anillo, la prueba del anillo contra los miedos de Hal, la Gran Sombra, transformación con el juramento, primer vuelo y salida rumbo a Oa (ver `docs/CAPITULO_01.md`).
- Introducción progresiva de habilidades: caminar y rodar, puño, martillo, escudo, vuelo y propulsor.
- Nuevos enemigos (sombras del miedo: normal, lanzadora, pesada y jefe), caza de pruebas, Abin Sur, nave caída, rocas y puntos de interés.
- Arte 2D nuevo: cielos del atardecer y de la noche, mesetas del desierto y la Tierra.
- `LevelBase` compartido entre misiones, cinemáticas por pasos (`cinematic.gd`) y retratos en los diálogos.
- Revisión de la v0.1.0: límites del mapa y cámara, derrota de los bots sin «limbo».
- Campaña: Capítulo 1 disponible; expediente de Abin Sur en el Archivo al completarlo.

## 0.1.0 — Prueba técnica (Fase 1 de producción)
- Hal Jordan jugable en 2.5D: movimiento, vuelo libre, esquiva y vuelo guiado.
- Seis construcciones del anillo (puño, espada, escudo, cañón, plataforma, propulsor) con voluntad como recurso.
- Simulación de Kilowog en Oa: oleadas de infantería, pesados con escudo, drones, barrera, foso y campo inhibidor.
- Circuito de vuelo guiado con anillos, minas e interceptores.
- Jefe Coloso por componentes que se adapta a la construcción más usada.
- Evaluación por categorías y rangos; menús, Archivo del Cuerpo, opciones, cinco dificultades.
- Controles de teclado, mando y táctil configurable; perfiles de rendimiento; exportación web sin hilos.
