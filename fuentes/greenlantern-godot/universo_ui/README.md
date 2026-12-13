# universo_ui — kit de menús del universo DC (UNIVERSE)

Acabado estándar para los menús de todos los juegos del Hub: fondo vivo con
parallax, menú lateral sin cajas, páginas que responden al elemento activo y
navegación igual con ratón, teclado, mando y toque. **No conoce ningún juego**:
cada proyecto le da su identidad con un `UStyle` (.tres) y rellena las secciones.

## Piezas

| Archivo | Qué es |
|---|---|
| `u_style.gd` (`UStyle`) | Recurso de identidad: colores, tipografías y sonidos del proyecto. |
| `u_kit.gd` (`UKit`) | Estilo activo, fuentes por rol (`display`, `heading`, `body`, `caps`, `mono`), Theme generado (sin cajas, botón `PrimaryButton`, anillo de foco), sonido, nombres de teclas/botones y utilidades de dibujo. |
| `MenuShell.tscn` + `u_menu_shell.gd` (`UMenuShell`) | Estructura del menú: fondo, marca, menú lateral, contenido, pistas y pie. Gestiona foco, transiciones y atajos. |
| `u_backdrop.gd` (`UBackdrop`) | Fondo: capas con parallax, elementos sueltos, luces aditivas, partículas y velos de legibilidad. |
| `u_nav_item.gd` (`UNavItem`) | Elemento del menú lateral (reposo / encima / seleccionado / bloqueado). |
| `u_showcase.gd` (`UShowcase`) | Página héroe + cuadrícula de tarjetas (capítulos, desafíos, modos). |
| `u_master_detail.gd` (`UMasterDetail`) | Lista + detalle (expedientes, tecnología, bestiario). |
| `u_hero.gd` (`UHero`) | Detalle grande: rótulo, titular, etiquetas, texto, botón y arte opcional. |
| `u_tile.gd` (`UTile`) | Tarjeta (`tile`) o fila (`row`) seleccionable. |
| `u_tabs.gd` (`UTabs`) | Pestañas de texto con subrayado. |
| `u_option_row.gd` (`UOptionRow`) | Ajuste: ciclo ‹ › , deslizador o acción, con descripción. |
| `u_hint_bar.gd` (`UHintBar`) | Pistas de control según el dispositivo (se ocultan en táctil). |

## Usarlo en un proyecto

1. Copia la carpeta `universo_ui/` a la raíz del proyecto (`res://universo_ui`).
   La fuente única es la de Green Lantern; para no editar copias a mano:
   `python fuentes/greenlantern-godot/herramientas/sincronizar_universo_ui.py fuentes/batman-godot`
2. Crea `res://ui/estilo.tres` (recurso `UStyle`) con el acento del proyecto.
   UKit lo carga solo; otra ruta: `UKit.use(load("res://…/estilo.tres"))`.
   - Green Lantern: acento `#2fbf71`, Inter.
   - Batman: acento `#C9A24B` (dorado del Hub), `font_display` = `res://fonts/Cinzel.ttf`,
     `sfx_node` = el autoload de sonido de Batman (o vacío).
3. Escena del menú: raíz `Control` con una instancia de `MenuShell.tscn` y un script:

```gdscript
@onready var shell: UMenuShell = $MenuShell

func _ready() -> void:
	var bd := shell.backdrop
	bd.add_layer(load("res://cielo.png"), 0.12)                  # cubre la pantalla
	bd.add_layer(load("res://ciudad.png"), 0.8, "floor", 100)    # apoyada abajo
	bd.add_light(Vector2(0.7, 0.8), 0.6)                         # luz ambiental
	shell.set_brand("DC Universe · Fase 1", "Batman: Begins", "2012 · Gotham", load("res://emblema.png"))
	shell.add_section("campana", "Campaña", _campana)
	shell.add_exit("Volver al Hub", func() -> void: JavaScriptBridge.eval("window.location.href='../../index.html'"))
	shell.open()

func _campana(page: VBoxContainer) -> Control:
	var sc := UShowcase.new()
	page.add_child(sc)
	sc.setup([{"number": "01", "title": "…", "action": _jugar, "hero": {"eyebrow": "…", "title": "…", "body": "…"}}], 6)
	return sc.first_focus()          # control que recibe el foco al entrar
```

Cada sección es una función que rellena `page` y devuelve su primer control
enfocable. Si una sección reconstruye parte de su página (cambio de pestaña),
llama a `shell.rewire(control_de_entrada)`. Ejemplo completo: `scripts/title.gd`.

## Navegación (la da el kit)

- El foco en el menú lateral abre la sección al instante; `→` / Enter / A entran
  en el contenido; Esc / B vuelven; `←` desde el borde izquierdo también vuelve.
- `1`–`9` y LB / RB cambian de sección desde cualquier sitio.
- Ratón: encima = resaltar y previsualizar; clic = elegir. Toque: igual que clic.
- Las pistas del pie cambian solas entre teclado y mando.

## Reglas de estilo

- Nada de cajas con borde ni líneas de diagrama: velos y degradados.
- Titulares en mayúsculas con `display`; rótulos pequeños en `caps` y acento.
- Altura fija en los paneles héroe: el contenido no salta al cambiar de elemento.
- Partículas según el perfil de rendimiento (`backdrop.particles`).
