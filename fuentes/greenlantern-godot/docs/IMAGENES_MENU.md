# Imágenes externas del menú

Basta con copiar el archivo a su ruta: no hay que tocar código. Después, abrir el
proyecto en el editor (o `Godot_console.exe --headless --path . --import`) para que
Godot lo importe.

## Menú principal — `assets/ui/`

PNG **con transparencia**, sin fondo. Si faltan, el menú usa su respaldo dibujado.

| Archivo | Tamaño recomendado | Dónde se ve |
|---|---|---|
| `assets/ui/gl_logo.png` | 512x512 (emblema) **o** unos 1600x400 (logotipo con el título) | Cabecera, a la izquierda. Si es ancho (más de 1,6:1) sustituye también al texto «GREEN LANTERN». |
| `assets/ui/gl_ring.png` | 512x512 | Elemento circular de la derecha de la cabecera (anillo, núcleo de energía o la Batería). Hoy se dibuja un núcleo de energía. |
| `assets/ui/icons/campana.png` | 128x128, blanco o verde claro | Botón «1 Campaña» y cabecera de su panel. |
| `assets/ui/icons/libre.png` | 128x128 | «2 Modo libre». |
| `assets/ui/icons/desafios.png` | 128x128 | «3 Desafíos». |
| `assets/ui/icons/archivo.png` | 128x128 | «4 Archivo del Cuerpo». |
| `assets/ui/icons/opciones.png` | 128x128 | «5 Opciones». |
| `assets/ui/icons/hub.png` | 128x128 | «Volver al Hub» (web). |
| `assets/ui/icons/salir.png` | 128x128 | «Salir» (escritorio). |

Los iconos se tiñen según el estado (blanco con foco o seleccionado, verde atenuado en
reposo), así que funcionan mejor en **blanco sobre transparente**, trazo grueso y sin
detalles finos.
