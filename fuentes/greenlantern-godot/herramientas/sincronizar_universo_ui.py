"""Copia el kit de menús `universo_ui/` de Green Lantern (fuente única) a otro
proyecto de Godot del universo, para no mantener copias editadas a mano.

Uso:  python herramientas/sincronizar_universo_ui.py RUTA_DEL_PROYECTO
      (p. ej. ../batman-godot). Solo toca RUTA/universo_ui; el estilo propio de
      cada juego (res://ui/estilo.tres) no se copia.
"""
import shutil
import sys
from pathlib import Path

ORIGEN = Path(__file__).resolve().parent.parent / "universo_ui"


def main() -> int:
    if len(sys.argv) != 2:
        print(__doc__)
        return 1
    proyecto = Path(sys.argv[1]).resolve()
    if not (proyecto / "project.godot").exists():
        print(f"No es un proyecto de Godot: {proyecto}")
        return 1
    destino = proyecto / "universo_ui"
    if destino.resolve() == ORIGEN:
        print("El destino es la propia fuente.")
        return 1
    # los .uid los genera cada proyecto al importar
    shutil.copytree(ORIGEN, destino, dirs_exist_ok=True, ignore=shutil.ignore_patterns("*.uid"))
    print(f"universo_ui copiado a {destino}")
    print("Abre el proyecto en el editor (o --headless --import) para registrar las clases U*.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
