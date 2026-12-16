"""Short de votación del diseño de Hal Jordan (1080x1920, 30 fps, 28 s): opción A o B.

Estructura: gancho con las dos opciones y el juego (0-4 s) · opción A (4-11) · opción B (11-18) ·
comparativa con los dos retratos en el cuadro de diálogo del juego (18-24) · «¡Vota en los
comentarios!» (24-28). Subtítulos palabra a palabra con las palabras clave en verde y amarillo.

Material (difusion/videos/voto_hal/, no se sube a GitHub):
  opcion_a_original.webp, opcion_b_original.png   retratos candidatos (B es el del juego)
  opcion_a_512.png                                A con el encuadre de los retratos del juego
  juramento_a.avi / juramento_b.avi               el juramento del capítulo 1 en el motor, con
                                                  cada retrato en el cuadro de diálogo
Grabación (desde fuentes/greenlantern-godot, con el override.cfg de 2560x1440 que explica
scripts/montar_shorts_gl.py):
  Godot_console.exe --path . --write-movie VOTO/juramento_a.avi --fixed-fps 30 \
    res://pruebas/Runner.tscn -- escena=cap1 guion=juramento retrato=hal:VOTO/opcion_a_512.png
  (juramento_b.avi igual, sin retrato=). El plano de juego del gancho sale de
  difusion/videos/shorts_gl/clips/constructos_hd.avi.

Uso:  python scripts/montar_voto_hal.py [--voz voz.wav]
  --voz mezcla una locución grabada aparte (se baja la música mientras suena).
Salida: difusion/videos/voto_hal/voto_hal_1080x1920.mp4. Necesita ffmpeg y Pillow.
"""
import os
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GL = os.path.join(ROOT, "fuentes", "greenlantern-godot")
DIR = os.path.join(ROOT, "difusion", "videos", "voto_hal")
WORK = os.path.join(DIR, "_trabajo")
JUEGO = os.path.join(ROOT, "difusion", "videos", "shorts_gl", "clips", "constructos_hd.avi")
FONT_B = os.path.join(GL, "fonts", "Inter-Bold.otf")
AUDIO = os.path.join(GL, "assets", "audio")
W, H, FPS = 1080, 1920, 30
VERDE = (0, 255, 102)
AMARILLO = (255, 215, 0)
BLANCO = (255, 255, 255)
# cuadro de diálogo del juego dentro de la grabación de 2560x1440
DIALOGO = "crop=1200:330:360:1080,scale=1080:-2:flags=lanczos"
# inicio de cada plano del juramento (A, B, comparativa): de 13 a 21 s Hal pronuncia el juramento
# sin huecos en el cuadro de diálogo
JURAMENTO = (13.0, 13.0, 15.0)

# (inicio, fin, texto): las palabras en MAYÚSCULAS se resaltan (verde y amarillo alternos)
SUBS = [
    (0.3, 3.9, "Estamos eligiendo el diseño FINAL de Hal Jordan"),
    (4.2, 7.4, "OPCIÓN A: ojos de ENERGÍA PURA"),
    (7.5, 10.8, "Look de CÓMIC, intimidante y desatado"),
    (11.2, 14.4, "OPCIÓN B: mirada HUMANA con destello verde"),
    (14.5, 17.8, "Más EXPRESIVO, estilo PELÍCULA"),
    (18.2, 23.8, "¿Con cuál te quedas para la CAMPAÑA FINAL?"),
    (24.2, 27.9, "¡Comenta A o B y lo DECIDIMOS!"),
]
SFX = [("ring.wav", 0.05, 0.9), ("construct.wav", 4.0, 1.0), ("blast.wav", 4.0, 0.6), ("whoosh.wav", 10.9, 0.9),
       ("ring.wav", 11.05, 0.8), ("stomp.wav", 18.0, 0.9), ("whoosh.wav", 23.9, 0.9), ("ring.wav", 24.1, 1.0)]


# ---------------------------------------------------------------- imágenes
def fuente(tam: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(FONT_B, tam)


def texto(d: ImageDraw.ImageDraw, xy: tuple, t: str, tam: int, color: tuple, centro: bool = True) -> None:
    f = fuente(tam)
    x = xy[0] - d.textlength(t, font=f) / 2 if centro else xy[0]
    d.text((x, xy[1]), t, font=f, fill=color + (255,), stroke_width=max(5, tam // 10), stroke_fill=(0, 0, 0, 255))


def con_halo(capa: Image.Image, color=VERDE, radio=14) -> Image.Image:
    halo = Image.new("RGBA", capa.size, color + (0,))
    halo.putalpha(capa.split()[3].filter(ImageFilter.GaussianBlur(radio)).point(lambda v: int(v * 0.8)))
    return Image.alpha_composite(halo, capa)


def guardar(img: Image.Image, nombre: str) -> str:
    p = os.path.join(WORK, nombre + ".png")
    img.save(p)
    return p


def fondo() -> Image.Image:
    """Degradado oscuro con un resplandor verde arriba."""
    img = Image.new("RGBA", (W, H), (2, 10, 6, 255))
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse((-200, -500, W + 200, 900), fill=(20, 120, 60, 150))
    return Image.alpha_composite(img, glow.filter(ImageFilter.GaussianBlur(160)))


def retrato(op: str, lado: int) -> Image.Image:
    """Retrato sobre fondo oscuro con marco verde."""
    if op == "a":
        src = Image.open(os.path.join(DIR, "opcion_a_original.webp")).convert("RGBA").crop((60, 10, 1891, 1841))
    else:
        src = Image.open(os.path.join(DIR, "opcion_b_original.png")).convert("RGBA")
    img = src.resize((lado, lado), Image.LANCZOS)
    if src.width < lado:
        img = img.filter(ImageFilter.UnsharpMask(radius=2, percent=60, threshold=2))
    base = Image.new("RGBA", (lado, lado), (8, 28, 16, 255))
    base.alpha_composite(img)
    ImageDraw.Draw(base).rectangle((0, 0, lado - 1, lado - 1), outline=VERDE + (255,), width=6)
    return base


def capa(nombre: str, dibujar) -> str:
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    dibujar(img, ImageDraw.Draw(img))
    return guardar(con_halo(img), nombre)


def subtitulos() -> list:
    """Un PNG por palabra revelada: [(png, desde, hasta)]."""
    out = []
    f = fuente(66)
    medir = ImageDraw.Draw(Image.new("RGBA", (1, 1)))
    for k, (t0, t1, frase) in enumerate(SUBS):
        palabras = frase.split()
        lineas, actual = [], []
        for p in palabras:
            if actual and medir.textlength(" ".join(actual + [p]), font=f) > W - 110:
                lineas.append(actual)
                actual = []
            actual.append(p)
        lineas.append(actual)
        paso = min(0.22, (t1 - t0) * 0.55 / len(palabras))
        colores, n_alt = [], 0
        for p in palabras:
            limpia = p.strip("¿?¡!:,.")
            if limpia.isupper() and len(limpia) > 1:
                colores.append(VERDE if n_alt % 2 == 0 else AMARILLO)
                n_alt += 1
            else:
                colores.append(BLANCO)
        for i in range(1, len(palabras) + 1):
            img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
            d = ImageDraw.Draw(img)
            idx, y = 0, 1500
            for ln in lineas:
                x = (W - d.textlength(" ".join(ln), font=f)) / 2
                for p in ln:
                    if idx < i:
                        d.text((x, y), p, font=f, fill=colores[idx] + (255,), stroke_width=7, stroke_fill=(0, 0, 0, 255))
                    x += d.textlength(p + " ", font=f)
                    idx += 1
                y += 80
            desde = t0 + (i - 1) * paso
            hasta = t0 + i * paso if i < len(palabras) else t1
            out.append((guardar(img, f"sub{k}_{i}"), desde, hasta))
    return out


def icono_comentario(img: Image.Image, cx: int, cy: int) -> None:
    """Bocadillo de comentario y flecha hacia abajo."""
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((cx - 120, cy - 80, cx + 120, cy + 60), radius=36, fill=BLANCO + (255,), outline=(0, 0, 0, 255), width=6)
    d.polygon([(cx - 50, cy + 56), (cx - 10, cy + 56), (cx - 60, cy + 110)], fill=BLANCO + (255,), outline=(0, 0, 0, 255))
    for k in (-60, 0, 60):
        d.ellipse((cx + k - 16, cy - 26, cx + k + 16, cy + 6), fill=(20, 140, 70, 255))
    ay = cy + 120
    d.rectangle((cx - 24, ay, cx + 24, ay + 60), fill=AMARILLO + (255,), outline=(0, 0, 0, 255), width=5)
    d.polygon([(cx - 72, ay + 55), (cx + 72, ay + 55), (cx, ay + 135)], fill=AMARILLO + (255,), outline=(0, 0, 0, 255))


# ---------------------------------------------------------------- vídeo
def run(cmd):
    subprocess.run(cmd, check=True, cwd=WORK)


def tramo(i: int, dur: float, base_png: str, videos: list, capas: list) -> str:
    """videos: [(archivo, inicio, filtro, x, y, lento)]; capas: [(png, enable o None)]."""
    out = os.path.join(WORK, f"tramo{i}.mp4")
    ins = ["-loop", "1", "-t", str(dur), "-i", base_png]
    chain, last = [], "0:v"
    for k, (src, ss, filtro, x, y, lento) in enumerate(videos):
        ins += ["-ss", str(ss), "-t", str(dur / lento), "-i", src]
        chain.append(f"[{k + 1}:v]setpts={lento}*PTS,{filtro},eq=contrast=1.08:saturation=1.15[v{k}]")
        chain.append(f"[{last}][v{k}]overlay={x}:{y}:eof_action=repeat[b{k}]")
        last = f"b{k}"
    n = len(videos) + 1
    for k, (png, cuando) in enumerate(capas):
        ins += ["-loop", "1", "-t", str(dur), "-i", png]
        en = f":enable='{cuando}'" if cuando else ""
        chain.append(f"[{last}][{n + k}:v]overlay=0:0{en}[c{k}]")
        last = f"c{k}"
    run(["ffmpeg", "-v", "error", "-y", *ins, "-filter_complex", ";".join(chain), "-map", f"[{last}]",
         "-t", str(dur), "-r", str(FPS), "-c:v", "libx264", "-preset", "medium", "-crf", "17", "-pix_fmt", "yuv420p", out])
    return out


def zoom_retrato(op: str, lado: int, dur: float, nombre: str) -> str:
    """Empuje lento de cámara sobre el retrato (vídeo sin audio)."""
    png = guardar(retrato(op, lado * 2), f"retrato_{op}_{lado}")
    out = os.path.join(WORK, nombre + ".mp4")
    n = int(dur * FPS)
    run(["ffmpeg", "-v", "error", "-y", "-loop", "1", "-i", png, "-vf",
         f"zoompan=z='1+0.1*on/{n}':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d={n}:s={lado}x{lado}:fps={FPS}",
         "-frames:v", str(n), "-c:v", "libx264", "-crf", "16", "-pix_fmt", "yuv420p", out])
    return out


def montar(voz: str | None) -> None:
    os.makedirs(WORK, exist_ok=True)
    jur_a, jur_b = os.path.join(DIR, "juramento_a.avi"), os.path.join(DIR, "juramento_b.avi")
    bg = fondo()
    subs = subtitulos()

    def subs_de(t0, t1):
        return [(p, f"between(t,{a - t0:.3f},{b - t0:.3f})") for p, a, b in subs if t0 <= a < t1]

    partes = []

    # 1 · gancho: título, las dos opciones y el juego debajo
    def gancho(img, d):
        texto(d, (W / 2, 70), "¿CUÁL ES EL MEJOR", 84, BLANCO)
        texto(d, (W / 2, 170), "GREEN LANTERN?", 100, AMARILLO)
        for x, op, lema in ((30, "a", "PODER PURO"), (550, "b", "REALISTA")):
            img.alpha_composite(retrato(op, 500), (x, 310))
            texto(d, (x + 250, 822), f"OPCIÓN {op.upper()}", 56, AMARILLO if op == "a" else VERDE)
            texto(d, (x + 250, 890), lema, 46, BLANCO)
    base = Image.alpha_composite(bg, Image.open(capa("gancho", gancho)))
    partes.append(tramo(0, 4.0, guardar(base, "base0"),
                        [(JUEGO, 4.35, "crop=1500:780:380:420,scale=1080:-2:flags=lanczos", 0, 960, 1.25)],
                        subs_de(0.0, 4.0)))

    # 2 y 3 · cada opción: retrato grande con empuje y cómo queda en el diálogo del juego
    for i, (op, jur, titulo, lema, col, t0, t1) in enumerate((
            ("a", jur_a, "OPCIÓN A", "PODER PURO", AMARILLO, 4.0, 11.0),
            ("b", jur_b, "OPCIÓN B", "REALISTA", VERDE, 11.0, 18.0)), start=1):
        dur = t1 - t0

        def cab(img, d, titulo=titulo, lema=lema, col=col):
            texto(d, (W / 2, 40), f"{titulo} · {lema}", 70, col)
            texto(d, (W / 2, 1050), "EN EL JUEGO", 40, BLANCO)
        base = Image.alpha_composite(bg, Image.open(capa(f"cab{i}", cab)))
        zoom = zoom_retrato(op, 860, dur, f"zoom_{op}")
        partes.append(tramo(i, dur, guardar(base, f"base{i}"),
                            [(zoom, 0, "null", 110, 150, 1.0), (jur, JURAMENTO[i - 1], DIALOGO, 0, 1105, 1.0)],
                            subs_de(t0, t1)))

    # 4 · comparativa: los dos retratos y los dos diálogos del juego a la vez
    def comp(img, d):
        texto(d, (W / 2, 40), "¿ESTILO CÓMIC O", 74, BLANCO)
        texto(d, (W / 2, 125), "ESTILO CINEMÁTICO?", 74, AMARILLO)
        for x, op in ((60, "a"), (560, "b")):
            img.alpha_composite(retrato(op, 460), (x, 240))
        texto(d, (290, 712), "[A] ENERGÍA", 50, AMARILLO)
        texto(d, (790, 712), "[B] EXPRESIÓN", 50, VERDE)
    base = Image.alpha_composite(bg, Image.open(capa("comp", comp)))
    marcas = capa("comp_marcas", lambda img, d: (texto(d, (1010, 800), "A", 56, AMARILLO),
                                                 texto(d, (1010, 1120), "B", 56, VERDE)))
    partes.append(tramo(3, 6.0, guardar(base, "base3"),
                        [(jur_a, JURAMENTO[2], DIALOGO, 0, 800, 1.0), (jur_b, JURAMENTO[2], DIALOGO, 0, 1120, 1.0)],
                        [(marcas, None)] + subs_de(18.0, 24.0)))

    # 5 · llamada a votar
    def final(img, d):
        for x, op in ((40, "a"), (560, "b")):
            img.alpha_composite(retrato(op, 480), (x, 330))
        texto(d, (280, 815), "A", 110, AMARILLO)
        texto(d, (800, 815), "B", 110, VERDE)
        icono_comentario(img, W // 2, 1180)
    base = Image.alpha_composite(bg, Image.open(capa("final", final)))
    voto = capa("vota", lambda img, d: (texto(d, (W / 2, 70), "¡VOTA EN LOS", 92, BLANCO),
                                        texto(d, (W / 2, 175), "COMENTARIOS!", 92, AMARILLO)))
    ab = capa("ab", lambda img, d: texto(d, (W / 2, 955), "¿A O B?", 88, VERDE))
    partes.append(tramo(4, 4.0, guardar(base, "base4"), [],
                        [(voto, "lt(mod(t,0.6),0.42)"), (ab, "gte(mod(t,0.6),0.3)")] + subs_de(24.0, 28.0)))

    lista = os.path.join(WORK, "lista.txt")
    with open(lista, "w", encoding="utf-8") as fh:
        fh.writelines(f"file '{os.path.basename(p)}'\n" for p in partes)
    mudo = os.path.join(WORK, "mudo.mp4")
    run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", lista, "-c", "copy", mudo])
    total = 28.0
    # sonido: música del jefe, efectos del juego en los cortes y, si la hay, la locución
    ins = ["-i", mudo, "-i", os.path.join(AUDIO, "musica_jefe.ogg")]
    vol_m = 0.35 if voz else 0.7
    fc = [f"[1:a]aloop=loop=3:size=2e9,atrim=0:{total},afade=t=in:d=0.4,"
          f"afade=t=out:st={total - 1.2}:d=1.2,volume={vol_m}[m]"]
    mix = ["[m]"]
    for k, (f, at, vol) in enumerate(SFX):
        ins += ["-i", os.path.join(AUDIO, f)]
        ms = int(at * 1000)
        fc.append(f"[{k + 2}:a]adelay={ms}|{ms},volume={vol}[s{k}]")
        mix.append(f"[s{k}]")
    if voz:
        ins += ["-i", voz]
        fc.append(f"[{len(SFX) + 2}:a]aresample=48000,volume=1.4[voz]")
        mix.append("[voz]")
    fc.append(f"{''.join(mix)}amix=inputs={len(mix)}:normalize=0,alimiter=limit=0.92,atrim=0:{total}[a]")
    out = os.path.join(DIR, "voto_hal_1080x1920.mp4")
    run(["ffmpeg", "-v", "error", "-y", *ins, "-filter_complex", ";".join(fc), "-map", "0:v", "-map", "[a]",
         "-c:v", "copy", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", "-t", f"{total}", out])
    print("ok", out)


if __name__ == "__main__":
    v = sys.argv[sys.argv.index("--voz") + 1] if "--voz" in sys.argv else None
    montar(os.path.abspath(v) if v else None)
