-- Tema: Subconsulta correlacionada con EXISTS (1/3)
-- Pregunta: ¿Qué operaciones vulnerables superan el valor pactado promedio histórico de su misma notaría y además involucran a un contribuyente que existe en lista_bloqueados?
-- Verificacion: Doble correlación por fila externa (ov.id_notario y ov.rfc); comprobado verificando que cada RFC aparece en lista_bloqueados y su valor_pactado rebasa la media de su id_notario.

SELECT
    ov.id_operacion,
    ov.id_notario,
    ov.rfc,
    ov.valor_pactado
FROM public.operacion_vulnerable ov
WHERE ov.valor_pactado > (
    SELECT AVG(ov2.valor_pactado)
    FROM public.operacion_vulnerable ov2
    WHERE ov2.id_notario = ov.id_notario
)
AND EXISTS (
    SELECT 1
    FROM public.lista_bloqueados lb
    WHERE lb.rfc = ov.rfc
)
ORDER BY ov.valor_pactado DESC;
