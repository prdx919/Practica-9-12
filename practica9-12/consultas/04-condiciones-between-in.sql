-- Tema: Condiciones: BETWEEN e IN (2/3)
-- Pregunta: ¿Cuáles son los reportes de tipo 'Operación Preocupante' u 'Operación Inusual' recibidos durante el tercer trimestre de 2026 con monto total entre $2,000,000 y $10,000,000 MXN?
-- Verificacion: Comprobado verificando que todas las fechas caen entre julio y septiembre de 2026 inclusive (BETWEEN incluye extremos) y que ningún tipo_reporte ajeno a los dos listados aparece.

SELECT
    id_reporte,
    id_notario,
    tipo_reporte,
    fecha_recepcion,
    monto_total
FROM public.reporte_uif
WHERE tipo_reporte IN ('Operación Preocupante', 'Operación Inusual')
  AND fecha_recepcion BETWEEN DATE '2026-07-01' AND DATE '2026-09-30'
  AND monto_total BETWEEN 2000000.00 AND 10000000.00
ORDER BY fecha_recepcion ASC, id_reporte ASC;
