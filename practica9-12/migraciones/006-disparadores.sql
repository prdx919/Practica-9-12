-- Migración 006: Disparadores del dominio UIF (Ejercicio 4.2)

-- 1. Tabla de auditoría forense para lista_bloqueados (Trigger AFTER)
CREATE TABLE IF NOT EXISTS public.bitacora_auditoria_uif (
    id_evento        BIGSERIAL PRIMARY KEY,
    tabla_afectada   VARCHAR(50) NOT NULL,
    operacion        VARCHAR(10) NOT NULL,
    rfc_afectado     VARCHAR(13) NOT NULL,
    usuario_bd       VARCHAR(63) NOT NULL,
    detalle_anterior TEXT,
    detalle_nuevo    TEXT,
    fecha_evento     TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

GRANT SELECT ON TABLE public.bitacora_auditoria_uif TO rol_consulta;
GRANT SELECT, INSERT ON TABLE public.bitacora_auditoria_uif TO rol_app;
GRANT ALL PRIVILEGES ON TABLE public.bitacora_auditoria_uif TO rol_admin;

-- 2. Columnas derivadas en reporte_uif (Trigger de dato derivado)
ALTER TABLE public.reporte_uif
    ADD COLUMN IF NOT EXISTS total_desglosado NUMERIC(20, 2) NOT NULL DEFAULT 0.00,
    ADD COLUMN IF NOT EXISTS num_renglones_desglose INTEGER NOT NULL DEFAULT 0;

-- Inicializar coherentemente los datos derivados a partir del conteo y suma real en desglose
UPDATE public.reporte_uif r
SET total_desglosado = COALESCE(sub.suma, 0.00),
    num_renglones_desglose = COALESCE(sub.conteo, 0)
FROM (
    SELECT id_reporte, SUM(monto)::NUMERIC(20,2) AS suma, COUNT(*)::INTEGER AS conteo
    FROM public.desglose
    GROUP BY id_reporte
) sub
WHERE r.id_reporte = sub.id_reporte;

UPDATE public.reporte_uif r
SET total_desglosado = 0.00,
    num_renglones_desglose = 0
WHERE NOT EXISTS (SELECT 1 FROM public.desglose d WHERE d.id_reporte = r.id_reporte);

-- ============================================================================
-- DISPARADOR 1 (BEFORE): Rechaza transferencias donde el titular origen o
-- destino esté en lista_bloqueados o cuando el saldo de origen sea insuficiente
-- ============================================================================
CREATE OR REPLACE FUNCTION public.fn_validar_transaccion_uif()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_rfc_origen   VARCHAR(13);
    v_saldo_origen NUMERIC(20, 2);
    v_rfc_destino  VARCHAR(13);
    v_motivo_bloq  VARCHAR(50);
BEGIN
    SELECT rfc, saldo INTO v_rfc_origen, v_saldo_origen
    FROM public.cuenta_bancaria
    WHERE numero_cuenta = NEW.cuenta_origen;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'UIF-ERR-01: La cuenta origen % no existe.', NEW.cuenta_origen;
    END IF;

    SELECT rfc INTO v_rfc_destino
    FROM public.cuenta_bancaria
    WHERE numero_cuenta = NEW.cuenta_destino;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'UIF-ERR-02: La cuenta destino % no existe.', NEW.cuenta_destino;
    END IF;

    -- Verificar si el RFC origen está en lista_bloqueados
    SELECT motivo INTO v_motivo_bloq
    FROM public.lista_bloqueados
    WHERE rfc = v_rfc_origen
    LIMIT 1;

    IF FOUND THEN
        RAISE EXCEPTION 'UIF-BLOQUEO-ORIGEN: Operacion rechazada. El titular origen (%) esta bloqueado por: %.',
            v_rfc_origen, v_motivo_bloq;
    END IF;

    -- Verificar si el RFC destino está en lista_bloqueados
    SELECT motivo INTO v_motivo_bloq
    FROM public.lista_bloqueados
    WHERE rfc = v_rfc_destino
    LIMIT 1;

    IF FOUND THEN
        RAISE EXCEPTION 'UIF-BLOQUEO-DESTINO: Operacion rechazada. El titular destino (%) esta bloqueado por: %.',
            v_rfc_destino, v_motivo_bloq;
    END IF;

    -- Verificar suficiencia de fondos en operaciones nuevas
    IF TG_OP = 'INSERT' AND v_saldo_origen < NEW.monto THEN
        RAISE EXCEPTION 'UIF-SALDO-INSUFICIENTE: La cuenta origen % tiene saldo % y no cubre el monto %.',
            NEW.cuenta_origen, v_saldo_origen, NEW.monto;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_before_validar_transaccion_uif ON public.transaccion;
CREATE TRIGGER trg_before_validar_transaccion_uif
BEFORE INSERT OR UPDATE ON public.transaccion
FOR EACH ROW
EXECUTE FUNCTION public.fn_validar_transaccion_uif();

-- ============================================================================
-- DISPARADOR 2 (AFTER): Auditoría en bitacora_auditoria_uif sobre cambios en
-- lista_bloqueados (quién cambió qué y cuándo)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.fn_auditar_lista_bloqueados()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO public.bitacora_auditoria_uif (
            tabla_afectada, operacion, rfc_afectado, usuario_bd, detalle_anterior, detalle_nuevo, fecha_evento
        ) VALUES (
            'lista_bloqueados', 'INSERT', NEW.rfc, CURRENT_USER, NULL,
            format('id_bloqueo=%s, motivo=%s, fecha=%s', NEW.id_bloqueo, NEW.motivo, NEW.fecha_bloqueo),
            CURRENT_TIMESTAMP
        );
        RETURN NEW;
    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO public.bitacora_auditoria_uif (
            tabla_afectada, operacion, rfc_afectado, usuario_bd, detalle_anterior, detalle_nuevo, fecha_evento
        ) VALUES (
            'lista_bloqueados', 'UPDATE', NEW.rfc, CURRENT_USER,
            format('id_bloqueo=%s, motivo=%s, fecha=%s', OLD.id_bloqueo, OLD.motivo, OLD.fecha_bloqueo),
            format('id_bloqueo=%s, motivo=%s, fecha=%s', NEW.id_bloqueo, NEW.motivo, NEW.fecha_bloqueo),
            CURRENT_TIMESTAMP
        );
        RETURN NEW;
    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO public.bitacora_auditoria_uif (
            tabla_afectada, operacion, rfc_afectado, usuario_bd, detalle_anterior, detalle_nuevo, fecha_evento
        ) VALUES (
            'lista_bloqueados', 'DELETE', OLD.rfc, CURRENT_USER,
            format('id_bloqueo=%s, motivo=%s, fecha=%s', OLD.id_bloqueo, OLD.motivo, OLD.fecha_bloqueo),
            NULL,
            CURRENT_TIMESTAMP
        );
        RETURN OLD;
    END IF;
    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_after_auditar_lista_bloqueados ON public.lista_bloqueados;
CREATE TRIGGER trg_after_auditar_lista_bloqueados
AFTER INSERT OR UPDATE OR DELETE ON public.lista_bloqueados
FOR EACH ROW
EXECUTE FUNCTION public.fn_auditar_lista_bloqueados();

-- ============================================================================
-- DISPARADOR 3 (DATO DERIVADO): Mantiene actualizado total_desglosado y
-- num_renglones_desglose en reporte_uif ante altas, bajas o cambios en desglose
-- ============================================================================
CREATE OR REPLACE FUNCTION public.fn_actualizar_derivados_reporte()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE public.reporte_uif
        SET total_desglosado = total_desglosado + NEW.monto,
            num_renglones_desglose = num_renglones_desglose + 1
        WHERE id_reporte = NEW.id_reporte;
        RETURN NEW;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE public.reporte_uif
        SET total_desglosado = total_desglosado - OLD.monto,
            num_renglones_desglose = num_renglones_desglose - 1
        WHERE id_reporte = OLD.id_reporte;
        RETURN OLD;
    ELSIF TG_OP = 'UPDATE' THEN
        IF OLD.id_reporte = NEW.id_reporte THEN
            UPDATE public.reporte_uif
            SET total_desglosado = total_desglosado - OLD.monto + NEW.monto
            WHERE id_reporte = NEW.id_reporte;
        ELSE
            UPDATE public.reporte_uif
            SET total_desglosado = total_desglosado - OLD.monto,
                num_renglones_desglose = num_renglones_desglose - 1
            WHERE id_reporte = OLD.id_reporte;

            UPDATE public.reporte_uif
            SET total_desglosado = total_desglosado + NEW.monto,
                num_renglones_desglose = num_renglones_desglose + 1
            WHERE id_reporte = NEW.id_reporte;
        END IF;
        RETURN NEW;
    END IF;
    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_after_desglose_reporte ON public.desglose;
CREATE TRIGGER trg_after_desglose_reporte
AFTER INSERT OR UPDATE OR DELETE ON public.desglose
FOR EACH ROW
EXECUTE FUNCTION public.fn_actualizar_derivados_reporte();
