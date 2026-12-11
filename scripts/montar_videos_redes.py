"""Monta los vídeos verticales (1080x1920) para YouTube Shorts y TikTok.

Parte de clips grabados con el Movie Maker de Godot (escenario «clip» de
fuentes/batman-godot/pruebas/runner.gd) y de imágenes del juego. Cada vídeo:
clip recortado y aclarado sobre un fondo desenfocado, textos con gancho arriba,
aviso de proyecto fan abajo y una tarjeta final con el enlace.

Uso:  python scripts/montar_videos_redes.py CARPETA_CLIPS CARPETA_SALIDA
Necesita ffmpeg en el PATH.
"""
import os
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CLIPS = sys.argv[1]
OUT = sys.argv[2]
WORK = os.path.join(OUT, "_trabajo")
os.makedirs(WORK, exist_ok=True)
for f in ("Inter-Bold.otf", "Inter-Regular.otf", "Cinzel.ttf"):
    shutil.copy(os.path.join(ROOT, "fuentes", "batman-godot", "fonts", f), os.path.join(WORK, f))
shutil.copy(os.path.join(ROOT, "Imagenes", "Compartir", "og_batman_begins.jpg"), os.path.join(WORK, "tarjeta.jpg"))

URL = "dcuniverse.esteveabietardenis.workers.dev"
END = 3.2  # segundos de la tarjeta final

# segmentos: ("clip", archivo, inicio, duración, recorte x) o ("img", ruta, duración)
VIDEOS = {
    "1_planeo_sigilo": {
        "seg": [("clip", "tejados.avi", 1.0, 11.2, 360)],
        "txt": [(0, 3.2, "He hecho un juego de Batman\nque se juega en el navegador"),
                (3.2, 6.6, "Batgarra a los tejados…"),
                (6.6, 9.6, "…planea sobre Ace Chemicals…"),
                (9.6, 11.2, "…y que no te vean")],
    },
    "2_vision_detective": {
        "seg": [("clip", "detective.avi", 1.4, 11.0, 360)],
        "txt": [(0, 2.8, "¿Ves algo?"),
                (2.8, 6.2, "Visión Detective"),
                (6.2, 11.0, "Analiza las pistas\npara atrapar a Enygma")],
    },
    "3_enygma": {
        "seg": [("clip", "enygma.avi", 0.8, 10.3, 360)],
        "txt": [(0, 3.8, "Enygma ha hackeado Gotham"),
                (3.8, 7.2, "…y sabe quién es Batman"),
                (7.2, 10.3, "¿Lo detendrás\nen Ace Chemicals?")],
    },
    "4_mansion_batcueva": {
        "seg": [("clip", "batcueva.avi", 1.0, 9.0, 360),
                ("img", os.path.join(ROOT, "Imagenes", "Capturas", "batman_batcueva.jpg"), 3.4)],
        "txt": [(0, 3.4, "Cuando terminas la historia…"),
                (3.4, 9.0, "…se abre el Modo Libre:\nla Mansión Wayne…"),
                (9.0, 12.4, "…y la Batcueva")],
    },
    "5_movil_pc_modesto": {
        "seg": [("clip", "movil.avi", 1.0, 11.0, 0),
                ("img", os.path.join(CLIPS, "tutorial_01.png"), 3.0)],
        "txt": [(0, 3.0, "¿Batman en el móvil?"),
                (3.0, 6.8, "Sin descargar nada,\ndirecto en el navegador"),
                (6.8, 11.0, "Mando táctil\ny modo para PC modestos"),
                (11.0, 14.0, "La primera vez\nte enseña cada botón")],
    },
    "13_combate": {
        "seg": [("clip", "combate.avi", 1.4, 12.6, 360)],
        "txt": [(0, 3.0, "Siete matones contra Batman"),
                (3.0, 6.6, "Contraataca en el momento justo"),
                (6.6, 12.6, "Encadena golpes,\naturde y remata")],
    },
    "14_duelo_ducard": {
        "seg": [("clip", "duelo.avi", 1.4, 9.4, 360)],
        "txt": [(0, 3.0, "Flashback: el Himalaya"),
                (3.0, 6.4, "Duelo contra Henri Ducard"),
                (6.4, 9.4, "Bloquea sus tres estocadas")],
    },
    "15_jefe_pinguino": {
        "seg": [("clip", "pinguino.avi", 1.4, 12.6, 360)],
        "txt": [(0, 3.0, "Jefe final: El Pingüino"),
                (3.0, 7.0, "Arráncale el paraguas\ncon la Batgarra"),
                (7.0, 12.6, "Muelle 14, de noche\ny bajo la lluvia")],
    },
    "16_batmovil": {
        "seg": [("clip", "batmovil.avi", 1.2, 12.0, 120)],
        "txt": [(0, 3.0, "Y sí… hay Batmóvil"),
                (3.0, 7.4, "Prueba en los túneles\ndel viejo metro"),
                (7.4, 12.0, "Propulsor, rampas\ny blindaje reactivo")],
    },
    "17_derribo_sigilo": {
        "seg": [("clip", "derribo.avi", 1.2, 11.2, 360)],
        "txt": [(0, 3.4, "Acecha desde las gárgolas"),
                (3.4, 6.8, "Visión Detective: localiza\nal francotirador…"),
                (6.8, 11.2, "…derribo silencioso")],
    },
}


def esc(path: str) -> str:
    return path.replace("\\", "/")


def build(name: str, spec: dict) -> None:
    inputs, chains, parts = [], [], []
    t = 0.0
    for i, seg in enumerate(spec["seg"]):
        if seg[0] == "clip":
            _, f, ss, dur, cx = seg
            inputs += ["-ss", str(ss), "-t", str(dur), "-i", os.path.join(CLIPS, f)]
            k = sum(1 for x in inputs if x == "-i") - 1
            full = cx == 0  # el clip del móvil se ve entero (mando táctil incluido)
            crop = "" if full else f"crop=1200:1080:{cx}:0,"
            chains.append(
                f"[{k}:v]split[a{i}][b{i}];"
                f"[a{i}]scale=-2:1920,crop=1080:1920,boxblur=24:2,eq=brightness=-0.22[bg{i}];"
                f"[b{i}]{crop}scale=1080:-2,eq=gamma=1.35:brightness=0.03:saturation=1.15[fg{i}];"
                f"[bg{i}][fg{i}]overlay=(W-w)/2:(H-h)/2,fps=30,setsar=1,format=yuv420p[v{i}];"
                f"[{k}:a]aformat=sample_rates=48000:channel_layouts=stereo,apad,atrim=0:{dur}[s{i}]")
        else:
            _, img, dur = seg
            inputs += ["-loop", "1", "-t", str(dur), "-i", img]
            k = sum(1 for x in inputs if x == "-i") - 1
            n = int(dur * 30)
            chains.append(
                f"[{k}:v]split[a{i}][b{i}];"
                f"[a{i}]scale=-2:1920,crop=1080:1920,boxblur=24:2,eq=brightness=-0.22[bg{i}];"
                f"[b{i}]scale=2160:-2,zoompan=z='1+0.10*on/{n}':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=1:s=1080x{{H}}:fps=30,eq=gamma=1.2[fg{i}];"
                f"[bg{i}][fg{i}]overlay=(W-w)/2:(H-h)/2,fps=30,setsar=1,format=yuv420p,trim=0:{dur}[v{i}];"
                f"anullsrc=r=48000:cl=stereo,atrim=0:{dur}[s{i}]")
        t += seg[2] if seg[0] == "img" else seg[3]
    # alto del zoompan según la proporción de cada imagen
    from PIL import Image
    for i, seg in enumerate(spec["seg"]):
        if seg[0] == "img":
            w, h = Image.open(seg[1]).size
            chains[i] = chains[i].replace("{H}", str(int(round(1080 * h / w / 2)) * 2))
    # tarjeta final
    inputs += ["-loop", "1", "-t", str(END), "-i", os.path.join(WORK, "tarjeta.jpg")]
    k = sum(1 for x in inputs if x == "-i") - 1
    e = len(spec["seg"])
    chains.append(
        f"color=c=0x07080b:s=1080x1920:r=30:d={END}[ebg];"
        f"[{k}:v]scale=1080:-2[eimg];"
        f"[ebg][eimg]overlay=0:640,setsar=1,format=yuv420p,trim=0:{END}[v{e}];"
        f"anullsrc=r=48000:cl=stereo,atrim=0:{END}[s{e}]")
    n = e + 1
    concat = "".join(f"[v{i}][s{i}]" for i in range(n)) + f"concat=n={n}:v=1:a=1[cv][ca]"
    total = t + END

    def txtfile(tag: str, text: str) -> str:
        p = os.path.join(WORK, f"{name}_{tag}.txt")
        with open(p, "w", encoding="utf-8") as fh:
            fh.write(text)
        return os.path.basename(p)

    draws = []
    for j, (a, b, text) in enumerate(spec["txt"]):
        tf = txtfile(f"t{j}", text)
        draws.append(
            f"drawtext=fontfile=Inter-Bold.otf:textfile={tf}:fontsize=62:fontcolor=white:text_align=C"
            f":line_spacing=6:x=(w-text_w)/2:y=250:box=1:boxcolor=0x020305@0.72:boxborderw=26"
            f":enable='between(t,{a},{b})'")
    main = t
    draws.append(
        f"drawtext=fontfile=Cinzel.ttf:textfile={txtfile('cta', 'BATMAN: BEGINS')}:fontsize=58:fontcolor=0xC9A24B"
        f":x=(w-text_w)/2:y=1470:enable='lt(t,{main})'")
    draws.append(
        f"drawtext=fontfile=Inter-Regular.otf:textfile={txtfile('cta2', 'Gratis · se juega en el navegador')}:fontsize=40"
        f":fontcolor=0xEEEAE0:x=(w-text_w)/2:y=1550:enable='lt(t,{main})'")
    # tarjeta final
    draws.append(
        f"drawtext=fontfile=Inter-Bold.otf:textfile={txtfile('e1', 'Juega gratis en el navegador')}:fontsize=60"
        f":fontcolor=white:x=(w-text_w)/2:y=470:enable='gte(t,{main})'")
    draws.append(
        f"drawtext=fontfile=Inter-Bold.otf:textfile={txtfile('e2', 'Sin descargas · PC y móvil')}:fontsize=44"
        f":fontcolor=0xE0BD6A:x=(w-text_w)/2:y=560:enable='gte(t,{main})'")
    draws.append(
        f"drawtext=fontfile=Inter-Bold.otf:textfile={txtfile('e3', URL)}:fontsize=40"
        f":fontcolor=0x8FB3C4:x=(w-text_w)/2:y=1300:box=1:boxcolor=0x131821@0.95:boxborderw=22:enable='gte(t,{main})'")
    # aviso de proyecto fan, siempre visible
    draws.append(
        f"drawtext=fontfile=Inter-Regular.otf:textfile={txtfile('legal', 'Juego fan sin ánimo de lucro · Batman © DC Comics / Warner Bros. Discovery')}"
        f":fontsize=26:fontcolor=0xA0A9B4:x=(w-text_w)/2:y=1660")
    graph = ";".join(chains) + ";" + concat + ";[cv]" + ",".join(draws) + "[ov]"
    out = os.path.join(OUT, name + ".mp4")
    cmd = ["ffmpeg", "-v", "error", "-y", *inputs, "-filter_complex", graph, "-map", "[ov]", "-map", "[ca]",
           "-c:v", "libx264", "-preset", "medium", "-crf", "20", "-pix_fmt", "yuv420p", "-r", "30",
           "-c:a", "aac", "-b:a", "128k", "-movflags", "+faststart", "-t", f"{total:.2f}", out]
    subprocess.run(cmd, check=True, cwd=WORK)
    print("ok", out, f"{total:.1f}s")


only = sys.argv[3:] or list(VIDEOS)
for name in only:
    build(name, VIDEOS[name])
