"""Pipeline de vídeo (MP4) de Green Lantern (2012): comparativa Antes vs Ahora y reel del elenco.

Lee SOLO tools/showcase_gl/inventario.json y los PNG que ya están ahí (retratos y figuras
completas verificadas; ninguna pieza suelta). Dibuja los fotogramas con Pillow y los manda
por tubería a FFmpeg (H.264, yuv420p). No toca Godot, .tscn, .gd ni assets de producción.

    python tools/video_export/exportar_videos.py                    # 9:16, 30 fps, ambos vídeos
    python tools/video_export/exportar_videos.py --fps 60 --formato 16x9 --solo reel
    python tools/video_export/exportar_videos.py --solo-inventario  # solo validar, sin renderizar
"""
import argparse
import hashlib
import json
import shutil
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

AQUI = Path(__file__).resolve().parent
IMG = AQUI.parent / "showcase_gl"
SALIDA = AQUI / "salida"
VERDE = (47, 191, 113)
VERDE_CLARO = (125, 255, 176)
ROJO = (190, 48, 48)

# Fuera del vídeo a propósito: no son personajes o no son una figura/retrato único.
EXCLUIDOS = {
    "torre": "no es un personaje (voz de la torre de control)",
    "anillo": "objeto, no personaje",
    "cuerpo_hal_poses": "hoja de 19 poses, no un arte de personaje",
}
ROLES = {
    "hal": "Linterna de la Tierra", "hal_piloto": "Piloto de Ferris Aircraft",
    "sinestro": "Linterna de Korugar", "kilowog": "Instructor de reclutas",
    "tomar_re": "Linterna del sector 2813", "arisia": "Linterna de Graxos IV",
    "katma_tui": "Linterna de Korugar", "chp": "Linterna de Ungara",
    "gnort": "Linterna de Dkrtzl", "guardianes": "Guardianes de Oa",
    "guardian_anciano": "Guardián anciano", "salaak": "Archivista de Oa",
    "abin_sur": "Linterna caído",
}


# ---------------------------------------------------------------- inventario
def cargar_inventario(log):
    datos = json.loads((IMG / "inventario.json").read_text(encoding="utf-8"))
    hashes = {}
    retratos, cuerpos = [], []

    def validar(nombre):
        ruta = IMG / nombre
        if not ruta.exists():
            log(f"  FALTA {nombre}")
            return None
        im = Image.open(ruta)
        h = hashlib.md5(ruta.read_bytes()).hexdigest()
        dup = hashes.get(h)
        hashes.setdefault(h, nombre)
        a = "alfa" if im.mode == "RGBA" and im.getchannel("A").getextrema()[0] < 255 else "sin alfa útil"
        log(f"  {nombre:46s} {im.size[0]}x{im.size[1]} {im.mode:5s} {a}"
            + (f"  ¡DUPLICADO de {dup}!" if dup else ""))
        return None if dup else ruta

    for lista, destino in ((datos["chars"], retratos), (datos["bodies"], cuerpos)):
        for c in lista:
            cid = c["id"]
            if cid in EXCLUIDOS:
                log(f"EXCLUIDO {cid}: {EXCLUIDOS[cid]}")
                continue
            ahora = validar(c["now"])
            if not ahora:
                continue
            antes = validar(c["before"]) if c.get("before") else None
            if not c.get("before"):
                log(f"  (sin versión previa: {cid} no entra en el Antes vs Ahora)")
            destino.append({"id": cid, "char": c.get("char", cid), "name": c["name"],
                            "ahora": ahora, "antes": antes, "ref": c.get("beforeRef", "")})
    return retratos, cuerpos


# ---------------------------------------------------------------- dibujo
def fuente(tam, negrita=True):
    for f in (("segoeuib.ttf", "arialbd.ttf") if negrita else ("segoeui.ttf", "arial.ttf")):
        try:
            return ImageFont.truetype(f, tam)
        except OSError:
            pass
    return ImageFont.load_default()


class Lienzo:
    def __init__(self, ancho, alto):
        self.w, self.h = ancho, alto
        y, x = np.mgrid[0:alto, 0:ancho].astype(np.float32)
        r = np.hypot((x - ancho / 2) / ancho, (y - alto * 0.45) / alto)
        k = np.clip(1 - r * 1.35, 0, 1) ** 1.6
        fondo = np.zeros((alto, ancho, 3), np.float32)
        fondo[..., 0] = 1 + 6 * k
        fondo[..., 1] = 10 + 52 * k
        fondo[..., 2] = 6 + 28 * k
        self.fondo = Image.fromarray(fondo.astype(np.uint8), "RGB")
        vertical = ancho < alto
        self.caja = (int(ancho * (0.86 if vertical else 0.45)), int(alto * (0.46 if vertical else 0.66)))
        self.cy = int(alto * (0.50 if vertical else 0.52))
        self.y_chip = int(alto * (0.225 if vertical else 0.10))
        self.y_nombre = int(alto * (0.765 if vertical else 0.89))
        self.f_chip = fuente(max(26, ancho // 30))
        self.f_nombre = fuente(max(40, ancho // 17))
        self.f_rol = fuente(max(26, ancho // 38), False)
        self.f_titulo = fuente(max(52, ancho // 12))
        self.f_sub = fuente(max(28, ancho // 32), False)

    def texto(self, d, xy, s, f, color):
        x = xy[0] - d.textlength(s, font=f) / 2
        d.text((x + 3, xy[1] + 3), s, font=f, fill=(0, 0, 0))
        d.text((x, xy[1]), s, font=f, fill=color)

    def chip(self, d, cx, cy, s, fondo, color=(255, 255, 255)):
        f = self.f_chip
        tw = d.textlength(s, font=f)
        pad = 22
        d.rounded_rectangle((cx - tw / 2 - pad, cy, cx + tw / 2 + pad, cy + f.size + 24), 10, fill=fondo)
        d.text((cx - tw / 2, cy + 9), s, font=f, fill=color)


def quitar_fondo_negro(im):
    """Figuras con fondo negro opaco: transparenta solo el negro conectado con el borde
    (el traje oscuro del interior se conserva) y recorta al contorno."""
    mascara = im.convert("L").point(lambda v: 255 if v < 16 else 0)
    w, h = mascara.size
    for p in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1), (w // 2, 0), (w // 2, h - 1)):
        if mascara.getpixel(p) == 255:
            ImageDraw.floodfill(mascara, p, 128)
    fondo = mascara.point(lambda v: 255 if v == 128 else 0)
    alfa = fondo.point(lambda v: 255 - v).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(1.2))
    im.putalpha(alfa)
    return im.crop(alfa.point(lambda v: 255 if v > 20 else 0).getbbox())


def baldosa(ruta):
    """Imagen + aura verde detrás (derivada de su propio alfa). RGBA con margen."""
    im = Image.open(ruta).convert("RGBA")
    if im.getchannel("A").getextrema()[0] == 255:
        im = quitar_fondo_negro(im)
    m = max(im.size) // 8
    base = Image.new("RGBA", (im.width + 2 * m, im.height + 2 * m), (0, 0, 0, 0))
    base.paste(im, (m, m))
    halo = base.getchannel("A").filter(ImageFilter.GaussianBlur(m * 0.55)).point(lambda v: int(v * 0.55))
    glow = Image.new("RGBA", base.size, VERDE + (0,))
    glow.putalpha(halo)
    return Image.alpha_composite(glow, base)


def colocar(destino, tile, caja, cy, zoom, w):
    """Pega la baldosa encajada en la caja, con zoom, centrada en (w/2, cy)."""
    esc = min(caja[0] / tile.width, caja[1] / tile.height) * zoom
    t = tile.resize((max(1, int(tile.width * esc)), max(1, int(tile.height * esc))), Image.LANCZOS)
    x, y = (w - t.width) // 2, cy - t.height // 2
    destino.paste(t, (x, y), t)
    return x, y, t.width, t.height


def suave(x):
    x = min(1.0, max(0.0, x))
    return x * x * (3 - 2 * x)


# ---------------------------------------------------------------- segmentos
class Titulo:
    def __init__(self, L, linea1, linea2, dur):
        self.L, self.l1, self.l2, self.dur = L, linea1, linea2, dur

    def frame(self, t):
        L = self.L
        im = L.fondo.copy()
        d = ImageDraw.Draw(im)
        pulso = 0.5 + 0.5 * np.sin(t * 2.4)
        cy = int(L.h * 0.40)
        d.ellipse((L.w / 2 - 150, cy - 150, L.w / 2 + 150, cy + 150), outline=VERDE, width=int(10 + 4 * pulso))
        d.ellipse((L.w / 2 - 80, cy - 80, L.w / 2 + 80, cy + 80), outline=VERDE_CLARO, width=8)
        L.texto(d, (L.w / 2, int(L.h * 0.50)), self.l1, L.f_titulo, VERDE_CLARO)
        L.texto(d, (L.w / 2, int(L.h * 0.50) + L.f_titulo.size + 20), self.l2, L.f_sub, (190, 230, 205))
        return im


class Comparativa:
    """Barrido de izquierda a derecha: ANTES a la izquierda de la línea, AHORA a la derecha."""

    def __init__(self, L, p, dur):
        self.L, self.p, self.dur = L, p, dur
        self.a = baldosa(p["antes"])
        self.b = baldosa(p["ahora"])

    def frame(self, t):
        L, p = self.L, self.p
        zoom = 1.0 + 0.06 * (t / self.dur)
        prog = 1 - suave((t - 0.9) / 2.1)  # la línea viaja de derecha a izquierda: 1 -> 0
        res = L.fondo.copy()
        x, y, w, h = colocar(res, self.b, L.caja, L.cy, zoom, L.w)
        capa_a = L.fondo.copy()
        colocar(capa_a, self.a, L.caja, L.cy, zoom, L.w)
        corte = int(x + w * prog)
        if corte > x:
            res.paste(capa_a.crop((x, 0, corte, L.h)), (x, 0))
        d = ImageDraw.Draw(res, "RGBA")
        if 0.001 < prog < 0.999:
            d.rectangle((corte - 3, y, corte + 3, y + h), fill=VERDE_CLARO + (255,))
            for k in range(1, 9):
                d.rectangle((corte + 3 + (k - 1) * 3, y, corte + 3 + k * 3, y + h), fill=VERDE + (int(70 / k),))
        ahora = prog < 0.5
        L.chip(d, L.w / 2, L.y_chip, "AHORA · versión refinada" if ahora else "ANTES · versión inicial",
               VERDE if ahora else ROJO, (0, 26, 12) if ahora else (255, 255, 255))
        L.texto(d, (L.w / 2, L.y_nombre), p["name"], L.f_nombre, (235, 255, 242))
        L.texto(d, (L.w / 2, L.y_nombre + L.f_nombre.size + 10), "versión previa  →  versión actual",
                L.f_rol, (150, 200, 170))
        return res


class Retrato:
    def __init__(self, L, p, dur, cuerpo=False):
        self.L, self.p, self.dur, self.cuerpo = L, p, dur, cuerpo
        self.b = baldosa(p["ahora"])

    def frame(self, t):
        L, p = self.L, self.p
        im = L.fondo.copy()
        colocar(im, self.b, L.caja, L.cy, 1.0 + 0.07 * (t / self.dur), L.w)
        d = ImageDraw.Draw(im, "RGBA")
        L.chip(d, L.w / 2, L.y_chip, "CUERPO COMPLETO" if self.cuerpo else "RETRATO", (6, 40, 22), VERDE_CLARO)
        L.texto(d, (L.w / 2, L.y_nombre), p["name"], L.f_nombre, (235, 255, 242))
        rol = ROLES.get(p["char"], "")
        if rol:
            L.texto(d, (L.w / 2, L.y_nombre + L.f_nombre.size + 10), rol, L.f_rol, (150, 200, 170))
        return im


# ---------------------------------------------------------------- render
def renderizar(segmentos, L, fps, destino, fundido):
    inicio, t0 = [], 0.0
    for s in segmentos:
        inicio.append(t0)
        t0 += s.dur - fundido
    total = t0 + fundido
    n = int(round(total * fps))
    cmd = [shutil.which("ffmpeg"), "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24",
           "-s", f"{L.w}x{L.h}", "-r", str(fps), "-i", "-", "-c:v", "libx264", "-preset", "medium",
           "-crf", "16", "-pix_fmt", "yuv420p", "-movflags", "+faststart", "-an", str(destino)]
    proc = subprocess.Popen(cmd, stdin=subprocess.PIPE)
    negro = Image.new("RGB", (L.w, L.h))
    for i in range(n):
        T = i / fps
        res = negro
        for s, ini in zip(segmentos, inicio):
            if ini <= T < ini + s.dur:
                f = s.frame(T - ini).convert("RGB")
                res = Image.blend(res, f, suave((T - ini) / fundido))
        resto = total - T
        if resto < fundido:
            res = Image.blend(negro, res, suave(resto / fundido))
        proc.stdin.write(res.tobytes())
    proc.stdin.close()
    if proc.wait() != 0:
        sys.exit("FFmpeg falló")
    return total, n


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--formato", choices=["9x16", "16x9"], default="9x16")
    ap.add_argument("--fps", type=int, choices=[30, 60], default=30)
    ap.add_argument("--solo", choices=["comparativa", "reel"])
    ap.add_argument("--solo-inventario", action="store_true")
    a = ap.parse_args()

    SALIDA.mkdir(exist_ok=True)
    lineas = []

    def log(s):
        print(s)
        lineas.append(s)

    log("== INVENTARIO ==")
    retratos, cuerpos = cargar_inventario(log)
    pares = [p for p in retratos + cuerpos if p["antes"]]
    log(f"retratos: {len(retratos)} · cuerpos: {len(cuerpos)} · pares Antes/Ahora: {len(pares)}")
    log("pares: " + ", ".join(p["name"] + (" (cuerpo)" if p in cuerpos else "") for p in pares))
    log("sin versión previa (solo reel): " + ", ".join(p["name"] for p in retratos + cuerpos if not p["antes"]))
    if a.solo_inventario:
        (SALIDA / "inventario.log").write_text("\n".join(lineas), encoding="utf-8")
        return
    if not shutil.which("ffmpeg"):
        sys.exit("Falta FFmpeg: winget install Gyan.FFmpeg")

    W, H = (1080, 1920) if a.formato == "9x16" else (1920, 1080)
    L = Lienzo(W, H)
    sufijo = f"{a.formato}_{a.fps}fps"
    fundido = 0.4
    cierre = Titulo(L, "FAN PROJECT", "Green Lantern (2012) · sin ánimo de lucro", 2.0)

    if a.solo in (None, "comparativa"):
        seg = [Titulo(L, "GREEN LANTERN", "ANTES  vs  AHORA", 2.4)]
        seg += [Comparativa(L, p, 4.2) for p in pares] + [cierre]
        out = SALIDA / f"gl_antes_vs_ahora_{sufijo}.mp4"
        t, n = renderizar(seg, L, a.fps, out, fundido)
        log(f"OK {out} · {t:.1f} s · {n} fotogramas")
    if a.solo in (None, "reel"):
        seg = [Titulo(L, "GREEN LANTERN", "El elenco · Oa, 2007", 2.4)]
        seg += [Retrato(L, p, 2.0) for p in retratos]
        seg += [Retrato(L, p, 2.0, cuerpo=True) for p in cuerpos] + [cierre]
        out = SALIDA / f"gl_reel_elenco_{sufijo}.mp4"
        t, n = renderizar(seg, L, a.fps, out, fundido)
        log(f"OK {out} · {t:.1f} s · {n} fotogramas")
    (SALIDA / "inventario.log").write_text("\n".join(lineas), encoding="utf-8")


if __name__ == "__main__":
    main()
