"""Vídeos verticales con gancho (1080x1920) a partir de los vídeos ya montados.

Diferencias con montar_videos_redes.py, que dio poco alcance:
- El juego ocupa el 70 % de la pantalla (recorte 4:5 de la zona de acción)
  en lugar de una franja 16:9 pequeña y oscura.
- El gancho está en el primer fotograma, grande y con contorno, y cuenta una
  tensión concreta (no una lista de funciones).
- Sin tarjeta final estática: el vídeo termina en acción y enlaza con el
  principio al repetirse. El enlace va en el texto de la publicación y en el perfil.

Uso:  python scripts/montar_ganchos.py [nombre ...]
Lee difusion/videos/*.mp4 y escribe difusion/videos/gancho/ (normal y _tiktok). Necesita ffmpeg.
"""
import os
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "difusion", "videos")
OUT = os.path.join(SRC, "gancho")
WORK = os.path.join(OUT, "_trabajo")
os.makedirs(WORK, exist_ok=True)
for f in ("Inter-Bold.otf", "Inter-Regular.otf", "Cinzel.ttf"):
    shutil.copy(os.path.join(ROOT, "fuentes", "batman-godot", "fonts", f), os.path.join(WORK, f))

# Franja del juego dentro de los vídeos de origen (1080x972 en y=474).
STRIP_Y = 474
STRIP_H = 972
CROP_W = 778          # 4:5 -> 1080x1350 al escalar
VID_Y = 210           # posición vertical del juego en el vídeo final

# En TikTok el enlace del perfil exige 1.000 seguidores: la variante _tiktok
# escribe la dirección en pantalla.
URL = "dcuniverse.esteveabietardenis.workers.dev"

VIDEOS = {
    "g1_ia_batman": {
        "src": "13_combate.mp4", "ss": 0.0, "dur": 9.6, "x": 170,
        "txt": [(0.0, 2.6, "Este juego de Batman\nlo ha programado una IA"),
                (2.6, 5.4, "Código y arte: Claude\nHistoria y dirección: yo"),
                (5.4, 9.6, "8 capítulos, gratis\ny en el navegador")],
    },
    "g2_pinguino_seda": {
        "src": "15_jefe_pinguino.mp4", "ss": 0.3, "dur": 8.6, "x": 230,
        "txt": [(0.0, 2.6, "El Pingüino tiene\nun paraguas blindado"),
                (2.6, 5.4, "Los golpes\nno le hacen nada…"),
                (5.4, 8.6, "…así que se lo arrancas\ncon la Batgarra")],
    },
    "g3_pc_instituto": {
        "src": "1_planeo_sigilo.mp4", "ss": 0.4, "dur": 10.4, "x": 150,
        "txt": [(0.0, 2.8, "Un juego de Batman\nque va en el PC del insti"),
                (2.8, 6.2, "Sin instalar nada\nni tarjeta gráfica"),
                (6.2, 10.4, "Abres el navegador\ny estás en Gotham")],
    },
}


def build(name, cfg, tiktok=False):
    def txtfile(key, text):
        p = os.path.join(WORK, f"{name}_{key}.txt")
        with open(p, "w", encoding="utf-8") as fh:
            fh.write(text)
        return os.path.basename(p)

    dur = cfg["dur"]
    draws = []
    for i, (a, b, t) in enumerate(cfg["txt"]):
        draws.append(
            f"drawtext=fontfile=Inter-Bold.otf:textfile={txtfile(f't{i}', t)}:fontsize=76:line_spacing=-6"
            f":fontcolor=white:borderw=7:bordercolor=black@0.9:x=(w-text_w)/2:y=330"
            f":enable='between(t,{a},{b})'")
    draws.append(
        f"drawtext=fontfile=Cinzel.ttf:textfile={txtfile('cta', 'BATMAN: BEGINS')}:fontsize=54:fontcolor=0xC9A24B"
        f":x=(w-text_w)/2:y=1590")
    draws.append(
        f"drawtext=fontfile=Inter-Bold.otf:textfile={txtfile('cta2', URL if tiktok else 'Juego fan gratis · enlace en el perfil')}:fontsize=38"
        f":fontcolor=0xEEEAE0:x=(w-text_w)/2:y=1668")
    draws.append(
        f"drawtext=fontfile=Inter-Regular.otf:textfile={txtfile('legal', 'Sin ánimo de lucro · Batman © DC Comics / Warner Bros. Discovery')}"
        f":fontsize=24:fontcolor=0xA0A9B4:x=(w-text_w)/2:y=1730")
    graph = (
        f"[0:v]crop=1080:{STRIP_H}:0:{STRIP_Y},split[a][b];"
        f"[a]scale=-2:1920,crop=1080:1920,boxblur=30:3,eq=brightness=-0.30[bg];"
        f"[b]crop={CROP_W}:{STRIP_H}:{cfg['x']}:0,scale=1080:1350:flags=lanczos,"
        f"eq=gamma=1.25:contrast=1.08:saturation=1.2,unsharp=5:5:0.6[fg];"
        f"[bg][fg]overlay=0:{VID_Y},setsar=1,format=yuv420p," + ",".join(draws) + "[ov]"
    )
    out = os.path.join(OUT, name + ("_tiktok" if tiktok else "") + ".mp4")
    cmd = ["ffmpeg", "-v", "error", "-y", "-ss", str(cfg["ss"]), "-t", str(dur),
           "-i", os.path.join(SRC, cfg["src"]), "-filter_complex", graph,
           "-map", "[ov]", "-map", "0:a?", "-af", f"afade=t=out:st={dur - 0.4}:d=0.4",
           "-c:v", "libx264", "-preset", "medium", "-crf", "19", "-pix_fmt", "yuv420p", "-r", "30",
           "-c:a", "aac", "-b:a", "128k", "-movflags", "+faststart", out]
    subprocess.run(cmd, check=True, cwd=WORK)
    print("ok", out, f"{dur:.1f}s")


for n in (sys.argv[1:] or list(VIDEOS)):
    build(n, VIDEOS[n])
    build(n, VIDEOS[n], tiktok=True)
