-- Tema: Consulta analítica con LAG y DENSE_RANK en ventana (3/3)
-- Pregunta: En las entidades con 3 o más reportes emitidos, ¿cuál fue la variación monetaria respecto al reporte inmediato anterior de esa misma entidad (LAG) y su rango interno (DENSE_RANK)?
-- Verificacion: En el primer reporte cronológico de cada id_notario, LAG devuelve NULL correctamente; en los subsecuentes, monto_total - monto_reporte_previo cuadra exactamente con variacion_respecto_previo.

WITH entidades_frecuentes AS (
    SELECT id_notario
    FROM public.reporte_uif
    GROUP BY id_notario
    HAVING COUNT(*) >= 3
)
SELECT
    r.id_notario,
    r.id_reporte,
    r.fecha_recepcion,
    r.monto_total,
    LAG(r.monto_total) OVER (
        PARTITION BY r.id_notario
        ORDER BY r.fecha_recepcion ASC, r.id_reporte ASC
    ) AS monto_reporte_previo,
    r.monto_total - LAG(r.monto_total) OVER (
        PARTITION BY r.id_notario
        ORDER BY r.fecha_recepcion ASC, r.id_reporte ASC
    ) AS variacion_respecto_previo,
    DENSE_RANK() OVER (
        PARTITION BY r.id_notario
        ORDER BY r.monto_total DESC
    ) AS rango_monto_en_entidad
FROM public.reporte_uif r
JOIN entidades_frecuentes ef ON r.id_notario = ef.id_notario
ORDER BY r.id_notario ASC, r.fecha_recepcion ASC, r.id_reporte ASC;
