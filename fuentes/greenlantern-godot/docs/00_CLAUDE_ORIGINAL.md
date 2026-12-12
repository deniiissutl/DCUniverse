# CLAUDE.md — Reglas Maestras y Contexto de GREEN LANTERN (2012)

## 1. Visión General del Proyecto
- **Título:** GREEN LANTERN (2012)
- **Universo:** DCU NV (continuidad propia).
- **Motor:** Godot 4 (Exportación Web HTML5 con `Thread Support` desactivado, compatible con PC y móvil).
- **Perspectiva:** 2.5D (combate lateral con profundidad jugable + vuelo libre en zonas amplias y vuelo guiado).
- **Centro de operaciones:** Planeta **Oa** (hub principal entre capítulos y en modo libre).

## 2. Principios Innegociables
1. **Continuidad estricta del DCU NV:**
   - Hal Jordan **no regresa físicamente a la Tierra** durante todo el juego.
   - **Arisia Rrab** no está presente cuando Hal llega a Oa en 2007.
   - **John Stewart** no aparece en esta entrega (reservado para entregas posteriores).
   - **Sinestro** comienza como mentor y aliado respetado; su caída hacia el autoritarismo es progresiva.
   - Los **Armeros de Qward** colaboran en el Anillo Amarillo por un pacto interesado, no por ideología.
   - **Solo Sinestro** utiliza el Anillo Amarillo en este videojuego.
   - La muerte de uno de los Guardianes y la división del Cuerpo tienen consecuencias duraderas.
   - La reconstrucción de Korugar es un proceso gradual y ciudadano (Katma Tui ayuda, pero no gobierna).
   - Sinestro termina encarcelado y **no debe ser liberado** en el Modo Libre.
   - *Nota de proyecto fan:* Sin ánimo de lucro, inspirado en el universo DC (personajes propiedad de DC Comics / Warner Bros.).
2. **Paridad PC y Móvil:**
   - Misma experiencia, mecánicas y contenido en ambas plataformas sin recortes artificiales.
   - PC: Teclado + ratón y compatibilidad con mando.
   - Móvil/Tablet: Controles táctiles configurables (visibilidad, opacidad, tutorial inicial) y HUD adaptativo.
   - Compatibilidad con hardware modesto / renderizado por software (`llvmpipe` / gráficos integrados) mediante perfiles de rendimiento configurables.
3. **Estructura Modular del Diseño:**
   - Consulta siempre los documentos específicos en `docs/` antes de implementar un sistema:
     - `docs/01_NARRATIVA_Y_CAPITULOS.md`
     - `docs/02_MISIONES_Y_POSTGAME.md`
     - `docs/03_JUGABILIDAD_Y_SISTEMAS.md`
     - `docs/04_ENEMIGOS_Y_JEFES.md`
     - `docs/05_MUNDOS_PERSONAJES_Y_ARQUITECTURA.md`

## 3. Flujo de Trabajo y Orden de Producción
1. **Prototipo jugable y prueba técnica inicial:** Hal Jordan (movimiento 2.5D, vuelo libre/guiado, combate, construcciones del anillo, cámara), varios enemigos simultáneos, un enemigo mecánico grande y validación real en navegador de PC y móvil.
2. **Sistemas principales:** Guardado local (`user://`), progresión (4 ramas), 5 niveles de dificultad, puntuación/prestigio, IA adaptativa y Modo Libre en Oa/Sector 2814.
3. **Producción de campaña:** Construcción progresiva de los 12 capítulos con desbloqueo secuencial.
4. **Contenido adicional:** Historias personales de Linternas, operaciones de patrulla, reconstrucción de Korugar, desafíos y Archivo del Cuerpo.
5. **Pulido y publicación:** Optimización en perfiles bajos, `godot --headless --import` sin errores y exportación Web limpia.