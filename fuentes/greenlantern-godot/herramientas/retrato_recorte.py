"""Quita el fondo gris liso (desmezclando el halo verde) y encuadra a 512 como hal.png.

uso: python herramientas/retrato_recorte.py entrada.webp salida.png escala ojos_destino ojos_origen
"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

src, out = sys.argv[1], sys.argv[2]
scale, eye_out, eye_src = float(sys.argv[3]), float(sys.argv[4]), float(sys.argv[5])
im = np.asarray(Image.open(src).convert("RGB")).astype(float)
H, W = im.shape[:2]

# fondo: superficie cuadrática ajustada a los píxeles grises del borde
yy, xx = np.mgrid[0:H, 0:W]
border = np.zeros((H, W), bool)
border[:40, :] = True
border[:H // 2, :40] = True
border[:H // 2, -40:] = True
sat = im.max(2) - im.min(2)
samp = border & (sat < 12) & (im.mean(2) > 150)


def feats(x, y):
    return np.stack([np.ones_like(x), x, y, x * x, y * y, x * y], 1)


A = feats(xx[samp] / W, yy[samp] / H)
X = feats(xx.ravel() / W, yy.ravel() / H)
bg = np.zeros_like(im)
for c in range(3):
    coef, *_ = np.linalg.lstsq(A, im[..., c][samp], rcond=None)
    bg[..., c] = (X @ coef).reshape(H, W)

d = np.sqrt(((im - bg) ** 2).sum(2))
# región de fondo: conectada al borde y con poca distancia al gris (incluye el halo tenue)
LT = float(sys.argv[6]) if len(sys.argv) > 6 and not sys.argv[6].startswith("-") else 70.0
lab, _ = ndimage.label(d < LT)
edge = np.unique(np.concatenate([lab[0], lab[:H // 2, 0], lab[:H // 2, -1]]))
bgreg = np.isin(lab, edge[edge > 0])
if "--huecos" in sys.argv:  # fondo encerrado (entre cascos, cables...): casi gris puro y de cierto tamaño
    lab2, n2 = ndimage.label(d < 12)
    sizes = ndimage.sum(np.ones((H, W)), lab2, range(1, n2 + 1))
    big = np.nonzero(sizes > 400)[0] + 1
    hole = ndimage.binary_dilation(np.isin(lab2, big), iterations=3) & (d < 70)
    bgreg |= hole
alpha = np.ones((H, W))
alpha[bgreg] = np.clip((d[bgreg] - 13) / 57.0, 0, 1)
alpha = np.clip(ndimage.gaussian_filter(alpha, 0.9), 0, 1)
# desmezclar: color = (pix - (1-a)*bg) / a
a3 = np.maximum(alpha, 1e-3)[..., None]
col = np.where(alpha[..., None] > 0.02, (im - (1 - a3) * bg) / a3, im)
rgba = np.dstack([np.clip(col, 0, 255), alpha * 255]).astype(np.uint8)
img = Image.fromarray(rgba, "RGBA")

# encuadre: escala y coloca la línea de ojos en eye_out
S = int(round(W * scale))
img = img.resize((S, S), Image.LANCZOS)
top = int(round(eye_src * scale - eye_out))
left = (S - 512) // 2
canvas = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
canvas.paste(img.crop((left, top, left + 512, top + 512)), (0, 0))
canvas.save(out, optimize=True)
print(out, "alpha bbox", canvas.getchannel("A").getbbox())
