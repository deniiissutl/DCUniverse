"""Vídeos verticales (1080x1920) que anuncian los próximos proyectos de la Fase 1.

Arte 2D original dibujado con PIL (sin pósteres ni logotipos oficiales), textos
que aparecen por capas y una tarjeta final que invita a jugar a Batman: Begins.
También monta un tráiler de la Fase 1 completa con todos los proyectos.

Uso:  python scripts/montar_anuncios_fase1.py CARPETA_SALIDA [nombres...]
Necesita ffmpeg en el PATH y Pillow.
"""
import math
import os
import random
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONTS = os.path.join(ROOT, "fuentes", "batman-godot", "fonts")
OUT = sys.argv[1]
WORK = os.path.join(OUT, "_trabajo_anuncios")
os.makedirs(WORK, exist_ok=True)
W, H = 1080, 1920
URL = "dcuniverse.esteveabietardenis.workers.dev"
GOLD = (201, 162, 75)
LEGAL = "Proyecto fan sin ánimo de lucro · Personajes © DC Comics / Warner Bros. Discovery"


def font(name: str, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(os.path.join(FONTS, name), size)


def grad(top, bottom) -> Image.Image:
    im = Image.new("RGB", (W, H))
    d = ImageDraw.Draw(im)
    for y in range(H):
        t = y / (H - 1)
        d.line([(0, y), (W, y)], fill=tuple(int(a + (b - a) * t) for a, b in zip(top, bottom)))
    return im


def glow(im: Image.Image, layer: Image.Image, blur: int, strength: int = 2) -> Image.Image:
    g = layer.filter(ImageFilter.GaussianBlur(blur))
    for _ in range(strength):
        im = Image.alpha_composite(im, g)
    return Image.alpha_composite(im, layer)


def skyline(d: ImageDraw.ImageDraw, base: int, color, seed: int, hmin=160, hmax=520) -> None:
    rnd = random.Random(seed)
    x = -20
    while x < W:
        w = rnd.randint(70, 150)
        h = rnd.randint(hmin, hmax)
        d.rectangle([x, base - h, x + w, H], fill=color)
        if rnd.random() < 0.3:
            d.rectangle([x + w // 2 - 6, base - h - 70, x + w // 2 + 6, base - h], fill=color)
        x += w + rnd.randint(-12, -2)


def stars(d: ImageDraw.ImageDraw, n: int, seed: int, ymax: int = H) -> None:
    rnd = random.Random(seed)
    for _ in range(n):
        x, y, r = rnd.randint(0, W), rnd.randint(0, ymax), rnd.choice([1, 1, 1, 2, 2, 3])
        a = rnd.randint(90, 255)
        d.ellipse([x - r, y - r, x + r, y + r], fill=(255, 255, 255, a))


def bolt(d: ImageDraw.ImageDraw, x0, y0, x1, y1, seed, width, color) -> None:
    rnd = random.Random(seed)
    pts = [(x0, y0)]
    n = 7
    for i in range(1, n):
        t = i / n
        pts.append((x0 + (x1 - x0) * t + rnd.randint(-70, 70), y0 + (y1 - y0) * t + rnd.randint(-30, 30)))
    pts.append((x1, y1))
    d.line(pts, fill=color, width=width, joint="curve")


# ---------------------------------------------------------------- arte de cada proyecto
def art_lantern() -> Image.Image:
    im = grad((2, 10, 8), (3, 22, 12)).convert("RGBA")
    lay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    stars(ImageDraw.Draw(lay), 260, 7)
    im = Image.alpha_composite(im, lay)
    ring = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(ring)
    cx, cy = W // 2, 860
    d.ellipse([cx - 250, cy - 250, cx + 250, cy + 250], outline=(40, 255, 120, 255), width=46)
    d.ellipse([cx - 150, cy - 150, cx + 150, cy + 150], outline=(40, 255, 120, 200), width=14)
    d.ellipse([cx - 40, cy - 40, cx + 40, cy + 40], fill=(200, 255, 220, 255))
    for k in range(24):
        a = k / 24 * math.tau
        d.line([(cx + math.cos(a) * 300, cy + math.sin(a) * 300), (cx + math.cos(a) * 560, cy + math.sin(a) * 560)],
               fill=(40, 255, 120, 70), width=4)
    return glow(im, ring, 40, 3).convert("RGB")


def art_wonder() -> Image.Image:
    im = grad((28, 8, 12), (70, 44, 22)).convert("RGBA")
    lay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    # cielo de 1944: reflectores antiaéreos cruzados
    for x0, ang in ((160, -62), (920, -118), (520, -84)):
        a = math.radians(ang)
        d.polygon([(x0, 1500), (x0 + math.cos(a - 0.05) * 1800, 1500 + math.sin(a - 0.05) * 1800),
                   (x0 + math.cos(a + 0.05) * 1800, 1500 + math.sin(a + 0.05) * 1800)], fill=(255, 220, 160, 38))
    skyline(d, 1520, (14, 6, 8, 255), 44, 80, 260)
    im = Image.alpha_composite(im, lay)
    lasso = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(lasso)
    cx, cy = W // 2, 860
    pts = []
    for i in range(400):
        t = i / 399 * math.tau * 1.15
        r = 240 + 18 * math.sin(t * 5)
        pts.append((cx + math.cos(t) * r, cy + math.sin(t) * r * 0.92))
    d.line(pts, fill=(255, 200, 70, 255), width=18, joint="curve")
    d.line([pts[-1], (cx + 420, cy + 520)], fill=(255, 200, 70, 255), width=16)
    # estrella de cinco puntas
    sp = []
    for k in range(10):
        a = -math.pi / 2 + k * math.pi / 5
        r = 90 if k % 2 == 0 else 38
        sp.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    d.polygon(sp, fill=(255, 236, 190, 255))
    return glow(im, lasso, 30, 2).convert("RGB")


def art_superman() -> Image.Image:
    im = grad((14, 40, 96), (236, 160, 70)).convert("RGBA")
    lay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    cx, cy = W // 2, 1180
    for k in range(18):
        a = math.radians(-180 + k * 10 + 5)
        d.polygon([(cx, cy), (cx + math.cos(a - 0.04) * 2200, cy + math.sin(a - 0.04) * 2200),
                   (cx + math.cos(a + 0.04) * 2200, cy + math.sin(a + 0.04) * 2200)], fill=(255, 240, 200, 34))
    skyline(d, 1560, (20, 26, 48, 255), 3, 260, 760)
    im = Image.alpha_composite(im, lay)
    fig = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(fig)
    # figura en vuelo (silueta con capa roja), sin emblemas
    x, y = W // 2, 640
    d.polygon([(x - 40, y - 10), (x - 120, y + 260), (x + 10, y + 200), (x + 140, y + 300), (x + 40, y - 10)], fill=(196, 30, 40, 255))
    d.ellipse([x - 34, y - 120, x + 34, y - 52], fill=(28, 40, 90, 255))
    d.rounded_rectangle([x - 44, y - 56, x + 44, y + 120], 30, fill=(30, 60, 150, 255))
    d.line([(x - 30, y - 40), (x - 70, y - 190)], fill=(30, 60, 150, 255), width=30)
    d.line([(x + 30, y - 40), (x + 70, y - 190)], fill=(30, 60, 150, 255), width=30)
    d.line([(x - 20, y + 110), (x - 34, y + 290)], fill=(30, 60, 150, 255), width=32)
    d.line([(x + 20, y + 110), (x + 30, y + 290)], fill=(30, 60, 150, 255), width=32)
    return glow(im, fig, 18, 1).convert("RGB")


def art_robin() -> Image.Image:
    im = grad((6, 8, 14), (24, 16, 22)).convert("RGBA")
    lay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    for i in range(140):
        x = random.Random(i).randint(0, W)
        y = random.Random(i * 7).randint(0, 1500)
        d.line([(x, y), (x - 14, y + 44)], fill=(160, 170, 190, 60), width=2)
    skyline(d, 1560, (4, 5, 9, 255), 21, 200, 560)
    im = Image.alpha_composite(im, lay)
    moon = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(moon).ellipse([200, 360, 880, 1040], fill=(236, 226, 196, 255))
    im = glow(im, moon, 50, 1)
    fig = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(fig)
    ink = (6, 6, 10, 255)
    base = 1000
    # cornisa y dos siluetas recortadas contra la luna (sin emblemas)
    d.polygon([(120, base), (960, base), (960, base + 60), (120, base + 60)], fill=ink)
    d.polygon([(300, base), (250, base - 210), (330, base - 300), (470, base - 300), (560, base - 210), (520, base)], fill=ink)
    d.ellipse([360, base - 400, 440, base - 300], fill=ink)
    d.polygon([(362, base - 370), (366, base - 440), (390, base - 385)], fill=ink)
    d.polygon([(438, base - 370), (434, base - 440), (410, base - 385)], fill=ink)
    d.polygon([(250, base - 210), (150, base - 40), (300, base - 90)], fill=ink)
    d.polygon([(620, base), (600, base - 150), (650, base - 200), (720, base - 200), (760, base - 150), (740, base)], fill=ink)
    d.ellipse([655, base - 262, 715, base - 196], fill=ink)
    d.polygon([(760, base - 150), (840, base - 30), (740, base - 70)], fill=ink)
    return glow(im, fig, 6, 1).convert("RGB")


def art_flash() -> Image.Image:
    im = grad((60, 4, 6), (130, 16, 14)).convert("RGBA")
    lay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    rnd = random.Random(5)
    for _ in range(90):
        y = rnd.randint(0, H)
        x = rnd.randint(-200, W)
        d.line([(x, y), (x + rnd.randint(200, 700), y)], fill=(255, 210, 120, rnd.randint(20, 70)), width=rnd.choice([2, 3, 5]))
    im = Image.alpha_composite(im, lay)
    b = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(b)
    for k, (x0, y0, x1, y1) in enumerate([(180, 380, 900, 1340), (880, 420, 220, 1300), (540, 300, 560, 1460)]):
        bolt(d, x0, y0, x1, y1, k + 3, 16, (255, 226, 90, 255))
        bolt(d, x0, y0, x1, y1, k + 3, 5, (255, 255, 230, 255))
    return glow(im, b, 26, 3).convert("RGB")


def art_league() -> Image.Image:
    im = grad((6, 8, 18), (18, 20, 34)).convert("RGBA")
    lay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    stars(ImageDraw.Draw(lay), 200, 11, 1300)
    im = Image.alpha_composite(im, lay)
    beams = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(beams)
    cx, cy = W // 2, 860
    cols = [(60, 110, 255, 255), (200, 40, 50, 255), (140, 150, 170, 255), (255, 196, 60, 255), (255, 60, 40, 255)]
    for k, c in enumerate(cols):
        a = math.radians(-160 + k * 35 + 20)
        x1, y1 = cx + math.cos(a + math.pi) * -1400, cy + math.sin(a + math.pi) * -1400
        d.line([(x1, y1 + 900), (cx, cy)], fill=c, width=26)
    sp = []
    for k in range(10):
        a = -math.pi / 2 + k * math.pi / 5
        r = 120 if k % 2 == 0 else 50
        sp.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    d.polygon(sp, fill=(255, 246, 220, 255))
    return glow(im, beams, 34, 3).convert("RGB")


PROJECTS = {
    "6_anuncio_green_lantern": {
        "title": "GREEN LANTERN", "year": "2012", "sub": "El Guardián del Sector 2814", "color": (60, 255, 130),
        "art": art_lantern,
        "syn": "Entrenado por Thaal Sinestro, Hal Jordan\ndescubre la dictadura de su mentor\nen Korugar y se enfrenta\nal primer Anillo Amarillo.",
    },
    "7_anuncio_wonder_woman": {
        "title": "WONDER WOMAN", "year": "2013", "sub": "La Guerrera de 1944", "color": (255, 200, 80),
        "art": art_wonder,
        "syn": "Diana viaja a la Segunda Guerra Mundial\njunto a Steve Trevor\npara enfrentarse a Ares,\nel dios de la guerra.",
    },
    "8_anuncio_superman": {
        "title": "SUPERMAN", "year": "2014", "sub": "El Símbolo de Esperanza en Metrópolis", "color": (120, 180, 255),
        "art": art_superman,
        "syn": "Clark Kent se revela ante el mundo\nsalvando Metrópolis de Lex Luthor\ny se enfrenta a Metallo\njunto a Lois Lane.",
    },
    "9_anuncio_batman_robin": {
        "title": "BATMAN Y ROBIN", "year": "2014", "sub": "El dúo dinámico", "color": (240, 190, 60),
        "art": art_robin,
        "syn": "Gotham sigue necesitando a Batman…\ny esta vez no patrullará solo.",
    },
    "10_anuncio_flash": {
        "title": "THE FLASH", "year": "2015", "sub": "El Hombre Más Rápido del Mundo", "color": (255, 220, 90),
        "art": art_flash,
        "syn": "Un científico forense de Central City\nse convierte en el Velocista Escarlata.",
    },
    "11_anuncio_liga_justicia": {
        "title": "LIGA DE LA JUSTICIA", "year": "2015", "sub": "El Amanecer de los Héroes", "color": (255, 240, 200),
        "art": art_league,
        "syn": "Batman, Superman, Wonder Woman\ny The Flash, juntos por primera vez.\nEl final de la Fase 1.",
    },
}


def text_layer(lines, path) -> None:
    """lines: (y, texto, fuente, tamaño, color, sombra)."""
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for y, text, fname, size, color in lines:
        f = font(fname, size)
        for k, line in enumerate(text.split("\n")):
            bw = d.textlength(line, font=f)
            yy = y + k * int(size * 1.28)
            x = (W - bw) / 2
            d.text((x + 3, yy + 4), line, font=f, fill=(0, 0, 0, 200))
            d.text((x, yy), line, font=f, fill=color)
    im.save(path)


def title_size(title: str) -> int:
    return 118 if len(title) <= 10 else (96 if len(title) <= 14 else 78)


def make_layers(name: str, p: dict) -> list:
    base = os.path.join(WORK, name)
    p["art"]().save(base + "_art.jpg", quality=94)
    col = p["color"] + (255,)
    text_layer([(150, "DC UNIVERSE · FASE 1", "Inter-Bold.otf", 40, GOLD + (255,)),
                (214, "PRÓXIMAMENTE", "Inter-Bold.otf", 54, (255, 255, 255, 255))], base + "_l1.png")
    ts = title_size(p["title"])
    text_layer([(1290, p["title"], "Cinzel.ttf", ts, col),
                (1290 + ts + 26, p["sub"] if p["year"] in p["sub"] else p["sub"] + " · " + p["year"], "Inter-Bold.otf", 40, (238, 234, 224, 255))], base + "_l2.png")
    text_layer([(1520, p["syn"], "Inter-Regular.otf", 40, (225, 230, 238, 255))], base + "_l3.png")
    text_layer([(1180, "Mientras tanto, ya puedes jugar a", "Inter-Bold.otf", 52, (255, 255, 255, 255)),
                (1260, "BATMAN: BEGINS", "Cinzel.ttf", 96, GOLD + (255,)),
                (1400, "Gratis · en el navegador · PC y móvil", "Inter-Bold.otf", 42, (224, 189, 106, 255)),
                (1500, URL, "Inter-Bold.otf", 40, (143, 179, 196, 255))], base + "_l4.png")
    text_layer([(1830, LEGAL, "Inter-Regular.otf", 24, (160, 169, 180, 255))], base + "_legal.png")
    return [base + s for s in ("_art.jpg", "_l1.png", "_l2.png", "_l3.png", "_l4.png", "_legal.png")]


def drone(dur: float, hz: float) -> str:
    """Fondo sonoro grave y suave (generado, sin música con derechos)."""
    return (f"sine=f={hz}:d={dur},volume=0.18[d1];sine=f={hz * 1.5}:d={dur},volume=0.08[d2];"
            f"anoisesrc=d={dur}:c=pink:a=0.05,lowpass=f=500[d3];"
            f"[d1][d2][d3]amix=inputs=3:normalize=0,afade=t=in:d=1.2,afade=t=out:st={dur - 1.5}:d=1.5,"
            f"aformat=sample_rates=48000:channel_layouts=stereo[aout]")


def fade(k: int, a: float, b: float | None = None) -> str:
    f = f"[{k}:v]format=rgba,fade=t=in:st={a}:d=0.6:alpha=1"
    if b is not None:
        f += f",fade=t=out:st={b}:d=0.5:alpha=1"
    return f


def build_one(name: str, p: dict) -> None:
    art, l1, l2, l3, l4, legal = make_layers(name, p)
    D = 10.0
    n = int(D * 30)
    inputs = ["-loop", "1", "-t", str(D), "-i", art]
    for f in (l1, l2, l3, l4, legal):
        inputs += ["-loop", "1", "-t", str(D), "-i", f]
    g = (f"[0:v]scale=1296:-2,zoompan=z='1+0.12*on/{n}':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=1:s={W}x{H}:fps=30[bg];"
         f"[bg]drawbox=x=0:y=0:w=iw:h=ih:color=black@0:t=fill,fade=t=in:st=0:d=0.8,"
         f"eq=brightness=0:enable='gte(t,6.6)'[bg2];"
         f"{fade(1, 0.4)}[t1];{fade(2, 1.4, 6.4)}[t2];{fade(3, 3.0, 6.4)}[t3];{fade(4, 6.8)}[t4];{fade(5, 0.0)}[t5];"
         f"color=c=black@0.62:s={W}x{H}:d={D},format=rgba,fade=t=in:st=6.4:d=0.5:alpha=1[dim];"
         f"[bg2][t1]overlay[o1];[o1][t2]overlay[o2];[o2][t3]overlay[o3];[o3][dim]overlay[o4];"
         f"[o4][t4]overlay[o5];[o5][t5]overlay,format=yuv420p,trim=0:{D}[vout];"
         + drone(D, 55.0))
    out = os.path.join(OUT, name + ".mp4")
    subprocess.run(["ffmpeg", "-v", "error", "-y", *inputs, "-filter_complex", g, "-map", "[vout]", "-map", "[aout]",
                    "-c:v", "libx264", "-preset", "medium", "-crf", "21", "-r", "30", "-c:a", "aac", "-b:a", "128k",
                    "-movflags", "+faststart", "-t", str(D), out], check=True)
    print("ok", out)


def build_trailer() -> None:
    """Tráiler de la Fase 1: Batman (ya disponible) y los seis proyectos, 2 s cada uno."""
    name = "12_fase1_completa"
    seq = [("BATMAN: BEGINS", "2012 · YA DISPONIBLE", os.path.join(ROOT, "Imagenes", "Capturas", "batman_tejados.jpg"), GOLD)]
    for k, p in PROJECTS.items():
        art = os.path.join(WORK, k + "_art.jpg")
        if not os.path.exists(art):
            p["art"]().save(art, quality=94)
        seq.append((p["title"], p["year"] + " · PRÓXIMAMENTE", art, p["color"]))
    per, end = 2.0, 4.0
    inputs, chains = [], []
    for i, (title, tag, img, col) in enumerate(seq):
        lay = os.path.join(WORK, f"tr_{i}.png")
        ts = title_size(title)
        text_layer([(1330, title, "Cinzel.ttf", ts, col + (255,)), (1330 + ts + 30, tag, "Inter-Bold.otf", 44, (255, 255, 255, 255))], lay)
        inputs += ["-loop", "1", "-t", str(per), "-i", img, "-loop", "1", "-t", str(per), "-i", lay]
        a, b = 2 * i, 2 * i + 1
        chains.append(f"[{a}:v]scale=-2:{H},crop={W}:{H},zoompan=z='1+0.08*on/60':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=1:s={W}x{H}:fps=30,"
                      f"eq=brightness=-0.12,setsar=1[bg{i}];[bg{i}][{b}:v]overlay,fade=t=in:st=0:d=0.25,trim=0:{per},format=yuv420p[v{i}]")
    end_l = os.path.join(WORK, "tr_end.png")
    text_layer([(560, "DC UNIVERSE · FASE 1", "Inter-Bold.otf", 48, GOLD + (255,)),
                (660, "7 juegos fan gratuitos", "Inter-Bold.otf", 64, (255, 255, 255, 255)),
                (760, "en el navegador", "Inter-Bold.otf", 64, (255, 255, 255, 255)),
                (1000, "Empieza hoy con", "Inter-Regular.otf", 48, (225, 230, 238, 255)),
                (1080, "BATMAN: BEGINS", "Cinzel.ttf", 96, GOLD + (255,)),
                (1300, URL, "Inter-Bold.otf", 40, (143, 179, 196, 255)),
                (1830, LEGAL, "Inter-Regular.otf", 24, (160, 169, 180, 255))], end_l)
    k = len(seq) * 2
    inputs += ["-loop", "1", "-t", str(end), "-i", end_l]
    chains.append(f"color=c=0x07080b:s={W}x{H}:r=30:d={end}[eb];[eb][{k}:v]overlay,fade=t=in:st=0:d=0.4,setsar=1,trim=0:{end},format=yuv420p[v{len(seq)}]")
    total = per * len(seq) + end
    concat = "".join(f"[v{i}]" for i in range(len(seq) + 1)) + f"concat=n={len(seq) + 1}:v=1:a=0[vout]"
    g = ";".join(chains) + ";" + concat + ";" + drone(total, 49.0)
    out = os.path.join(OUT, name + ".mp4")
    subprocess.run(["ffmpeg", "-v", "error", "-y", *inputs, "-filter_complex", g, "-map", "[vout]", "-map", "[aout]",
                    "-c:v", "libx264", "-preset", "medium", "-crf", "21", "-r", "30", "-c:a", "aac", "-b:a", "128k",
                    "-movflags", "+faststart", "-t", str(total), out], check=True)
    print("ok", out)


only = sys.argv[2:] or list(PROJECTS) + ["12_fase1_completa"]
for nm in only:
    if nm == "12_fase1_completa":
        build_trailer()
    else:
        build_one(nm, PROJECTS[nm])
