# Prompts de imagen: reparto del Cuerpo y Guardianes

Resto del reparto ilustrado como Hal y Sinestro (`docs/PROMPTS_SINESTRO.md` explica el
método base). Todo se generó en Gemini, en una sola conversación, adjuntando siempre las
referencias de Hal para que el trazo, la luz y el uniforme coincidan.

## Linternas (`herramientas/lanterns_piezas.py`)

Originales en `herramientas/origen/<personaje>/`, sobre fondo negro:

| Personaje | Archivos | Cómo se montan |
|---|---|---|
| Tomar-Re, Salaak | `<p>_figura.png` | Cabeza recortada de la figura con los cortes de Hal; cuerpo de Hal |
| Kilowog | `kilowog_figura.png`, `kilowog_piezas_hoja.png`, `kilowog_brazo_izq.png` | Piezas propias |
| Arisia, Katma Tui | `<p>_figura_v3.png` (la buena), `<p>_piezas_hoja.png`, `<p>_referencia.png` | Piezas propias |
| Ch'p, G'nort | `<p>_figura.png`, `<p>_piezas_hoja.png`, `<p>_referencia.png` | Piezas propias |

Pasos de cada personaje:
1. **Figura**: figura entera de perfil estricto, mirando a la derecha, de pie, fondo negro
   puro, mismo estilo que la figura de Hal adjunta. Se adjuntan la figura de Hal, el retrato
   del juego (`assets/art/retratos/<p>.png`) y una imagen de referencia del personaje.
2. **Hoja de piezas**: las 7 piezas sueltas en una fila, separadas y sobre negro, en el mismo
   orden y despiece que la hoja de Hal (`herramientas/origen/hal_piezas_hoja.png`). Se
   adjuntan esa hoja y la figura elegida.

Notas:
- Arisia y Katma: con la figura de Hal como base salían con su cuerpo acorazado. La versión
  buena (v3) se pidió solo con el retrato y la referencia: complexión femenina, cintura
  estrecha, caderas y hombros más finos, y la misma cara del retrato. Katma sin antifaz.
- Ch'p: la cabeza toca la cola en la hoja; se separan con un corte en x = 215 (`CORTES`).
- Las anclas se calculan sobre la hoja con las proporciones de Hal y se escriben en
  `scripts/piezas_lanterns.gd`. Las longitudes de los huesos siguen siendo las de `LanternRig`.
- El aura del perfil Bajo (`<pieza>__halo.png`) se genera por código.

## Guardianes (`herramientas/guardianes_png.py`)

Originales en `herramientas/origen/guardianes/`:
- `guardian_figura.png` y `guardian_anciano_figura.png`: figura entera **de frente**, manos
  juntas, túnica roja con el peto blanco y el emblema, fondo negro. El anciano, con melena
  blanca larga, es el portavoz.
- `guardian_retrato.png` y `guardian_anciano_retrato.png`: busto de frente, 1:1.
- `<retrato>_talk.png` y `<retrato>_blink.png`: «la imagen adjunta exactamente igual,
  cambiando solo la boca (abierta, hablando) / los ojos (cerrados, parpadeo)». La
  herramienta recorta solo la zona que cambia.
