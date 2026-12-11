-- Migración 005: Estructuras para edición de valores en lote e histórico (Ejercicio 2.4)

-- Estado de revisión en alerta (utilizado también por procedimientos de escalamiento)
ALTER TABLE public.alerta
    ADD COLUMN IF NOT EXISTS estado_revision VARCHAR(25) NOT NULL DEFAULT 'PENDIENTE'
    CONSTRAINT chk_alerta_estado_revision
    CHECK (estado_revision IN ('PENDIENTE', 'PRIORIDAD_FISCAL', 'EN_EXPEDIENTE', 'ARCHIVADA'));

-- Estado de auditoría en operacion_vulnerable y tabla histórica de operaciones archivadas
ALTER TABLE public.operacion_vulnerable
    ADD COLUMN IF NOT EXISTS estatus_auditoria VARCHAR(30) NOT NULL DEFAULT 'VIGENTE'
    CONSTRAINT chk_op_vuln_estatus
    CHECK (estatus_auditoria IN ('VIGENTE', 'REVISION_SOBREPRECIO', 'DICTAMINADA'));

CREATE TABLE IF NOT EXISTS public.operacion_vulnerable_historica (
    id_operacion    INTEGER PRIMARY KEY,
    rfc             public.dominio_rfc NOT NULL,
    id_bien         INTEGER NOT NULL REFERENCES public.bien(id_bien) ON DELETE RESTRICT,
    id_notario      INTEGER NOT NULL REFERENCES public.entidad_reportante(id_notario) ON DELETE RESTRICT,
    valor_pactado   public.monto_positivo NOT NULL,
    fecha_operacion DATE NOT NULL,
    fecha_archivado TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    motivo_archivo  VARCHAR(120) NOT NULL
);

GRANT SELECT ON TABLE public.operacion_vulnerable_historica TO rol_consulta;
GRANT SELECT, INSERT ON TABLE public.operacion_vulnerable_historica TO rol_app;
GRANT ALL PRIVILEGES ON TABLE public.operacion_vulnerable_historica TO rol_admin;
