CORRECCIÓN CRÍTICA DE AUDIO WEB, BOTÓN DEL PERIÓDICO Y MEJORA DEL LOGO DE BATMAN

Tienes control total sobre `C:\Users\Usuario\Desktop\JuegosIA\Batman\batman` y `C:\Users\Usuario\Desktop\Universe`. Diagnostica y soluciona estos 3 puntos, importa correctamente los recursos en Godot, exporta a Web y sube los cambios a `https://github.com/deniiissutl/DCUniverse.git`:

=================================================================
1. ARREGLO DEFINITIVO DEL AUDIO EN GITHUB PAGES (WEB)
=================================================================
- **Audita por qué no suena en navegador:** Revisa `AudioManager.gd`, los buses de audio (`default_bus_layout.tres`) y los archivos de sonido en `assets/`.
- **Archivos `.wav` compatibles con WebAssembly:**
  - Si el proyecto usa `AudioStreamGenerator` procedural (que falla en Web sin hilos), sustitúyelo por archivos `.wav` reales pregenerados con Python (`wave` + `numpy`) en formato **PCM 16-bit, 44100 Hz** (mono para SFX y estéreo para lluvia/ambiente): lluvia continua, música ambiental oscura de Gotham, pasos, golpes contundentes, bloqueo metálico, disparo .38, Batarang, Batgarra y motor del Batmóvil 1989.
  - Asegúrate de que los `.wav` en bucle tengan `loop_mode` activado en su configuración de importación.
- **Importación obligatoria antes de exportar:** Ejecuta Godot en modo importación (`godot --headless --import` o `--headless --editor --quit`) ANTES de exportar, verificando que se creen todos los archivos `.wav.import` y que los audios queden empaquetados dentro de `index.pck`.
- **Desbloqueo real de WebAudio:** En `AudioManager.gd`, detecta el primer clic o tecla (`_input`) para reactivar el contexto de audio del navegador (`JavaScriptBridge` si `OS.has_feature("web")`) y lanza explícitamente la reproducción del ambiente/música al pulsar cualquier botón del menú principal ("Nueva partida", "Continuar", etc.). Añade un indicador/botón de sonido en el menú principal para verificar que el audio está activo.

=================================================================
2. ARREGLO DEL BOTÓN "DEJAR EL PERIÓDICO" (CAPÍTULO 2 - MANSIÓN WAYNE)
=================================================================
- Revisa la escena e interfaz de la **Gotham Gazette** en `Chapter2_WayneManor.tscn` (y su script asociado).
- **Soluciona el bloqueo de clics:**
  - Asegúrate de que el botón **"Dejar el periódico" / "Cerrar"** tenga `process_mode = Node.PROCESS_MODE_ALWAYS` (por si la escena se pausa al leer), `z_index` superior al resto del panel y su señal `pressed` correctamente conectada a la función que oculta el periódico y devuelve el control a Bruce Wayne.
  - Revisa todos los nodos hermanos y superpuestos (`ColorRect`, `Panel`, `Label`, `RichTextLabel`, viñetas oscuras) y ponles `mouse_filter = Control.MOUSE_FILTER_IGNORE` para que ninguno intercepte los clics del ratón sobre el botón.
  - Añade también atajo de teclado (`Esc` o `E`) para cerrar el periódico cómodamente.

=================================================================
3. NUEVO LOGO DE BATMAN EN PNG DE ALTA CALIDAD
=================================================================
- Sustituye el emblema actual de Batman (que se ve deformado) generando con Python (`cairosvg` o `Pillow` con curvas Bézier suaves a `1024x512` px y fondo transparente) un archivo limpio `res://assets/batman_logo.png` basado en la silueta vectorial simétrica y afilada de `batman_gotham_2012_dcu_nv.html` (alas desplegadas y orejas puntiagudas definidas, sin polígonos toscos).
- Reemplaza el logo antiguo por `res://assets/batman_logo.png` en `Title.tscn`, menú de pausa, `WayneTechHUD.tscn` y en el taller de Lucius Fox (Capítulo 3) cuando se ensambla el emblema en el traje.
- Configura los `TextureRect` con `expand_mode = EXPAND_IGNORE_SIZE` y `stretch_mode = STRETCH_KEEP_ASPECT_CENTERED` para mantener la proporción exacta, aplicando tono dorado envejecido (`#C9A24B`) en la interfaz y negro/gris acero (`#8FB3C4`) en el traje.

=================================================================
4. VERIFICACIÓN, EXPORTACIÓN WEB Y PUSH A GITHUB
=================================================================
- Ejecuta la importación de recursos en Godot y exporta la build Web (`Thread Support` desactivado) a `C:\Users\Usuario\Desktop\Universe\juegos\batman\index.html`.
- Comprueba que `index.pck` incluye los `.wav` y el nuevo `batman_logo.png`.
- En `C:\Users\Usuario\Desktop\Universe`, haz `git add .`, `git commit -m "Arreglar audio Web, botón del periódico y nuevo logo PNG de Batman"` y `git push` a `https://github.com/deniiissutl/DCUniverse.git`.