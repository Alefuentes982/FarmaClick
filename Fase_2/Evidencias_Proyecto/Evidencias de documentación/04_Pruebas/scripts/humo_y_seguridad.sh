#!/usr/bin/env bash
# Pruebas de humo, integración y seguridad de FarmaClick: módulo administrativo y tienda en línea (HU-58).
#
# Dónde se ejecuta: en TU computador, en Git Bash, desde la carpeta del repositorio. No dentro de una VM.
# Uso:
#   bash pruebas/seguridad/humo_y_seguridad.sh <URL_BASE> [archivo_resultado.txt]
#     Local (docker compose up):  bash pruebas/seguridad/humo_y_seguridad.sh http://localhost:5173
#     Dev:                         bash pruebas/seguridad/humo_y_seguridad.sh http://155.181.171.118
#     Producción:                  bash pruebas/seguridad/humo_y_seguridad.sh https://farmaclick-medifarm.duckdns.org
#
# Cuentas: por defecto las de desarrollo local. En dev y producción define antes, en la misma ventana de Git Bash:
#   export ADMIN_CORREO=... ADMIN_CLAVE=... VEND_CORREO=... VEND_CLAVE=... CLIENTE_CORREO=... CLIENTE_CLAVE=...
# Las claves no se escriben en ningún archivo: solo viven en esa ventana.
#
# PROBAR_LIMITE=1 agrega CP-SEG-29 (21 ingresos fallidos seguidos para ver el bloqueo). Bloquea el ingreso de clientes
# desde tu IP por 15 minutos: córrelo al final.
# Requiere curl. jq es opcional (sin jq se usa sed para leer el token).
set -u
URL=${1:-http://localhost:5173}; URL=${URL%/}
SALIDA=${2:-}
ADMIN_CORREO=${ADMIN_CORREO:-admin@farmaclick.local}; ADMIN_CLAVE=${ADMIN_CLAVE:-Admin12345}
VEND_CORREO=${VEND_CORREO:-vendedor@farmaclick.local}; VEND_CLAVE=${VEND_CLAVE:-Vendedor12345}
CLIENTE_CORREO=${CLIENTE_CORREO:-}; CLIENTE_CLAVE=${CLIENTE_CLAVE:-}
ok=0; mal=0; info=0
[ -n "$SALIDA" ] && exec > >(tee "$SALIDA") 2>&1

prueba() { # prueba <id> <descripción> <código esperado> <código obtenido>
  if [ "$3" = "$4" ]; then echo "  [OK]    $1 $2 (HTTP $4)"; ok=$((ok+1)); else echo "  [FALLA] $1 $2 (esperado $3, obtenido $4)"; mal=$((mal+1)); fi
}
prueba_no() { # prueba_no <id> <descripción> <código que NO debe salir> <código obtenido>
  if [ "$3" != "$4" ]; then echo "  [OK]    $1 $2 (HTTP $4)"; ok=$((ok+1)); else echo "  [FALLA] $1 $2 (no debía responder $3)"; mal=$((mal+1)); fi
}
cumple() { # cumple <id> <descripción> <0 si cumple>
  if [ "$3" = "0" ]; then echo "  [OK]    $1 $2"; ok=$((ok+1)); else echo "  [FALLA] $1 $2"; mal=$((mal+1)); fi
}
codigo() { curl -s -o /dev/null -w "%{http_code}" "$@"; }
leer_token() { if command -v jq >/dev/null; then jq -r '.access_token // empty'; else sed -n 's/.*"access_token":"\([^"]*\)".*/\1/p'; fi; }
token() { curl -s -X POST "$URL/api/auth/login" -H 'Content-Type: application/json' -d "{\"correo\":\"$1\",\"password\":\"$2\"}" | leer_token; }
token_cliente() { curl -s -X POST "$URL/api/tienda/cuenta/ingreso" -H 'Content-Type: application/json' -d "{\"correo\":\"$1\",\"password\":\"$2\"}" | leer_token; }

echo "== FarmaClick · pruebas sobre $URL · $(date '+%d-%m-%Y %H:%M')"
echo "-- Humo"
prueba CP-INT-01 "API viva /api/health" 200 "$(codigo "$URL/api/health")"
prueba CP-INT-02 "Base de datos /api/health/db" 200 "$(codigo "$URL/api/health/db")"
prueba CP-INT-09 "Tienda: catálogo público sin sesión" 200 "$(codigo "$URL/api/tienda/productos")"
prueba CP-INT-10 "Tienda: comunas con costo de despacho" 200 "$(codigo "$URL/api/tienda/comunas")"

echo "-- Autenticación del personal"
prueba CP-SEG-01 "Login con clave incorrecta" 401 "$(codigo -X POST "$URL/api/auth/login" -H 'Content-Type: application/json' -d "{\"correo\":\"$ADMIN_CORREO\",\"password\":\"incorrecta\"}")"
prueba CP-SEG-02 "Login con correo inválido (validación)" 400 "$(codigo -X POST "$URL/api/auth/login" -H 'Content-Type: application/json' -d '{"correo":"no-es-correo","password":"x"}')"
prueba CP-SEG-03 "Ruta protegida sin token" 401 "$(codigo "$URL/api/inventario/stock")"
prueba CP-SEG-04 "Token falso" 401 "$(codigo -H 'Authorization: Bearer abc.def.ghi' "$URL/api/inventario/stock")"
TA=$(token "$ADMIN_CORREO" "$ADMIN_CLAVE"); TV=$(token "$VEND_CORREO" "$VEND_CLAVE")
if [ -n "$TA" ]; then echo "  [OK]    CP-INT-03 Login del Administrador"; ok=$((ok+1)); else echo "  [FALLA] CP-INT-03 Login del Administrador (revisa ADMIN_CORREO y ADMIN_CLAVE)"; mal=$((mal+1)); fi

echo "-- Autorización por rol"
prueba CP-INT-04 "Admin: /api/auth/me" 200 "$(codigo -H "Authorization: Bearer $TA" "$URL/api/auth/me")"
prueba CP-INT-05 "Admin: stock" 200 "$(codigo -H "Authorization: Bearer $TA" "$URL/api/inventario/stock")"
prueba CP-INT-06 "Admin: dashboard" 200 "$(codigo -H "Authorization: Bearer $TA" "$URL/api/dashboard/resumen")"
prueba CP-INT-07 "Admin: usuarios" 200 "$(codigo -H "Authorization: Bearer $TA" "$URL/api/usuarios")"
prueba CP-INT-11 "Admin: cola de pedidos web" 200 "$(codigo -H "Authorization: Bearer $TA" "$URL/api/pedidos/web")"
if [ -n "$TV" ]; then
  prueba CP-SEG-05 "Vendedor NO accede a usuarios" 403 "$(codigo -H "Authorization: Bearer $TV" "$URL/api/usuarios")"
  prueba CP-SEG-06 "Vendedor NO registra ajustes de inventario" 403 "$(codigo -X POST -H "Authorization: Bearer $TV" -H 'Content-Type: application/json' -d '{}' "$URL/api/inventario/ajustes")"
  prueba CP-INT-08 "Vendedor: turno de caja" 200 "$(codigo -H "Authorization: Bearer $TV" "$URL/api/pos/turno")"
else
  echo "  [INFO]  CP-SEG-05/06 y CP-INT-08 omitidas: no se pudo ingresar como Vendedor (revisa VEND_CORREO y VEND_CLAVE)"; info=$((info+1))
fi

echo "-- Tienda en línea (HU-58)"
CAT=$(curl -s "$URL/api/tienda/productos?limit=48")
echo "$CAT" | grep -qiE '"(costo|costo_neto|costo_promedio|margen|porcentaje_margen)"'; cumple CP-SEG-20 "El catálogo público no expone costos ni márgenes" "$([ $? -eq 0 ] && echo 1 || echo 0)"
prueba CP-SEG-21 "Checkout sin sesión de cliente" 401 "$(codigo -X POST "$URL/api/tienda/pedidos" -H 'Content-Type: application/json' -d '{}')"
prueba CP-SEG-22 "Mis pedidos sin sesión de cliente" 401 "$(codigo "$URL/api/tienda/pedidos")"
prueba CP-SEG-23 "Pago Webpay sin sesión de cliente" 401 "$(codigo -X POST "$URL/api/tienda/pagos/webpay/iniciar" -H 'Content-Type: application/json' -d '{}')"
prueba CP-SEG-24 "Un usuario del personal no entra como cliente" 403 "$(codigo -H "Authorization: Bearer $TA" "$URL/api/tienda/cuenta/yo")"
prueba_no CP-SEG-25 "Retorno de Webpay con token inventado no rompe la API" 500 "$(codigo "$URL/api/tienda/pagos/webpay/retorno?token_ws=token-inventado")"
prueba CP-SEG-26 "Cotizar un carrito con datos inválidos" 400 "$(codigo -X POST "$URL/api/tienda/carrito/cotizar" -H 'Content-Type: application/json' -d '{"items":[{"producto_id":"x","cantidad":-5}]}')"
if [ -n "$CLIENTE_CORREO" ] && [ -n "$CLIENTE_CLAVE" ]; then
  TC=$(token_cliente "$CLIENTE_CORREO" "$CLIENTE_CLAVE")
  if [ -n "$TC" ]; then
    prueba CP-INT-12 "Cliente: Mis pedidos con su sesión" 200 "$(codigo -H "Authorization: Bearer $TC" "$URL/api/tienda/pedidos")"
    prueba_no CP-SEG-27 "Un cliente NO entra al inventario del personal" 200 "$(codigo -H "Authorization: Bearer $TC" "$URL/api/inventario/stock")"
    prueba_no CP-SEG-28 "Un cliente NO ve la cola de pedidos del personal" 200 "$(codigo -H "Authorization: Bearer $TC" "$URL/api/pedidos/web")"
  else
    echo "  [FALLA] CP-INT-12 No se pudo ingresar como cliente (revisa CLIENTE_CORREO y CLIENTE_CLAVE)"; mal=$((mal+1))
  fi
else
  echo "  [INFO]  CP-INT-12 y CP-SEG-27/28 omitidas: define CLIENTE_CORREO y CLIENTE_CLAVE de una cuenta de cliente de prueba"; info=$((info+1))
fi

echo "-- Entradas maliciosas"
prueba CP-SEG-07 "Inyección SQL en el buscador del personal" 200 "$(codigo -G -H "Authorization: Bearer $TA" --data-urlencode "q=' OR 1=1; DROP TABLE producto; --" "$URL/api/productos")"
prueba CP-SEG-30 "Inyección SQL en el buscador de la tienda" 200 "$(codigo -G --data-urlencode "q=' OR 1=1; DROP TABLE producto; --" "$URL/api/tienda/productos")"
prueba CP-SEG-08 "Identificador inválido" 400 "$(codigo -H "Authorization: Bearer $TA" "$URL/api/productos/no-es-uuid")"

echo "-- Cabeceras de seguridad (contenedor web; en local con Vite no aplican)"
CAB=$(curl -s -I "$URL/tienda" | tr -d '\r')
for h in "X-Content-Type-Options: nosniff" "X-Frame-Options: DENY" "Referrer-Policy" "Strict-Transport-Security" "Content-Security-Policy" "Permissions-Policy"; do
  if echo "$CAB" | grep -qi "^$h"; then echo "  [OK]    CP-SEG-09 cabecera $h"; ok=$((ok+1))
  else
    case "$URL" in
      http://localhost*|http://127.0.0.1*) echo "  [INFO]  CP-SEG-09 cabecera $h no presente (normal en local: Vite no usa Nginx)"; info=$((info+1)) ;;
      *) echo "  [FALLA] CP-SEG-09 cabecera $h no presente"; mal=$((mal+1)) ;;
    esac
  fi
done
case "$URL" in
  https://*) H="http://${URL#https://}"
             prueba_no CP-SEG-31 "http redirige a https (no sirve la página en http)" 200 "$(codigo "$H/tienda")" ;;
esac

if [ "${PROBAR_LIMITE:-0}" = "1" ]; then
  echo "-- Límite de intentos de ingreso de clientes (bloquea tu IP 15 minutos)"
  ultimo=0
  for i in $(seq 1 21); do ultimo=$(codigo -X POST "$URL/api/tienda/cuenta/ingreso" -H 'Content-Type: application/json' -d '{"correo":"nadie@ejemplo.cl","password":"incorrecta"}'); done
  prueba CP-SEG-29 "El intento 21 en 15 minutos queda bloqueado" 429 "$ultimo"
fi

echo "== Resultado: $ok aprobadas, $mal fallidas, $info informativas"
[ "$mal" -eq 0 ]
