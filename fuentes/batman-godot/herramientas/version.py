"""Control de versiones de BATMAN: BEGINS (SemVer: MAYOR.MENOR.PARCHE).

Fuente única: `application/config/version` en project.godot. Este script la
sube y sincroniza el resto de sitios donde aparece:
  - web/shell.html ............ rótulo de la pantalla de carga (vX.Y.Z, arriba a la derecha)
  - autoload/CinematicManager .. rol del Visor WayneTech (DARK-OS vX.Y)
  - scenes/ui/ghost_ledger.gd .. terminal de Lucius (DARK-OS vX.Y)
  - ../../index.html (Hub) ..... ?v=X.Y.Z en urlArchivo (anticaché de GitHub Pages)
El título y el menú de pausa la leen en tiempo real (GameState.version()).

Uso (desde fuentes/batman-godot):
  python herramientas/version.py            -> muestra la versión actual
  python herramientas/version.py parche     -> 6.6.0 -> 6.6.1  (correcciones)
  python herramientas/version.py menor      -> 6.6.0 -> 6.7.0  (funciones/capítulos nuevos)
  python herramientas/version.py mayor      -> 6.6.0 -> 7.0.0  (cambios de fase del proyecto)
  python herramientas/version.py 6.8.2      -> fija una versión concreta

Después: exportar Web, añadir la entrada en CHANGELOG.md, hacer commit y
  git tag -a vX.Y.Z -m "..." && git push && git push --tags
"""
import re
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
PROYECTO = RAIZ / "project.godot"
HUB = RAIZ.parent.parent / "index.html"


def leer() -> str:
    m = re.search(r'^config/version="(\d+\.\d+\.\d+)"', PROYECTO.read_text(encoding="utf-8"), re.M)
    if not m:
        sys.exit("project.godot no tiene application/config/version")
    return m.group(1)


def siguiente(v: str, tipo: str) -> str:
    if re.fullmatch(r"\d+\.\d+\.\d+", tipo):
        return tipo
    a, b, c = (int(x) for x in v.split("."))
    if tipo in ("parche", "patch"):
        return f"{a}.{b}.{c + 1}"
    if tipo in ("menor", "minor"):
        return f"{a}.{b + 1}.0"
    if tipo in ("mayor", "major"):
        return f"{a + 1}.0.0"
    sys.exit(f"tipo desconocido: {tipo} (usa parche, menor, mayor o X.Y.Z)")


def sustituir(ruta: Path, patron: str, nuevo: str) -> None:
    if not ruta.exists():
        print(f"  (omitido, no existe) {ruta}")
        return
    t = ruta.read_text(encoding="utf-8")
    t2, n = re.subn(patron, nuevo, t)
    if n == 0:
        print(f"  ¡AVISO! sin coincidencias en {ruta.name}: {patron}")
        return
    with open(ruta, "w", encoding="utf-8", newline="") as f:
        f.write(t2)
    print(f"  {ruta.name}: {n} cambio(s)")


def main() -> None:
    sys.stdout.reconfigure(encoding="utf-8")
    actual = leer()
    if len(sys.argv) < 2:
        print(actual)
        return
    nueva = siguiente(actual, sys.argv[1].lower())
    corta = ".".join(nueva.split(".")[:2])
    print(f"Versión {actual} -> {nueva}")
    sustituir(PROYECTO, r'(?m)^config/version="[^"]*"', f'config/version="{nueva}"')
    sustituir(RAIZ / "web" / "shell.html", r'(class="wt-ver">)v[\d.]+', rf"\g<1>v{nueva}")
    sustituir(RAIZ / "autoload" / "CinematicManager.gd", r"DARK-OS v\d+\.\d+(\.\d+)?", f"DARK-OS v{corta}")
    sustituir(RAIZ / "scenes" / "ui" / "ghost_ledger.gd", r"DARK-OS v\d+\.\d+(\.\d+)?", f"DARK-OS v{corta}")
    sustituir(HUB, r"(juegos/batman/index\.html\?v=)[^']*", rf"\g<1>{nueva}")


if __name__ == "__main__":
    main()
