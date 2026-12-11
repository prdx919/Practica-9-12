\set ON_ERROR_STOP on
\pset pager off

\echo '======================================================================'
\echo 'EJERCICIO 3.3: LABORATORIO DE RENDIMIENTO E INDICES (120,000 RENGLONES)'
\echo '======================================================================'

DROP TABLE IF EXISTS public.movimiento_auditoria_masiva;

CREATE TABLE public.movimiento_auditoria_masiva (
    id_movimiento   BIGINT PRIMARY KEY,
    rfc_monitoreado VARCHAR(13) NOT NULL,
    sector          VARCHAR(40) NOT NULL,
    divisa          CHAR(3) NOT NULL,
    monto           NUMERIC(14, 2) NOT NULL,
    nivel_riesgo    VARCHAR(15) NOT NULL,
    fecha_operacion TIMESTAMP WITHOUT TIME ZONE NOT NULL
);

\echo '--- [0] Poblando 120,000 renglones sinteticos del dominio UIF ---'
\timing on
INSERT INTO public.movimiento_auditoria_masiva (
    id_movimiento, rfc_monitoreado, sector, divisa, monto, nivel_riesgo, fecha_operacion
)
SELECT
    gs AS id_movimiento,
    'UIF' || LPAD(((gs * 37) % 15000)::TEXT, 6, '0') || 'MX1' AS rfc_monitoreado,
    (ARRAY['Bancario','Fintech','Notarial','Inmobiliario','Joyeria','Blindaje'])[1 + (gs % 6)] AS sector,
    (ARRAY['MXN','USD','EUR','CHF','CAD','GBP'])[1 + (gs % 6)] AS divisa,
    ROUND(((gs % 9500) * 105.35 + 500.00)::NUMERIC, 2) AS monto,
    CASE
        WHEN gs % 200 = 0 THEN 'Crítico'
        WHEN gs % 25 = 0  THEN 'Alto'
        WHEN gs % 5 = 0   THEN 'Medio'
        ELSE 'Bajo'
    END AS nivel_riesgo,
    TIMESTAMP '2024-01-01 00:00:00' + ((gs % 900) || ' days')::INTERVAL + ((gs % 86400) || ' seconds')::INTERVAL
FROM generate_series(1, 120000) AS gs;
\timing off

ANALYZE public.movimiento_auditoria_masiva;

SELECT COUNT(*) AS total_renglones_generados,
       pg_size_pretty(pg_relation_size('public.movimiento_auditoria_masiva')) AS tamano_tabla
FROM public.movimiento_auditoria_masiva;

\echo '--- [1] EXPLAIN ANALYZE ANTES de crear el indice (Seq Scan esperado) ---'
EXPLAIN (ANALYZE, BUFFERS)
SELECT id_movimiento, rfc_monitoreado, monto, fecha_operacion
FROM public.movimiento_auditoria_masiva
WHERE rfc_monitoreado = 'UIF004440MX1'
  AND nivel_riesgo = 'Crítico';

\echo '--- [2] Medicion de INSERT masivo de 20,000 filas SIN indice secundario ---'
\timing on
INSERT INTO public.movimiento_auditoria_masiva
SELECT
    120000 + gs,
    'UIF' || LPAD(((gs * 19) % 15000)::TEXT, 6, '0') || 'MX1',
    'Fintech', 'USD', 25000.00, 'Bajo',
    TIMESTAMP '2026-06-01 12:00:00'
FROM generate_series(1, 20000) AS gs;
\timing off

DELETE FROM public.movimiento_auditoria_masiva WHERE id_movimiento > 120000;
VACUUM ANALYZE public.movimiento_auditoria_masiva;

\echo '--- [3] Creando indice compuesto idx_mov_auditoria_rfc_riesgo y ejecutando ANALYZE ---'
CREATE INDEX idx_mov_auditoria_rfc_riesgo
    ON public.movimiento_auditoria_masiva (rfc_monitoreado, nivel_riesgo);

ANALYZE public.movimiento_auditoria_masiva;

SELECT pg_size_pretty(pg_relation_size('public.idx_mov_auditoria_rfc_riesgo')) AS tamano_indice,
       pg_relation_size('public.idx_mov_auditoria_rfc_riesgo') AS bytes_indice;

\echo '--- [4] EXPLAIN ANALYZE DESPUES de crear el indice ---'
EXPLAIN (ANALYZE, BUFFERS)
SELECT id_movimiento, rfc_monitoreado, monto, fecha_operacion
FROM public.movimiento_auditoria_masiva
WHERE rfc_monitoreado = 'UIF004440MX1'
  AND nivel_riesgo = 'Crítico';

\echo '--- [5] Consulta que NO aprovecha el indice (funcion/comodin inicial o baja selectividad) ---'
EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*), SUM(monto)
FROM public.movimiento_auditoria_masiva
WHERE LOWER(rfc_monitoreado) LIKE '%mx1';

\echo '--- [6] Costo del indice: medicion de INSERT masivo de 20,000 filas CON el indice activo ---'
\timing on
INSERT INTO public.movimiento_auditoria_masiva
SELECT
    120000 + gs,
    'UIF' || LPAD(((gs * 19) % 15000)::TEXT, 6, '0') || 'MX1',
    'Fintech', 'USD', 25000.00, 'Bajo',
    TIMESTAMP '2026-06-01 12:00:00'
FROM generate_series(1, 20000) AS gs;
\timing off

-- Limpiar los 20,000 extra para dejar exactamente 120,000 renglones reproducibles
DELETE FROM public.movimiento_auditoria_masiva WHERE id_movimiento > 120000;
ANALYZE public.movimiento_auditoria_masiva;
