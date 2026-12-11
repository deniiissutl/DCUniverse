"""Genera la imagen para compartir (Open Graph, 1200x630) del Hub DC Universe.

Uso (desde la carpeta Universe):  python scripts/generar_imagen_compartir.py
Necesita Pillow (pip install pillow). Escribe Imagenes/Compartir/og_batman_begins.jpg
"""
import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter

import os
root = sys.argv[1] if len(sys.argv) > 1 else os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
out = sys.argv[2] if len(sys.argv) > 2 else root + "/Imagenes/Compartir/og_batman_begins.jpg"
W, H = 1200, 630
F = root + "/fuentes/batman-godot/fonts/"
GOLD = (201, 162, 75)
GOLD2 = (224, 189, 106)
INK = (238, 234, 224)
MUTE = (176, 184, 194)
STEEL = (143, 179, 196)

# Fondo: captura real de los tejados, recortada a 1200x630
bg = Image.open(root + "/Imagenes/Capturas/batman_tejados.jpg").convert("RGB")
s = max(W / bg.width, H / bg.height)
bg = bg.resize((round(bg.width * s), round(bg.height * s)), Image.LANCZOS)
x0 = (bg.width - W) // 2
bg = bg.crop((x0, 0, x0 + W, H)).filter(ImageFilter.GaussianBlur(7))

# Velo oscuro de izquierda a derecha para que el texto se lea
veil = Image.new("L", (W, H))
vd = ImageDraw.Draw(veil)
for x in range(W):
    t = x / W
    a = 245 if t < 0.45 else max(130, int(245 - (t - 0.45) / 0.55 * 115))
    vd.line([(x, 0), (x, H)], fill=a)
dark = Image.new("RGB", (W, H), (7, 8, 11))
img = Image.composite(dark, bg, veil)

# Póster a la derecha, con marco dorado
poster = Image.open(root + "/Imagenes/Posters/poster_batman.jpg").convert("RGB")
ph = 480
pw = round(poster.width * ph / poster.height)
poster = poster.resize((pw, ph), Image.LANCZOS)
px, py = W - pw - 58, (H - ph) // 2
shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
ImageDraw.Draw(shadow).rectangle([px - 6, py + 14, px + pw + 6, py + ph + 24], fill=(0, 0, 0, 190))
shadow = shadow.filter(ImageFilter.GaussianBlur(18))
img = Image.alpha_composite(img.convert("RGBA"), shadow).convert("RGB")
img.paste(poster, (px, py))
d = ImageDraw.Draw(img)
d.rectangle([px - 1, py - 1, px + pw, py + ph], outline=GOLD, width=2)

f_kicker = ImageFont.truetype(F + "Inter-Bold.otf", 22)
f_title = ImageFont.truetype(F + "Cinzel.ttf", 70)
f_sub = ImageFont.truetype(F + "Inter-Regular.otf", 25)
f_pill = ImageFont.truetype(F + "Inter-Bold.otf", 21)
f_foot = ImageFont.truetype(F + "Inter-Regular.otf", 18)

L = 64
d.text((L, 66), "DC UNIVERSE · FASE 1", font=f_kicker, fill=STEEL)
d.text((L, 112), "BATMAN:", font=f_title, fill=GOLD)
d.text((L, 192), "BEGINS", font=f_title, fill=GOLD)
d.text((L, 296), "Acción, sigilo e investigación en Gotham.", font=f_sub, fill=INK)
d.text((L, 332), "Gratis y directo en el navegador, sin descargas.", font=f_sub, fill=INK)

# Píldoras con los datos clave
x, y = L, 404
for label in ["8 capítulos", "+ Modo Libre", "PC y móvil"]:
    tw = d.textlength(label, font=f_pill)
    d.rounded_rectangle([x, y, x + tw + 36, y + 46], radius=23, outline=GOLD, width=2, fill=(20, 18, 14))
    d.text((x + 18, y + 11), label, font=f_pill, fill=GOLD2)
    x += tw + 36 + 12

d.text((L, 530), "Proyecto fan sin ánimo de lucro · Hecho con Godot 4", font=f_foot, fill=MUTE)
d.text((L, 558), "Batman y DC son propiedad de DC Comics y Warner Bros. Discovery.", font=f_foot, fill=(120, 128, 138))

os.makedirs(os.path.dirname(out), exist_ok=True)
img.save(out, "JPEG", quality=86, optimize=True, progressive=True)
print("ok", out)
