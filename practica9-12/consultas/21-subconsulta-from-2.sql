-- Tema: Subconsulta en FROM / Tabla derivada (2/2)
-- Pregunta: ¿Qué reportes UIF contienen desgloses en 3 o más divisas distintas y presentan una brecha mayor a $10,000,000 entre el monto_total del encabezado y la suma de sus renglones en desglose?
-- Verificacion: La tabla derivada pre-agrega la granularidad de detalle (desglose) antes de cruzarla 1 a 1 contra el encabezado (reporte_uif), evitando multiplicar monto_total por el número de renglones.

SELECT
    r.id_reporte,
    r.tipo_reporte,
    r.monto_total,
    det.renglones,
    det.divisas_distintas,
    det.suma_desglose,
    (r.monto_total - det.suma_desglose) AS brecha_no_desglosada
FROM public.reporte_uif r
JOIN (
    SELECT
        id_reporte,
        COUNT(*) AS renglones,
        COUNT(DISTINCT divisa) AS divisas_distintas,
        SUM(monto) AS suma_desglose
    FROM public.desglose
    GROUP BY id_reporte
) AS det ON r.id_reporte = det.id_reporte
WHERE det.divisas_distintas >= 3
  AND (r.monto_total - det.suma_desglose) > 10000000.00
ORDER BY brecha_no_desglosada DESC;
