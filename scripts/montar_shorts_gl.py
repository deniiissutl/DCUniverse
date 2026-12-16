"""Shorts verticales de Green Lantern (1080x1920, 30 fps) con ritmo de showcase.

Formato: gancho grande en el primer fotograma, cortes de 1-2 s, cámara lenta en los golpes
fuertes, rótulos cortos con contorno y final en acción (el vídeo enlaza al repetirse; el
enlace va en la descripción, no en pantalla). Juego en 4:5 en el centro sobre su propio
fondo desenfocado, a pantalla completa ("full") o partido en dos (comparativa "split").

Clips (Movie Maker de Godot a 30 fps), desde fuentes/greenlantern-godot. project.godot fuerza la
ventana a 1600x900; para grabar a 2560x1440 se crea un override.cfg temporal (y se borra después):
  [display]
  window/size/window_width_override=2560
  window/size/window_height_override=1440
  Godot_console.exe --path . --write-movie CLIPS/constructos_hd.avi --fixed-fps 30 \
    res://pruebas/Runner.tscn -- guion=constructos dif=0
  (y fases_hd.avi con guion=fases dif=0: vuelo por aros y Coloso)
El «antes» de la comparativa es el mismo guion con los constructos vectoriales:
  ... --write-movie CLIPS/constructos_vec_hd.avi ... -- guion=constructos dif=0 sin_arte=1
Los disparos enemigos son aleatorios: golpe a golpe solo coinciden martillo, lanza, plataforma y
propulsor; escudo y cañón salen de constructos.avi (1600x900, otra toma).

Uso:  python scripts/montar_shorts_gl.py [nombre ...]
Salida: difusion/videos/shorts_gl/<nombre>_1080x1920.mp4 (no se sube a GitHub). Necesita ffmpeg y Pillow.
"""
import functools
import os
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GL = os.path.join(ROOT, "fuentes", "greenlantern-godot")
OUT = os.path.join(ROOT, "difusion", "videos", "shorts_gl")
CLIPS = os.path.join(OUT, "clips")
WORK = os.path.join(OUT, "_trabajo")
FONT_B = os.path.join(GL, "fonts", "Inter-Bold.otf")
MUSICA = os.path.join(GL, "assets", "audio", "musica_jefe.ogg")
W, H, FPS = 1080, 1920, 30
GREEN = (70, 255, 140)
GRADE = "eq=contrast=1.1:saturation=1.2:gamma=0.97"
ENC_SPLIT = {"vx": 0.4, "vy": 0.62, "zoom": 1.45}  # mitades de la comparativa: Hal y su construcción

# Segmentos: (fuente, inicio, duración, opciones)
#   fuente: clip de CLIPS (sin .avi)
#   opciones: lay ("45" juego 4:5 | "full" | "split" con "abajo": (fuente, inicio)),
#   vx / vy (centro del encuadre 0..1), zoom (aumento), lento (1.5 = a 2/3 de velocidad),
#   top / mid / bot (rótulos), flash (destello de entrada)
SHORTS = {
    "s1_anillo": [
        ("constructos_hd", 4.45, 1.6, {"lay": "full", "vx": 0.42, "zoom": 1.25, "lento": 1.4,
                                    "top": "ESTE ANILLO CREA\nCUALQUIER ARMA"}),
        ("constructos_hd", 3.05, 1.45, {"vx": 0.45, "zoom": 1.2, "bot": "PUÑO"}),
        ("constructos_hd", 6.2, 0.7, {"vx": 0.42, "zoom": 1.2, "bot": "ESPADA", "flash": True}),
        ("constructos_hd", 6.95, 0.6, {"vx": 0.5, "zoom": 1.05, "lento": 1.5, "bot": "LANZA"}),
        ("constructos", 9.3, 1.0, {"vx": 0.42, "zoom": 1.1, "bot": "ESCUDO", "flash": True}),
        ("constructos", 11.0, 1.0, {"vx": 0.45, "zoom": 1.05, "lento": 1.3, "bot": "CAÑÓN"}),
        ("constructos_hd", 13.2, 0.65, {"vx": 0.42, "zoom": 1.2, "bot": "PLATAFORMA", "flash": True}),
        ("constructos_hd", 13.85, 0.6, {"vx": 0.55, "zoom": 1.0, "lento": 1.4, "bot": "GANCHO"}),
        ("constructos_hd", 15.55, 0.4, {"vx": 0.42, "zoom": 1.1, "lento": 2.0, "bot": "PROPULSOR", "flash": True}),
        ("fases_hd", 6.0, 1.6, {"vx": 0.4, "zoom": 1.1, "bot": "Y A VOLAR"}),
        ("fases_hd", 21.4, 2.6, {"vx": 0.6, "top": "¿CUÁL USARÍAS TÚ?"}),
    ],
    "s2_antes_ahora": [
        # arriba la versión anterior (formas vectoriales, sin_arte=1), abajo la actual; mismo guion
        ("constructos_vec_hd", 4.35, 1.5, {"lay": "split", "abajo": ("constructos_hd", 4.35), "lento": 1.3,
                                           "mid": "¿SE NOTA?"}),
        ("constructos_vec_hd", 6.95, 0.6, {"lay": "split", "abajo": ("constructos_hd", 6.95), "lento": 1.5}),
        ("constructos_vec_hd", 9.35, 0.9, {"lay": "split", "abajo": ("constructos", 9.35)}),
        ("constructos_vec_hd", 15.55, 0.4, {"lay": "split", "abajo": ("constructos_hd", 15.55), "lento": 2.0}),
        ("constructos_hd", 4.45, 1.6, {"vx": 0.42, "zoom": 1.25, "lento": 1.4, "flash": True,
                                       "top": "CONSTRUCTOS\nILUSTRADOS"}),
        ("fases_hd", 21.4, 2.6, {"vx": 0.6, "top": "Y SIGUE MEJORANDO"}),
    ],
}


# ---------------------------------------------------------------- rótulos
def rotulo(texto: str, y: int, tam: int, nombre: str) -> str:
    """Texto grande centrado, blanco con contorno negro grueso y halo verde."""
    capa = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(capa)
    alto = int(tam * 1.12)
    for i, ln in enumerate(texto.split("\n")):
        f = ImageFont.truetype(FONT_B, tam)
        while d.textlength(ln, font=f) > W - 80:
            f = ImageFont.truetype(FONT_B, int(f.size * 0.92))
        ancho = d.textlength(ln, font=f)
        d.text(((W - ancho) / 2, y + i * alto), ln, font=f, fill=(255, 255, 255, 255),
               stroke_width=max(6, tam // 9), stroke_fill=(0, 0, 0, 255))
    halo = Image.new("RGBA", (W, H), GREEN + (0,))
    halo.putalpha(capa.split()[3].filter(ImageFilter.GaussianBlur(16)))
    p = os.path.join(WORK, nombre + ".png")
    Image.alpha_composite(halo, capa).save(p)
    return p


# ---------------------------------------------------------------- vídeo
def run(cmd):
    subprocess.run(cmd, check=True, cwd=WORK)


def fuente(nombre: str) -> str:
    return os.path.join(CLIPS, nombre + ".avi")


@functools.cache
def tam_fuente(nombre: str) -> tuple:
    r = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=width,height",
                        "-of", "csv=p=0", fuente(nombre)], capture_output=True, text=True, check=True).stdout
    w, h = r.strip().split(",")[:2]
    return int(w), int(h)


def encuadre(entrada: str, nombre: str, o: dict, ancho: int, alto: int, sal: str) -> str:
    """Recorta una ventana con la proporción ancho:alto centrada en (vx, vy) y la escala."""
    sw, sh = tam_fuente(nombre)
    ch = int(sh / o.get("zoom", 1.0)) // 2 * 2
    cw = int(ch * ancho / alto) // 2 * 2
    if cw > sw:
        cw = sw
        ch = int(cw * alto / ancho) // 2 * 2
    x0 = int(max(0, min(sw - cw, o.get("vx", 0.5) * sw - cw / 2)))
    y0 = int(max(0, min(sh - ch, o.get("vy", 0.55) * sh - ch / 2)))
    return f"[{entrada}]crop={cw}:{ch}:{x0}:{y0},scale={ancho}:{alto}:flags=lanczos,{GRADE}[{sal}]"


def segmento(i: int, src: str, ss: float, dur: float, o: dict) -> str:
    out = os.path.join(WORK, f"seg{i:02d}.mp4")
    lento = o.get("lento", 1.0)
    total = dur * lento
    pts = f"setpts={lento}*PTS"
    lay = o.get("lay", "45")
    ins = ["-ss", str(ss), "-t", str(dur), "-i", fuente(src)]
    etiquetas = []
    if lay == "split":
        abajo, ss2 = o["abajo"]
        ins += ["-ss", str(ss2), "-t", str(dur), "-i", fuente(abajo)]
        mitad = H // 2
        chain = (f"[0:v]{pts}[a0];[1:v]{pts}[b0];"
                 + encuadre("a0", src, o.get("enc", ENC_SPLIT), W, mitad, "a") + ";"
                 + encuadre("b0", abajo, o.get("enc", ENC_SPLIT), W, mitad, "b") + ";"
                 "[a][b]vstack[v0]")
        etiquetas = [("ANTES", 40), ("AHORA", mitad + 40)]
        n_in, audio_de = 2, 1
    elif lay == "full":
        chain = f"[0:v]{pts}[s];" + encuadre("s", src, o, W, H, "v0")
        n_in, audio_de = 1, 0
    else:
        chain = (f"[0:v]{pts},split[s][f];"
                 f"[f]scale=-2:{H},crop={W}:{H},boxblur=30:3,eq=brightness=-0.35[bg];"
                 + encuadre("s", src, o, W, 1350, "fg") + ";"
                 "[bg][fg]overlay=0:285[v0]")
        n_in, audio_de = 1, 0
    capas = [rotulo(t, y, 64, f"et{i}_{k}") for k, (t, y) in enumerate(etiquetas)]
    if o.get("top"):
        capas.append(rotulo(o["top"], 150 if lay == "full" else 70, 96, f"top{i}"))
    if o.get("mid"):
        capas.append(rotulo(o["mid"], H // 2 - 150, 84, f"mid{i}"))
    if o.get("bot"):
        capas.append(rotulo(o["bot"], 1690, 120, f"bot{i}"))
    last = "v0"
    for k, png in enumerate(capas):
        ins += ["-loop", "1", "-t", str(total), "-i", png]
        chain += f";[{last}][{n_in + k}:v]overlay=0:0[c{k}]"
        last = f"c{k}"
    if o.get("flash"):
        chain += f";[{last}]fade=t=in:st=0:d=0.12:color=white[fl]"
        last = "fl"
    # sonido del juego a la velocidad del plano (en la comparativa, el de la versión actual)
    tempo = f"atempo={1 / lento:.4f}," if lento != 1.0 else ""
    chain += f";[{audio_de}:a]{tempo}aresample=48000,apad,atrim=0:{total}[a]"
    run(["ffmpeg", "-v", "error", "-y", *ins, "-filter_complex", chain, "-map", f"[{last}]", "-map", "[a]",
         "-t", f"{total:.3f}", "-r", str(FPS), "-c:v", "libx264", "-preset", "medium", "-crf", "18",
         "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "192k", "-ar", "48000", "-ac", "2", out])
    return out


def montar(nombre: str) -> None:
    partes = [segmento(i, *s) for i, s in enumerate(SHORTS[nombre])]
    lista = os.path.join(WORK, f"lista_{nombre}.txt")
    with open(lista, "w", encoding="utf-8") as fh:
        fh.writelines(f"file '{os.path.basename(p)}'\n" for p in partes)
    junto = os.path.join(WORK, f"junto_{nombre}.mp4")
    run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", lista, "-c", "copy", junto])
    dur = float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", junto],
                               capture_output=True, text=True, check=True).stdout)
    # música de combate del juego por debajo del sonido de las construcciones
    fc = (f"[1:a]aloop=loop=3:size=2e9,atrim=0:{dur},afade=t=in:d=0.3,afade=t=out:st={dur - 0.8}:d=0.8,volume=0.55[m];"
          f"[0:a]volume=1.1[g];[g][m]amix=inputs=2:normalize=0,alimiter=limit=0.92[a]")
    out = os.path.join(OUT, f"{nombre}_1080x1920.mp4")
    run(["ffmpeg", "-v", "error", "-y", "-i", junto, "-i", MUSICA, "-filter_complex", fc, "-map", "0:v", "-map", "[a]",
         "-c:v", "copy", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", "-t", f"{dur:.2f}", out])
    print("ok", out, f"{dur:.1f}s")


if __name__ == "__main__":
    os.makedirs(WORK, exist_ok=True)
    for n in (sys.argv[1:] or list(SHORTS)):
        montar(n)
