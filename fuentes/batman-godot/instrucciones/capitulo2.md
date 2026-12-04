TAREA PRINCIPAL: CORRECCIÓN DEL CAPÍTULO 1, DESARROLLO COMPLETO Y EXTENSO DEL CAPÍTULO 2, ACTUALIZACIÓN DEL HUB Y SINCRONIZACIÓN CON GITHUB

Sigue estrictamente el canon narrativo de `batman_gotham_2012_dcu_nv.html` (año 2012, Bruce Wayne de 30 años y 1,96m con actitud fría y calculadora, sin fachada de playboy, y sin traje ni gadgets durante este capítulo).

=================================================================
1. ARREGLO DE BUGS EN CAPÍTULO 1 (`Chapter1_CrimeAlley.tscn`)
=================================================================
- Revisa el nodo y el script de **Thomas Wayne** en `Chapter1_CrimeAlley.tscn`.
- Corrige los fallos al andar (deslizamientos, tirones de animación, colisiones con el suelo o desincronización al caminar junto a Martha y Bruce niño). Asegúrate de que su desplazamiento y transición hacia la cinemática del atraco de Joe Chill sean completamente fluidos.

=================================================================
2. CAPÍTULO 2 — EL REGRESO A GOTHAM (2012) [LARGO Y JUGABLE]
=================================================================
Diseña el **Capítulo 2** como una experiencia jugable extensa, entretenida y dividida en **3 actos jugables conectados** (no una simple cinemática corta), reutilizando `CinematicManager`, `player_controller.gd`, `enemy_ai.gd` y `WayneTechHUD`:

ACTO 2A — EL REGRESO A LA MANSIÓN WAYNE (`Chapter2_WayneManor.tscn`):
- Cinemática inicial de 2012: Bruce Wayne (30 años) regresa a Gotham tras años de entrenamiento con la Liga de las Sombras.
- Escena jugable explorando el vestíbulo de la Mansión Wayne y conversando con **Alfred Pennyworth** (55 años, postura rígida, sarcasmo británico seco).
- Bruce rechaza el papel de playboy fiestero, se equipa únicamente con **ropa civil táctica oscura** (abrigo negro, guantes sin blindaje, sin capa, sin Kevlar ni gadgets de WayneTech) y decide salir a patrullar las calles por su cuenta.

ACTO 2B — PRIMERA PATRULLA SIN TRAJE EN EAST END (`Chapter2_FirstPatrol.tscn` — NIVEL EXTENSO):
- Crea un escenario urbano amplio con varias calles, callejones, escaleras de incendios y azoteas bajas donde Bruce debe desplazarse usando parkour básico (salto, trepar, sigilo) sin Batgarra.
- **Misión extensa de investigación y combate callejero (3 objetivos encadenados):**
  1. *Rastreo de la banda:* Infiltrarse en un callejón vigilado por matones usando sigilo (`crouch_stealth`) y derribos silenciosos (`takedown`) para interrogar a un informante sobre una red de extorsión en el barrio.
  2. *Combate cuerpo a cuerpo sin armadura:* Enfrentarse a varias oleadas de criminales callejeros armados con cuchillos, tuberías y bates. Implementa un modo "Sin Blindaje" en `BatmanController` para este capítulo donde Bruce golpea con brutalidad marcial, pero recibe más daño al no llevar Kevlar.
  3. *La emboscada y el disparo:* Tras derrotar a los líderes de la banda en un almacén, un último atracador escondido dispara a quemarropa con un **revólver calibre .38**, hiriendo a Bruce en el hombro izquierdo.

ACTO 2C — RETIRADA HERIDO Y LA BATCUEVA (`Chapter2_BatcaveWounded.tscn`):
- **Secuencia jugable de escape herido:** Controla a Bruce malherido avanzando por los callejones lluviosos hacia su vehículo/acceso a la cueva con movilidad reducida, efecto visual de pérdida de sangre/viñeta roja en pantalla y evitando el foco de las patrullas del GCPD que acuden por los disparos.
- **Cinemática y minijuego médico en la Batcueva:** Alfred extrae el proyectil calibre .38, cose 18 puntos de sutura en el hombro de Bruce con pulso quirúrgico y le advierte que sin blindaje ni apoyo morirá antes del viernes, instándole a acudir al día siguiente a ver a **Lucius Fox** en la Torre Wayne.
- Guarda el progreso en `CampaignManager` y desbloquea el **Capítulo 3: Forjando la Leyenda (Torre Wayne)**.

=================================================================
3. ACTUALIZACIÓN DEL HUB (`index.html`) Y FLUJO DE GITHUB
=================================================================
- Revisa `index.html` (el Hub principal de DC Universe) y actualiza el bloque de `batman` en `CONFIG_PROYECTOS` para que sustituya el antiguo juego estático (`batman_gotham_2012_dcu_nv.html`) por la nueva versión jugable de Godot 4 exportada en `juegos/batman/index.html` (manteniendo `batman_gotham_2012_dcu_nv.html` archivado como referencia de guion o en una carpeta `legacy/`).
- Añade en el menú principal y de pausa de Godot (`Title.tscn` y HUD de pausa) un botón funcional **"Volver al Hub DC Universe"** que redirija a `../../index.html` cuando se ejecute en navegador (`OS.has_feature("web")`).
- **Control de versiones en GitHub (`https://github.com/deniiissutl/DCUniverse.git`):**
  - Verifica que el repositorio remoto `origin` apunte a `https://github.com/deniiissutl/DCUniverse.git`.
  - Crea o actualiza el `.gitignore` para excluir la carpeta temporal `.godot/` de Godot 4 y evitar subir archivos basura.
  - Al finalizar cada bloque funcional (arreglo de Thomas Wayne, Capítulo 2 completo y actualización del Hub), haz `git add`, `git commit` con mensajes claros en español y `git push` para mantener el repositorio siempre actualizado.