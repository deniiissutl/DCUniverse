AUDITORÍA DEL REPOSITORIO Y AJUSTES DE UI, BATMÓVIL 1989 Y SELECTOR DE CAPÍTULOS

Tienes control total sobre `C:\Users\Usuario\Desktop\JuegosIA\Batman\batman` y `C:\Users\Usuario\Desktop\Universe` (repositorio `https://github.com/deniiissutl/DCUniverse.git`). Revisa el estado actual del repositorio, comprueba que no haya errores en la build web ni recursos sin importar, y aplica exactamente estas mejoras:

=================================================================
1. ICONO Y RETRATO DE BATMAN (SOLO EN DIÁLOGOS E INTERFAZ, NO EN EL SPRITE 2D)
=================================================================
- **Eliminar emblema del sprite 2D en juego:** Quita el logo/emblema del pecho en el sprite lateral 2D del personaje de Batman (en vista lateral 2D queda artificial y fuera de perspectiva). Mantén la silueta oscura blindada de Kevlar y fibra de carbono, la capa con física, el cinturón dorado y los ojos blancos.
- **Potenciar el icono/retrato en diálogos e interfaz:** Asegúrate de que el retrato e icono de Batman se muestren con máxima nitidez, marco dorado envejecido (`#C9A24B`) y buena proporción (`STRETCH_KEEP_ASPECT_CENTERED`) en:
  - Todos los cuadros de diálogo de texto (`CinematicManager`) cuando habla Batman / Bruce Wayne.
  - La pantalla de título (`Title.tscn`), el menú de pausa, el selector de capítulos y el HUD de WayneTech (`WayneTechHUD.tscn`).

=================================================================
2. CORRECCIÓN DEL MORRO DEL BATMÓVIL 1989 (QUITAR CÍRCULO FRONTAL)
=================================================================
- Edita/regenera con Python (`Pillow`) el sprite lateral del Batmóvil de 1989 (`Chapter3_BatmobileTest.tscn` y `assets/`).
- **Elimina el círculo extraño de la parte frontal** (en perspectiva lateral 2D una turbina circular frontal se ve de canto, no como un círculo pegado de frente). Sustitúyelo por una **toma de aire delantera afilada, baja y aerodinámica integrada en el morro**, manteniendo la carrocería larga en negro brillante, cabina baja blindada, alerones traseros de murciélago y llama de postcombustión al acelerar.

=================================================================
3. SELECTOR DE CAPÍTULOS CON DESBLOQUEO PROGRESIVO + SUB-CAPÍTULOS
=================================================================
- **Progresión ligada al avance (`CampaignManager.gd`):**
  - Guarda el progreso de forma persistente (`user://campaign_save.cfg`, compatible con `localStorage` en Web).
  - En una partida nueva, **únicamente el Capítulo 1 está desbloqueado**. El Capítulo 2 se desbloquea al completar el 1, el Capítulo 3 al completar el 2, y así sucesivamente.
- **Menú "Capítulos" en `Title.tscn` y Menú de Pausa:**
  - Muestra la lista de capítulos indicando claramente cuáles están **Completados** (rejugables en cualquier momento), cuál es el **Disponible** actual y cuáles siguen **Bloqueados** (con icono de candado y el texto *"Completa el Capítulo X para desbloquear"*).
  - **Acceso por tramos/sub-escenas dentro de cada capítulo desbloqueado:** Permite elegir directamente el acto o punto de control dentro de cada capítulo ya desbloqueado (por ejemplo, en Cap. 2: *Mansión Wayne / Primera Patrulla / Batcueva*; en Cap. 3: *Torre Wayne / Ciencias Aplicadas / Prueba del Batmóvil*) para poder repetir zonas concretas sin tener que jugar todo el capítulo desde el principio.
  - **Atajo QA de desarrollador:** Añade una combinación oculta (por ejemplo `Ctrl + Shift + D` en el menú de Capítulos) que desbloquee todos los capítulos al instante para pruebas de desarrollo sin afectar a los jugadores normales.

=================================================================
4. VERIFICACIÓN EN REPOSITORIO, EXPORTACIÓN WEB Y PUSH A GITHUB
=================================================================
- Revisa que todos los archivos `.png` y `.wav` estén importados en Godot (`--headless --import`) antes de compilar.
- Exporta la build Web (`Thread Support` desactivado) a `C:\Users\Usuario\Desktop\Universe\juegos\batman\index.html`.
- Haz `git add .`, `git commit -m "Ajustar retrato/icono de Batman, corregir morro Batmóvil 1989 y añadir selector progresivo de capítulos"` y `git push` a `https://github.com/deniiissutl/DCUniverse.git`.