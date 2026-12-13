ACTUALIZACIÓN DE JUGABILIDAD, ESCENAS Y NARRATIVA — GREEN LANTERN (GODOT 4)

Aplica las siguientes correcciones y secuencias narrativas en Godot 4:

1. DERROTA REAL DE ENEMIGOS (SIN REBOTES NI QUEDARSE COLGADOS):
- Cuando un enemigo llega a 0 de vida o es derrotado, debe ejecutar una derrota definitiva (animación/caída/disolución, desactivación de colisiones, daño e IA y eliminación limpia), sin quedarse congelado en pose de golpe ni volver a subir/rebotar al recibir más golpes.

2. ESCALA Y DETECCIÓN DE ANILLOS EN 2.5D / VUELO CON AVIÓN:
- Haz que los anillos de vuelo/recolección no dependan de forma errónea de la profundidad/posición en 2.5D para fallar o desajustarse.
- Cuando el jugador vaya en el avión y este haya aumentado de tamaño/escala, adapta también la escala o colisión/visibilidad de los anillos para que mantengan proporción y coherencia con el avión.

3. POSICIÓN DE LA TIERRA EN "RUMBO A OA":
- En el tramo espacial ("Rumbo a Oa"), coloca y orienta la Tierra detrás/atrás respecto al avance y cámara del jugador, ya que se está alejando de ella hacia el espacio profundo.

4. INTRODUCCIÓN EN FERRIS AIRCRAFT (2007):
- Antes de entrar de golpe en la acción, añade una secuencia/escena de introducción en **Ferris Aircraft, 2007** (instalación aeronáutica, aviones, hangares, personal, pista de pruebas y Hal preparándose para un vuelo experimental).
- Incluye el diálogo con la torre de control:
  * Torre: «Jordan, comprobación de sistemas. ¿Me recibes?»
  * Hal: «Alto y claro. ¿Podemos dejar de hablar y empezar a volar?»
  * Torre: «Recuerda que esto es una prueba, no una competición».
  * Hal: «Entonces no deberíais haberme puesto a mí al mando».
- Transmite su perfil desde el inicio: piloto extraordinario, carácter arrogante/desafiante y reacio a límites y órdenes.

5. EL NACIMIENTO DE GREEN LANTERN Y EL JURAMENTO:
- Construye la secuencia clave en la que el anillo se acerca a Hal, él no entiende qué pasa e intenta apartarse, pero el anillo lo reconoce como digno e inicia la transformación.
- Introduce de forma progresiva y acotada solo las mecánicas iniciales (activación del anillo, primeros constructos, escudo protector y manipulación básica de energía), sin dar todo el arsenal de poderes todavía.
- Integra el juramento:
  «En el día más brillante, en la noche más oscura, ningún mal escapará de mi vista. Que aquellos que adoran el poder del mal, teman mi poder: ¡la luz de Green Lantern!»
- Haz que la cámara se aleje lentamente (`zoom out` / retroceso suave) mientras el traje/uniforme termina de formarse sobre Hal.

INSTRUCCIONES DE EJECUCIÓN:
- Responde de forma directa y técnica, sin sermones ni dibujos de caras por código.
- Al terminar, indica en pocas líneas: 1) qué cambiaste en cada punto, 2) qué archivos/escenas se modificaron y 3) qué probar en pantalla.