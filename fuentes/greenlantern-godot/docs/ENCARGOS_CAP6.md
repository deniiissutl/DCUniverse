# Encargos de arte del Capítulo 6 (Korugar)

El capítulo se juega entero sin nada de esta lista: donde falta una imagen hay un marcador limpio.

## Cómo se ponen

- **Retratos (1–7) y fondos (8–9):** guarda el PNG con el nombre exacto en su carpeta y abre el proyecto en
  Godot para que lo importe. No hay que tocar código.
- **Cuerpos por piezas (10–12):** necesitan montaje después (anclas y articulaciones, como los Linternas).
  Pásame las láminas y las integro.
- Ver los retratos en el juego: `escena=cap6 guion=fase fase=comandante saltar=0`.

**Reglas para todos**
- Piel korugariana del tono de Katma y Sinestro. Mismo acabado que `assets/art/retratos/katma_tui.png`.
- Korugar: acero azulado, líneas rectas y dos acentos, carmín `#db2b36` y ámbar `#ffbd5c`. Ciudad limpia y
  próspera, **nunca en ruinas**. **Nada amarillo** en armas ni uniformes: Sinestro aún es un Green Lantern.
- Emblema del gobierno: hexágono con una línea vertical y dos galones que apuntan a ella.
- Sin texto ni marca de agua.

## Lista por prioridad

| # | Archivo | Carpeta | Resolución | Fondo |
|---|---|---|---|---|
| 1 | `kor_dren.png` | `assets/art/retratos/` | 512×512 | oscuro, como los demás retratos |
| 2 | `kor_control.png` | `assets/art/retratos/` | 512×512 | oscuro |
| 3 | `kor_panadera.png` | `assets/art/retratos/` | 512×512 | oscuro |
| 4 | `kor_soldado.png` | `assets/art/retratos/` | 512×512 | oscuro |
| 5 | `kor_vecina.png` | `assets/art/retratos/` | 512×512 | oscuro |
| 6 | `kor_oficial.png` | `assets/art/retratos/` | 512×512 | oscuro |
| 7 | `kor_vecino.png` | `assets/art/retratos/` | 512×512 | oscuro |
| 8 | `ciudad_medio.png` | `assets/art/korugar/` | 2880×1000 | transparente por arriba |
| 9 | `ciudad_lejos.png` | `assets/art/korugar/` | 2880×1100 | transparente por arriba |
| 10 | ~~lámina de piezas del comandante Dren~~ | hecha por código en la 0.4.18 (`herramientas/guardia_piezas.py`) | | |
| 11 | ~~lámina de piezas de la Guardia de Sinestro~~ | hecha por código en la 0.4.18 | | |
| 12 | ~~lámina de piezas del soldado de Korugar~~ | hecha por código en la 0.4.17 (`herramientas/soldado_piezas.py`) | | |

Opcional en los retratos: `<nombre>__talk.png` (boca abierta) y `<nombre>__blink.png` (ojos cerrados).

### 1 · Comandante Dren
Unos cincuenta años, pelo corto con canas en las sienes, cicatriz antigua de quemadura en un pómulo (el
atentado del puerto). Sin casco. Coraza de acero, banda carmín cruzada. Expresión firme y cansada: cree en
lo que hace. No es un villano.

### 2 · Control de Korugar
Operador de comunicaciones con auriculares y visor translúcido, luz fría de pantallas en la cara. Rostro
neutro, casi administrativo.

### 3 · Panadera
Unos sesenta años, delantal gris, harina en las manos. Sonrisa de cortesía con los ojos asustados.

### 4 · Soldado
Joven, casco abierto con la visera carmín levantada. Mirada dudosa: es quien acaba desobedeciendo.

### 5 · Colaboradora
Funcionaria de unos cuarenta y cinco años, ropa sencilla, ojeras. Culpa y determinación.

### 6 · Oficial de la plataforma
Uniforme impecable con gorra y emblema. Cortesía sin calidez, media sonrisa que no llega a los ojos.

### 7 · Vecino
Hombre mayor con abrigo cerrado, cabeza algo gacha, mirada de reojo.

### 8 y 9 · La capital, capas media y lejana
- Edificios rectos con ventanas encendidas y franjas carmín; torres de vigilancia entre ellos.
- Vista frontal sin punto de fuga. **El borde izquierdo y el derecho deben encajar**: la imagen se repite.
- Base de los edificios en el borde inferior; por encima, transparente. Luz de anochecer, válida para tarde y noche.
- La lejana, con menos contraste y más niebla que la media. La luna, el cielo, el tren y las naves los pone el juego.

### 10, 11 y 12 · Cuerpos por piezas
Personaje de perfil tres cuartos hacia la **derecha**, separado en: cabeza, torso, brazo, antebrazo con mano,
muslo, espinilla y bota (brazos de los dos lados). Mismo despiece que `assets/art/hal/`, con las piezas algo
más largas en la unión para que la articulación no se vea.
- **Dren:** casco con penacho carmín, capa larga aparte, lanza aparte.
- **Guardia:** casco cerrado con visor en T, capa corta, lanza y escudo de energía aparte.
- **Soldado:** casco cerrado con visor carmín, fusil aparte.
