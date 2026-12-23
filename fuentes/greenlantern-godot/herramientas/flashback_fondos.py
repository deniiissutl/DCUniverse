"""Fondos del prólogo del Capítulo 5 (2007-2012), en capas para dar profundidad.

Pintura por ruido con numpy y OpenCV: relieve, humo, roca, hormigón y planetas esféricos. No hay
personajes: las ilustraciones con figuras van aparte (docs/ENCARGOS_FLASHBACK_CAP5.md).
Salida: assets/art/flashback/*.webp (y ruido.png, el que leen los shaders)

Uso, desde la carpeta del juego:  python herramientas/flashback_fondos.py [nombre ...]
"""
import sys
from pathlib import Path

import cv2
import numpy as np

SALIDA = Path(__file__).resolve().parents[1] / "assets/art/flashback"
W, H = 2048, 1152


def fbm(w, h, celda, octavas=5, semilla=0, ax=1.0, ay=1.0, gana=0.5):
    """Ruido fractal 0..1. `celda`: tamaño en px de la mancha mayor; ax/ay la estiran."""
    r = np.random.default_rng(semilla)
    out, amp, tot = np.zeros((h, w), np.float32), 1.0, 0.0
    for o in range(octavas):
        cx, cy = max(2.0, celda * ax / 2 ** o), max(2.0, celda * ay / 2 ** o)
        gw, gh = int(w / cx) + 4, int(h / cy) + 4
        g = r.random((gh, gw), np.float32)
        m = np.float32([[1 / cx, 0, 1 + r.random()], [0, 1 / cy, 1 + r.random()]])
        out += amp * cv2.warpAffine(g, m, (w, h), flags=cv2.INTER_CUBIC | cv2.WARP_INVERSE_MAP, borderMode=cv2.BORDER_REFLECT)
        tot += amp
        amp *= gana
    out /= tot
    return np.clip((out - out.min()) / (np.ptp(out) + 1e-6), 0, 1)


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def col(*c):
    return np.float32(c) / 255.0


def mezcla(a, b, k):
    return a + (b - a) * k[..., None]


def rampa(h, w, paradas):
    y = np.linspace(0, 1, h)
    c = np.stack([np.interp(y, [p[0] for p in paradas], [p[1][i] / 255 for p in paradas]) for i in range(3)], -1)
    return np.repeat(c[:, None, :], w, 1).astype(np.float32)


def malla(w, h):
    return np.meshgrid(np.arange(w, dtype=np.float32), np.arange(h, dtype=np.float32))


def guarda(nombre, rgb, alfa=None):
    h, w = rgb.shape[:2]
    grano = np.random.default_rng(9).normal(0, 0.006, (h, w, 1)).astype(np.float32)   # evita las bandas del degradado
    a = np.ones((h, w), np.float32) if alfa is None else np.clip(alfa, 0, 1)
    im = np.dstack([np.clip(rgb + grano, 0, 1)[..., ::-1], a])
    im = (im * 255 + 0.5).astype(np.uint8)
    cv2.imwrite(str(SALIDA / f"{nombre}.webp"), im if alfa is not None else im[..., :3], [cv2.IMWRITE_WEBP_QUALITY, 92])


def estrellas(w, h, n, semilla, hasta=1.0):
    r = np.random.default_rng(semilla)
    e = np.zeros((h, w, 3), np.float32)
    for i in range(n):
        x, y, b = r.integers(2, w - 2), int(r.random() * h * hasta), r.random() ** 6
        t = col(200, 220, 255) if r.random() < 0.7 else col(255, 232, 205)
        cv2.circle(e, (int(x), y), 0, (t * (0.25 + 0.75 * b)).tolist(), -1, cv2.LINE_AA)
        if b > 0.45:
            cv2.circle(e, (int(x), y), 1, t.tolist(), -1, cv2.LINE_AA)
    return e + cv2.GaussianBlur(e, (0, 0), 3) * 2.2


# ------------------------------------------------------------------ 2007 · desierto

def cielo_2007():
    X, Y = malla(W, H)
    im = rampa(H, W, [(0, (5, 8, 20)), (0.45, (11, 20, 44)), (0.72, (26, 44, 72)), (0.86, (48, 70, 96)), (1, (30, 44, 64))])
    d = (Y - (760 - X * 0.34)) / 210
    via = np.exp(-d ** 2) * (0.35 + 0.9 * fbm(W, H, 420, 6, 3) ** 1.6)
    im += via[..., None] * col(58, 74, 112) * 0.75
    im -= (np.exp(-(d * 2.4) ** 2) * ss(0.5, 0.8, fbm(W, H, 260, 5, 4)))[..., None] * col(30, 34, 44)
    im = np.clip(im, 0, 1) + estrellas(W, H, 2300, 5, 0.8) * (1 - ss(0.55, 0.85, Y / H))[..., None]
    # luna gibosa: mares, terminador suave y halo de varias caídas
    cx, cy, r = 1610.0, 285.0, 62.0
    D = np.hypot(X - cx, Y - cy)
    nx, ny = (X - cx) / r, (Y - cy) / r
    nz = np.sqrt(np.clip(1 - nx ** 2 - ny ** 2, 0, 1))
    luz = ss(-0.12, 0.75, nx * -0.62 + ny * -0.28 + nz * 0.73)
    mares = 0.74 + 0.26 * ss(0.3, 0.62, fbm(W, H, 58, 5, 11))
    disco = 1 - ss(r - 1.8, r + 1.0, D)
    im = mezcla(im, (luz * mares)[..., None] * col(206, 212, 222) + col(16, 24, 42), disco)
    fuera = np.clip(D - r * 0.8, 0, None)
    im += (0.34 * np.exp(-fuera / 34) + 0.16 * np.exp(-fuera / 130) + 0.07 * np.exp(-fuera / 380))[..., None] * col(180, 205, 245) * (1 - 0.86 * disco)[..., None]
    # velos de nube: pasan también por delante de la luna
    nube = ss(0.52, 0.85, fbm(W, H, 520, 6, 21, 2.6, 0.55)) * ss(0.02, 0.2, Y / H)
    im = mezcla(im, im * 0.5 + col(52, 68, 98) * (0.45 + 0.9 * np.exp(-D / 260))[..., None], nube * 0.55)
    guarda("cielo_2007", im)


def _mesetas(semilla, base, alto, celda, w=2560):
    """Perfil de mesetas: ruido escalonado con laderas de derrubios."""
    n = fbm(w, 4, celda, 3, semilla)[0]
    esc = sum(ss(c - 0.018, c + 0.018, n) for c in (0.5, 0.62, 0.74)) / 3
    n2 = fbm(w, 4, 120, 5, semilla + 1)[0]
    ladera = cv2.GaussianBlur(esc[None], (0, 0), 46)[0]
    return base - alto * (0.62 * esc + 0.38 * ladera) - 16 * n2


def _roca(perfil, h, semilla, claro, oscuro, bruma, k_bruma, luz_dir=1):
    w = len(perfil)
    X, Y = malla(w, h)
    prof = Y - perfil[None]
    alfa = ss(-0.8, 0.8, prof)
    grieta = fbm(w, h, 70, 5, semilla, 0.35, 2.6)
    estrato = fbm(w, h, 60, 4, semilla + 1, 9.0, 0.35)
    pend = cv2.GaussianBlur(np.gradient(perfil)[None], (0, 0), 5)[0] * luz_dir
    luz = np.clip(0.34 + 0.55 * np.tanh(pend * 1.6)[None] + 0.55 * (grieta - 0.5) + 0.4 * (estrato - 0.5), 0, 1)
    filo = np.exp(-np.clip(prof, 0, None) / 5) * 0.55
    c = mezcla(np.broadcast_to(oscuro, (h, w, 3)), np.broadcast_to(claro, (h, w, 3)), np.clip(luz + filo, 0, 1))
    return mezcla(c, np.broadcast_to(bruma, (h, w, 3)), np.clip(ss(0, 230, prof) * k_bruma, 0, 1)), alfa


def desierto_2007():
    lejos = _mesetas(40, 300, 210, 420)
    c, a = _roca(lejos, 520, 50, col(74, 98, 130), col(27, 40, 62), col(50, 72, 98), 0.85)
    guarda("desierto_lejos", c, a)
    medio = _mesetas(66, 330, 260, 620)
    c, a = _roca(medio, 560, 60, col(66, 80, 100), col(12, 18, 30), col(28, 42, 60), 0.7)
    guarda("desierto_medio", c, a)
    # llano en perspectiva: grietas y piedras más juntas hacia el horizonte
    w, h = 2560, 620
    X, Y = malla(w, h)
    borde = 26 + 16 * fbm(w, 4, 300, 5, 70)[0]
    p = np.clip(Y - borde[None], 0.5, None)
    z = 900 / (p + 22)
    tex = np.zeros((h, w), np.float32)
    for i, (esc, amp) in enumerate(((300, 0.5), (110, 0.3), (38, 0.2))):
        g = fbm(1536, 1536, esc, 3, 80 + i)
        tex += amp * cv2.remap(g, np.mod((X - w / 2) * z * 0.22 + 768, 1535), np.mod(z * 210, 1535), cv2.INTER_LINEAR)
    rel = cv2.GaussianBlur(tex, (0, 0), 1.2)
    luz = np.clip(0.4 + 7.0 * (rel - np.roll(rel, 5, 1)) + 0.7 * (tex - 0.5), 0, 1)
    c = mezcla(np.broadcast_to(col(9, 13, 22), (h, w, 3)), np.broadcast_to(col(70, 82, 102), (h, w, 3)), luz)
    c = mezcla(c, np.broadcast_to(col(34, 50, 70), (h, w, 3)), np.exp(-p / 60) * 0.7)
    c *= (1 - 0.72 * ss(120, 560, p))[..., None]
    guarda("desierto_suelo", c, ss(-0.8, 0.8, Y - borde[None]))


# ------------------------------------------------------------------ 2009 / 2012 · espacio

def espacio():
    a = fbm(W, H, 620, 7, 100)
    X, Y = malla(W, H)
    b = cv2.remap(fbm(W, H, 460, 7, 101), X + (a - 0.5) * 420, Y + (fbm(W, H, 500, 5, 102) - 0.5) * 420, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
    polvo = ss(0.42, 0.72, fbm(W, H, 340, 7, 103))
    im = rampa(H, W, [(0, (4, 8, 16)), (1, (3, 6, 11))])
    im += (ss(0.4, 0.95, b) ** 1.5)[..., None] * col(24, 104, 104) * 1.05
    im += (ss(0.62, 1.0, b) ** 2)[..., None] * col(150, 220, 190) * 0.55
    im += (ss(0.48, 0.95, a) ** 1.7)[..., None] * col(52, 52, 120) * 0.8
    im *= (1 - 0.72 * polvo)[..., None]
    guarda("espacio", np.clip(im, 0, 1) + estrellas(W, H, 2600, 104) * (1 - 0.5 * polvo)[..., None])


def _ruido3(p, semilla, octavas=6):
    """Ruido fractal sobre puntos 3D (sin costuras en la esfera)."""
    r, out, amp, f = np.random.default_rng(semilla), 0, 1.0, 1.0
    for _ in range(octavas):
        g = r.random((32, 32, 32)).astype(np.float32)
        q = p * f + 7.3
        i = np.floor(q).astype(int)
        t = q - i
        t = t * t * (3 - 2 * t)
        v = 0
        for dx in (0, 1):
            for dy in (0, 1):
                for dz in (0, 1):
                    k = (t[..., 0] if dx else 1 - t[..., 0]) * (t[..., 1] if dy else 1 - t[..., 1]) * (t[..., 2] if dz else 1 - t[..., 2])
                    v = v + k * g[(i[..., 0] + dx) % 32, (i[..., 1] + dy) % 32, (i[..., 2] + dz) % 32]
        out, amp, f = out + amp * v, amp * 0.52, f * 2.03
    return out / 2.05


def _planeta(nombre, w, h, cx, cy, r, sol, detalle, mar, tierra, atm, noche, semilla):
    X, Y = malla(w, h)
    nx, ny = (X - cx) / r, (Y - cy) / r
    d = np.sqrt(nx ** 2 + ny ** 2)
    nz = np.sqrt(np.clip(1 - d ** 2, 0, 1))
    N = np.dstack([nx, ny, nz])
    P = N * detalle
    t = _ruido3(P, semilla, 7)
    warp = np.dstack([_ruido3(P * 0.8, semilla + 1, 3), _ruido3(P * 0.8, semilla + 2, 3), t]) - 0.5
    nubes = ss(0.5, 0.78, _ruido3((P + warp * 1.7) * np.float32([1.0, 2.1, 1.0]), semilla + 3, 7))
    suelo = mezcla(np.broadcast_to(mar, (h, w, 3)), tierra * (0.55 + 0.9 * _ruido3(P * 3, semilla + 4, 5))[..., None], ss(0.49, 0.54, t))
    s = np.float32(sol) / np.linalg.norm(sol)
    ndl = N @ s
    dia = ss(-0.10, 0.62, ndl)
    c = mezcla(suelo, np.broadcast_to(col(226, 238, 236), (h, w, 3)), nubes * 0.82) * (0.012 + 1.12 * dia)[..., None]
    # la sombra de las nubes y el ocaso calientan el terminador
    c += (np.exp(-((ndl - 0.03) / 0.10) ** 2) * 0.10)[..., None] * col(255, 150, 90)
    luces = ss(0.70, 0.82, _ruido3(P * 9, semilla + 5, 3)) * ss(0.5, 0.56, t) * (1 - ss(-0.16, 0.0, ndl)) * (1 - nubes)
    c += luces[..., None] * noche
    fres = (1 - nz) ** 3.2
    c += (fres * (0.06 + 1.0 * dia))[..., None] * atm
    borde = 1 - ss(1 - 1.3 / r, 1 + 0.6 / r, d)
    # atmósfera por fuera del disco
    fuera = np.clip(d - 1, 0, None) * r
    lado = ss(-0.35, 0.6, (nx * s[0] + ny * s[1]) / np.maximum(d, 1e-3) + s[2] * 0.3)
    halo = (0.8 * np.exp(-fuera / (r * 0.010 + 3)) + 0.26 * np.exp(-fuera / (r * 0.045 + 8))) * (0.05 + 0.95 * lado) * (d >= 1 - 1 / r)
    a = borde + (1 - borde) * np.clip(halo, 0, 1)
    c = mezcla(np.broadcast_to(np.clip(atm * 1.15, 0, 1), (h, w, 3)), np.clip(c, 0, 1), borde)
    marco = ss(0, 40, np.minimum(np.minimum(X, w - 1 - X), Y))
    guarda(nombre, c, a * np.where(d > 1, marco, 1))


def planetas():
    _planeta("planeta_2009", 1280, 1280, 640, 640, 560, (-0.72, -0.5, 0.42), 2.1, col(18, 44, 66), col(134, 108, 104), col(110, 215, 225), col(255, 200, 120), 200)
    _planeta("horizonte_2012", W, 760, 1180, 2230, 2150, (0.52, -0.42, -0.42), 5.0, col(10, 42, 62), col(112, 108, 98), col(130, 225, 220), col(255, 205, 130), 230)


# ------------------------------------------------------------------ 2010 · ciudad en ruinas

def cielo_2010():
    X, Y = malla(W, H)
    im = rampa(H, W, [(0, (24, 18, 30)), (0.35, (70, 38, 44)), (0.6, (164, 78, 46)), (0.78, (236, 150, 78)), (1, (120, 62, 44))])
    cx, cy = 1330.0, 760.0
    D = np.hypot(X - cx, (Y - cy) * 1.1)
    im += (0.55 * np.exp(-D / 70) + 0.36 * np.exp(-D / 260) + 0.16 * np.exp(-D / 700))[..., None] * col(255, 206, 140)
    a = fbm(W, H, 560, 7, 300, 1.3, 1.0)
    humo = cv2.remap(fbm(W, H, 420, 7, 301, 1.5, 0.9), X + (a - 0.5) * 520, Y + (a - 0.5) * 260, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
    k = ss(0.40, 0.78, humo) * (0.35 + 0.65 * (1 - ss(0.45, 0.95, Y / H)))
    ilum = np.exp(-D / 480)[..., None] * col(230, 128, 70) * 0.8 + col(34, 24, 32)
    im = mezcla(im, ilum * (0.55 + 0.75 * fbm(W, H, 150, 6, 302))[..., None], k * 0.9)
    guarda("cielo_2010", im)


def _edificios(w, h, semilla, n, amin, amax, hmin, hmax, hueco=None):
    """Silueta de torres alienígenas con remates rotos; devuelve máscara y mapa de plano."""
    r, m, plano = np.random.default_rng(semilla), np.zeros((h, w), np.float32), np.zeros((h, w), np.float32)
    for i in range(n):
        x, an, al = r.uniform(-60, w), r.uniform(amin, amax), r.uniform(hmin, hmax)
        c = x + an / 2
        if hueco and hueco[0] < c < hueco[1]:
            al *= 0.35
        y = h - al
        roto = r.random() < 0.55
        q = [(x, h), (x, y + (r.uniform(20, 90) if roto else 0))]
        if roto:
            for j in range(1, 6):
                q.append((x + an * j / 6, y + r.uniform(0, 70)))
        else:
            q += [(x + an * 0.28, y - al * 0.10), (x + an * 0.62, y - al * 0.10)]
        q += [(x + an, y + r.uniform(0, 50)), (x + an, h)]
        g = np.zeros((h, w), np.uint8)
        cv2.fillPoly(g, [np.int32(np.array(q) * 8)], 255, cv2.LINE_AA, 3)
        g = g.astype(np.float32) / 255
        m = np.maximum(m, g)
        plano = plano * (1 - g) + g * r.uniform(0.2, 1.0)
    return m, plano


def ciudad_2010():
    w = 2560
    for nombre, h, sem, arg, claro, oscuro, bruma, k in (
            ("ciudad_lejos", 620, 320, (46, 40, 110, 120, 480), col(128, 68, 54), col(74, 40, 42), col(196, 112, 70), 0.75),
            ("ciudad_cerca", 860, 340, (26, 110, 260, 260, 800, (820, 1900)), col(70, 40, 40), col(20, 14, 20), col(116, 62, 48), 0.6)):
        m, plano = _edificios(w, h, sem, *arg)
        X, Y = malla(w, h)
        # mordiscos en los bordes: ruina, no recorte de cartulina
        des = (fbm(w, h, 26, 4, sem + 1) - 0.5) * 9
        m = cv2.remap(m, X + des, Y + des, cv2.INTER_LINEAR)
        plano = cv2.remap(plano, X + des, Y + des, cv2.INTER_LINEAR)
        c = mezcla(np.broadcast_to(oscuro, (h, w, 3)), np.broadcast_to(claro, (h, w, 3)), np.clip(plano * 0.55 + 0.45 * fbm(w, h, 90, 5, sem + 2, 0.5, 2.0), 0, 1))
        # forjados y ventanas apagadas, casi perdidos en el humo
        piso = (np.mod(Y, 26) < 9) & (np.mod(X + plano * 37, 19) < 11) & (fbm(w, h, 44, 3, sem + 3) > 0.42)
        c *= 1 - 0.32 * cv2.GaussianBlur(piso.astype(np.float32), (0, 0), 0.8)[..., None]
        der = np.clip(m - np.roll(m, 4, 1), 0, 1) + np.clip(m - np.roll(m, -4, 1), 0, 1) + np.clip(m - np.roll(m, 4, 0), 0, 1)
        c += np.clip(der, 0, 1)[..., None] * col(255, 160, 96) * 0.16
        humo = ss(0, 1, Y / h) * k * (0.5 + 0.8 * fbm(w, h, 300, 5, sem + 4))
        c = mezcla(c, np.broadcast_to(bruma, (h, w, 3)), np.clip(humo, 0, 1))
        guarda(nombre, c, m * ss(0.4, 0.6, m + 0.1))


def losa_2010():
    """Tramo de viaducto partido, visto desde abajo: canto iluminado, cara inferior con vigas y ferralla."""
    w, h = 2300, 620
    X, Y = malla(w, h)
    r = np.random.default_rng(360)
    q = [(60, 40), (2230, 0), (2250, 150)]
    x = 2230.0
    while x > 70:                       # borde inferior quebrado
        q.append((x, 250 + 90 * np.sin(x / 330.0) + r.uniform(-34, 46) + 60 * abs(x / w - 0.45)))
        x -= r.uniform(26, 80)
    q.append((30, 210))
    g = np.zeros((h, w), np.uint8)
    cv2.fillPoly(g, [np.int32(np.array(q) * 8)], 255, cv2.LINE_AA, 3)
    n = fbm(w, h, 34, 5, 361) - 0.5
    m = cv2.remap(g.astype(np.float32) / 255, X + n * 34, Y + n * 40, cv2.INTER_LINEAR)
    tex = 0.5 * fbm(w, h, 160, 6, 362) + 0.5 * fbm(w, h, 22, 4, 363)
    canto = 96 + 26 * (X / w)
    cara = ss(canto - 3, canto + 3, Y)
    c = mezcla(np.broadcast_to(col(104, 70, 60), (h, w, 3)), np.broadcast_to(col(34, 26, 32), (h, w, 3)), cara) * (0.45 + 1.05 * tex)[..., None]
    # vigas transversales en fuga hacia el centro
    u = (X - w * 0.46) / (1 + (Y - canto) / 340)
    viga = ss(0.62, 0.72, np.mod(u / 150, 1)) * (1 - ss(0.9, 0.98, np.mod(u / 150, 1))) * cara
    c *= (1 - 0.45 * viga + 0.35 * np.roll(viga, 9, 1))[..., None]
    grieta = np.abs(fbm(w, h, 210, 5, 364) - 0.5)
    c *= (0.35 + 0.65 * ss(0.0, 0.012, grieta))[..., None]
    c += (np.exp(-np.abs(Y - canto) / 3.0) * 0.5 * tex)[..., None] * col(255, 170, 110)
    # fractura: hormigón claro junto al borde roto
    dist = cv2.distanceTransform((m > 0.5).astype(np.uint8), cv2.DIST_L2, 5)
    c += (np.exp(-dist / 9) * cara * (0.35 + tex))[..., None] * col(120, 84, 70) * 0.6
    a = m.copy()
    for _ in range(46):                 # ferralla colgando
        x0 = r.uniform(120, w - 120)
        y0 = float(np.max(np.nonzero(m[:, int(x0)] > 0.5)[0], initial=200)) - 14
        largo, cur = r.uniform(24, 100), r.uniform(-34, 34)
        pts = np.array([(x0 + cur * t ** 2, y0 + largo * t) for t in np.linspace(0, 1, 14)])
        capa = np.zeros((h, w), np.uint8)
        cv2.polylines(capa, [np.int32(pts * 8)], False, 255, int(r.integers(2, 4)), cv2.LINE_AA, 3)
        k = capa.astype(np.float32) / 255
        c = mezcla(c, np.broadcast_to(col(46, 28, 26), (h, w, 3)), k)
        a = np.maximum(a, k)
    guarda("losa_2010", c, a)


def escombros_2010():
    w, h = 2560, 560
    X, Y = malla(w, h)
    x = np.arange(w, dtype=np.float32)
    perfil = 120 - 46 * np.exp(-((x - 960) / 260) ** 2) - 120 * ss(560, 0, x) - 90 * ss(2150, 2560, x)
    c0, a = np.zeros((h, w, 3), np.float32), np.zeros((h, w), np.float32)
    r = np.random.default_rng(380)
    base = perfil + 14 * (fbm(w, 4, 60, 4, 381)[0] - 0.5)
    m = ss(-1, 1, Y - base[None])
    tex = 0.6 * fbm(w, h, 60, 6, 382, 1.6, 0.8) + 0.4 * fbm(w, h, 14, 3, 383)
    c0 = mezcla(np.broadcast_to(col(12, 9, 13), (h, w, 3)), np.broadcast_to(col(86, 52, 44), (h, w, 3)), np.clip(tex * 1.1 - 0.15, 0, 1))
    a = m
    for i in range(420):                # bloques partidos: caras con luz propia, de lejos a cerca
        t = (i / 420) ** 1.5
        cx = r.uniform(0, w)
        cy = np.interp(cx, x, base) + 330 * t + r.uniform(-8, 10)
        s = r.uniform(8, 26) * (0.7 + 2.0 * t)
        n = int(r.integers(5, 8))
        ang = np.sort(r.uniform(0, 2 * np.pi, n))
        p = np.stack([cx + np.cos(ang) * s * r.uniform(0.8, 1.5), cy + np.sin(ang) * s * r.uniform(0.45, 0.8)], 1)
        tono = r.uniform(0.5, 1.0) * (1 - 0.55 * t)
        for desp, cl in ((0, col(30, 20, 24)), (-s * 0.22, col(104, 64, 52))):
            capa = np.zeros((h, w), np.uint8)
            y0, y1 = int(max(0, cy - 3 * s)), int(min(h, cy + 3 * s))
            if y1 <= y0:
                continue
            q = p.copy()
            q[:, 1] = cy + desp + (q[:, 1] - cy) * (1.0 if desp == 0 else 0.62)
            cv2.fillPoly(capa, [np.int32(q * 8)], 255, cv2.LINE_AA, 3)
            k = capa[y0:y1].astype(np.float32) / 255
            c0[y0:y1] = mezcla(c0[y0:y1], np.broadcast_to(cl * tono, (y1 - y0, w, 3)) * (0.55 + 0.9 * tex[y0:y1])[..., None], k)
            a[y0:y1] = np.maximum(a[y0:y1], k)
    filo = np.exp(-np.clip(Y - base[None], 0, None) / 7)
    c0 += (filo * (0.25 + 0.6 * np.exp(-((X - 1580) / 620) ** 2)))[..., None] * col(255, 150, 86) * 0.5
    c0 *= (1 - 0.6 * ss(150, 520, Y))[..., None]
    guarda("escombros_2010", c0, a)


# ------------------------------------------------------------------ ruido para los shaders

def humo():
    """Ruido repetible en los dos ejes (lo usan haz, estelas, niebla y burbuja)."""
    n = 512
    f = np.fft.fftfreq(n)[:, None], np.fft.fftfreq(n)[None]
    k = np.sqrt(f[0] ** 2 + f[1] ** 2)
    k[0, 0] = 1
    z = np.fft.fft2(np.random.default_rng(7).normal(size=(n, n))) / np.maximum(k, 2.2 / n) ** 1.75
    v = np.real(np.fft.ifft2(z))
    v = np.argsort(np.argsort(v.ravel())).reshape(n, n) / (n * n - 1)      # histograma plano
    cv2.imwrite(str(SALIDA / "ruido.png"), (v * 255).astype(np.uint8))


TODO = [cielo_2007, desierto_2007, espacio, planetas, cielo_2010, ciudad_2010, losa_2010, escombros_2010, humo]

if __name__ == "__main__":
    SALIDA.mkdir(parents=True, exist_ok=True)
    pedidos = sys.argv[1:]
    for f in TODO:
        if not pedidos or f.__name__ in pedidos:
            f()
            print(f.__name__)
