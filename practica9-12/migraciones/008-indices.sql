-- Migración 008: Índices secundarios para consultas operativas del esquema UIF

CREATE INDEX IF NOT EXISTS idx_transaccion_cuenta_origen ON public.transaccion (cuenta_origen);
CREATE INDEX IF NOT EXISTS idx_transaccion_cuenta_destino ON public.transaccion (cuenta_destino);
CREATE INDEX IF NOT EXISTS idx_transaccion_monto ON public.transaccion (monto);
CREATE INDEX IF NOT EXISTS idx_alerta_nivel_fecha ON public.alerta (nivel_riesgo, fecha_alerta);
CREATE INDEX IF NOT EXISTS idx_operacion_notario_bien ON public.operacion_vulnerable (id_notario, id_bien);
CREATE INDEX IF NOT EXISTS idx_lista_bloqueados_rfc ON public.lista_bloqueados (rfc);
