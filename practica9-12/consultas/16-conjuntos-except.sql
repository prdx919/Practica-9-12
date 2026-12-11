-- Tema: Operaciones de conjuntos: EXCEPT (2/2)
-- Pregunta: ¿Qué identificadores de notario/entidad registraron operaciones vulnerables pero jamás han enviado un solo reporte oficial a la UIF (omisión de aviso regulatorio)?
-- Verificacion: Comprobado verificando con COUNT(*) en reporte_uif para los id_notario resultantes que todos devuelven 0 reportes, mientras que en operacion_vulnerable tienen >= 1 registro.

(
    SELECT id_notario FROM public.operacion_vulnerable
    EXCEPT
    SELECT id_notario FROM public.reporte_uif
)
ORDER BY id_notario ASC;
