-- Tema: Proyección, duplicados y orden (1/2)
-- Pregunta: ¿Qué combinaciones únicas de sector económico y tipo de reporte regulatorio se han recibido en la UIF, ordenadas alfabéticamente por sector y en orden inverso por tipo de reporte?
-- Verificacion: Existen 7 sectores en el dominio y 4 tipos de reporte (máximo teórico 28 pares); al verificar contra COUNT(DISTINCT (sector_economico, tipo_reporte)) sobre la unión se obtiene exactamente el mismo número de combinaciones sin duplicados.

SELECT DISTINCT
    e.sector_economico,
    r.tipo_reporte
FROM public.entidad_reportante e
JOIN public.reporte_uif r ON e.id_notario = r.id_notario
ORDER BY e.sector_economico ASC, r.tipo_reporte DESC;
