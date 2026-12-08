# FarmaClick

Sistema de gestión para farmacias con tienda en línea: abastecimiento, inventario por lotes, venta presencial con
cuadratura de caja, reportes y una tienda web con pago Webpay Plus, retiro en farmacia o despacho por comuna, todo sobre
un solo inventario. Versión actual: **1.0.0** (ver [`CHANGELOG.md`](CHANGELOG.md)).

| Capa | Tecnología | Carpeta |
|---|---|---|
| API | Node.js 22 + Express | `backend/` (módulos en `src/modules/`, compartido en `src/core/`) |
| Web | React + Vite + Bootstrap, servida por Nginx | `frontend/` (tienda en línea en `src/tienda/`; paneles, modal y avisos en `src/tienda/ui/`) |
| Base de datos | PostgreSQL 16 (Supabase en dev y prod) | `db/` |
| Despliegue | Docker, GitHub Actions → GHCR → Oracle Cloud | `.github/workflows/`, `deploy/` |

## Desarrollo local
Requisitos: Docker y Git.

```bash
docker compose up
```
- Web: http://localhost:5173 · Tienda en línea: http://localhost:5173/tienda · API: http://localhost:3000/api/health · PostgreSQL: `localhost:54329` (`postgres` / `postgres`, base `farmaclick`).
- Usuarios de desarrollo: `admin@farmaclick.local` / `Admin12345` y `vendedor@farmaclick.local` / `Vendedor12345`.
- Pruebas: `docker compose exec api npm test`. Base desde cero: `docker compose down -v`.
- Base local creada antes de las últimas migraciones (la tienda responde "Error interno del servidor"): `bash db/actualizar-local.sh` las aplica todas sin borrar datos.
- Celular y tablet: la interfaz es responsiva (puntos de corte de Bootstrap 5.3: menú de hamburguesa bajo 992 px, listados como tarjetas bajo 576 px). Para revisarla: Chrome → F12 → Ctrl+Shift+M → 360 × 800.
- El login local (`AUTH_MODE=local`) solo existe en desarrollo; la API no arranca con él si `NODE_ENV=production`.
- Correo opcional en local: crear `backend/.env` con las variables `SMTP_*` de `backend/.env.example`.

## Flujo de trabajo
- Ramas: `main` = producción, `develop` = dev/staging, `feature/<nombre>` = cada cambio, con Pull Request hacia `develop`.
- CI (`ci.yml`) en cada Pull Request: control de secretos, pruebas del backend, esquema + migraciones sobre PostgreSQL limpio y compilación del frontend.
- Push a `develop` / `main`: imágenes `linux/amd64` en GHCR (etiquetas `dev` / `prod`) y despliegue por SSH en la VM del entorno.
- Cambios de base de datos: migración nueva e idempotente en `db/migraciones/`, luego `db/generar-instalacion.sh`, y aplicarla en el SQL Editor de Supabase de cada entorno (el despliegue no toca la base).

## Configuración
- Plantillas: `backend/.env.example` (API) y `deploy/.env.example` (`.env` de cada VM, `chmod 600`).
- Secretos de GitHub Actions: `DEV_VM_HOST`, `DEV_VM_USER`, `DEV_VM_SSH_KEY`, `PROD_VM_HOST`, `PROD_VM_USER`, `PROD_VM_SSH_KEY`. Variables: `URL_DEV`, `URL_PROD`.
- Tienda en línea: `PUBLICO_URL` (dirección pública) y, en Supabase Auth de cada entorno, **URL Configuration** con esa dirección y `<PUBLICO_URL>/tienda/**` en Redirect URLs (correos de confirmación y de nueva contraseña). En local la cuenta se confirma sola y el enlace de nueva contraseña sale en `docker compose logs api`.
- Pago con Webpay Plus: `WEBPAY_*` en `backend/.env.example`. Sin configurar, usa el ambiente de integración de Transbank (tarjeta de prueba VISA 4051 8856 0044 6623, CVV 123, RUT 11.111.111-1, clave 123).
- Acceso desde redes que bloquean DuckDNS: Worker de Cloudflare (`deploy/cloudflare/`) con `WORKER_SECRETO`, ver `deploy/runbooks/acceso-cloudflare.md`.
- Correos al cliente: `SMTP_*`. Fotos de productos: Supabase Storage con `SUPABASE_SERVICE_ROLE_KEY` (bucket público `productos`, lo crea la API).
- Ningún secreto va al repositorio. `_privado/` está ignorada por Git y la CI rechaza archivos `.env` reales o credenciales.

## Operación
- Paso a producción: `deploy/runbooks/paso-a-produccion.md` (migraciones primero, después el código).
- Publicar una versión: `deploy/runbooks/publicar-version.md`. `GET /api/health` responde la versión desplegada.
- Pruebas de seguridad y rendimiento: `pruebas/LEEME.md`. Guion de demostración: `docs/demo/guion-demostracion.md`.

## Contribuir
- Una rama `feature/<nombre>` (o `fix/<nombre>`) por historia, creada desde `develop` actualizado; nunca se trabaja ni se une directo a `main`.
- Commit con el código de la historia al inicio (`HU-58: ...`). Si hay migración, va en el mismo Pull Request y se aplica en farmaclick-dev **antes** del merge.
- El Pull Request carga la plantilla `.github/pull_request_template.md`; lo revisa el otro integrante y se une con la CI en verde.
