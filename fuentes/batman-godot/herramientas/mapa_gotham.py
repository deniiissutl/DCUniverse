"""Mapa táctico de Gotham City (cartografía propia del juego).

Genera assets/sprites/ui/gotham_map.png (1600 x 1000): agua nocturna con
oleaje, Costa Norte / Bristol, Isla Norte, Isla Central, Isla Sur e Isla
Arkham, ríos y canales, puentes colgantes con torres y cables, trama de
calles, parques, límites de distrito y rótulos (Cinzel / JetBrains Mono),
rosa de los vientos y marco dorado envejecido.

Los puntos de interés (iconos, fichas y el punto azul de ubicación) NO van en
el PNG: los dibuja scenes/ui/gotham_map.gd encima, en las mismas coordenadas
(POIS de abajo, normalizadas 0..1), para que sean interactivos.

Uso:  python herramientas/mapa_gotham.py [salida.png]
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..")
W, H = 1600, 1000
SS = 2

WATER_DEEP = (5, 9, 16)
WATER = (9, 16, 27)
LAND = (22, 27, 35)
LAND_HI = (30, 36, 46)
PARK = (18, 30, 28)
STREET = (44, 52, 64)
STEEL = (143, 179, 196)
GOLD = (201, 162, 75)
COAST = (70, 92, 110)

# --------------------------------------------------------------- geografía
MAINLAND = [(0, 0), (1600, 0), (1600, 118), (1500, 132), (1420, 124), (1330, 146), (1240, 138), (1150, 158), (1040, 150),
            (960, 166), (860, 156), (760, 170), (650, 160), (560, 176), (470, 162), (380, 172), (290, 160), (190, 168),
            (100, 150), (0, 158)]
NORTE = [(560, 262), (640, 236), (720, 250), (760, 236), (880, 232), (930, 256), (980, 240), (1110, 236), (1196, 262),
         (1238, 300), (1300, 318), (1306, 346), (1236, 352), (1216, 380), (1176, 408), (1080, 424), (1030, 402), (960, 418),
         (840, 428), (720, 420), (660, 432), (620, 404), (566, 360), (530, 330), (548, 306)]
CENTRAL = [(452, 512), (540, 486), (600, 500), (660, 494), (780, 480), (840, 500), (900, 490), (1020, 482), (1150, 496),
           (1262, 520), (1320, 548), (1312, 600), (1284, 650), (1236, 702), (1120, 716), (1060, 696), (1000, 708), (930, 690),
           (880, 720), (760, 712), (640, 718), (528, 700), (462, 654), (430, 610), (408, 592), (436, 572)]
SUR = [(540, 792), (660, 772), (790, 780), (920, 770), (1050, 782), (1180, 772), (1310, 786), (1420, 806), (1480, 836),
       (1462, 880), (1430, 920), (1340, 950), (1240, 940), (1200, 958), (1180, 904), (1090, 900), (1070, 960), (1040, 950),
       (920, 962), (800, 950), (680, 958), (580, 934), (520, 900), (536, 860)]
ARKHAM = [(120, 548), (176, 520), (250, 526), (302, 556), (312, 612), (284, 656), (214, 672), (150, 656), (112, 610)]
RESERVOIR = ((960, 330), (74, 40))
PARKS = [[(600, 300), (700, 290), (720, 360), (630, 372)],          # Gotham Heights
         [(560, 540), (640, 530), (650, 600), (570, 610)],          # parque de la comisaría
         [(1150, 560), (1230, 556), (1240, 620), (1160, 630)]]      # jardines del museo
FOREST = [(60, 30), (560, 140)]   # Bristol
# tono de cada distrito (polígono, color RGB, intensidad)
DISTRICTS = [([(540, 240), (840, 230), (840, 430), (540, 420)], (40, 70, 52), 0.22),        # Gotham Heights
             ([(1040, 236), (1320, 300), (1320, 360), (1060, 430)], (90, 60, 40), 0.22),    # Amusement Mile
             ([(800, 480), (980, 480), (990, 720), (820, 720)], (40, 70, 110), 0.28),       # Distrito Financiero
             ([(980, 480), (1330, 520), (1300, 720), (990, 720)], (80, 50, 100), 0.22),     # Distrito Cultural
             ([(400, 480), (800, 480), (820, 720), (440, 720)], (70, 60, 50), 0.16),        # Park Row
             ([(500, 770), (1000, 770), (1020, 970), (500, 970)], (80, 60, 48), 0.18),      # East End
             ([(1000, 770), (1260, 780), (1300, 970), (1020, 970)], (40, 80, 90), 0.22),    # Puerto
             ([(1260, 780), (1500, 800), (1500, 970), (1300, 970)], (60, 90, 40), 0.24)]    # Zona industrial
PIERS = [((1100, 905), (1100, 960)), ((1130, 905), (1130, 962)), ((1160, 905), (1160, 960)),       # Muelle 14
         ((1306, 332), (1350, 332)), ((1350, 322), (1350, 342))]                                       # muelle de Amusement Mile

# puentes: (a, b, torres)
BRIDGES = [((820, 160), (820, 246), True), ((1080, 150), (1080, 238), True),
           ((700, 418), (700, 496), True), ((1000, 418), (1000, 486), True),
           ((680, 714), (680, 776), True), ((1160, 712), (1160, 776), True),
           ((306, 590), (446, 590), True)]

ISLAND_LABELS = [("COSTA NORTE · BRISTOL", (900, 70)), ("ISLA NORTE", (880, 274)), ("ISLA CENTRAL", (870, 512)),
                 ("ISLA SUR", (1000, 806)), ("ISLA ARKHAM", (212, 690))]
WATER_LABELS = [("RÍO GOTHAM", (300, 214), -4), ("CANAL NORTE", (300, 460), 0), ("CANAL SUR", (330, 744), 0),
                ("BAHÍA DE GOTHAM", (1352, 452), 0)]
DISTRICT_LABELS = [("GOTHAM HEIGHTS", (690, 380)), ("AMUSEMENT MILE", (1130, 300)), ("DISTRITO FINANCIERO", (860, 640)),
                   ("DISTRITO CULTURAL", (1110, 680)), ("PARK ROW", (720, 690)), ("EAST END", (760, 900)),
                   ("PUERTO", (1120, 930)), ("ZONA INDUSTRIAL", (1350, 900))]
DISTRICT_LINES = [[(980, 486), (960, 600), (990, 712)], [(820, 718), (850, 640), (800, 484)],
                  [(1000, 774), (980, 860), (1020, 960)], [(1260, 790), (1270, 880), (1300, 948)],
                  [(1060, 238), (1040, 330), (1080, 422)]]


def font(name, size):
    return ImageFont.truetype(os.path.join(ROOT, "fonts", name), size * SS)


def S(pts):
    return [(x * SS, y * SS) for x, y in pts]


def smooth(pts, n=3):
    p = [tuple(map(float, q)) for q in pts]
    for _ in range(n):
        out = []
        for i in range(len(p)):
            a, b = p[i], p[(i + 1) % len(p)]
            out += [(a[0] * 0.75 + b[0] * 0.25, a[1] * 0.75 + b[1] * 0.25), (a[0] * 0.25 + b[0] * 0.75, a[1] * 0.25 + b[1] * 0.75)]
        p = out
    return p


def jag(pts, amp, seed):
    """Costa irregular: ruido en cada vértice tras subdividir."""
    rng = np.random.default_rng(seed)
    out = []
    for i in range(len(pts)):
        a, b = np.array(pts[i], float), np.array(pts[(i + 1) % len(pts)], float)
        for t in np.linspace(0, 1, 6, endpoint=False):
            p = a + (b - a) * t
            out.append(tuple(p + rng.normal(0, amp, 2)))
    return smooth(out, 2)


def mask(shape_pts):
    m = Image.new("L", (W * SS, H * SS), 0)
    ImageDraw.Draw(m).polygon(S(shape_pts), fill=255)
    return m


def main(argv):
    out = argv[0] if argv else os.path.join(ROOT, "assets", "sprites", "ui", "gotham_map.png")
    img = Image.new("RGBA", (W * SS, H * SS), WATER + (255,))
    d = ImageDraw.Draw(img)
    # agua: degradado hacia el mar abierto (este) y oleaje grabado
    arr = np.asarray(img).astype(float)
    xs = np.linspace(0, 1, W * SS)[None, :, None]
    arr[..., :3] = arr[..., :3] * (1 - 0.45 * xs) + np.array(WATER_DEEP) * 0.45 * xs
    img = Image.fromarray(arr.astype(np.uint8), "RGBA")
    d = ImageDraw.Draw(img)
    rng = np.random.default_rng(7)
    for _ in range(900):
        x, y = rng.uniform(0, W), rng.uniform(0, H)
        L = rng.uniform(8, 20)
        d.arc([(x - L) * SS, (y - 3) * SS, (x + L) * SS, (y + 3) * SS], 200, 340, fill=(28, 40, 56, 255), width=SS)

    lands = [("main", jag(MAINLAND[2:] + MAINLAND[:2], 3.0, 1)), ("norte", jag(NORTE, 4.0, 2)), ("central", jag(CENTRAL, 4.0, 3)),
             ("sur", jag(SUR, 4.0, 4)), ("arkham", jag(ARKHAM, 3.0, 5))]
    land_mask = Image.new("L", (W * SS, H * SS), 0)
    for _, pts in lands:
        land_mask.paste(255, mask=mask(pts))
    # aguas someras alrededor de la costa
    shallow = land_mask.filter(ImageFilter.MaxFilter(21)).filter(ImageFilter.GaussianBlur(14))
    img.paste(Image.new("RGBA", img.size, (24, 38, 54, 255)), mask=shallow.point(lambda v: int(v * 0.55)))
    # tierra
    land_tex = Image.new("RGBA", img.size, LAND + (255,))
    noise = (np.random.default_rng(9).normal(0, 1, (H * SS // 8, W * SS // 8)) * 6).astype(np.int16)
    nimg = Image.fromarray(np.clip(noise + 128, 0, 255).astype(np.uint8), "L").resize(img.size, Image.BILINEAR)
    ln = np.asarray(land_tex).astype(np.int16)
    ln[..., :3] += (np.asarray(nimg).astype(np.int16) - 128)[..., None]
    land_tex = Image.fromarray(np.clip(ln, 0, 255).astype(np.uint8), "RGBA")
    img.paste(land_tex, mask=land_mask)
    d = ImageDraw.Draw(img)
    # embalse
    (cx, cy), (rx, ry) = RESERVOIR
    d.ellipse([(cx - rx) * SS, (cy - ry) * SS, (cx + rx) * SS, (cy + ry) * SS], fill=WATER + (255,), outline=COAST + (255,), width=2 * SS)
    # parques y bosque de Bristol
    for p in PARKS:
        d.polygon(S(smooth(p, 2)), fill=PARK + (255,))
    for _ in range(260):
        x, y = rng.uniform(*[FOREST[0][0], FOREST[1][0]]), rng.uniform(FOREST[0][1], FOREST[1][1])
        r = rng.uniform(4, 9)
        d.ellipse([(x - r) * SS, (y - r) * SS, (x + r) * SS, (y + r) * SS], fill=(30, 54, 42, 255))
    # tono por distrito (solo sobre tierra)
    for poly_, col_, amt in DISTRICTS:
        dm = mask(smooth(poly_, 2))
        dm = Image.fromarray((np.asarray(dm).astype(float) * np.asarray(land_mask) / 255.0 * amt).astype(np.uint8), "L")
        img.paste(Image.new("RGBA", img.size, col_ + (255,)), mask=dm)
    d = ImageDraw.Draw(img)
    # manzanas: retícula girada con avenidas, solo en las islas urbanas
    urban = Image.new("L", img.size, 0)
    for name, pts in lands:
        if name in ("norte", "central", "sur"):
            urban.paste(255, mask=mask(pts))
    urban = np.asarray(urban.filter(ImageFilter.MinFilter(15)))
    res_lake = ((np.mgrid[0:H, 0:W][1] - cx) / (rx + 8)) ** 2 + ((np.mgrid[0:H, 0:W][0] - cy) / (ry + 8)) ** 2 < 1
    park_m = np.zeros((H, W), bool)
    for p in PARKS:
        park_m |= np.asarray(mask(smooth(p, 2)).resize((W, H)), bool)
    ang = math.radians(-9)
    ca, sa = math.cos(ang), math.sin(ang)
    brng = np.random.default_rng(31)
    step = 15.0
    for i in range(-20, 130):
        for j in range(-20, 90):
            if i % 6 == 0 or j % 5 == 0:
                continue                    # avenidas
            u, v = i * step, j * step
            x, y = u * ca - v * sa, u * sa + v * ca
            if not (0 <= x < W and 0 <= y < H):
                continue
            if urban[int(y * SS), int(x * SS)] < 200 or res_lake[int(y), int(x)] or park_m[int(y), int(x)]:
                continue
            w_ = step - 4 - brng.uniform(0, 2.5)
            h_ = step - 4 - brng.uniform(0, 2.5)
            corners = [(0, 0), (w_, 0), (w_, h_), (0, h_)]
            pts = [((u + a) * ca - (v + b) * sa, (u + a) * sa + (v + b) * ca) for a, b in corners]
            g = int(brng.uniform(34, 56))
            d.polygon(S(pts), fill=(g, g + 6, g + 14, 255))
    # muelles
    for a, b in PIERS:
        d.line(S([a, b]), fill=(70, 78, 90, 255), width=5 * SS)
    # costas: filete acero y brillo interior
    for _, pts in lands:
        d.line(S(pts + [pts[0]]), fill=COAST + (255,), width=2 * SS, joint="curve")
    # límites de distrito (discontinuos, dorado tenue)
    for line in DISTRICT_LINES:
        pts = smooth(line + line[::-1], 2)[: len(line) * 4]
        for i in range(0, len(pts) - 1, 2):
            d.line(S([pts[i], pts[i + 1]]), fill=(120, 98, 50, 255), width=SS)
    # puentes colgantes
    for a, b, towers in BRIDGES:
        a, b = np.array(a, float), np.array(b, float)
        v = b - a
        n = np.array([-v[1], v[0]]) / np.linalg.norm(v) * 5
        for off in (n, -n):
            d.line(S([tuple(a + off), tuple(b + off)]), fill=(150, 160, 172, 255), width=2 * SS)
        d.line(S([tuple(a), tuple(b)]), fill=(60, 66, 76, 255), width=6 * SS)
        if towers:
            t1, t2 = a + v * 0.25, a + v * 0.75
            for t in (t1, t2):
                d.rectangle([(t[0] - 7) * SS, (t[1] - 7) * SS, (t[0] + 7) * SS, (t[1] + 7) * SS], fill=(90, 100, 112, 255), outline=STEEL + (255,), width=SS)
            # cables catenaria (vista cenital: arcos laterales)
            for off in (n * 1.6, -n * 1.6):
                pts = []
                for i in range(21):
                    t = i / 20
                    sag = math.sin(t * math.pi) * 0.6
                    pts.append(tuple(a + v * t + off * (1 + sag)))
                d.line(S(pts), fill=(120, 150, 170, 255), width=SS)
    # rótulos
    f_isl = font("Cinzel.ttf", 22)
    f_dis = font("JetBrainsMono.ttf", 11)
    f_wat = font("Cinzel.ttf", 15)
    for text, (x, y) in ISLAND_LABELS:
        tw = d.textlength(text, font=f_isl) / SS
        d.text(((x - tw / 2) * SS, y * SS), text, font=f_isl, fill=(150, 128, 78, 255))
    for text, (x, y) in DISTRICT_LABELS:
        tw = d.textlength(text, font=f_dis) / SS
        d.text(((x - tw / 2) * SS, y * SS), text, font=f_dis, fill=(130, 158, 172, 255))
    for text, (x, y), ang in WATER_LABELS:
        layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
        ImageDraw.Draw(layer).text((x * SS, y * SS), " ".join(text), font=f_wat, fill=(70, 100, 125, 255))
        if ang:
            layer = layer.rotate(ang, center=(x * SS, y * SS))
        img.alpha_composite(layer)
    d = ImageDraw.Draw(img)
    # rosa de los vientos
    c = np.array((1480, 160), float)
    for k, ln_ in enumerate((46, 22, 46, 22, 46, 22, 46, 22)):
        a = k * math.pi / 4 - math.pi / 2
        tip = c + np.array([math.cos(a), math.sin(a)]) * ln_
        side = np.array([math.cos(a + math.pi / 2), math.sin(a + math.pi / 2)]) * (7 if ln_ > 30 else 5)
        d.polygon(S([tuple(c + side), tuple(tip), tuple(c - side)]), fill=(GOLD if k == 0 else (110, 96, 64)) + (255,))
    d.ellipse([(c[0] - 12) * SS, (c[1] - 12) * SS, (c[0] + 12) * SS, (c[1] + 12) * SS], outline=GOLD + (255,), width=SS)
    d.text(((c[0] - 6) * SS, (c[1] - 72) * SS), "N", font=font("Cinzel.ttf", 18), fill=GOLD + (255,))
    # escala
    d.line(S([(60, 950), (220, 950)]), fill=STEEL + (255,), width=2 * SS)
    for x in (60, 140, 220):
        d.line(S([(x, 944), (x, 956)]), fill=STEEL + (255,), width=2 * SS)
    d.text((60 * SS, 960 * SS), "0      1 KM      2 KM", font=f_dis, fill=STEEL + (255,))
    # viñeta y marco
    arr = np.asarray(img).astype(float)
    yy, xx = np.mgrid[0:H * SS, 0:W * SS]
    vig = 1 - 0.35 * (((xx / (W * SS) - 0.5) * 1.6) ** 2 + ((yy / (H * SS) - 0.5) * 1.8) ** 2)
    arr[..., :3] *= np.clip(vig, 0.55, 1)[..., None]
    img = Image.fromarray(arr.astype(np.uint8), "RGBA")
    d = ImageDraw.Draw(img)
    d.rectangle([6 * SS, 6 * SS, (W - 6) * SS, (H - 6) * SS], outline=GOLD + (255,), width=2 * SS)
    d.rectangle([14 * SS, 14 * SS, (W - 14) * SS, (H - 14) * SS], outline=(110, 90, 48, 255), width=SS)
    img = img.resize((W, H), Image.LANCZOS)
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    img.convert("RGB").save(out, optimize=True)
    print("mapa de Gotham ->", os.path.normpath(out), img.size)


if __name__ == "__main__":
    main(sys.argv[1:])
