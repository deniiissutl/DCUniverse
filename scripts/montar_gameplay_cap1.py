"""Monta el vídeo de gameplay del capítulo 1 de Batman: Begins para YouTube (1920x1080, 60 fps).

Uso:  python scripts/montar_gameplay_cap1.py [grabacion.mkv]
Entrada por defecto: videos/brutos/batmancap1.mkv
Salida: difusion/videos/gameplay_cap1/batman_cap1_gameplay.mp4

Empieza con el paseo por el hub y el menú del juego, sigue con el capítulo 1 entero y corta
en el rótulo de fin del capítulo 1, que se congela unos segundos más (lo que viene después ya es
el capítulo 2). Pone rótulos arriba a la derecha (sin tapar los diálogos de abajo) y añade una
pantalla final de 15 s con las llamadas a la acción. Esa pantalla deja libre la mitad derecha
para los elementos de pantalla final de YouTube.

En la grabación el hub no tiene sonido: debajo suena music_explore.ogg del juego, en bucle.
"""
import os
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONTS = os.path.join(ROOT, "fuentes", "batman-godot", "fonts")
SRC = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "videos", "brutos", "batmancap1.mkv")
OUT = os.path.join(ROOT, "difusion", "videos", "gameplay_cap1")
WORK = os.path.join(OUT, "trabajo")

# Tramos de la grabación (segundos)
INICIO = 4.0      # antes solo se ve OBS y el navegador en ventana
MENU = 58.0       # se abre el juego (menú principal); hasta aquí el hub, sin sonido
FIN = 256.5       # rótulo «Capítulo 1 completado»; en 256,7 ya sale el del capítulo 2
CONGELA = 3.0     # segundos extra con el rótulo de fin del capítulo 1 congelado
MENU_INI = 58.0   # música del menú principal para la pantalla final
FINAL = 15.0      # duración de la pantalla final
MAIN = FIN - INICIO + CONGELA
HUB = MENU - INICIO
MUSICA_HUB = os.path.join(ROOT, "fuentes", "batman-godot", "assets", "audio", "music_explore.ogg")


def t(raw):
    """Segundo de la grabación -> segundo del vídeo montado."""
    return raw - INICIO

ORO = (201, 162, 75)
CREMA = (238, 234, 224)
W, H = 1920, 1080


def fuente(nombre, tam):
    return ImageFont.truetype(os.path.join(FONTS, nombre), tam)


def caja(lineas, nombre, y0=190):
    """Rótulo semitransparente con borde dorado. lineas: [(texto, fuente, color)]."""
    pad, gap = 28, 10
    medidas = [f.getbbox(t) for t, f, _ in lineas]
    ancho = max(b[2] - b[0] for b in medidas) + pad * 2
    alto = sum(b[3] - b[1] for b in medidas) + gap * (len(lineas) - 1) + pad * 2
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    x0 = W - 48 - ancho     # y0=190: por debajo de las pistas del tutorial y el icono de sigilo
    d.rounded_rectangle((x0, y0, x0 + ancho, y0 + alto), 14, fill=(8, 8, 12, 215), outline=ORO + (255,), width=3)
    y = y0 + pad
    for (t, f, c), b in zip(lineas, medidas):
        d.text((x0 + pad - b[0], y - b[1]), t, font=f, fill=c)
        y += (b[3] - b[1]) + gap
    ruta = os.path.join(WORK, nombre)
    img.save(ruta)
    return ruta


def pantalla_final(fondo_png):
    base = Image.open(fondo_png).convert("RGB").resize((W, H))
    base = base.filter(ImageFilter.GaussianBlur(14))
    base = Image.blend(base, Image.new("RGB", (W, H), (0, 0, 0)), 0.55)
    d = ImageDraw.Draw(base)
    x = 110
    d.text((x, 150), "GRACIAS POR VER", font=fuente("Cinzel.ttf", 64), fill=ORO)
    d.text((x, 240), "Capítulo 1 completado", font=fuente("Inter-Regular.otf", 36), fill=CREMA)
    filas = [
        ("Suscríbete y dale a me gusta", "para no perderte los siguientes capítulos"),
        ("Juega gratis en el navegador", "www.dcmultiverse.app  ·  sin descargas, PC y móvil"),
        ("Apoya el proyecto", "buymeacoffee.com/deniiissutl"),
        ("Déjame tus recomendaciones", "¿qué mejorarías? Te leo en los comentarios"),
        ("El juego seguirá mejorando", "habrá nuevas versiones, mejoras y más capítulos"),
    ]
    y = 350
    for titulo, sub in filas:
        d.rectangle((x, y + 8, x + 8, y + 72), fill=ORO)
        d.text((x + 30, y), titulo, font=fuente("Inter-Bold.otf", 40), fill=(255, 255, 255))
        d.text((x + 30, y + 50), sub, font=fuente("Inter-Regular.otf", 28), fill=(224, 189, 106))
        y += 120
    d.text((x, 990), "Juego fan sin ánimo de lucro · Batman y DC son de sus dueños",
           font=fuente("Inter-Regular.otf", 22), fill=(150, 150, 150))
    ruta = os.path.join(WORK, "final.png")
    base.save(ruta)
    return ruta


def run(cmd):
    print(" ".join(cmd[:6]), "...")
    subprocess.run(cmd, check=True)


def main():
    os.makedirs(WORK, exist_ok=True)
    b, r = fuente("Inter-Bold.otf", 40), fuente("Inter-Regular.otf", 30)
    cinzel = fuente("Cinzel.ttf", 46)

    oro2 = (224, 189, 106)
    # (png, desde, hasta) en segundos del vídeo montado; t() convierte desde la grabación
    rotulos = [
        (caja([("DC MULTIVERSE", cinzel, ORO), ("El hub de mis juegos fan de DC", r, CREMA),
               ("Gratis · se juega en el navegador", r, CREMA)], "r_hub.png"), 1.0, 7.0),
        (caja([("¿Tienes ideas para el juego?", b, (255, 255, 255)),
               ("Mándalas en Recomendaciones o en los comentarios", r, oro2)], "r_ideas.png"), t(26), t(33)),
        (caja([("BATMAN: BEGINS", cinzel, ORO), ("Capítulo 1 completo · sin cortes", r, CREMA),
               ("Juego fan gratis que se juega en el navegador", r, CREMA)], "r_intro.png", y0=780), t(61), t(68)),  # abajo: no tapa la lista de capítulos
        (caja([("¿Te está gustando?", b, (255, 255, 255)),
               ("Suscríbete para ver los siguientes capítulos", r, oro2)], "r_sub.png"), t(115), t(122)),
        (caja([("Juégalo gratis", b, (255, 255, 255)),
               ("www.dcmultiverse.app", r, oro2)], "r_web.png"), t(175), t(182)),
        (caja([("Proyecto en desarrollo", b, (255, 255, 255)),
               ("Habrá mejoras y más capítulos: deja tus ideas", r, oro2),
               ("en los comentarios", r, oro2)], "r_mejoras.png"), t(225), t(233)),
    ]

    fondo = os.path.join(WORK, "menu.png")
    run(["ffmpeg", "-v", "error", "-y", "-ss", "64", "-i", SRC, "-frames:v", "1", fondo])
    final_png = pantalla_final(fondo)

    entradas = ["-ss", str(INICIO), "-t", str(FIN - INICIO), "-i", SRC,          # 0: vídeo
                "-ss", str(INICIO), "-t", str(MAIN), "-i", SRC,                  # 1: sonido (+ congelado)
                "-ss", str(MENU_INI), "-t", str(FINAL), "-i", SRC,               # 2: música del menú
                "-loop", "1", "-framerate", "60", "-t", str(FINAL), "-i", final_png,  # 3
                "-stream_loop", "-1", "-t", str(HUB), "-i", MUSICA_HUB]          # 4: música del hub
    base = 5
    for png, _, _ in rotulos:
        entradas += ["-loop", "1", "-framerate", "60", "-t", str(MAIN), "-i", png]

    f = [f"[0:v]fps=60,tpad=stop_mode=clone:stop_duration={CONGELA},"
         f"fade=t=in:st=0:d=1,fade=t=out:st={MAIN - 1.2}:d=1.2[g0]"]
    prev = "g0"
    for i, (_, a, z) in enumerate(rotulos):
        f.append(f"[{base + i}:v]format=rgba,fade=t=in:st={a}:d=0.4:alpha=1,"
                 f"fade=t=out:st={z - 0.4}:d=0.4:alpha=1[o{i}]")
        f.append(f"[{prev}][o{i}]overlay=0:0:enable='between(t,{a},{z})'[g{i + 1}]")
        prev = f"g{i + 1}"
    f.append("[3:v]fps=60,format=yuv420p,fade=t=in:st=0:d=0.8[fin]")
    f.append(f"[{prev}]format=yuv420p[gp]")
    f.append("[gp][fin]concat=n=2:v=1:a=0[v]")
    f.append(f"[4:a]volume=0.4,afade=t=in:st=0:d=1.5,afade=t=out:st={HUB - 2.5}:d=2.5,"
             f"aresample=48000,apad=whole_dur={MAIN}[mh]")
    f.append(f"[1:a]aresample=48000,afade=t=out:st={MAIN - 3.5}:d=3.5[ag]")
    f.append(f"[ag][mh]amix=inputs=2:duration=first:normalize=0,afade=t=in:st=0:d=1[a0]")
    f.append(f"[2:a]aresample=48000,afade=t=in:st=0:d=1.5,afade=t=out:st={FINAL - 2.5}:d=2.5[a1]")
    f.append("[a0][a1]concat=n=2:v=0:a=1[a]")

    salida = os.path.join(OUT, "batman_cap1_gameplay.mp4")
    run(["ffmpeg", "-v", "error", "-stats", "-y", *entradas, "-filter_complex", ";".join(f),
         "-map", "[v]", "-map", "[a]", "-c:v", "libx264", "-preset", "medium", "-crf", "18",
         "-pix_fmt", "yuv420p", "-r", "60", "-c:a", "aac", "-b:a", "192k",
         "-movflags", "+faststart", salida])
    print("Listo:", salida)


if __name__ == "__main__":
    main()
