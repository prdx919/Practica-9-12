#!/bin/sh
set -eu

BASE_DIR="${BASE_DIR:-/workspace/practica9-12}"
TARGET_DB="${PGDATABASE:-uif_db}"

echo "######################################################################"
echo "# PRACTICAS 9, 10, 11 Y 12 - EJECUCION AUTOMATIZADA DE UN SOLO COMANDO"
echo "######################################################################"

# 1. Crear la base desde cero, con vistas, índices, disparadores y procedimientos
#    (Ejercicio 2.1 pide ejecutarlo dos veces seguidas para demostrar idempotencia)
echo ""
echo ">>> [PASO 1A] Primera corrida de reconstruccion desde cero..."
BASE_DIR="${BASE_DIR}" sh "${BASE_DIR}/scripts/reset_and_build.sh"

echo ""
echo ">>> [PASO 1B] Segunda corrida consecutiva desde cero (Ejercicio 2.1)..."
BASE_DIR="${BASE_DIR}" sh "${BASE_DIR}/scripts/reset_and_build.sh"

# 2. Ejecutar cada consulta de la Parte 3 y mostrar la pregunta y el resultado, en orden
echo ""
echo "######################################################################"
echo "# [PASO 2] EJECUTANDO LAS 27 CONSULTAS DE LA PARTE 3 EN ORDEN"
echo "######################################################################"
for qfile in "${BASE_DIR}"/consultas/*.sql; do
    qname="$(basename "${qfile}")"
    tema="$(grep '^-- Tema:' "${qfile}" | sed 's/^-- Tema: //')"
    pregunta="$(grep '^-- Pregunta:' "${qfile}" | sed 's/^-- Pregunta: //')"
    echo ""
    echo "======================================================================"
    echo "Archivo : ${qname}"
    echo "Tema    : ${tema}"
    echo "Pregunta: ${pregunta}"
    echo "======================================================================"
    psql -v ON_ERROR_STOP=1 -P pager=off -d "${TARGET_DB}" -f "${qfile}"
done

# 3. Ejecutar las pruebas automatizadas (Vistas, Lote y Parte 4: Disparadores, Procedimientos y Permisos)
#    Termina con código de error distinto de 0 si cualquier prueba falla (ON_ERROR_STOP=1)
echo ""
echo "######################################################################"
echo "# [PASO 3] EJECUTANDO PRUEBAS DE VISTAS, LOTE Y PARTE 4 (TRIGGERS/SP)"
echo "######################################################################"
for tfile in "${BASE_DIR}"/pruebas/*.sql; do
    echo ""
    echo ">>> Ejecutando bateria de pruebas: $(basename "${tfile}")"
    psql -v ON_ERROR_STOP=1 -P pager=off -d "${TARGET_DB}" -f "${tfile}"
done

echo ""
echo "######################################################################"
echo "# PROCESO COMPLETO FINALIZADO SIN ERRORES (EXIT CODE 0)"
echo "######################################################################"
