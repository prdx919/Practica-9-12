-- Migración 007: Procedimientos almacenados y control de permisos con SECURITY DEFINER (Ejercicios 4.3 y 4.4)

-- ============================================================================
-- PROCEDIMIENTO 1: sp_registrar_transferencia_segura
-- Ejecuta una transferencia atómica: valida reglas PLD/FT, debita cuenta origen,
-- acredita cuenta destino, registra la transacción y, si supera umbral PLD
-- (>= 500,000 MXN), genera automáticamente una alerta regulatoria.
-- Declarado con SECURITY DEFINER para que rol_app opere sin permiso directo
-- de escritura sobre la tabla transaccion (Ejercicio 4.4).
-- ============================================================================
CREATE OR REPLACE PROCEDURE public.sp_registrar_transferencia_segura(
    p_id_transaccion INTEGER,
    p_cuenta_origen  VARCHAR(16),
    p_cuenta_destino VARCHAR(16),
    p_monto          NUMERIC(20, 2)
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_saldo_origen NUMERIC(20, 2);
    v_next_alerta  INTEGER;
    v_nivel        VARCHAR(20);
BEGIN
    IF p_monto IS NULL OR p_monto <= 0 THEN
        RAISE EXCEPTION 'SP-VAL-01: El monto de la transferencia (%) debe ser estrictamente positivo.', p_monto;
    END IF;

    IF p_cuenta_origen = p_cuenta_destino THEN
        RAISE EXCEPTION 'SP-VAL-02: La cuenta origen y destino no pueden ser la misma (%).', p_cuenta_origen;
    END IF;

    -- Bloquear renglón de cuenta origen para consistencia transaccional
    SELECT saldo INTO v_saldo_origen
    FROM public.cuenta_bancaria
    WHERE numero_cuenta = p_cuenta_origen
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'SP-VAL-03: No existe la cuenta bancaria de origen %.', p_cuenta_origen;
    END IF;

    PERFORM 1
    FROM public.cuenta_bancaria
    WHERE numero_cuenta = p_cuenta_destino
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'SP-VAL-04: No existe la cuenta bancaria de destino %.', p_cuenta_destino;
    END IF;

    IF v_saldo_origen < p_monto THEN
        RAISE EXCEPTION 'SP-VAL-05: Fondos insuficientes en cuenta % (saldo disponible: %, requerido: %).',
            p_cuenta_origen, v_saldo_origen, p_monto;
    END IF;

    -- 1. Insertar en transaccion (activa también el trigger BEFORE que valida lista_bloqueados)
    INSERT INTO public.transaccion (id_transaccion, cuenta_origen, cuenta_destino, monto, fecha_hora)
    VALUES (p_id_transaccion, p_cuenta_origen, p_cuenta_destino, p_monto, CURRENT_TIMESTAMP);

    -- 2. Actualizar saldos en cuenta_bancaria
    UPDATE public.cuenta_bancaria
    SET saldo = saldo - p_monto
    WHERE numero_cuenta = p_cuenta_origen;

    UPDATE public.cuenta_bancaria
    SET saldo = saldo + p_monto
    WHERE numero_cuenta = p_cuenta_destino;

    -- 3. Regla PLD: Si el monto >= 500,000 MXN, generar alerta automática
    IF p_monto >= 500000.00 THEN
        SELECT COALESCE(MAX(id_alerta), 0) + 1 INTO v_next_alerta FROM public.alerta;
        v_nivel := CASE WHEN p_monto >= 1000000.00 THEN 'Crítico' ELSE 'Alto' END;

        INSERT INTO public.alerta (id_alerta, id_transaccion, fecha_alerta, nivel_riesgo, estado_revision)
        VALUES (v_next_alerta, p_id_transaccion, CURRENT_TIMESTAMP, v_nivel, 'PRIORIDAD_FISCAL');
    END IF;
END;
$$;

-- ============================================================================
-- PROCEDIMIENTO 2: sp_escalar_alerta_a_expediente
-- Valida que una alerta sea de riesgo Alto o Crítico y no tenga expediente
-- duplicado; abre el expediente judicial y actualiza el estado de la alerta.
-- ============================================================================
CREATE OR REPLACE PROCEDURE public.sp_escalar_alerta_a_expediente(
    p_id_alerta      INTEGER,
    p_num_expediente INTEGER,
    p_fiscal         VARCHAR(40)
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_riesgo VARCHAR(20);
BEGIN
    IF p_fiscal IS NULL OR TRIM(p_fiscal) = '' THEN
        RAISE EXCEPTION 'SP-EXP-01: Debe especificar un nombre de fiscal asignado valido.';
    END IF;

    SELECT nivel_riesgo INTO v_riesgo
    FROM public.alerta
    WHERE id_alerta = p_id_alerta
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'SP-EXP-02: La alerta % no existe en el padron activo.', p_id_alerta;
    END IF;

    IF v_riesgo NOT IN ('Alto', 'Crítico') THEN
        RAISE EXCEPTION 'SP-EXP-03: Solo alertas de riesgo Alto o Critico pueden escalarse a expediente penal (alerta % es %).',
            p_id_alerta, v_riesgo;
    END IF;

    IF EXISTS (SELECT 1 FROM public.expediente WHERE id_alerta = p_id_alerta) THEN
        RAISE EXCEPTION 'SP-EXP-04: La alerta % ya cuenta con un expediente abierto.', p_id_alerta;
    END IF;

    INSERT INTO public.expediente (num_expediente, id_alerta, fecha_apertura, fiscal_asignado)
    VALUES (p_num_expediente, p_id_alerta, CURRENT_DATE, TRIM(p_fiscal));

    UPDATE public.alerta
    SET estado_revision = 'EN_EXPEDIENTE'
    WHERE id_alerta = p_id_alerta;
END;
$$;

-- ============================================================================
-- EJERCICIO 4.4: Encapsulamiento de permisos para rol_app
-- Se retira escritura directa sobre transaccion a rol_app y se otorga EXECUTE
-- sobre los procedimientos SECURITY DEFINER.
-- ============================================================================
REVOKE INSERT, UPDATE, DELETE ON TABLE public.transaccion FROM rol_app;

REVOKE ALL ON PROCEDURE public.sp_registrar_transferencia_segura(INTEGER, VARCHAR, VARCHAR, NUMERIC) FROM PUBLIC;
REVOKE ALL ON PROCEDURE public.sp_escalar_alerta_a_expediente(INTEGER, INTEGER, VARCHAR) FROM PUBLIC;

GRANT EXECUTE ON PROCEDURE public.sp_registrar_transferencia_segura(INTEGER, VARCHAR, VARCHAR, NUMERIC) TO rol_app, rol_admin;
GRANT EXECUTE ON PROCEDURE public.sp_escalar_alerta_a_expediente(INTEGER, INTEGER, VARCHAR) TO rol_app, rol_admin;
