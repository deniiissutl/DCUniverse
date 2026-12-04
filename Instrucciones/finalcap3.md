MEJORA DEL RETRATO DE BATMAN EN DIÁLOGOS Y AUDITORÍA DE PULIDO INTEGRAL (MODO EXTRA)

Tienes control total sobre `C:\Users\Usuario\Desktop\JuegosIA\Batman\batman` y `C:\Users\Usuario\Desktop\Universe` (`https://github.com/deniiissutl/DCUniverse.git`). Respeta estrictamente todas las reglas de `CLAUDE.md` y ejecuta lo siguiente:

=================================================================
1. REDISEÑO DEL ICONO / RETRATO DE BATMAN AL HABLAR
=================================================================
- El retrato de Batman que aparece en los cuadros de diálogo (`CinematicManager`) se ve raro en comparación con el resto de personajes[cite: 16].
- Revisa `C:\Users\Usuario\Desktop\Universe\Imagenes\batman_icon.jpg` y compáralo con el estilo visual limpio de los retratos actuales (como el de Alfred Pennyworth)[cite: 16]:
  - Rediseña el retrato de diálogo de Batman (`512x512` PNG nítido, integrado con marco dorado `#C9A24B` y proporción `STRETCH_KEEP_ASPECT_CENTERED`) con una composición en plano medio/busto de novela gráfica neo-noir: capucha oscura con orejas puntiagudas bien proporcionadas, ceño marcado, lentes blancos luminosos, mandíbula definida con sombreado realista y luz de contorno en gris acero (`#8FB3C4`).
  - Asegúrate de que este retrato se aplique únicamente en los diálogos e interfaz (nunca como emblema pegado en el pecho del sprite lateral 2D del personaje).

=================================================================
2. AUDITORÍA COMPLETA Y MEJORAS LIBRES DE CALIDAD (CAPÍTULOS 1 A 3)
=================================================================
Aprovecha el modo de razonamiento Extra para revisar de punta a punta las escenas, scripts, físicas, iluminación, audio y UI de los Capítulos 1, 2 y 3, aplicando cualquier mejora que eleve la calidad jugable y visual del proyecto:
- **Sensación de combate y movimiento ("Game Feel"):** Revisa tiempos de respuesta, colisiones, transiciones de animación, *hitstop*, partículas de impacto y equilibrio de daño (especialmente la diferencia entre ir sin blindaje en el Cap. 2 y llevar el traje de Kevlar/carbono en el Cap. 3).
- **Atmósfera e iluminación 2.5D:** Pulido de capas de paralaje, lluvia, reflejos, sombras y transiciones cinematográficas (`CinematicManager`).
- **Interfaz WayneTech Dark-OS v6.0:** Verifica que no haya textos cortados, botones superpuestos ni desajustes en resolución `1920x1080` o pantalla completa.
- **Limpieza de código y escenas:** Corrige cualquier advertencia o posible error en consola sin alterar el canon establecido en `CLAUDE.md`.

=================================================================
3. IMPORTACIÓN, EXPORTACIÓN WEB Y SUBIDA A GITHUB
=================================================================
- Ejecuta la importación de recursos en Godot (`--headless --import`) para asegurar que el nuevo retrato y todos los audios/texturas queden empaquetados.
- Exporta la build Web (`Thread Support` desactivado) hacia `C:\Users\Usuario\Desktop\Universe\juegos\batman\index.html`.
- Haz `git add .`, `git commit -m "Rediseñar retrato de diálogo de Batman y pulir Capítulos 1-3"` y `git push` a `https://github.com/deniiissutl/DCUniverse.git`.