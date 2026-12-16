"""Parpadeo y habla de un retrato externo de 512 px y vista ampliada para revisarlos.

uso: python herramientas/retrato_fotogramas.py base.png nombre
Escribe nombre_blink.png, nombre_talk.png (512 enteros) y z_nombre_*.png (ampliaciones).
"""
import sys
import numpy as np
from PIL import Image, ImageFilter

# ojos: (x0, x1, y0, y1) de la abertura; boca: línea entre labios y comisuras;
# frente: filas de piel para la textura del párpado.
PARAMS = {
    "hal": dict(eyes=((201, 240, 201, 221), (271, 311, 201, 221)), lip=289.5, mx=(225, 289), forehead=150, mask=True),
    "sinestro": dict(eyes=((206, 246, 197, 220), (273, 309, 197, 220)), lip=293.0, mx=(231, 288), forehead=178, mask=False),
    "abin_sur": dict(eyes=((199, 222, 205, 219), (283, 307, 205, 219)), lip=305.0, mx=(226, 286), forehead=0, mask=False, teeth=False, dmax=4.5),
    "kilowog": dict(eyes=((190, 219, 204, 220), (287, 319, 204, 220)), lip=306.0, mx=(222, 312), forehead=0, mask=True, teeth=False, dmax=4.5),
    "tomar_re": dict(eyes=((196, 222, 211, 229), (288, 314, 211, 229)), lip=292.0, mx=(215, 300), forehead=0, mask=False, teeth=False, dmax=4.5),
    "katma_tui": dict(eyes=((187, 226, 206, 223), (282, 324, 206, 223)), lip=310.0, mx=(217, 288), forehead=0, mask=False, teeth=False, dmax=4.5),
    "salaak": dict(eyes=((198, 227, 216, 232), (275, 303, 216, 232)), lip=316.0, mx=(230, 275), forehead=0, mask=False, teeth=False, dmax=4.5),
    "chp": dict(lid=(232, 280, 160, 170), eyes=((165, 211, 200, 246), (289, 339, 200, 246)), lip=322.0, mx=(225, 288), forehead=0, mask=True, teeth=False, dmax=4.5),
    "gnort": dict(lid=(236, 276, 172, 182), eyes=((199, 231, 215, 242), (284, 316, 215, 242)), lip=317.0, mx=(228, 276), forehead=0, mask=True, teeth=False, dmax=4.5),
    "arisia": dict(eyes=((190, 230, 204, 221), (275, 318, 204, 221)), lip=295.0, mx=(222, 290), forehead=0, mask=True, teeth=False, dmax=4.5),
    "torre": dict(eyes=((188, 228, 208, 222), (283, 323, 208, 222)), lip=314.0, mx=(220, 292), forehead=0, mask=False, teeth=False, dmax=4.5),
    "guardianes": dict(eyes=((189, 224, 205, 223), (287, 324, 205, 223)), lip=317.0, mx=(220, 288), forehead=0, mask=False, teeth=False, dmax=4.5),
}

src, who = sys.argv[1], sys.argv[2]
P = PARAMS[who]
base = np.asarray(Image.open(src).convert("RGBA")).astype(float)
H, W = base.shape[:2]
r, g, b = base[..., 0], base[..., 1], base[..., 2]
green = (g > r * 1.25) & (g > b * 1.1)

# ---------- parpadeo ----------
blink = base.copy()
for (x0, x1, y0, y1) in P["eyes"]:
    hh, ww = y1 - y0, x1 - x0
    jj, ii = np.mgrid[0:hh, 0:ww]
    cy, cx = (hh - 1) / 2.0, (ww - 1) / 2.0
    ell = ((ii - cx) / (ww / 2.0)) ** 2 + ((jj - cy) / (hh / 2.0)) ** 2 <= 1.0
    if P["mask"]:
        ell &= ~(green & (g > 90) & (g > b * 1.35))[y0:y1, x0:x1]
    # tono del párpado: anillo de piel alrededor del ojo (sin máscara ni ojo)
    from scipy import ndimage
    full = np.zeros((H, W), bool)
    full[y0:y1, x0:x1] = ell
    ring = ndimage.binary_dilation(full, iterations=6) & ~ndimage.binary_dilation(full, iterations=1)
    ring &= ~green & (base[..., 0] > base[..., 2] * 1.1)
    pix = base[ring]
    if len(pix) < 40 and not P["mask"]:  # piel no rojiza (Guardianes): todo el anillo
        ring0 = ndimage.binary_dilation(full, iterations=6) & ~ndimage.binary_dilation(full, iterations=1)
        pix = base[ring0 & ~green]
    if len(pix) < 40:  # ojo rodeado por la máscara: piel dentro de la abertura
        pix = base[y0:y1, x0:x1][ell]
        pix = pix[(pix[:, 0] > pix[:, 2] * 1.15) & (pix[:, :3].mean(1) > 70)]
    if "lid" in P:  # tono tomado de una zona concreta (pelaje de la frente)
        lx0, lx1, ly0, ly1 = P["lid"]
        pix = base[ly0:ly1, lx0:lx1].reshape(-1, 4)
    lum = pix[:, :3].mean(1)
    pix = pix[(lum > np.percentile(lum, 30)) & (lum < np.percentile(lum, 90))]
    lid = np.median(pix, axis=0)
    lid[3] = 255
    soft = np.asarray(Image.fromarray((ell * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.1))).astype(float)[..., None] / 255.0
    rng = np.random.default_rng(7)
    grain = ndimage.gaussian_filter(rng.normal(0, 1, (hh, ww)), 0.7) * 5
    fill = np.zeros((hh, ww, 4))
    yl_mid = cy + 0.35 * hh / 2.0
    for j in range(hh):
        # más oscuro arriba (pliegue) y cerca de las pestañas
        k = (j - yl_mid) / (hh / 2.0)
        shade = 0.97 - 0.10 * max(0.0, -k - 0.4) * 2 - 0.10 * max(0.0, 1 - abs(k) * 3)
        fill[j] = lid * np.array([shade, shade, shade, 1.0])
    fill[..., :3] += grain[..., None]
    # línea de pestañas, curvada hacia abajo
    for i in range(ww):
        u = (i - cx) / (ww / 2.0)
        if abs(u) > 1.0:
            continue
        yl = yl_mid + 1.2 * (1 - u * u)
        for j in range(hh):
            a = max(0.0, 1.0 - abs(j - yl) / 1.3) * (0.85 - 0.45 * abs(u))
            fill[j, i, :3] = fill[j, i, :3] * (1 - a) + np.array([38, 22, 22]) * a
    blk = blink[y0:y1, x0:x1]
    blink[y0:y1, x0:x1] = blk * (1 - soft) + fill * soft


# ---------- habla ----------
def sample(img, ys, xs):
    y0 = np.clip(np.floor(ys).astype(int), 0, H - 1)
    y1 = np.clip(y0 + 1, 0, H - 1)
    t = (ys - np.floor(ys))[..., None]
    return img[y0, xs] * (1 - t) + img[y1, xs] * t


talk = base.copy()
LIP_Y = P["lip"]
XA, XB = P["mx"]
DMAX, FADE = P.get("dmax", 6.0), 26
for x in range(XA, XB + 1):
    u = (x - XA) / (XB - XA)
    d = DMAX * np.sin(np.pi * u) ** 0.7
    if d < 0.3:
        continue
    ys = np.arange(int(LIP_Y), int(LIP_Y + FADE + d) + 2, dtype=float)
    disp = d * np.clip(1 - (ys - LIP_Y) / FADE, 0, 1)
    srcy = ys - disp
    col = sample(base, srcy, np.full(len(ys), x))
    for n in range(len(ys)):
        if srcy[n] >= LIP_Y:
            continue
        depth = (LIP_Y - srcy[n]) / max(d, 0.5)
        c = np.array([46, 16, 18, 255.0])
        if P.get("teeth", True) and depth > 0.68 and abs(u - 0.5) < 0.3:
            k = 1 - abs(u - 0.5) / 0.3
            c = c * (1 - 0.8 * k) + np.array([182, 166, 152, 255.0]) * 0.8 * k
            c[3] = 255
        col[n] = c
    ok = (ys >= 0) & (ys < H)
    talk[ys[ok].astype(int), x] = col[ok]
t_img = Image.fromarray(talk.clip(0, 255).astype(np.uint8), "RGBA")
region = (XA - 3, int(LIP_Y) - 2, XB + 4, int(LIP_Y + FADE + DMAX) + 3)
t_img.paste(t_img.crop(region).filter(ImageFilter.GaussianBlur(0.35)), region[:2])

b_img = Image.fromarray(blink.clip(0, 255).astype(np.uint8), "RGBA")
b_img.save(who + "_blink.png")
t_img.save(who + "_talk.png")
ex = P["eyes"]
eb = (ex[0][0] - 15, ex[0][2] - 15, ex[1][1] + 15, ex[0][3] + 15)
mb = (XA - 12, int(LIP_Y) - 18, XB + 12, int(LIP_Y) + 30)
for name, im, box in (("blink", b_img, eb), ("talk", t_img, mb), ("ojos", Image.fromarray(base.astype(np.uint8), "RGBA"), eb)):
    im.crop(box).resize(((box[2] - box[0]) * 4, (box[3] - box[1]) * 4), Image.LANCZOS).save("z_%s_%s.png" % (who, name))
