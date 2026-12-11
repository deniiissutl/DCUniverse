#!/bin/sh
# Prepara la carpeta publico/ con SOLO lo que se publica en la web:
# el Hub (index.html, personajes.html, 404.html), Imagenes/, juegos/, videos/
# más los archivos de configuración del hosting. Las fuentes de Godot
# (fuentes/), Instrucciones/ y los prototipos *_dcu_nv.html no se suben.
#
# Uso (Netlify, Cloudflare Pages y Azure lo ejecutan solos como comando de build):
#   sh scripts/preparar_web.sh              -> para Netlify / Azure / Vercel
#   sh scripts/preparar_web.sh cloudflare   -> para Cloudflare Pages (subida manual)
# En los builds de Cloudflare Pages se detecta solo (variable CF_PAGES=1).
#
# Cloudflare Pages rechaza archivos de más de 25 MiB: en ese caso los archivos
# grandes (index.wasm ~38 MiB) se publican comprimidos como .gz y la página del
# juego los descomprime en el navegador (ver fuentes/batman-godot/web/shell.html).
set -eu

cd "$(dirname "$0")/.."
SALIDA=publico
LIMITE=26214400   # 25 MiB en bytes

DESTINO=general
if [ "${1:-}" = "cloudflare" ] || [ "${CF_PAGES:-}" = "1" ]; then
  DESTINO=cloudflare
fi

rm -rf "$SALIDA"
mkdir -p "$SALIDA"
cp index.html personajes.html 404.html _headers staticwebapp.config.json robots.txt sitemap.xml "$SALIDA"/
cp -R Imagenes juegos videos "$SALIDA"/
# Clave de IndexNow (avisa a Bing y otros buscadores de las páginas nuevas)
cp 79df7e4ef71f8b29afe2e7de418a09bd.txt "$SALIDA"/

# Archivos que superan el límite de 25 MiB de Cloudflare Pages
find "$SALIDA" -type f -size +${LIMITE}c | while read -r grande; do
  if [ "$DESTINO" = "cloudflare" ]; then
    gzip -9 -n -f "$grande"             # deja solo grande.gz
    tam=$(wc -c < "$grande.gz" | tr -d ' ')
    if [ "$tam" -gt "$LIMITE" ]; then
      echo "ERROR: $grande.gz sigue pesando $tam bytes (> 25 MiB)." >&2
      exit 1
    fi
    echo "Comprimido para Cloudflare: $grande.gz ($tam bytes)"
  else
    echo "Aviso: $grande pesa más de 25 MiB (válido en Netlify/Azure; para Cloudflare usa: sh scripts/preparar_web.sh cloudflare)"
  fi
done

echo "Web lista en $SALIDA/ (destino: $DESTINO)"
