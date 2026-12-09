REDISEÑO COMPLETO DEL COMBATE CONTRA OSWALD COBBLEPOT (EL PINGÜINO) EN EL CAPÍTULO 4

Tienes control total sobre `C:\Users\Usuario\Desktop\JuegosIA\Batman\batman` y `C:\Users\Usuario\Desktop\Universe` (`https://github.com/deniiissutl/DCUniverse.git`). Rediseña por completo la batalla contra Oswald Cobblepot (El Pingüino) en los muelles del Capítulo 4 para eliminar las oleadas tediosas de enemigos y convertirla en un enfrentamiento táctico de 3 fases estilo Batman: Arkham, respetando el canon de `CLAUDE.md`:

=================================================================
1. ESCENARIO INTERACTIVO DE LOS MUELLES
=================================================================
- Configura la arena de combate del muelle con verticalidad real:
  - Dos niveles de altura con contenedores apilados y vigas de grúa superiores alcanzables con la Batgarra.
  - Elementos interactivos del entorno destacables con **Visión Detective**:
    1. Un generador/cuadro eléctrico conectado a un charco metálico en la pasarela del muelle (al impactar un Batarang, electrocuta y aturde a Cobblepot si está cerca).
    2. Una carga suspendida de una grúa que cae al cortar el cable con un Batarang, eliminando al instante a los escoltas que estén debajo.

=================================================================
2. IA DE EL PINGÜINO EN 3 FASES Y ARSENAL DE PARAGUAS
=================================================================
- **Eliminar relleno:** Elimina las oleadas interminables de secuaces. Incluye como máximo 2 guardias tácticos en toda la pelea para no alargar artificialmente el combate.
- **Barra de vida de jefe en HUD (`WayneTechHUD`):** Muestra el nombre `OSWALD COBBLEPOT // EL PINGÜINO` con marcadores visuales en el 65 % y 30 % de salud indicando los cambios de fase.
- **Fase 1 (100 % - 65 %): Paraguas Escudo y Disparo Disperso**
  - Cobblepot abre su paraguas blindado frente a ataques frontales (bloqueando puñetazos y Batarangs directos con chispas metálicas) y dispara ráfagas de perdigones telegrafiadas con un láser/destello previo.
  - Vulnerabilidad: Tirar con la **Batgarra** abre su guardia dejando ventana de combo, o bien engancharse arriba y ejecutar un **ataque aéreo en picado** a su espalda.
- **Fase 2 (65 % - 30 %): Retirada a Pasarela y Sabotaje Ambiental**
  - Cobblepot lanza una granada de humo, sube a la pasarela elevada del muelle y activa un foco cegador hacia la zona baja mientras llama a 2 escoltas.
  - Vulnerabilidad: El jugador debe usar el entorno (cortocircuitar el generador con un Batarang o soltar la carga de la grúa) o flanquearlo desde las vigas altas para bajarlo de nuevo al muelle.
- **Fase 3 (30 % - 0 %): Pánico, Hoja Oculta y Lanzallamas**
  - Cobblepot alterna estocadas rápidas con la cuchilla oculta del paraguas (aviso con destello rojo: esquivar/saltar por encima) y ráfagas cortas de lanzallamas (aviso con destello azul: contraatacar/aturdir con capa).
  - **Remate final:** Al llegar a 0 % de vida, dispara una animación/cinemática corta donde Batman desarma y parte el paraguas trucado, reduciendo a Cobblepot y enlazando limpiamente con la llegada del GCPD corrupto y la escena de la azotea con Jim Gordon.

=================================================================
3. FEEDBACK VISUAL, AUDIO Y DIÁLOGOS DINÁMICOS
=================================================================
- Añade líneas breves de diálogo flotante/subtítulos en tiempo real durante la pelea (Cobblepot arrogante en Fase 1, nervioso en Fase 2 y desesperado en Fase 3).
- Asegura efectos de sonido diferenciados en `AudioManager` para el bloqueo metálico del paraguas, disparos, chispazos eléctricos del generador y el lanzallamas.
- Verifica que el checkpoint interno guarde justo al empezar el combate contra Cobblepot por si el jugador cae derrotado.

=================================================================
4. IMPORTACIÓN, EXPORTACIÓN WEB Y SUBIDA A GITHUB
=================================================================
- Ejecuta la importación de recursos en Godot (`--headless --import`) y verifica que no haya errores en consola.
- Exporta la build Web (`Thread Support` desactivado) hacia `C:\Users\Usuario\Desktop\Universe\juegos\batman\index.html`.
- En `C:\Users\Usuario\Desktop\Universe`, haz `git add .`, `git commit -m "Rediseñar batalla contra El Pingüino en 3 fases tácticas estilo Arkham"` y `git push` a `https://github.com/deniiissutl/DCUniverse.git`.