\set ON_ERROR_STOP on
\pset pager off

\echo '======================================================================'
\echo 'PRUEBA 2.2: VISTAS (REPORTE, SEGURIDAD Y ACTUALIZACION)'
\echo '======================================================================'

-- 1. Consultar vista de reporte (reunión de 4 tablas)
\echo '--- [1] Muestra de vw_reporte_expedientes_riesgo (4 tablas) ---'
SELECT num_expediente, fiscal_asignado, id_alerta, nivel_riesgo, monto_transaccion, rfc_titular_origen
FROM public.vw_reporte_expedientes_riesgo
ORDER BY monto_transaccion DESC
LIMIT 5;

-- 2. Verificar catálogo information_schema.views (is_updatable)
\echo '--- [2] Capacidad de actualizacion (is_updatable) en information_schema.views ---'
SELECT table_name AS vista, is_updatable, is_insertable_into
FROM information_schema.views
WHERE table_schema = 'public'
  AND table_name IN ('vw_reporte_expedientes_riesgo', 'vw_contribuyente_publico', 'vw_bienes_alto_valor')
ORDER BY table_name;

-- 3. Demostrar vista de seguridad con rol_consulta:
--    a) Puede leer vw_contribuyente_publico
--    b) NO puede leer la tabla base contribuyente (permission denied)
\echo '--- [3] Prueba de seguridad con rol_consulta ---'
SET ROLE rol_consulta;
SELECT rfc, actividad_economica, codigo_postal
FROM public.vw_contribuyente_publico
ORDER BY rfc
LIMIT 5;
RESET ROLE;

DO $$
DECLARE
    v_bloqueado BOOLEAN := FALSE;
BEGIN
    EXECUTE 'SET LOCAL ROLE rol_consulta';
    BEGIN
        PERFORM e_firma FROM public.contribuyente LIMIT 1;
    EXCEPTION
        WHEN insufficient_privilege THEN
            v_bloqueado := TRUE;
            RAISE NOTICE 'OK [Seguridad]: rol_consulta no pudo leer tabla base contribuyente (%).', SQLERRM;
    END;
    EXECUTE 'RESET ROLE';

    IF NOT v_bloqueado THEN
        RAISE EXCEPTION 'FALLO: rol_consulta pudo leer la tabla base contribuyente!';
    END IF;
END
$$;

-- 4. Probar UPDATE en vista actualizable (vw_bienes_alto_valor) y rechazo por CHECK OPTION / vista multi-tabla
\echo '--- [4] Prueba de UPDATE sobre vistas ---'
BEGIN;
    UPDATE public.vw_bienes_alto_valor
    SET valor_comercial = valor_comercial + 100.00
    WHERE id_bien = 1;

    SELECT id_bien, tipo_bien, valor_comercial
    FROM public.vw_bienes_alto_valor
    WHERE id_bien = 1;
ROLLBACK;

DO $$
DECLARE
    v_rechazo_check BOOLEAN := FALSE;
    v_rechazo_join  BOOLEAN := FALSE;
BEGIN
    -- Intento de violar WITH LOCAL CHECK OPTION (< 1,000,000)
    BEGIN
        UPDATE public.vw_bienes_alto_valor
        SET valor_comercial = 500.00
        WHERE id_bien = 1;
    EXCEPTION
        WHEN with_check_option_violation THEN
            v_rechazo_check := TRUE;
            RAISE NOTICE 'OK [CHECK OPTION]: Rechazado UPDATE fuera de rango en vw_bienes_alto_valor (%).', SQLERRM;
    END;

    -- Intento de UPDATE sobre vista con JOIN de 4 tablas
    BEGIN
        UPDATE public.vw_reporte_expedientes_riesgo
        SET nivel_riesgo = 'Bajo'
        WHERE num_expediente = 17;
    EXCEPTION
        WHEN feature_not_supported OR object_not_in_prerequisite_state THEN
            v_rechazo_join := TRUE;
            RAISE NOTICE 'OK [Vista JOIN no actualizable]: PostgreSQL rechazo UPDATE en vw_reporte_expedientes_riesgo (%).', SQLERRM;
    END;

    IF NOT v_rechazo_check OR NOT v_rechazo_join THEN
        RAISE EXCEPTION 'FALLO en pruebas de actualizacion de vistas.';
    END IF;
END
$$;
