AUDITORÍA DEL REPOSITORIO, MEJORA DE RETRATOS, REDISEÑO ARKHAM (PINGÜINO Y GORDON) Y DIRECCIÓN DE LA BATGARRA

Tienes control total sobre `C:\Users\Usuario\Desktop\JuegosIA\Batman\batman` y `C:\Users\Usuario\Desktop\Universe` (`https://github.com/deniiissutl/DCUniverse.git`). Revisa el estado actual del repositorio en GitHub y en local, respeta estrictamente el canon de `CLAUDE.md` y ejecuta estas mejoras:

=================================================================
1. INSPECCIÓN DE REFERENCIAS EN `imagenes/diseños` Y REDISEÑO ESTILO SAGA ARKHAM
=================================================================
- **Leer imágenes de referencia del usuario:** Busca y analiza todas las imágenes colocadas en `C:\Users\Usuario\Desktop\Universe\Imagenes\diseños` y `C:\Users\Usuario\Desktop\JuegosIA\Batman\batman\imagenes\diseños` (comprueba ambas rutas por si acaso).
- **Rediseño de Oswald Cobblepot (El Pingüino) y Jim Gordon estilo *Batman: Arkham*:**
  - Usando esas imágenes como guía visual principal y respetando el canon de `CLAUDE.md`, rediseña por completo tanto los **sprites 2D en escena** como los **retratos de diálogo (`512x512` PNG)** de:
    - **Oswald Cobblepot (El Pingüino):** Estética oscura y realista tipo *Arkham City / Origins / Knight* (abrigo pesado con cuello de piel, chaleco elegante desabrochado, monóculo/cristal grueso incrustado, expresión cínica y paraguas táctico/trucado con detalles metálicos).
    - **Comisario / Teniente Jim Gordon:** Estética veterana y cansada tipo *Arkham* (gabardina clásica detallada, gafas, bigote espeso canoso, cabello gris peinado hacia atrás, placa del GCPD y postura firme).

=================================================================
2. IGUALAR TODOS LOS ICONOS / RETRATOS DE DIÁLOGO AL NIVEL DEL NUEVO BATMAN
=================================================================
- Toma como referencia de calidad el nuevo retrato de Batman en `CinematicManager` (sombreado volumétrico neo-noir, texturas realistas, expresiones marcadas, iluminación dramática con luz de contorno en dorado envejecido `#C9A24B` y gris acero `#8FB3C4`, `512x512` PNG nítido).
- Regenera con Python (`Pillow` / herramientas externas si lo ves necesario) **todos los demás retratos de personajes** para que ninguno se vea simple o desfasado frente a Batman:
  - Bruce Wayne (civil 2012 y disfraz *Año Uno* con gorro y cicatriz falsa).
  - Alfred Pennyworth.
  - Ra's al Ghul / Henri Ducard.
  - Lucius Fox.
  - Thomas Wayne, Martha Wayne y Joe Chill.
  - Cualquier otro personaje secundario presente en diálogos o expedientes.
- Verifica que en `CinematicManager` y en la pestaña de Expedientes todos carguen a máxima nitidez sin estirarse (`STRETCH_KEEP_ASPECT_CENTERED`).

=================================================================
3. ARREGLO DE PUNTERÍA DIRECCIONAL DE LA BATGARRA (NUNCA HACIA ATRÁS)
=================================================================
- Revisa el script del jugador (`Batman.gd` / controlador de gadgets) donde se calcula el objetivo de la **Batgarra**.
- **Regla estricta de dirección según hacia dónde mira el jugador:**
  - Determina hacia qué lado mira Batman (`facing_direction`: `+1` derecha / `-1` izquierda).
  - Filtra los puntos de anclaje / cornisas disponibles para que **solo considere puntos situados delante del jugador** (`sign(anchor.global_position.x - player.global_position.x) == facing_direction`) y dentro de un cono amplio hacia delante y arriba.
  - No exijas apuntar con precisión milimétrica: selecciona automáticamente el anclaje válido más cercano o mejor alineado dentro de ese cono frontal, pero **prohíbe que la Batgarra se enganche a un punto situado detrás de Batman** y lo mande hacia atrás cuando está mirando hacia delante.
  - Añade un indicador visual sutil (retícula/resaltado en el punto de enganche frontal activo) para que el jugador sepa en todo momento hacia dónde va a salir disparada la Batgarra antes de pulsar el botón.

=================================================================
4. IMPORTACIÓN, EXPORTACIÓN WEB Y SINCRONIZACIÓN CON GITHUB
=================================================================
- Ejecuta la importación de recursos en Godot (`--headless --import`) para asegurar que todos los nuevos retratos y sprites queden empaquetados.
- Exporta la build Web (`Thread Support` desactivado) hacia `C:\Users\Usuario\Desktop\Universe\juegos\batman\index.html`.
- En `C:\Users\Usuario\Desktop\Universe`, haz `git add .`, `git commit -m "Rediseñar Pingüino y Gordon estilo Arkham, mejorar todos los retratos y fijar dirección frontal de la Batgarra"` y `git push` a `https://github.com/deniiissutl/DCUniverse.git`.