Tienes control total sobre `C:\Users\Usuario\Desktop\JuegosIA\Batman\batman` y `C:\Users\Usuario\Desktop\Universe`. Sigue estrictamente el canon de `CLAUDE.md` y ejecuta estas mejoras y el desarrollo completo del Capítulo 3, subiendo los avances a `https://github.com/deniiissutl/DCUniverse.git`:

=================================================================
1. HERRAMIENTAS EXTERNAS Y SALTO DE CALIDAD VISUAL Y SONORA
=================================================================
- Tienes permiso explícito para instalar y ejecutar herramientas externas por consola (`pip`, `winget`, Python con `Pillow`, `numpy`, `scipy`, `ffmpeg`, etc.) si te sirven para generar mejores recursos.
- **Mejora de modelos y sprites 2D:** Sustituye los personajes basados solo en polígonos planos por sprites y retratos de alta resolución (`.png` con sombreado neo-noir, texturas de tela/blindaje, luces y volumen) generados mediante scripts de Python (`Pillow`) e integrados en `AnimatedSprite2D` / `Sprite2D` con física en la capa de Batman.
- **Audio y "Game Juice":** Genera efectos de sonido `.wav` (golpes contundentes, bloqueo metálico, lluvia, pasos, lanzamiento de Batarang, Batgarra y motor del Batmóvil) e implementa *hitstop* (micro-pausa de impacto), vibración sutil de cámara (`Camera2D` shake) y partículas en los combates para que cada golpe se sienta pesado y brutal.

=================================================================
2. DESARROLLO COMPLETO DEL CAPÍTULO 3 — FORJANDO LA LEYENDA (TORRE WAYNE)
=================================================================
Diseña el **Capítulo 3** como un capítulo largo, variado y 100% jugable en **3 actos conectados** (sin resumirlo en texto), reutilizando `CampaignManager`, `CinematicManager` y `WayneTechHUD`:

- **ACTO 3A — La Torre Wayne y Lucius Fox (`Chapter3_WayneTower.tscn`):**
  - Cinemática y tramo jugable: Bruce Wayne (30 años, 1,96m, actitud fría y calculadora, con el hombro izquierdo aún vendado tras el disparo del Cap. 2) llega a Empresas Wayne.
  - Recorre las plantas ejecutivas de la Torre Wayne hasta el despacho de **Lucius Fox** (54 años, elegancia implacable, frialdad quirúrgica).
  - Secuencia interactiva de **Contabilidad Fantasma**: ayuda a Lucius a desviar tres partidas multimillonarias de I+D hacia proyectos encubiertos sin dejar rastro fiscal antes de bajar al subnivel secreto de Ciencias Aplicadas.

- **ACTO 3B — El Traje Blindado y Entrenamiento Táctico (`Chapter3_AppliedSciences.tscn`):**
  - Cinemática de entrega del **traje blindado de Kevlar y fibra de carbono** y el cinturón táctico. A partir de este punto, el modelo/sprite del jugador cambia permanentemente al **traje completo de Batman** (con capa con física, orejas puntiagudas y resistencia real al daño).
  - **Nivel jugable de calibración en el campo de pruebas subterráneo:** Desbloquea y pon a prueba en tiempo real los gadgets oficiales (**Batarangs**, **Batgarra** para subir a plataformas altas, **Cápsulas de humo** y **Visión Detective**) superando un circuito de sigilo y combate contra maniquíes tácticos / drones de prueba de WayneTech.

- **ACTO 3C — Prueba del Batmóvil Militar (`Chapter3_BatmobileTest.tscn`):**
  - Presentación del **Batmóvil de grado militar** (chasis pesado blindado capaz de soportar calibre .50).
  - **Secuencia jugable de conducción 2D:** Controla el Batmóvil a través de los túneles subterráneos abandonados de Gotham hacia la salida de los muelles, esquivando obstáculos estructurales, activando el blindaje reactivo y probando el propulsor.
  - Cinemática final del capítulo: Batman estaciona en las sombras frente al puerto, listo para detener el tráfico de armas de **Oswald Cobblepot (El Pingüino)** en el **Capítulo 4**.

=================================================================
3. EXPORTACIÓN AL HUB Y SUBIDA A GITHUB
=================================================================
- Conecta todo el Capítulo 3 en `CampaignManager`, el selector de capítulos y el sistema de autoguardado.
- Exporta la versión Web actualizada (con *Thread Support* desactivado) hacia `C:\Users\Usuario\Desktop\Universe\juegos\batman\index.html`.
- Haz `git add .`, `git commit -m "Mejorar visuales/audio y añadir Capítulo 3 completo (Torre Wayne, Traje y Batmóvil)"` y `git push` a `https://github.com/deniiissutl/DCUniverse.git`.