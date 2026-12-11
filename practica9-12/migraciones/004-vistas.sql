-- Migración 004: Vistas de reporte, seguridad y actualización (Ejercicio 2.2)

-- 0. Asegurar clave primaria en contribuyente para integridad documental
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conrelid = 'public.contribuyente'::regclass AND contype = 'p'
    ) THEN
        ALTER TABLE public.contribuyente
            ADD CONSTRAINT primaria_contribuyente_rfc PRIMARY KEY (rfc);
    END IF;
END
$$;

-- 1. Vista de reporte: oculta la complejidad de una reunión de 4 tablas
--    (expediente + alerta + transaccion + cuenta_bancaria)
CREATE OR REPLACE VIEW public.vw_reporte_expedientes_riesgo AS
SELECT
    e.num_expediente,
    e.fiscal_asignado,
    e.fecha_apertura,
    a.id_alerta,
    a.nivel_riesgo,
    a.fecha_alerta,
    t.id_transaccion,
    t.monto AS monto_transaccion,
    t.fecha_hora AS fecha_transaccion,
    t.cuenta_origen,
    cb.rfc AS rfc_titular_origen,
    cb.saldo AS saldo_actual_origen
FROM public.expediente e
JOIN public.alerta a ON e.id_alerta = a.id_alerta
JOIN public.transaccion t ON a.id_transaccion = t.id_transaccion
JOIN public.cuenta_bancaria cb ON t.cuenta_origen = cb.numero_cuenta;

-- 2. Vista de seguridad: omite columnas sensibles (e_firma y calle exacta)
CREATE OR REPLACE VIEW public.vw_contribuyente_publico AS
SELECT
    rfc,
    actividad_economica,
    codigo_postal
FROM public.contribuyente;

-- Revocar acceso directo a la tabla base contribuyente para rol_consulta
-- y otorgar SELECT únicamente sobre la vista segura
REVOKE ALL ON TABLE public.contribuyente FROM rol_consulta;
GRANT SELECT ON public.vw_contribuyente_publico TO rol_consulta;
GRANT SELECT ON public.vw_reporte_expedientes_riesgo TO rol_consulta;

-- 3. Vista actualizable con validación de dominio de vista (WITH LOCAL CHECK OPTION)
CREATE OR REPLACE VIEW public.vw_bienes_alto_valor AS
SELECT
    id_bien,
    tipo_bien,
    valor_comercial
FROM public.bien
WHERE valor_comercial >= 1000000.00
WITH LOCAL CHECK OPTION;

GRANT SELECT, UPDATE ON public.vw_bienes_alto_valor TO rol_app;
