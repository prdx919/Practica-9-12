#!/bin/sh
set -eu

TARGET_DB="${PGDATABASE:-uif_db}"
ADMIN_DB="postgres"
BASE_DIR="${BASE_DIR:-/workspace/practica9-12}"

echo "======================================================================"
echo "[1/4] Reiniciando base de datos '${TARGET_DB}' desde cero (DROP + CREATE)..."
echo "======================================================================"

psql -v ON_ERROR_STOP=1 -d "${ADMIN_DB}" <<SQL
SELECT pg_terminate_backend(pid)
FROM pg_stat_activity
WHERE datname = '${TARGET_DB}' AND pid <> pg_backend_pid();

DROP DATABASE IF EXISTS "${TARGET_DB}";
CREATE DATABASE "${TARGET_DB}" ENCODING 'UTF8';
SQL

echo "[2/4] Cargando esquema base normalizado y datos iniciales (01_uif_base.sql)..."
psql -v ON_ERROR_STOP=1 -q -d "${TARGET_DB}" -f "${BASE_DIR}/init/01_uif_base.sql"

echo "[3/4] Ejecutando migraciones numeradas en orden..."
for mig in "${BASE_DIR}"/migraciones/*.sql; do
    echo "  -> Aplicando $(basename "${mig}")"
    psql -v ON_ERROR_STOP=1 -q -d "${TARGET_DB}" -f "${mig}"
done

echo "[4/4] Verificando conteo de renglones por tabla en '${TARGET_DB}':"
psql -v ON_ERROR_STOP=1 -d "${TARGET_DB}" <<'SQL'
SELECT
    t.table_name AS tabla,
    (xpath('/row/cnt/text()',
           query_to_xml(format('SELECT COUNT(*) AS cnt FROM public.%I', t.table_name), false, true, '')))[1]::text::bigint AS renglones
FROM information_schema.tables t
WHERE t.table_schema = 'public'
  AND t.table_type = 'BASE TABLE'
ORDER BY t.table_name;
SQL

echo ">>> Reconstruccion completa de '${TARGET_DB}' finalizada sin errores."
