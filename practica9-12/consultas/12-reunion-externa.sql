-- Tema: Reunión externa izquierda vs pérdida en reunión interna (2/4)
-- Pregunta: ¿Cuántos reportes UIF y qué monto acumulado registra cada entidad del sector 'Notarial y Fe Pública', conservando explícitamente a las notarías que tienen 0 reportes?
-- Verificacion: NOTA DE PÉRDIDA EN INNER JOIN: Un INNER JOIN perdería todas las notarías con total_reportes = 0 (filas al inicio del resultado); LEFT OUTER JOIN conserva el padrón completo del sector Notarial.

SELECT
    e.id_notario,
    e.nombre_institucion,
    COUNT(r.id_reporte) AS total_reportes,
    COALESCE(SUM(r.monto_total), 0.00) AS monto_reportado
FROM public.entidad_reportante e
LEFT OUTER JOIN public.reporte_uif r ON e.id_notario = r.id_notario
WHERE e.sector_economico = 'Notarial y Fe Pública'
GROUP BY e.id_notario, e.nombre_institucion
ORDER BY total_reportes ASC, e.id_notario ASC;
