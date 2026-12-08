# Publicar una versión (HU-85)

Una versión es un estado de `main` probado en producción, con número (`1.0.0`), etiqueta de Git y nota de cambios.
Quién: el PO. Cuándo: después del paso a producción del sprint y de la aceptación del cliente.

## 1. Paso a producción
Sigue `paso-a-produccion.md` completo: respaldo, migraciones en farmaclick-prod (todas `true` en
`revisar-migraciones.sql`), Pull Request de `develop` a `main`, despliegue en verde y verificación.

## 2. Comprobar la versión desplegada
En el navegador o en Git Bash (tu computador):
```bash
curl -s https://farmaclick-medifarm.duckdns.org/api/health
```
Debe responder `{"ok":true,"version":"1.0.0"}`. Si dice otra versión, el despliegue no terminó: revisa GitHub > Actions.

## 3. Etiqueta de Git
En tu computador, en Git Bash, en la carpeta del repositorio:
```bash
git checkout main
git pull
git tag -a v1.0.0 -m "FarmaClick v1.0.0: primera versión de producción"
git push origin v1.0.0
```

## 4. Release en GitHub
GitHub > **Releases** > **Draft a new release** > **Choose a tag**: `v1.0.0` > Título `FarmaClick v1.0.0` > en la
descripción, pegar la sección `[1.0.0]` de `CHANGELOG.md` > **Publish release**.

## 5. Siguientes versiones
- Corrección sin cambios visibles: `1.0.1`. Funcionalidad nueva compatible: `1.1.0`.
- Cambiar `version` en `backend/package.json` y `frontend/package.json` (y en sus `package-lock.json`, las dos
  primeras apariciones), agregar la entrada en `CHANGELOG.md`, y repetir desde el paso 1.

## Webpay en producción
La v1.0 queda con el ambiente de **integración** de Transbank (tarjetas de prueba). Para cobrar de verdad, MediFarm
debe contratar Webpay Plus y entregar su código de comercio y su llave secreta. Entonces, solo en el `.env` de la VM de
producción: `WEBPAY_AMBIENTE=produccion`, `WEBPAY_CODIGO_COMERCIO` y `WEBPAY_LLAVE_SECRETA`, y
`docker compose up -d --force-recreate api`. Antes, una compra real de bajo monto y su anulación para validar.
