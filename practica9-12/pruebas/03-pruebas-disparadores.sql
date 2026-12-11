\set ON_ERROR_STOP on
\pset pager off

\echo '======================================================================'
\echo 'PRUEBA 4.2: DISPARADORES DEL PROYECTO PROPIO (BEFORE, AFTER, DERIVADO)'
\echo '======================================================================'

-- ----------------------------------------------------------------------------
-- DISPARADOR 1 (BEFORE): trg_before_validar_transaccion_uif
-- a) Prueba en que NO debe bloquear (titulares libres de lista_bloqueados y saldo suficiente)
-- b) Prueba en que SI actua y rechaza (titular en lista_bloqueados)
-- ----------------------------------------------------------------------------
\echo '--- [1] Prueba de Disparador BEFORE en transaccion ---'
DO $$
DECLARE
    v_cta_libre_1   VARCHAR(16);
    v_cta_libre_2   VARCHAR(16);
    v_cta_bloqueada VARCHAR(16);
    v_rechazado     BOOLEAN := FALSE;
BEGIN
    SELECT cb.numero_cuenta INTO v_cta_libre_1
    FROM public.cuenta_bancaria cb
    WHERE cb.saldo > 50000.00
      AND NOT EXISTS (SELECT 1 FROM public.lista_bloqueados lb WHERE lb.rfc = cb.rfc)
    ORDER BY cb.numero_cuenta ASC
    LIMIT 1;

    SELECT cb.numero_cuenta INTO v_cta_libre_2
    FROM public.cuenta_bancaria cb
    WHERE cb.numero_cuenta <> v_cta_libre_1
      AND NOT EXISTS (SELECT 1 FROM public.lista_bloqueados lb WHERE lb.rfc = cb.rfc)
    ORDER BY cb.numero_cuenta ASC
    LIMIT 1;

    SELECT cb.numero_cuenta INTO v_cta_bloqueada
    FROM public.cuenta_bancaria cb
    WHERE EXISTS (SELECT 1 FROM public.lista_bloqueados lb WHERE lb.rfc = cb.rfc)
    ORDER BY cb.numero_cuenta ASC
    LIMIT 1;

    -- Caso A: Operación lícita permitida (no bloquea)
    INSERT INTO public.transaccion (id_transaccion, cuenta_origen, cuenta_destino, monto, fecha_hora)
    VALUES (9001, v_cta_libre_1, v_cta_libre_2, 1500.00, CURRENT_TIMESTAMP);
    RAISE NOTICE 'OK [BEFORE no bloquea]: Transferencia licita 9001 entre % y % aceptada.', v_cta_libre_1, v_cta_libre_2;

    -- Limpiar inserción de prueba
    DELETE FROM public.transaccion WHERE id_transaccion = 9001;

    -- Caso B: Operación ilícita rechazada (cuenta origen con titular bloqueado)
    BEGIN
        INSERT INTO public.transaccion (id_transaccion, cuenta_origen, cuenta_destino, monto, fecha_hora)
        VALUES (9002, v_cta_bloqueada, v_cta_libre_2, 1500.00, CURRENT_TIMESTAMP);
    EXCEPTION
        WHEN raise_exception THEN
            v_rechazado := TRUE;
            RAISE NOTICE 'OK [BEFORE actua y rechaza]: %', SQLERRM;
    END;

    IF NOT v_rechazado THEN
        RAISE EXCEPTION 'FALLO: El disparador BEFORE permitio transferir desde cuenta bloqueada %', v_cta_bloqueada;
    END IF;
END
$$;

-- ----------------------------------------------------------------------------
-- DISPARADOR 2 (AFTER AUDITORIA): trg_after_auditar_lista_bloqueados
-- a) Prueba en que actua: INSERT, UPDATE y DELETE en lista_bloqueados generan 3 eventos
-- b) Prueba en que NO actua: UPDATE sobre otra tabla o SELECT / UPDATE con 0 filas afectadas
-- ----------------------------------------------------------------------------
\echo '--- [2] Prueba de Disparador AFTER de auditoria en lista_bloqueados ---'
DO $$
DECLARE
    v_eventos_antes   INTEGER;
    v_eventos_despues INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_eventos_antes FROM public.bitacora_auditoria_uif;

    -- Actúa ante INSERT, UPDATE y DELETE de fila real
    INSERT INTO public.lista_bloqueados (id_bloqueo, rfc, fecha_bloqueo, motivo)
    VALUES (9901, 'GARM9004128A1', CURRENT_DATE, 'Investigacion preliminar');

    UPDATE public.lista_bloqueados
    SET motivo = 'Orden judicial confirmada'
    WHERE id_bloqueo = 9901;

    DELETE FROM public.lista_bloqueados
    WHERE id_bloqueo = 9901;

    SELECT COUNT(*) INTO v_eventos_despues FROM public.bitacora_auditoria_uif;

    IF (v_eventos_despues - v_eventos_antes) <> 3 THEN
        RAISE EXCEPTION 'FALLO: Se esperaban 3 registros en bitacora y se generaron %', (v_eventos_despues - v_eventos_antes);
    END IF;

    -- Caso donde NO actúa (FOR EACH ROW con 0 filas coincidentes no dispara evento falso)
    UPDATE public.lista_bloqueados
    SET motivo = 'Sin efecto'
    WHERE id_bloqueo = -99999;

    IF (SELECT COUNT(*) FROM public.bitacora_auditoria_uif) <> v_eventos_despues THEN
        RAISE EXCEPTION 'FALLO: El disparador FOR EACH ROW registro auditoria en sentencia de 0 filas';
    END IF;

    RAISE NOTICE 'OK [AFTER auditoria]: Se registraron exactamente 3 eventos (INSERT, UPDATE, DELETE) y 0 en sentencia vacia.';
END
$$;

SELECT id_evento, tabla_afectada, operacion, rfc_afectado, usuario_bd, detalle_anterior, detalle_nuevo
FROM public.bitacora_auditoria_uif
ORDER BY id_evento ASC;

-- ----------------------------------------------------------------------------
-- DISPARADOR 3 (DATO DERIVADO): trg_after_desglose_reporte
-- Verifica que total_desglosado y num_renglones_desglose en reporte_uif se
-- mantengan 100% cuadrados tras INSERT, UPDATE y DELETE en desglose, y no
-- cambien para los demás reportes.
-- ----------------------------------------------------------------------------
\echo '--- [3] Prueba de Disparador de dato derivado en reporte_uif ---'
DO $$
DECLARE
    v_total_r1_antes NUMERIC(20, 2);
    v_cnt_r1_antes   INTEGER;
    v_total_r2_antes NUMERIC(20, 2);
    v_descuadrados   INTEGER;
BEGIN
    SELECT total_desglosado, num_renglones_desglose INTO v_total_r1_antes, v_cnt_r1_antes
    FROM public.reporte_uif WHERE id_reporte = 1;

    SELECT total_desglosado INTO v_total_r2_antes
    FROM public.reporte_uif WHERE id_reporte = 2;

    -- 1. Alta de renglón en reporte 1 (+25,000.00)
    INSERT INTO public.desglose (id_reporte, numero_renglon, descripcion, monto, divisa)
    VALUES (1, 99, 'Transferencia complementaria verificada', 25000.00, 'MXN');

    IF (SELECT total_desglosado FROM public.reporte_uif WHERE id_reporte = 1) <> (v_total_r1_antes + 25000.00) THEN
        RAISE EXCEPTION 'FALLO tras INSERT en desglose';
    END IF;

    -- Verificar que el reporte 2 NO fue alterado
    IF (SELECT total_desglosado FROM public.reporte_uif WHERE id_reporte = 2) <> v_total_r2_antes THEN
        RAISE EXCEPTION 'FALLO: se altero un reporte no involucrado (id_reporte=2)';
    END IF;

    -- 2. Modificación de monto en renglón 99 (de 25,000 a 40,000 -> +15,000 neto)
    UPDATE public.desglose
    SET monto = 40000.00
    WHERE id_reporte = 1 AND numero_renglon = 99;

    IF (SELECT total_desglosado FROM public.reporte_uif WHERE id_reporte = 1) <> (v_total_r1_antes + 40000.00) THEN
        RAISE EXCEPTION 'FALLO tras UPDATE en desglose';
    END IF;

    -- 3. Baja del renglón 99 -> regresa exactamente al estado original
    DELETE FROM public.desglose
    WHERE id_reporte = 1 AND numero_renglon = 99;

    -- 4. Comprobar coherencia global: 0 reportes descuadrados en toda la base
    SELECT COUNT(*) INTO v_descuadrados
    FROM public.reporte_uif r
    LEFT JOIN (
        SELECT id_reporte, SUM(monto)::NUMERIC(20,2) AS suma_real, COUNT(*)::INTEGER AS cnt_real
        FROM public.desglose
        GROUP BY id_reporte
    ) d ON r.id_reporte = d.id_reporte
    WHERE r.total_desglosado <> COALESCE(d.suma_real, 0.00)
       OR r.num_renglones_desglose <> COALESCE(d.cnt_real, 0);

    IF v_descuadrados <> 0 THEN
        RAISE EXCEPTION 'FALLO: Existen % reportes con datos derivados descuadrados', v_descuadrados;
    END IF;

    RAISE NOTICE 'OK [Dato derivado cuadrado]: 0 reportes descuadrados tras INSERT, UPDATE y DELETE en desglose.';
END
$$;
