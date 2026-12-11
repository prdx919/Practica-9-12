-- Tema: Operaciones de conjuntos: INTERSECT (1/2)
-- Pregunta: ¿Qué RFCs aparecen simultáneamente como titulares de cuenta bancaria, participantes en operaciones vulnerables y fichados en la lista de bloqueados de la UIF?
-- Verificacion: Verificado consultando cada RFC devuelto en las tres tablas por separado: todos tienen al menos 1 cuenta, 1 operación vulnerable y 1 bloqueo activo.

(
    SELECT rfc FROM public.cuenta_bancaria
    INTERSECT
    SELECT rfc FROM public.operacion_vulnerable
    INTERSECT
    SELECT rfc FROM public.lista_bloqueados
)
ORDER BY rfc ASC;
