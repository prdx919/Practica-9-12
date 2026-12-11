\pset pager off

\echo '=== SISMOS ANALITICA 1: Clasificacion RANK() y Pareto de impacto economico por estado (dim_zonas) ==='
WITH impacto_estatal AS (
    SELECT
        z.nom_ent AS entidad_federativa,
        COUNT(*) AS eventos_registrados,
        ROUND(MAX(s.magnitud)::NUMERIC, 1) AS magnitud_maxima,
        SUM(f.poblacion_afectada) AS poblacion_acumulada,
        ROUND(SUM(f.impacto_economico)::NUMERIC, 2) AS impacto_economico_total
    FROM fact_impacto_sismos_imputed f
    JOIN dim_zonas z ON f.id_zonas = z.id_zonas
    JOIN dim_sismos s ON f.id_sismo = s.id_sismo
    GROUP BY z.nom_ent
)
SELECT
    RANK() OVER (ORDER BY impacto_economico_total DESC) AS rk_nacional,
    entidad_federativa,
    eventos_registrados,
    magnitud_maxima,
    impacto_economico_total,
    ROUND(100.0 * impacto_economico_total / SUM(impacto_economico_total) OVER (), 2) AS pct_nacional,
    ROUND(SUM(impacto_economico_total) OVER (
        ORDER BY impacto_economico_total DESC
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ), 2) AS impacto_acumulado_pareto
FROM impacto_estatal
ORDER BY rk_nacional ASC
LIMIT 10;

\echo '=== SISMOS ANALITICA 2: Evolucion anual con acumulado progresivo SUM() OVER y variacion LAG() (dim_tiempo) ==='
WITH serie_anual AS (
    SELECT
        t.anio,
        COUNT(*) AS total_eventos,
        ROUND(AVG(s.magnitud)::NUMERIC, 2) AS magnitud_promedio,
        ROUND(SUM(f.impacto_economico)::NUMERIC, 2) AS impacto_anual
    FROM fact_impacto_sismos_imputed f
    JOIN dim_tiempo t ON f.id_tiempo = t.id_tiempo
    JOIN dim_sismos s ON f.id_sismo = s.id_sismo
    GROUP BY t.anio
)
SELECT
    anio,
    total_eventos,
    magnitud_promedio,
    impacto_anual,
    LAG(impacto_anual) OVER (ORDER BY anio ASC) AS impacto_anio_previo,
    impacto_anual - LAG(impacto_anual) OVER (ORDER BY anio ASC) AS variacion_interanual,
    SUM(impacto_anual) OVER (
        ORDER BY anio ASC
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS impacto_historico_acumulado
FROM serie_anual
ORDER BY anio ASC
LIMIT 12;

\echo '=== SISMOS ANALITICA 3: Cuartiles NTILE(4) y DENSE_RANK() de presion economica sismica vs produccion bruta (dim_economia) ==='
WITH vulnerabilidad_economica AS (
    SELECT
        e.nombre_entidad,
        ROUND(e.produccion_bruta_total::NUMERIC, 2) AS produccion_bruta_estatal,
        COUNT(*) AS sismos_imputados,
        ROUND(SUM(f.impacto_economico)::NUMERIC, 2) AS perdida_estimada,
        ROUND(AVG(f.determinante_de_riesgo)::NUMERIC, 4) AS riesgo_medio
    FROM fact_impacto_sismos_imputed f
    JOIN dim_economia e ON f.id_economia = e.id_economia
    GROUP BY e.nombre_entidad, e.produccion_bruta_total
)
SELECT
    DENSE_RANK() OVER (ORDER BY (perdida_estimada / NULLIF(produccion_bruta_estatal, 0)) DESC) AS rk_vulnerabilidad,
    NTILE(4) OVER (ORDER BY (perdida_estimada / NULLIF(produccion_bruta_estatal, 0)) DESC) AS cuartil_riesgo,
    nombre_entidad,
    sismos_imputados,
    produccion_bruta_estatal,
    perdida_estimada,
    ROUND(100.0 * perdida_estimada / NULLIF(produccion_bruta_estatal, 0), 4) AS ratio_perdida_vs_pbt_pct,
    riesgo_medio
FROM vulnerabilidad_economica
ORDER BY rk_vulnerabilidad ASC
LIMIT 10;
