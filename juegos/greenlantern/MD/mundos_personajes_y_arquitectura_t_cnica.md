# 05 · Mundos, Reparto, Interfaz y Arquitectura Técnica (Godot 4)

## 1. Mundos y Dirección Artística
- **Oa — El corazón del Cuerpo:** Arquitectura monumental y solemne con tecnología alienígena verde.
  - *Zonas:* Batería Central, Cámara de los Guardianes, Centro de entrenamiento, Archivo del Cuerpo, Laboratorios, Dependencias administrativas y Plataforma de patrullaje.
  - *Cuatro estados visuales evolutivos:* Estabilidad inicial → Incertidumbre (tras Korugar) → Emergencia (tras el juicio) → Reconstrucción (post-campaña).
- **Korugar — El orden impuesto:** Ciudad avanzada, simétrica y vigilada (tonos oscuros y amarillos).
  - *Zonas:* Capital, Distritos residenciales, Centros de comunicaciones, Complejos militares, Centros de detención y Refugios clandestinos.
  - *Cambio post-régimen:* Retirada de controles, edificios abandonados, mercados recuperándose y reconstrucción civil.
- **Qward — La industria de la antimateria:** Entorno hostil, industrial y genuinamente alienígena (no humanos recoloreados).
  - *Zonas:* Frontera dimensional, Complejo de los Armeros, Fundiciones, Laboratorios, Instalaciones de antimateria y Cámara experimental del Anillo Amarillo.
- **Espacio profundo (Sector 2814 — 6 Sistemas):**
  1. Sistema de Oa
  2. Sistema de Korugar
  3. Sistema comercial
  4. Sistema fronterizo
  5. Sistema desconocido
  6. Frontera / Sistema de Qward
  *(Zonas compactas con contenido y eventos propios, evitando espacios vacíos infinitos).*

## 2. Reparto Principal y Relaciones
- **Hal Jordan** *(Chris Pine)*: Protagonista; impulsivo, creativo con el anillo y leal.
- **Sinestro** *(Mark Strong)*: Mentor y posterior antagonista; disciplinado, perfeccionista y autoritario.
- **Kilowog**: Instructor veterano y amigo cercano de Hal.
- **Tomar-Re**: Consejero veterano, reflexivo y aliado.
- **Arisia Rrab**: Compañera recurrente en 2012; determinada a forjar su propio nombre.
- **Ch'p**: Especialista táctico y creativo; competitividad amistosa con Arisia.
- **Katma Tui**: Vínculo directo con Korugar; respeto hacia Hal con matices sobre cómo entender su planeta.
- **Salaak**: Coordinador operativo; metódico, choca ocasionalmente con la improvisación de Hal.
- **G'nort**: Linterna de campo despistado y entrañable, pero genuinamente valiente.
- **Los Guardianes (5 figuras destacadas):** Reformista, Tradicionalista, Pragmático, Investigador y Mediador *(uno de ellos es el amigo de Hal asesinado durante el juicio)*.
- *Nota de vida en Oa:* Los personajes tienen rutinas y diálogos cotidianos entre sí independientes de Hal.

## 3. Interfaz y Archivo del Cuerpo
- **Menú Principal:** `1. Campaña` · `2. Modo libre` · `3. Desafíos` · `4. Archivo del Cuerpo` · `5. Opciones`.
- **HUD en partida:** Barra de Voluntad/Energía, Salud, Icono de construcción activa, Objetivos actuales, Indicadores de amenaza e Información de patrulla (cuando aplique).
- **Archivo del Cuerpo:** Secciones de *Expedientes, Sectores, Operaciones, Rankings, Historia, Tecnología* y *Archivos clasificados*. Los textos evolucionan con la campaña (especialmente el expediente de Sinestro).

## 4. Arquitectura Técnica en Godot 4
```text
GREEN_LANTERN_2012/
├── Core/          # GameManager, SaveManager, AudioManager, SceneManager
├── Player/        # HalJordan, Movement, Flight, Combat, Constructs
├── Characters/    # Lanterns, Guardians, NPCs
├── Enemies/       # Korugar, Qward, Bosses
├── Worlds/        # Oa, Korugar, Qward, SpaceSystems
├── Missions/      # Campaign, SideMissions, Patrols
├── Progression/   # Upgrades, Difficulty, Prestige, Scoring
├── UI/            # MainMenu, HUD, Archives, PauseMenu, TouchControls
└── Data/          # Characters, Missions, Enemies, Collectibles
```
- **Compatibilidad Web, PC y Móvil:**
  - Exportación Web con `Thread Support` desactivado.
  - Perfiles gráficos escalables (`Alto`, `Medio`, `Bajo / Sin GPU`) para equipos modestos y navegadores móviles.
  - Controles táctiles configurables en pantalla con tutorial inicial en primera partida móvil y adaptabilidad de resolución.