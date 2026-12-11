-- Tema: Consulta analítica con WITH y funciones de ventana RANK y SUM OVER (1/3)
-- Pregunta: ¿Cuáles son las 2 entidades con mayor monto reportado dentro de cada sector económico y qué porcentaje representan respecto al total de su sector?
-- Verificacion: Usa CTE (WITH) y dos funciones de ventana (RANK y SUM OVER particionadas por sector): devuelve exactamente los líderes 1 y 2 de cada uno de los 7 sectores (14 filas).

WITH acumulado_notario AS (
    SELECT
        e.sector_economico,
        e.id_notario,
        e.nombre_institucion,
        SUM(r.monto_total) AS total_entidad
    FROM public.entidad_reportante e
    JOIN public.reporte_uif r ON e.id_notario = r.id_notario
    GROUP BY e.sector_economico, e.id_notario, e.nombre_institucion
),
ranking_sectorial AS (
    SELECT
        sector_economico,
        id_notario,
        nombre_institucion,
        total_entidad,
        RANK() OVER (PARTITION BY sector_economico ORDER BY total_entidad DESC) AS pos_sector,
        ROUND(100.0 * total_entidad / SUM(total_entidad) OVER (PARTITION BY sector_economico), 2) AS pct_sector
    FROM acumulado_notario
)
SELECT
    sector_economico,
    pos_sector,
    id_notario,
    nombre_institucion,
    total_entidad,
    pct_sector
FROM ranking_sectorial
WHERE pos_sector <= 2
ORDER BY sector_economico ASC, pos_sector ASC;
