-- Tema: Proyección, duplicados y orden (2/2)
-- Pregunta: ¿En qué combinaciones únicas de divisa y tipo de reporte existen desgloses individuales mayores a $45,000, ordenadas por divisa ascendente y tipo de reporte ascendente?
-- Verificacion: Sin DISTINCT la consulta devuelve múltiples renglones repetidos por divisa; al proyectar DISTINCT y ordenar por dos columnas se obtiene cada par (divisa, tipo_reporte) una sola vez.

SELECT DISTINCT
    d.divisa,
    r.tipo_reporte
FROM public.desglose d
JOIN public.reporte_uif r ON d.id_reporte = r.id_reporte
WHERE d.monto > 45000.00
ORDER BY d.divisa ASC, r.tipo_reporte ASC;
