IMPORTANTE — DIRECCIÓN NARRATIVA Y CINEMÁTICAS PARA BATMAN: GOTHAM 2012:

1. IDENTIDAD CANÓNICA SIN CENSURA NI PERSONAJES INVENTADOS:
Este juego es una adaptación directa de Batman ambientada en Gotham en el año 2012. Está terminantemente prohibido usar nombres genéricos ("el vigilante", "el héroe") o inventar personajes. Usa siempre los nombres reales y oficiales definidos en instrucciones.md:
- Protagonista: Bruce Wayne (30 años) / Batman. No temas mencionar a Bruce Wayne, Empresas Wayne, WayneTech, la Mansión Wayne ni la Batcueva en los diálogos y monólogos internos.
- Personajes principales: Alfred Pennyworth, Jim Gordon, Lucius Fox, Oswald Cobblepot, Edward Nygma (Enygma), Thomas y Martha Wayne, Jack Napier y Henri Ducard / Ra's al Ghul.

2. SEGUIR EL HILO DE LA HISTORIA (CAMPAÑA DE 8 CAPÍTULOS):
Todo lo que ocurra en el juego debe seguir estrictamente la trama de los 8 capítulos de instrucciones.md:
- Cap. 1: El origen del trauma (asesinato de Thomas y Martha Wayne por Jack Napier y entrenamiento con Henri Ducard).
- Cap. 2: El regreso de Bruce Wayne a Gotham en 2012 y su primera patrulla sin traje.
- Cap. 3: Creación del traje blindado y el Batmóvil junto a Lucius Fox en la Torre Wayne.
- Cap. 4: Infiltración en los muelles contra el tráfico de armas de Oswald Cobblepot y alianza con Jim Gordon.
- Cap. 5-7: La amenaza de Edward Nygma (Enygma) en el Museo de Gotham, su guarida bajo el GCPD (donde deduce que Batman es Bruce Wayne) y el desenlace en Ace Chemicals.
- Cap. 8: Reflexión final en la Batcueva con Alfred y escena postcréditos de 2014 sobre Superman en Metrópolis.

Conecta el nivel actual de East End (Calle Grant) directamente con este hilo narrativo: Batman patrulla la zona siguiendo una pista sobre los cargamentos de armas de Oswald Cobblepot mientras mantiene comunicación por radio con Alfred Pennyworth.

3. IMPLEMENTAR SISTEMA DE CINEMÁTICAS 2D (CinematicManager):
Crea un sistema reutilizable (`CinematicManager.gd` + escena UI en CanvasLayer) que permita reproducir escenas cinematográficas reales dentro del motor con:
- Franjas negras cinematográficas (letterbox) animadas arriba y abajo que bloquean temporalmente el control del jugador.
- Movimientos y zooms dramáticos de la `Camera2D` sobre los personajes y puntos clave del escenario.
- Panel de diálogo estilo novela gráfica neo-noir (negro #020305, bordes dorados #C9A24B, tipografía Cinzel/Inter) con retratos expresivos de Batman/Bruce Wayne, Alfred Pennyworth y los enemigos, texto con efecto máquina de escribir y opción de avanzar con Espacio/Clic o saltar escena.

Integra 3 cinemáticas completas en `EastEnd_Demo.tscn`:
- Cinemática de introducción: Plano aéreo de la lluvia en East End mientras Alfred habla por radio con Bruce Wayne sobre los matones de Cobblepot en la calle Grant, terminando con un zoom sobre Batman en la cornisa antes de devolver el control al jugador.
- Cinemática intermedia: Al avanzar por la calle, breve secuencia de observación táctica donde Batman analiza la situación y comenta la relación con los recursos de WayneTech.
- Cinemática final del nivel: Al neutralizar a los enemigos de la zona, secuencia dramática donde Batman obtiene una prueba sobre los muelles de Cobblepot y enlaza con el siguiente capítulo de la campaña.