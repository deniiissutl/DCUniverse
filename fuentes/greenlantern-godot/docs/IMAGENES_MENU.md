# Imágenes externas del menú

Basta con copiar el archivo a su ruta: no hay que tocar código. Después, abrir el
proyecto en el editor (o `Godot_console.exe --headless --path . --import`) para que
Godot lo importe.

## Menú principal — `assets/ui/`

PNG **con transparencia**, sin fondo. Si faltan, el menú usa su respaldo dibujado.

| Archivo | Tamaño recomendado | Dónde se ve |
|---|---|---|
| `assets/ui/gl_logo.png` | 512x512 (emblema) **o** unos 1600x400 (logotipo con el título) | Marca, arriba a la izquierda. Cuadrado: sustituye al símbolo verde. Ancho (más de 1,6:1): sustituye también al texto «GREEN LANTERN». |
| `assets/ui/icons/campana.png` | 128x128, blanco | «Campaña» en el menú lateral (en lugar del número 01). |
| `assets/ui/icons/libre.png` | 128x128 | «2 Modo libre». |
| `assets/ui/icons/desafios.png` | 128x128 | «3 Desafíos». |
| `assets/ui/icons/archivo.png` | 128x128 | «4 Archivo del Cuerpo». |
| `assets/ui/icons/opciones.png` | 128x128 | «5 Opciones». |

Los iconos se tiñen según el estado (verde luminoso con foco o seleccionado, atenuado
en reposo), así que funcionan mejor en **blanco sobre transparente**, trazo grueso y
sin detalles finos. «Volver al Hub» / «Salir» llevan siempre una flecha.

## Tipografía de los titulares (opcional)

`res://fonts/BarlowCondensed-Bold.ttf` (la del Hub, licencia OFL). Si está, los
titulares del menú la usan; si no, Inter Bold con espaciado ajustado
(`ui/estilo.tres` → `font_display`).
