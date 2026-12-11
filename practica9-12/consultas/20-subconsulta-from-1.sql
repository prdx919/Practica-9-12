-- Tema: Subconsulta en FROM / Tabla derivada (1/2)
-- Pregunta: ¿Cuál es el promedio y el máximo del monto total acumulado por institución reportante dentro de cada sector económico (agregación en dos niveles)?
-- Verificacion: Una consulta simple de un solo nivel no puede calcular AVG(SUM(monto_total)) con distinta granularidad (primero sumar por notario y luego promediar entre notarios del sector).

SELECT
    totales_por_entidad.sector_economico,
    COUNT(*) AS entidades_activas,
    ROUND(AVG(totales_por_entidad.acumulado_entidad), 2) AS promedio_acumulado_por_entidad,
    MAX(totales_por_entidad.acumulado_entidad) AS mayor_acumulado_entidad
FROM (
    SELECT
        e.sector_economico,
        e.id_notario,
        SUM(r.monto_total) AS acumulado_entidad
    FROM public.entidad_reportante e
    JOIN public.reporte_uif r ON e.id_notario = r.id_notario
    GROUP BY e.sector_economico, e.id_notario
) AS totales_por_entidad
GROUP BY totales_por_entidad.sector_economico
ORDER BY promedio_acumulado_por_entidad DESC;
