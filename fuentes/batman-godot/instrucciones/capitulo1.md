CORRECCIÓN CANÓNICA Y DESARROLLO DEL CAPÍTULO 1 — BATMAN: GOTHAM 2012

REGLA ABSOLUTA DE GUION:
Usa exclusivamente la historia, personajes y hechos de `batman_gotham_2012_dcu_nv.html` como biblia oficial. Queda prohibido inventar tramas o mezclar versiones externas:
- El asesino de Thomas y Martha Wayne (1990, 22:47 HRS) es **Joe Chill**, un atracador callejero común armado con un revólver calibre .38. No menciones jamás a Jack Napier.
- Reparto y caracterización estricta: Bruce Wayne / Batman (30 años en 2012, 1,96m, analítico y contundente), Alfred Pennyworth (55 años, delgado, postura rígida, sarcasmo quirúrgico), Henri Ducard / Ra's al Ghul (47 años, demacrado, mirada gélida y agresividad feral espasmódica por los Pozos de Lázaro), Lucius Fox (54 años, maestro de la contabilidad fantasma), Jim Gordon (36 años, robusto, gabardina, gafas y bigote), Oswald Cobblepot / El Pingüino (59 años, aristócrata refinado con paraguas trucado) y Edward Nygma / El Acertijo (41 años, genio maníaco y narcisista).

TAREAS A IMPLEMENTAR EN GODOT 4:

1. GESTOR DE CAMPAÑA Y SELECTOR DE CAPÍTULOS (`CampaignManager.gd` + `Title.tscn`):
- Crea el Autoload `CampaignManager` siguiendo exactamente los 8 capítulos de `batman_gotham_2012_dcu_nv.html`:
  - Cap. 1: El Origen del Trauma y la Montaña (1990 y Flashback pre-2012).
  - Cap. 2: El Regreso a Gotham (2012, primera patrulla sin traje y herida de bala .38 en el hombro).
  - Cap. 3: Forjando la Leyenda en Torre Wayne (Lucius Fox, traje Kevlar/carbono y Batmóvil militar).
  - Cap. 4: Muelles de Cobblepot y Alianza con Jim Gordon.
  - Cap. 5: El Hackeo de Enygma y el Museo de Gotham.
  - Cap. 6: El Gran Giro Bajo la Comisaría (GCPD).
  - Cap. 7: El Clímax en Ace Chemicals.
  - Cap. 8: Epílogo en la Batcueva (el ego de Nygma como candado de la identidad de Bruce).
- En `Title.tscn`, conecta **"Nueva partida"** al inicio del **Capítulo 1** y añade un selector de **"Capítulos"** para poder alternar entre el Capítulo 1 y el nivel jugable de East End.

2. CAPÍTULO 1 (PARTE A) — CALLEJÓN DEL CRIMEN, 1990 (`Chapter1_CrimeAlley.tscn`):
- Escenario neo-noir lluvioso tras salir del teatro (22:47 HRS, negro #020305, azul nocturno #070B12, farolas en dorado envejecido #C9A24B).
- Personajes: **Bruce Wayne (8 años)**, **Thomas Wayne**, **Martha Wayne** y el atracador común **Joe Chill**.
- Jugabilidad + Cinemática (`CinematicManager`):
  - El jugador controla brevemente a Bruce niño caminando junto a sus padres bajo la lluvia.
  - Al llegar al fondo del callejón se dispara la secuencia del atraco: Joe Chill exige el dinero y las joyas, dispara dos veces con su revólver calibre .38 abatiendo a Thomas y Martha, las perlas de Martha caen junto a la alcantarilla y el reloj de Thomas queda detenido a las 22:47.
  - Plano final dramático de Bruce arrodillado en el asfalto mojado antes de fundir a negro hacia el entrenamiento.

3. CAPÍTULO 1 (PARTE B) — SANTUARIO DEL HIMALAYA CON HENRI DUCARD / RA'S AL GHUL (`Chapter1_RasTraining.tscn`):
- Escenario: Patio de armas y santuario en las cumbres heladas del Himalaya (nieve, antorchas doradas, vapor verde tenue).
- Protagonista jugable: **Bruce Wayne joven** (vestimenta táctica oscura de entrenamiento, sin capa ni gadgets de WayneTech).
- Mentor/Antagonista: **Henri Ducard / Ra's al Ghul** (facciones angulares, demacrado por los Pozos de Lázaro, velocidad sobrenatural con la espada).
- Estructura jugable completa:
  - **Cinemática de Meditación Zen:** Ducard interroga a Bruce sobre su trauma de niño y cómo piensa enfrentarse a la corrupción de Gotham (con diálogo interactivo sobre el miedo o el análisis detectivesco).
  - **Prueba 1 — Sigilo en el Santuario:** Cruzar el patio nevado usando sombras (`crouch_stealth`) y neutralizaciones silenciosas (`takedown`) sobre dos discípulos de la Liga sin ser visto.
  - **Prueba 2 — Duelo de la Espada de Lázaro:** Combate real cuerpo a cuerpo contra Henri Ducard / Ra's al Ghul donde el jugador debe esquivar y bloquear sus embestidas rápidas usando el sistema de contraataque (`counter`) y golpes contundentes.
  - **Cinemática de cierre del Capítulo 1:** Tras superar la prueba marcial, transición hacia el **Capítulo 2: El Regreso a Gotham (Año 2012)** donde Bruce regresa como heredero corporativo calculador.

Reutiliza `CinematicManager`, `player_controller.gd` y `enemy_ai.gd` para que las físicas, cámaras y diálogos funcionen sin errores.