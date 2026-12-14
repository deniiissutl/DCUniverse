"""Tráiler de lanzamiento de Green Lantern (2012): horizontal 1920x1080 y vertical 1080x1920.

Material: clips grabados con el Movie Maker de Godot a partir de los guiones de
fuentes/greenlantern-godot/pruebas/runner.gd, el emblema propio del juego y su
música original. Sin pósteres, logotipos oficiales ni arte de terceros.

Grabar cada clip (30 fps, 1920x1080) con los argumentos de CLIPS_GUIONES:
  Godot_console.exe --path fuentes/greenlantern-godot --write-movie CLIPS/abin.avi \
    --fixed-fps 30 --resolution 1920x1080 res://pruebas/Runner.tscn -- escena=cap1 guion=abin

Uso:  python scripts/montar_trailer_gl.py CARPETA_CLIPS [h] [v]
Salida: difusion/videos/trailer_gl/ (no se sube a GitHub). Necesita ffmpeg y Pillow.
"""
import os
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GL = os.path.join(ROOT, "fuentes", "greenlantern-godot")
CLIPS = sys.argv[1]
OUT = os.path.join(ROOT, "difusion", "videos", "trailer_gl")
WORK = os.path.join(OUT, "_trabajo")
os.makedirs(WORK, exist_ok=True)
FONT_B = os.path.join(GL, "fonts", "Inter-Bold.otf")
FONT_R = os.path.join(GL, "fonts", "Inter-Regular.otf")
FPS = 30
GREEN = (70, 255, 140)
URL = "dcuniverse.esteveabietardenis.workers.dev"
LEGAL = "Juego fan sin ánimo de lucro · Green Lantern y DC © DC Comics / Warner Bros. Discovery"

CLIPS_GUIONES = {
    "intro": "escena=cap1 guion=intro", "prologo": "escena=cap1 guion=prologo",
    "abin": "escena=cap1 guion=abin", "juramento": "escena=cap1 guion=juramento",
    "jefe1": "escena=cap1 guion=fase fase=jefe dur=14", "llegada": "escena=cap2 guion=fase fase=llegada dur=14",
    "circuito": "escena=cap2 guion=fase fase=circuito dur=14", "combate2": "escena=cap2 guion=fase fase=combate dur=14",
    "duelo": "escena=cap2 guion=fase fase=duelo dur=16", "construcciones": "escena=cap2 guion=fase fase=construcciones dur=12",
}

# Montaje: ("clip", archivo, inicio, duración, opciones) o ("card", clave, duración, opciones).
# Opciones: txt (rótulo arriba del plano; los diálogos del juego van abajo), flash (entra con destello), zoom (empuje de cámara),
# vx (centro horizontal del recorte vertical, 0..1), fadein / fadeout (a negro),
# mark (nombre del instante para sincronizar efectos de sonido).
SEG = [
    # Acto 1 · la Tierra (tema del menú)
    ("clip", "intro", 1.0, 3.0, {"fadein": 0.8, "zoom": 0.04}),
    ("clip", "intro", 19.6, 3.6, {"roi": (1000, 1.3)}),                       # «¿Podemos dejar de hablar y empezar a volar?»
    ("clip", "prologo", 2.4, 2.6, {"flash": True}),                          # balizas
    ("clip", "prologo", 16.0, 2.6, {"zoom": 0.08}),                          # «¿Qué demonios ha sido eso…?»
    ("clip", "prologo", 31.0, 2.6, {"flash": True, "zoom": 0.1}),            # cañón con el motor en llamas
    ("clip", "prologo", 50.0, 3.4, {"fadeout": 0.6}),                        # «¡Mayday!»
    # Acto 2 · Abin Sur y el anillo
    ("clip", "abin", 38.6, 3.4, {"roi": (1100, 1.5), "vx": 0.4, "fadein": 0.4}),        # «Hal Jordan… ¿tienes miedo?»
    ("clip", "abin", 47.6, 5.0, {"roi": (1100, 1.5), "vx": 0.4, "zoom": 0.07}),         # «El anillo no elige a quien no siente miedo…»
    ("clip", "abin", 69.4, 4.0, {"roi": (1000, 1.6), "mark": "anillo", "fadeout": 0.4}),
    ("clip", "juramento", 11.6, 5.0, {"roi": (900, 1.6), "mark": "juramento"}),   # transformación + juramento
    ("clip", "juramento", 22.6, 3.0, {"roi": (930, 1.5), "fadeout": 0.3}),   # «¡La luz de Green Lantern!»
    # Acto 3 · Oa (tema del jefe)
    ("clip", "llegada", 1.0, 3.4, {"flash": True, "mark": "accion", "zoom": 0.06}),
    ("card", "c_sector", 2.0, {}),
    ("clip", "circuito", 6.0, 3.0, {"roi": (700, 1.5, 420), "flash": True, "vx": 0.4}),
    ("clip", "combate2", 1.5, 3.0, {"roi": (650, 1.8, 520), "flash": True, "vx": 0.45}),
    ("clip", "jefe1", 3.0, 2.0, {"roi": (1150, 1.5), "flash": True, "vx": 0.55}),
    ("card", "c_mentor", 2.0, {}),
    ("clip", "duelo", 3.4, 1.6, {"roi": (720, 1.7), "flash": True, "mark": "duelo"}),
    ("clip", "duelo", 7.4, 1.4, {"roi": (720, 1.7), "flash": True}),
    ("clip", "duelo", 9.4, 1.8, {"roi": (720, 1.7), "flash": True}),
    ("clip", "duelo", 16.0, 1.6, {"roi": (720, 1.7), "flash": True, "fadeout": 0.3}),
    # Cierre
    ("card", "titulo", 4.4, {"in": 0.15, "mark": "titulo"}),
    ("clip", "juramento", 27.0, 2.6, {"roi": (930, 1.5)}),                   # «…Vale. Esto sí que no lo vi venir.»
    ("card", "final", 5.0, {}),
]


# ---------------------------------------------------------------- rótulos
def font(path, size):
    return ImageFont.truetype(path, size)


def tracked(draw, xy, text, fnt, fill, track):
    """Texto centrado en x con espaciado entre letras."""
    widths = [draw.textlength(ch, font=fnt) for ch in text]
    x = xy[0] - (sum(widths) + track * (len(text) - 1)) / 2
    for ch, w in zip(text, widths):
        draw.text((x, xy[1]), ch, font=fnt, fill=fill)
        x += w + track


def glow_text(size, lines, glow=GREEN, blur=18, passes=2):
    """lines: [(texto, fuente, tamaño, color, y, espaciado)] -> RGBA con halo verde."""
    layer = Image.new("RGBA", size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for text, fp, sz, col, y, tr in lines:
        tracked(d, (size[0] / 2, y), text, font(fp, sz), col, tr)
    halo = Image.new("RGBA", size, glow + (0,))
    halo.putalpha(layer.split()[3])
    halo = halo.filter(ImageFilter.GaussianBlur(blur))
    out = Image.new("RGBA", size, (0, 0, 0, 0))
    for _ in range(passes):
        out = Image.alpha_composite(out, halo)
    return Image.alpha_composite(out, layer)


def dims(fmt):
    return (1920, 1080) if fmt == "h" else (1080, 1920)


CARDS = {
    "c_2007": [("NEVADA · 2007", 64, "w", -40, 18)],
    "c_anillo": [("UN ANILLO", 96, "w", -120, 24), ("ELIGE A UN PILOTO", 96, "w", 10, 24)],
    "c_miedo": [("SIN MIEDO", 150, "w", -90, 34)],
    "c_sector": [("3.600 SECTORES", 84, "w", -110, 20), ("UN SOLO CUERPO", 84, "g", 10, 20)],
    "c_mentor": [("SU MENTOR", 84, "w", -110, 20), ("SERÁ SU PRUEBA", 84, "y", 10, 20)],
}
COLORS = {"w": (240, 255, 245, 255), "g": (160, 255, 195, 255), "y": (255, 228, 120, 255)}


def card_png(key, fmt):
    W, H = dims(fmt)
    s = 1.0 if fmt == "h" else 0.82
    lines = [(t, FONT_B, int(sz * s), COLORS[c], H // 2 + dy, tr) for t, sz, c, dy, tr in CARDS[key]]
    p = os.path.join(WORK, f"{key}_{fmt}.png")
    glow_text((W, H), lines).save(p)
    return p


def title_png(fmt):
    """Cartel: emblema propio del juego con halo y título."""
    W, H = dims(fmt)
    emb = Image.open(os.path.join(GL, "assets", "art", "simbolo.png")).convert("RGBA")
    es = 300 if fmt == "h" else 360
    emb = emb.resize((es, es), Image.LANCZOS)
    tint = Image.new("RGBA", emb.size, (150, 255, 190, 255))
    tint.putalpha(emb.split()[3])
    ex, ey = (W - es) // 2, (150 if fmt == "h" else 480)
    halo = Image.new("RGBA", (W, H), GREEN + (0,))
    m = Image.new("L", (W, H), 0)
    m.paste(emb.split()[3], (ex, ey))
    halo.putalpha(m)
    halo = halo.filter(ImageFilter.GaussianBlur(38))
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for _ in range(4):
        img = Image.alpha_composite(img, halo)
    img.alpha_composite(tint, (ex, ey))
    s = 1.0 if fmt == "h" else 0.56
    ty = ey + es + (55 if fmt == "h" else 90)
    img = Image.alpha_composite(img, glow_text((W, H), [
        ("GREEN LANTERN", FONT_B, int(150 * s), (235, 255, 240, 255), ty, int(26 * s)),
        ("DC UNIVERSE · FASE 1 · JUEGO FAN", FONT_R, int(34 * s), (170, 255, 200, 255), ty + int(190 * s), 10),
    ], blur=22, passes=3))
    p = os.path.join(WORK, f"titulo_{fmt}.png")
    img.save(p)
    return p


def end_png(fmt):
    W, H = dims(fmt)
    s = 1.0 if fmt == "h" else 0.8
    cy = H // 2
    img = glow_text((W, H), [
        ("FINALES DE DICIEMBRE", FONT_B, int(92 * (s if fmt == "h" else 0.66)), (235, 255, 240, 255), cy - 190, 16),
        ("GRATIS · EN EL NAVEGADOR · PC Y MÓVIL", FONT_R, int(40 * s), (170, 255, 200, 255), cy - 50, 6),
        ("Mientras tanto, juega a Batman: Begins", FONT_R, int(38 * s), (205, 225, 212, 255), cy + 60, 0),
        (URL, FONT_B, int(42 * s), (150, 255, 190, 255), cy + 120, 0),
    ], blur=14, passes=1)
    tracked(ImageDraw.Draw(img), (W / 2, H - (90 if fmt == "h" else 260)), LEGAL, font(FONT_R, int(24 * s)),
            (150, 160, 155, 255), 0)
    p = os.path.join(WORK, f"final_{fmt}.png")
    img.save(p)
    return p


def caption_png(text, fmt, idx):
    """Rótulo pequeño sobre un plano (en la franja negra inferior o sobre el vídeo en vertical)."""
    W, H = dims(fmt)
    y = 64 if fmt == "h" else 1700
    p = os.path.join(WORK, f"cap{idx}_{fmt}.png")
    glow_text((W, H), [(text, FONT_B, 46, (235, 255, 240, 255), y, 10)], blur=10, passes=1).save(p)
    return p


# ---------------------------------------------------------------- vídeo
def run(cmd):
    subprocess.run(cmd, check=True, cwd=WORK)


def seg_clip(i, src, ss, dur, o, fmt):
    out = os.path.join(WORK, f"s{i:02d}_{fmt}.mp4")
    z = o.get("zoom", 0.05)
    grade = "eq=contrast=1.12:saturation=1.18:gamma=0.97,colorbalance=gs=0.04:gm=0.03:bs=-0.02"
    push = f"scale=w='trunc(1920*(1+{z}*t/{dur})/2)*2':h=-2:eval=frame,crop=1920:1080"
    if o.get("roi"):
        # reencuadre: (centro x, aumento) anclado abajo para no cortar el cuadro de diálogo
        # (centro x, aumento[, centro y]); sin centro y se ancla abajo
        rx, rz = o["roi"][:2]
        cw, ch = int(1920 / rz) // 2 * 2, int(1080 / rz) // 2 * 2
        x0 = int(max(0, min(1920 - cw, rx - cw / 2)))
        y0 = 1080 - ch if len(o["roi"]) < 3 else int(max(0, min(1080 - ch, o["roi"][2] - ch / 2)))
        push = f"crop={cw}:{ch}:{x0}:{y0},scale=1920:1080:flags=lanczos," + push
    if fmt == "h":
        chain = f"[0:v]{push},{grade},vignette=angle=0.55[v0]"
    else:
        cx = int(max(0, min(1920 - 864, o.get("vx", 0.5) * 1920 - 432)))
        chain = (f"[0:v]{push},{grade},split[a][b];"
                 f"[a]scale=-2:1920,crop=1080:1920,boxblur=28:3,eq=brightness=-0.32[bg];"
                 f"[b]crop=864:1080:{cx}:0,scale=1080:1350:flags=lanczos[fg];"
                 f"[bg][fg]overlay=0:285[v0]")
    inputs = ["-ss", str(ss), "-t", str(dur), "-i", os.path.join(CLIPS, src + ".avi")]
    fx = []
    if o.get("flash"):
        fx.append("fade=t=in:st=0:d=0.18:color=white")
    if o.get("fadein"):
        fx.append(f"fade=t=in:st=0:d={o['fadein']}")
    if o.get("fadeout"):
        fx.append(f"fade=t=out:st={dur - o['fadeout']}:d={o['fadeout']}")
    last = "v0"
    if fx:
        chain += f";[v0]{','.join(fx)}[v1]"
        last = "v1"
    if o.get("txt"):
        inputs += ["-loop", "1", "-t", str(dur), "-i", caption_png(o["txt"], fmt, i)]
        a = o.get("txt_at", 0.3)
        chain += (f";[1:v]format=rgba,fade=t=in:st={a}:d=0.35:alpha=1,fade=t=out:st={dur - 0.35}:d=0.3:alpha=1[t];"
                  f"[{last}][t]overlay=0:0[v2]")
        last = "v2"
    run(["ffmpeg", "-v", "error", "-y", *inputs, "-filter_complex", chain, "-map", f"[{last}]", "-t", str(dur),
         "-r", str(FPS), "-c:v", "libx264", "-preset", "medium", "-crf", "17", "-pix_fmt", "yuv420p", "-an", out])
    return out


def seg_card(i, png, dur, o, fmt):
    out = os.path.join(WORK, f"s{i:02d}_{fmt}.mp4")
    W, H = dims(fmt)
    a_in = o.get("in", 0.35)
    chain = (f"color=c=black:s={W}x{H}:r={FPS}:d={dur}[bg];"
             f"[0:v]format=rgba,scale=w='trunc({W}*(1.05-0.05*min(t/{dur},1))/2)*2':h=-2:eval=frame,"
             f"fade=t=in:st=0:d={a_in}:alpha=1,fade=t=out:st={dur - 0.4}:d=0.4:alpha=1[c];"
             f"[bg][c]overlay=(W-w)/2:(H-h)/2:shortest=1,format=yuv420p[v]")
    run(["ffmpeg", "-v", "error", "-y", "-loop", "1", "-t", str(dur), "-i", png, "-filter_complex", chain,
         "-map", "[v]", "-t", str(dur), "-r", str(FPS), "-c:v", "libx264", "-preset", "medium", "-crf", "17", "-an", out])
    return out


def build(fmt):
    parts, marks, t = [], {}, 0.0
    for i, s in enumerate(SEG):
        if s[0] == "clip":
            _, src, ss, dur, o = s
            parts.append(seg_clip(i, src, ss, dur, o, fmt))
        else:
            _, key, dur, o = s
            png = title_png(fmt) if key == "titulo" else end_png(fmt) if key == "final" else card_png(key, fmt)
            parts.append(seg_card(i, png, dur, o, fmt))
        if o.get("mark"):
            marks[o["mark"]] = t
        t += dur
    lst = os.path.join(WORK, f"lista_{fmt}.txt")
    with open(lst, "w", encoding="utf-8") as fh:
        fh.writelines(f"file '{os.path.basename(p)}'\n" for p in parts)
    silent = os.path.join(WORK, f"mudo_{fmt}.mp4")
    run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", lst, "-c", "copy", silent])
    total = t
    # Banda sonora: tema del menú (calma) -> tema del jefe (acción) + efectos del juego en los cortes clave
    A = os.path.join(GL, "assets", "audio")
    act2 = marks["accion"]
    sfx = [("ring.wav", marks["anillo"] + 0.2, 1.0), ("whoosh.wav", marks["juramento"], 0.9),
           ("construct.wav", marks["juramento"] + 1.0, 0.8), ("blast.wav", act2, 1.0),
           ("stomp.wav", marks["duelo"], 1.0), ("ring.wav", marks["titulo"] + 0.1, 1.0),
           ("blast.wav", marks["titulo"] + 0.1, 0.7)]
    ins = ["-i", silent, "-i", os.path.join(A, "musica_menu.ogg"), "-i", os.path.join(A, "musica_jefe.ogg")]
    for f, _, _ in sfx:
        ins += ["-i", os.path.join(A, f)]
    d2 = int(act2 * 1000)
    fc = [f"[1:a]aloop=loop=1:size=2e9,atrim=0:{act2 + 1.0},afade=t=in:d=1.5,afade=t=out:st={act2 - 0.6}:d=1.6,volume=0.85[m1]",
          f"[2:a]aloop=loop=2:size=2e9,atrim=0:{total - act2 + 0.5},adelay={d2}|{d2},"
          f"afade=t=out:st={total - 2.5}:d=2.5,volume=0.95[m2]"]
    mix = ["[m1]", "[m2]"]
    for k, (_, at, vol) in enumerate(sfx):
        ms = int(at * 1000)
        fc.append(f"[{k + 3}:a]adelay={ms}|{ms},volume={vol}[s{k}]")
        mix.append(f"[s{k}]")
    fc.append(f"{''.join(mix)}amix=inputs={len(mix)}:normalize=0,alimiter=limit=0.92,atrim=0:{total}[a]")
    out = os.path.join(OUT, f"trailer_green_lantern_{'1920x1080' if fmt == 'h' else '1080x1920'}.mp4")
    run(["ffmpeg", "-v", "error", "-y", *ins, "-filter_complex", ";".join(fc), "-map", "0:v", "-map", "[a]",
         "-c:v", "copy", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", "-t", f"{total:.2f}", out])
    print("ok", out, f"{total:.1f}s")


if __name__ == "__main__":
    for f in (sys.argv[2:] or ["h", "v"]):
        build(f)
