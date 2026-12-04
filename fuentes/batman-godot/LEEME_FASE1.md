# Prototipo jugable — Fase 1 (Distrito Este)

Abrir con **Godot 4.3 o superior** (el proyecto declara 4.7). Pulsa **F5** para jugar. La escena principal es `scenes/ui/Title.tscn`.

## Qué incluye
- **Nivel completo:** callejón → patio Hollis (sigilo) → calle Grant (emboscada) → almacén (3 rutas de entrada) → investigación forense → deducción → decisión final → resumen.
- **Combate de flujo libre:** golpes rápidos encadenados con embestida automática al objetivo, golpe pesado, contraataque con aviso visual, esquiva con invulnerabilidad, combos, derribo especial (combo x6 + golpe pesado), patada en planeo y aturdimientos. El acorazado bloquea los golpes rápidos; al tirador se le desarma con un golpe pesado o un contraataque.
- **Sigilo:** la visibilidad depende de la luz real de las farolas. Puedes agacharte, usar atalayas (gárgolas y vigas), entrar en conductos, crear distracciones con el disco, reventar farolas, cortar fusibles y hackear cámaras. Los enemigos investigan los ruidos, descubren a sus compañeros caídos, se ponen nerviosos (miran a los tejados, patrullan más rápido) y entran en pánico cuando el miedo es alto.
- **IA en grupo:** como máximo dos atacantes a la vez; el resto te rodea.
- **Modo detective (visor):** siluetas de los enemigos con código de color, pruebas, circuitos eléctricos, puntos débiles en los muros y reconstrucción de trayectorias. La deducción final se resuelve razonando, no pulsando botones.
- **Progresión:** salud, miedo e inteligencia, combo máximo, expedientes coleccionables, decisiones con consecuencias, checkpoints y guardado (`user://partida.json`).
- **Audiovisual:** cielo con nubes y relámpagos, horizonte con parallax, niebla procedural, lluvia con salpicaduras, reflejos en el asfalto mojado, luces con sombras dinámicas, post-proceso, música y efectos de sonido sintetizados (cuerdas graves, piano, percusión industrial).
- **Interfaz Dark-OS:** un HUD discreto y un menú de pausa con 9 secciones (mapa, inventario, gadgets, expedientes, misiones, personajes, configuración, etc.).

## Controles
| Acción | Teclado | Mando |
|---|---|---|
| Moverse | A / D (W / S) | Stick izq. |
| Saltar · mantener en el aire para planear | Espacio | A |
| Correr | Mayús | L3 |
| Agacharse | C / Ctrl | LT |
| Golpe / golpe pesado | J o clic izq. / K o clic der. | X / RB |
| Contraataque | L | Y |
| Esquivar | Q | B |
| Interactuar / derribo | E | LB |
| Lanzagarfios | F | RT |
| Usar / cambiar gadget | R / Tab | Cruceta ↑ / → |
| Visor detective | V | R3 |
| Pausa | Esc / P | Start |

## Arquitectura (sistemas independientes)
- `autoload/` → InputSetup (controles), AudioManager, DialogueManager
- `assets/GameState.gd` (estado y SaveSystem) · `assets/MissionManager.gd`
- `scenes/player/` → PlayerController + rig procedural del héroe
- `scenes/enemies/` → EnemyAI (Thug), CombatDirector, rig de matones
- `scenes/world/` → edificios, plataformas, farolas, atalayas e interactuables
- `scenes/levels/` → nivel, cámara y horizonte
- `scenes/ui/` → HUD, menú de pausa, pantalla de título y UIKit (tipografías y tema)

Los personajes se dibujan como **rigs vectoriales procedurales** (esqueleto + poses interpoladas), así que puedes sustituirlos más adelante por sprites o Skeleton2D sin tocar la lógica.
Para usar Cinzel y JetBrains Mono, instálalas en el sistema o copia los `.ttf` a `fonts/`. Si no están, se usan alternativas como Georgia o Consolas.
