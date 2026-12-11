\set ON_ERROR_STOP on
\pset pager off

\echo '======================================================================'
\echo 'PRUEBA 4.3 Y 4.4: PROCEDIMIENTOS ALMACENADOS Y PERMISOS (SECURITY DEFINER)'
\echo '======================================================================'

-- 1. Demostrar que rol_app YA NO PUEDE escribir directamente en transaccion (Ejercicio 4.4)
\echo '--- [1] Comprobacion de bloqueo de escritura directa para rol_app en transaccion ---'
DO $$
DECLARE
    v_denegado BOOLEAN := FALSE;
BEGIN
    EXECUTE 'SET LOCAL ROLE rol_app';
    BEGIN
        INSERT INTO public.transaccion (id_transaccion, cuenta_origen, cuenta_destino, monto, fecha_hora)
        VALUES (9500, '1869227312067828', '3703683041021228', 100.00, CURRENT_TIMESTAMP);
    EXCEPTION
        WHEN insufficient_privilege THEN
            v_denegado := TRUE;
            RAISE NOTICE 'OK [Escritura directa bloqueada a rol_app]: %', SQLERRM;
    END;
    EXECUTE 'RESET ROLE';

    IF NOT v_denegado THEN
        RAISE EXCEPTION 'FALLO: rol_app aun tiene permiso INSERT directo sobre transaccion!';
    END IF;
END
$$;

-- 2. Llamada EXITOSA a sp_registrar_transferencia_segura ejecutada como rol_app
--    Monto >= 500,000 MXN para comprobar que toca 3 tablas: transaccion, cuenta_bancaria y alerta
\echo '--- [2] Conteos y saldos ANTES de llamar sp_registrar_transferencia_segura como rol_app ---'
SELECT
    (SELECT COUNT(*) FROM public.transaccion) AS tx_antes,
    (SELECT COUNT(*) FROM public.alerta) AS alertas_antes,
    (SELECT saldo FROM public.cuenta_bancaria WHERE numero_cuenta = '1869227312067828') AS saldo_origen_antes,
    (SELECT saldo FROM public.cuenta_bancaria WHERE numero_cuenta = '3703683041021228') AS saldo_destino_antes;

SET ROLE rol_app;
CALL public.sp_registrar_transferencia_segura(9501, '1869227312067828', '3703683041021228', 600000.00);
RESET ROLE;

\echo '--- Conteos y saldos DESPUES de la llamada exitosa como rol_app ---'
SELECT
    (SELECT COUNT(*) FROM public.transaccion) AS tx_despues,
    (SELECT COUNT(*) FROM public.alerta) AS alertas_despues,
    (SELECT saldo FROM public.cuenta_bancaria WHERE numero_cuenta = '1869227312067828') AS saldo_origen_despues,
    (SELECT saldo FROM public.cuenta_bancaria WHERE numero_cuenta = '3703683041021228') AS saldo_destino_despues;

-- 3. Llamada RECHAZADA a sp_registrar_transferencia_segura (fondos insuficientes -> atomicidad garantizada)
\echo '--- [3] Llamada RECHAZADA a sp_registrar_transferencia_segura (valida rollback limpio) ---'
DO $$
DECLARE
    v_tx_antes    INTEGER;
    v_saldo_antes NUMERIC(20, 2);
    v_fallo_limpio BOOLEAN := FALSE;
BEGIN
    SELECT COUNT(*) INTO v_tx_antes FROM public.transaccion;
    SELECT saldo INTO v_saldo_antes FROM public.cuenta_bancaria WHERE numero_cuenta = '1869227312067828';

    EXECUTE 'SET LOCAL ROLE rol_app';
    BEGIN
        CALL public.sp_registrar_transferencia_segura(9502, '1869227312067828', '3703683041021228', 999999999.00);
    EXCEPTION
        WHEN raise_exception THEN
            v_fallo_limpio := TRUE;
            RAISE NOTICE 'OK [Procedimiento 1 rechazo operacion invalida]: %', SQLERRM;
    END;
    EXECUTE 'RESET ROLE';

    IF NOT v_fallo_limpio THEN
        RAISE EXCEPTION 'FALLO: sp_registrar_transferencia_segura debio rechazar monto excesivo.';
    END IF;

    IF (SELECT COUNT(*) FROM public.transaccion) <> v_tx_antes
       OR (SELECT saldo FROM public.cuenta_bancaria WHERE numero_cuenta = '1869227312067828') <> v_saldo_antes THEN
        RAISE EXCEPTION 'FALLO DE ATOMICIDAD: La base cambio tras una llamada rechazada!';
    END IF;
END
$$;

-- 4. Prueba del segundo procedimiento: sp_escalar_alerta_a_expediente (exitosa y rechazada)
\echo '--- [4] Prueba de sp_escalar_alerta_a_expediente (llamada exitosa y rechazada) ---'
DO $$
DECLARE
    v_id_alerta_nueva INTEGER;
    v_id_alerta_baja  INTEGER;
    v_exp_antes       INTEGER;
    v_exp_despues     INTEGER;
    v_rechazada       BOOLEAN := FALSE;
BEGIN
    SELECT id_alerta INTO v_id_alerta_nueva
    FROM public.alerta
    WHERE id_transaccion = 9501
    LIMIT 1;

    SELECT COUNT(*) INTO v_exp_antes FROM public.expediente;

    -- Llamada exitosa como rol_app sobre la alerta recién creada
    EXECUTE 'SET LOCAL ROLE rol_app';
    CALL public.sp_escalar_alerta_a_expediente(v_id_alerta_nueva, 9801, 'Fiscal Esp. Ana Sofia Mendoza');
    EXECUTE 'RESET ROLE';

    SELECT COUNT(*) INTO v_exp_despues FROM public.expediente;
    IF v_exp_despues <> (v_exp_antes + 1) THEN
        RAISE EXCEPTION 'FALLO: sp_escalar_alerta_a_expediente no inserto el expediente 9801.';
    END IF;
    RAISE NOTICE 'OK [Procedimiento 2 exitoso]: Expediente 9801 creado para alerta % (total expedientes: % -> %).',
        v_id_alerta_nueva, v_exp_antes, v_exp_despues;

    -- Llamada rechazada: intentar escalar una alerta de riesgo Bajo (o duplicar la misma alerta)
    SELECT a.id_alerta INTO v_id_alerta_baja
    FROM public.alerta a
    WHERE a.nivel_riesgo = 'Bajo'
      AND NOT EXISTS (SELECT 1 FROM public.expediente e WHERE e.id_alerta = a.id_alerta)
    LIMIT 1;

    EXECUTE 'SET LOCAL ROLE rol_app';
    BEGIN
        IF v_id_alerta_baja IS NOT NULL THEN
            CALL public.sp_escalar_alerta_a_expediente(v_id_alerta_baja, 9802, 'Fiscal Prueba');
        ELSE
            CALL public.sp_escalar_alerta_a_expediente(v_id_alerta_nueva, 9802, 'Fiscal Prueba');
        END IF;
    EXCEPTION
        WHEN raise_exception THEN
            v_rechazada := TRUE;
            RAISE NOTICE 'OK [Procedimiento 2 rechazo alerta improcedente]: %', SQLERRM;
    END;
    EXECUTE 'RESET ROLE';

    IF NOT v_rechazada OR (SELECT COUNT(*) FROM public.expediente) <> v_exp_despues THEN
        RAISE EXCEPTION 'FALLO en rechazo de sp_escalar_alerta_a_expediente.';
    END IF;
END
$$;
