#!/usr/bin/env bash
# =====================================================================
# SOLO DESARROLLO LOCAL (docker compose). Pone al día una base local creada antes de las últimas migraciones.
# La base del contenedor se crea una sola vez (la primera vez que se levanta el volumen pgdata); las migraciones que
# llegan después NO se aplican solas. Síntoma típico: la tienda en línea muestra "Error interno del servidor" y el
# menú sin categorías, y `docker compose logs api` dice relation "vw_stock_disponible_web" does not exist.
# Las migraciones son idempotentes: este script las aplica todas, en orden, sin borrar datos.
# Uso (Git Bash, desde la raíz del repositorio, con `docker compose up` corriendo):  bash db/actualizar-local.sh
# Alternativa que borra los datos locales y crea la base desde cero:  docker compose down -v && docker compose up
# =====================================================================
set -euo pipefail
cd "$(dirname "$0")/.."
for f in db/migraciones/*.sql; do
  echo "Aplicando $f"
  docker compose exec -T db psql -q -v ON_ERROR_STOP=1 -U postgres -d farmaclick < "$f"
done
echo "Base local al día. Reinicia la API: docker compose restart api"
