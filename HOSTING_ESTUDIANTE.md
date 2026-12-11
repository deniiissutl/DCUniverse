# Ventajas de estudiante (2026) y cómo publicar DC Universe en un dominio propio

Resumen práctico para sacar el Hub (`index.html`) y *Batman: Gotham 2012* (build web de Godot 4, **Thread Support desactivado**) de GitHub Pages a un hosting real con dominio propio.

> Investigado en diciembre de 2026. Las ofertas de estudiante cambian por país y por fecha: **antes de reclamar nada, comprueba la condición en la página oficial** ([education.github.com/pack](https://education.github.com/pack)). Las cifras marcadas con *≈* son orientativas.

---

## 1. Lo que pesa la web (y por qué importa)

| Archivo | Tamaño | Nota |
|---|---|---|
| `juegos/batman/index.wasm` | **37,7 MiB** | Motor de Godot. Comprimido en gzip: **9,6 MiB** |
| `juegos/batman/index.pck` | 18,2 MiB | Datos del juego |
| `Imagenes/` | ≈ 23 MB | Pósteres, retratos y capturas |
| Total publicado (`publico/`) | ≈ 79 MB | Sin `fuentes/` (código de Godot), que no se sube |

- La primera partida de cada jugador descarga ≈ 56 MB (≈ 30 MB si el hosting comprime). Después el navegador solo revalida (respuestas 304).
- **Cloudflare Pages no acepta archivos de más de 25 MiB.** `index.wasm` lo supera, así que el proyecto ya incluye la solución: en Cloudflare se publica `index.wasm.gz` y la página del juego lo descomprime en el navegador (ver sección 5).
- Como el juego se exporta **sin hilos**, no necesita las cabeceras COOP/COEP (`SharedArrayBuffer`). Funciona en cualquier hosting estático normal.

---

## 2. GitHub Student Developer Pack

### Requisitos
- Tener **13 años o más** y estar **matriculado** en un programa que otorgue título (universidad, FP, bachillerato…).
- Una **cuenta personal de GitHub** (la tuya: `deniiissutl`).
- Poder demostrar que estudias **ahora**: correo del centro y/o un documento con fecha.
- Profesores y personal no pueden pedirlo (tienen su propio programa).

### Pasos
1. En GitHub: **Settings → Emails** → añade y **verifica tu correo académico** (si tu centro te da uno). Ayuda mucho, pero no es obligatorio.
2. **Settings → Billing and plans → Payment information**: pon tu **nombre completo tal y como aparece en tu documento de estudiante** (no hace falta tarjeta). Si no coincide, suelen rechazarlo.
3. Entra en <https://education.github.com/pack> → **Sign up for Student Developer Pack** → *Student*.
4. Elige tu centro, el correo académico y sube la prueba con la cámara: **carné de estudiante con fecha del curso actual**, **matrícula**, **horario** o **expediente**. Que se vea nítido, con tu nombre, el centro y la fecha.
5. Hazlo **sin VPN** y, si puedes, desde la red o la ubicación del centro: GitHub compara la ubicación con la del centro.
6. La aprobación tarda de horas a unos días. Algunas ventajas aparecen **hasta 72 h después** de aprobarlo.
7. La verificación dura **2 años**; después hay que volver a validar.

**Motivos típicos de rechazo:** foto borrosa, documento sin fecha o de un curso pasado, nombre distinto al de la cuenta, o un correo académico que ya usó otra cuenta de GitHub.

---

## 3. Dominios gratis del Pack (y el ojo con la renovación)

| Oferta | Qué da | Al renovar |
|---|---|---|
| **Name.com** | 1 dominio gratis **el primer año**, a elegir entre más de 25 extensiones (`.dev`, `.app`, `.live`, `.studio`, `.software`…) + *Domain Safe* | Precio normal del registrador. *≈* `.dev`/`.app`: 15–20 USD/año |
| **Namecheap** | Dominio **`.me`** gratis 1 año (+ certificado SSL) | Precio normal. *≈* `.me`: 15–25 USD/año |
| **.TECH** (get.tech) | 1 dominio **`.tech`** estándar gratis 1 año | Suele ser **la renovación más cara** (*≈* 40–60 USD/año) |

### Cómo evitar sustos
- Los tres son **gratis solo el primer año**. Antes de elegir, mira el precio de **renovación** de esa extensión en la web del registrador (no el precio de oferta).
- Para un proyecto que quieres mantener: **`.dev` o `.app` (Name.com) o `.me` (Namecheap)** salen más baratos al renovar que `.tech`.
- Al registrarlo: **desactiva la renovación automática** o pon un recordatorio un mes antes del vencimiento. Si no quieres renovar, deja caducar el dominio sin más; si quieres seguir, renueva o transfiérelo (por ejemplo a Cloudflare Registrar, que cobra a precio de coste).
- Activa la **protección de privacidad WHOIS** (normalmente incluida) para que no se publiquen tus datos.
- `.dev` y `.app` **obligan a HTTPS**: no es problema, todos los hostings de abajo dan certificado gratis.

---

## 4. Dónde alojar la web (alternativas a GitHub Pages)

| Hosting | Precio | Ancho de banda | Límite por archivo | Dominio propio | Para este proyecto |
|---|---|---|---|---|---|
| **Cloudflare Pages** | Gratis | **Ilimitado** | **25 MiB** (resuelto con `.wasm.gz`) | Sí, HTTPS gratis | ⭐ **Recomendado** |
| **Netlify** (Free) | Gratis | ≈ 15 GB/mes (300 créditos; si se acaban, **el sitio se pausa** hasta el mes siguiente) | Sin límite duro | Sí, HTTPS gratis | El más fácil de montar |
| **Azure Static Web Apps** (plan Free) | Gratis (no gasta crédito) | **100 GB/mes** | Sin límite por archivo; 250 MB por app | 2 dominios, HTTPS gratis | Buena alternativa |
| **Vercel** (Hobby) | Gratis | Generoso | Despliegues de hasta 100 MB | Sí | Solo uso **no comercial**; vamos justos de tamaño |
| GitHub Pages (actual) | Gratis | ≈ 100 GB/mes (blando) | 100 MB | Sí | Funciona, pero lo que quieres es salir de aquí |

### Créditos cloud para estudiantes
- **Azure for Students**: **100 USD** de crédito **sin tarjeta**, válidos 12 meses y renovables cada año mientras sigas siendo estudiante (una cuenta por persona). Para esta web **no hace falta gastar crédito**: Static Web Apps tiene plan **Free**. El crédito sirve si un día añades un backend (por ejemplo guardar partidas o puntuaciones en línea).
- Otras nubes del Pack (DigitalOcean, Heroku, etc.) dan créditos para servidores, pero **una web estática no los necesita**; son más complicadas y pueden cobrar cuando se acaba el crédito.
- **itch.io** (sin Pack, gratis) es un buen escaparate extra para el juego: acepta builds web de Godot directamente.

### Recomendación para tu caso
1. **Cloudflare Pages** para el Hub y el juego: ancho de banda ilimitado (el juego pesa ≈ 56 MB por jugador nuevo y no te preocupa que se haga popular), HTTPS gratis y despliegue automático en cada `git push`.
2. **Dominio**: el de **Name.com** (`.dev` o `.app`) o el **`.me` de Namecheap**, gestionando el DNS desde Cloudflare.
3. Plan B sin tocar nada: **Netlify** (ya configurado con `netlify.toml`).

---

## 5. Qué se ha preparado en el repositorio

| Archivo | Para qué |
|---|---|
| `scripts/preparar_web.sh` | Genera `publico/` solo con lo que se publica (Hub, `Imagenes/`, `juegos/`, configuración). En Cloudflare (o con `sh scripts/preparar_web.sh cloudflare`) comprime en `.gz` los archivos de más de 25 MiB |
| `_headers` | Cabeceras para Cloudflare Pages y Netlify: tipo MIME `application/wasm`, revalidación del motor, caché de una semana en `Imagenes/` y cabeceras de seguridad |
| `netlify.toml` | Netlify: comando de build y carpeta `publico` |
| `staticwebapp.config.json` | Azure Static Web Apps: tipos MIME (`.wasm`, `.pck`, `.jfif`), cabeceras y página 404 |
| `404.html` | Página de error propia (además, en Cloudflare evita que una ruta inexistente devuelva el Hub con código 200) |
| `fuentes/batman-godot/web/shell.html` y `juegos/batman/index.html` | Si `index.wasm` no existe, descargan `index.wasm.gz` y lo descomprimen en el navegador (`DecompressionStream`). En los demás hostings no cambia nada. Probado en local en los dos modos |

**Rutas:** todo el Hub y el juego usan **rutas relativas** (`Imagenes/...`, `juegos/batman/index.html`, `../../index.html`), así que funcionan igual en `https://tu-dominio/` que en `https://deniiissutl.github.io/DCUniverse/`. Los únicos enlaces absolutos son externos (Google Fonts y el repositorio de GitHub).

**Al exportar una versión nueva desde Godot** no hay que hacer nada extra: el respaldo `.gz` está en el shell (`web/shell.html`) y el script de build lo comprime solo.

---

## 6. Pasos exactos: Cloudflare Pages + tu dominio

### A. Publicar la web
1. Crea una cuenta gratis en <https://dash.cloudflare.com>.
2. **Workers & Pages → Create → Pages → Connect to Git** → autoriza GitHub → elige **`deniiissutl/DCUniverse`**.
3. Configuración del build:
   - **Production branch:** `main`
   - **Framework preset:** `None`
   - **Build command:** `sh scripts/preparar_web.sh`
   - **Build output directory:** `publico`
4. **Save and Deploy**. En 1–3 minutos tendrás la web en `https://<nombre>.pages.dev`. Abre el Hub y pulsa **Jugar ahora** para comprobarlo.
5. A partir de aquí, **cada `git push` a `main` vuelve a publicar** la web sola.

*Sin conectar GitHub (subida manual):* ejecuta `sh scripts/preparar_web.sh cloudflare` en Git Bash y arrastra la carpeta `publico` en **Create → Pages → Upload assets**.

### B. Conseguir el dominio
1. Con el Pack aprobado, entra en <https://education.github.com/pack/offers>, busca **Name.com** (o **Namecheap**) y pulsa *Get access*.
2. Busca el nombre (por ejemplo `dcuniverse-nv.dev`), comprueba que aparece a **0 €** y el precio de renovación, y regístralo.
3. En el panel del registrador: **desactiva la renovación automática** (o anota la fecha) y deja activada la privacidad WHOIS.

### C. Enlazar el dominio con Cloudflare
1. En Cloudflare: **Add a domain** → escribe tu dominio → plan **Free**.
2. Cloudflare te da **dos nameservers** (`xxx.ns.cloudflare.com`). En Name.com/Namecheap → *Nameservers* → **Custom DNS** → pega esos dos y guarda. Tarda de minutos a 24 h.
3. Cuando el dominio aparezca como **Active**: **Workers & Pages → tu proyecto → Custom domains → Set up a custom domain** → añade `tudominio.dev` y después `www.tudominio.dev`. Cloudflare crea los registros DNS y el certificado HTTPS solo.
4. Opcional: en **Rules → Redirect Rules** redirige `www` al dominio sin `www` (o al revés) para tener una única dirección.

---

## 7. Alternativas, paso a paso

### Netlify
1. <https://app.netlify.com> → **Add new site → Import an existing project → GitHub** → `DCUniverse`.
2. Lee `netlify.toml` solo (build `sh scripts/preparar_web.sh`, publica `publico`). **Deploy**.
3. **Domain management → Add a domain**:
   - Opción fácil: usa los **nameservers de Netlify DNS** en tu registrador.
   - O mantén tu DNS: `ALIAS`/`ANAME` del dominio raíz a `<sitio>.netlify.app` (o `A` a `75.2.60.5`) y `CNAME` de `www` a `<sitio>.netlify.app`.
4. HTTPS: **Verify DNS → Provision certificate** (automático).

### Azure Static Web Apps (con Azure for Students)
1. Activa <https://azure.microsoft.com/free/students> con tu correo académico (sin tarjeta).
2. Portal de Azure → **Create a resource → Static Web App** → plan **Free** → origen **GitHub** → `DCUniverse`, rama `main` → preset **Custom**.
3. Azure añade un workflow en `.github/workflows/`. Edítalo para que, antes del paso de despliegue, ejecute `sh scripts/preparar_web.sh`, y en el paso de despliegue pon `app_location: "publico"`, `skip_app_build: true` y `output_location: ""`.
4. **Custom domains → Add**: `CNAME` de `www` a `<app>.azurestaticapps.net`; para el dominio raíz, validación `TXT` + registro `ALIAS`/`ANAME`.

### Qué hacer con GitHub Pages
- Puedes dejarlo activo como copia (sigue funcionando: las rutas son relativas), o desactivarlo en **Settings → Pages**.
- Actualiza el enlace de la web en la descripción del repositorio y en el README con tu dominio nuevo.

---

## Fuentes
- GitHub Education — Student Developer Pack y ofertas: <https://education.github.com/pack>, <https://education.github.com/pack/offers>
- Name.com — alta con el Student Developer Pack: <https://www.name.com/support/articles/360036364834-signing-up-for-github-student-developer-pack>
- Azure for Students: <https://azure.microsoft.com/free/students/>
- Azure Static Web Apps — cuotas: <https://learn.microsoft.com/azure/static-web-apps/quotas>
- Vercel — límites: <https://vercel.com/docs/limits>
- Netlify — plan gratuito por créditos (2026): <https://netli.fyi/blog/netlify-free-plan-limits-2026>
- Límite de 25 MiB por archivo en Cloudflare Pages y builds de Godot: <https://convika.com/compare/cloudflare-pages-limits/>, <https://github.com/godotengine/godot-proposals/issues/12208>
