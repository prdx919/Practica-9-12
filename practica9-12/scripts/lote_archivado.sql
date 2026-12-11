\set ON_ERROR_STOP on
\pset pager off

\echo '======================================================================'
\echo 'PRUEBA 2.4: EDICION DE VALORES EN LOTE DENTRO DE UNA TRANSACCION'
\echo '======================================================================'

\echo '--- Conteos ANTES de la transaccion en lote ---'
SELECT
    (SELECT COUNT(*) FROM public.operacion_vulnerable) AS activas_antes,
    (SELECT COUNT(*) FROM public.operacion_vulnerable_historica) AS historicas_antes,
    (SELECT COUNT(*) FROM public.operacion_vulnerable WHERE estatus_auditoria = 'REVISION_SOBREPRECIO') AS en_revision_antes;

BEGIN;

-- 1. INSERT desde consulta: archivar en operacion_vulnerable_historica todas las
--    operaciones vulnerables con antigüedad previa al 2025-03-01
INSERT INTO public.operacion_vulnerable_historica (
    id_operacion, rfc, id_bien, id_notario, valor_pactado, fecha_operacion, fecha_archivado, motivo_archivo
)
SELECT
    ov.id_operacion,
    ov.rfc,
    ov.id_bien,
    ov.id_notario,
    ov.valor_pactado,
    ov.fecha_operacion,
    CURRENT_TIMESTAMP,
    'Cierre regulatorio de ejercicio: operacion anterior a 2025-03-01'
FROM public.operacion_vulnerable ov
WHERE ov.fecha_operacion < DATE '2025-03-01';

-- 2. UPDATE masivo con subconsulta: marcar para REVISION_SOBREPRECIO las operaciones
--    vigentes cuyo valor pactado duplica (> 2x) el valor comercial del bien
UPDATE public.operacion_vulnerable ov
SET estatus_auditoria = 'REVISION_SOBREPRECIO'
WHERE ov.fecha_operacion >= DATE '2025-03-01'
  AND ov.id_bien IN (
      SELECT b.id_bien
      FROM public.bien b
      WHERE ov.valor_pactado > (b.valor_comercial * 2)
  );

-- 3. DELETE con subconsulta: retirar de la tabla operativa exactamente los renglones
--    que ya quedaron respaldados en operacion_vulnerable_historica
DELETE FROM public.operacion_vulnerable
WHERE id_operacion IN (
    SELECT h.id_operacion
    FROM public.operacion_vulnerable_historica h
);

-- 4. Comprobación automática de conservación (0 renglones perdidos y 0 duplicados)
DO $$
DECLARE
    v_activas    INTEGER;
    v_historicas INTEGER;
    v_duplicados INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_activas FROM public.operacion_vulnerable;
    SELECT COUNT(*) INTO v_historicas FROM public.operacion_vulnerable_historica;
    SELECT COUNT(*) INTO v_duplicados
    FROM (
        SELECT id_operacion FROM public.operacion_vulnerable
        INTERSECT
        SELECT id_operacion FROM public.operacion_vulnerable_historica
    ) dup;

    IF v_historicas = 0 THEN
        RAISE EXCEPTION 'FALLO: La operacion de archivado no movio ningun renglon!';
    END IF;

    IF (v_activas + v_historicas) <> 200 THEN
        RAISE EXCEPTION 'FALLO DE CONSERVACION: activas (%) + historicas (%) != 200', v_activas, v_historicas;
    END IF;

    IF v_duplicados <> 0 THEN
        RAISE EXCEPTION 'FALLO DE UNICIDAD: % operaciones duplicadas entre activa e historica', v_duplicados;
    END IF;

    RAISE NOTICE 'OK [Conservacion verificada]: activas=%, historicas=%, suma_exacta=%, duplicados=%',
        v_activas, v_historicas, (v_activas + v_historicas), v_duplicados;
END
$$;

\echo '--- Conteos DESPUES de la transaccion en lote ---'
SELECT
    (SELECT COUNT(*) FROM public.operacion_vulnerable) AS activas_despues,
    (SELECT COUNT(*) FROM public.operacion_vulnerable_historica) AS historicas_despues,
    (SELECT COUNT(*) FROM public.operacion_vulnerable) + (SELECT COUNT(*) FROM public.operacion_vulnerable_historica) AS suma_total_conservada,
    (SELECT COUNT(*) FROM (SELECT id_operacion FROM public.operacion_vulnerable INTERSECT SELECT id_operacion FROM public.operacion_vulnerable_historica) x) AS duplicados,
    (SELECT COUNT(*) FROM public.operacion_vulnerable WHERE estatus_auditoria = 'REVISION_SOBREPRECIO') AS en_revision_despues;

COMMIT;
