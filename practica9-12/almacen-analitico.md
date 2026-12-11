# Ejercicio 3.4. Consultas Analíticas sobre el Almacén Asignado (`DWSismos`)

**Proyecto Asignado:** Sistema de Visualización y Data Warehouse de Impacto Sísmico en México (`DWSismos`, MUTVI / UAM Azcapotzalco — *Azcatl et al.*)  
**Base de datos comprobada:** `datawarehouse` en contenedor PostgreSQL 17 (`seismic-data-visualization-system_db_1`: `fact_impacto_sismos_imputed` = 2,000 hechos; `dim_sismos` = 181,713 sismos; `dim_tiempo` = 319,592 registros; `dim_zonas` = 32 entidades; `dim_economia` = 32 entidades).  
**Script reproducible:** `practica9-12/scripts/consultas_almacen_sismos.sql`

---

## Consulta Analítica S-1: Clasificación `RANK()` y Curva de Pareto (`SUM OVER`) de Impacto Económico por Dimensión Geográfica (`dim_zonas`)

### 1. Pregunta analítica
¿Cómo se clasifican las entidades federativas según su impacto económico sísmico total imputado, qué porcentaje del impacto nacional representa cada una y cómo se concentra el acumulado de Pareto?

### 2. Sentencia SQL ejecutada
```sql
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
```

### 3. Resultado real devuelto por PostgreSQL (Top 10 entidades)

| rk_nacional | entidad_federativa | eventos_registrados | magnitud_maxima | impacto_economico_total | pct_nacional | impacto_acumulado_pareto |
| ---: | :--- | ---: | ---: | ---: | ---: | ---: |
| 1 | Jalisco | 111 | 8.2 | 1204874294.51 | 31.36 | 1204874294.51 |
| 2 | Oaxaca | 890 | 7.8 | 1186379827.38 | 30.88 | 2391254121.89 |
| 3 | Guerrero | 576 | 7.8 | 486965714.69 | 12.67 | 2878219836.58 |
| 4 | Sonora | 101 | 6.8 | 412765592.44 | 10.74 | 3290985429.02 |
| 5 | Sinaloa | 73 | 7.0 | 162776178.33 | 4.24 | 3453761607.35 |
| 6 | Puebla | 28 | 7.1 | 147188011.71 | 3.83 | 3600949619.06 |
| 7 | Baja California Sur | 142 | 7.1 | 120268857.33 | 3.13 | 3721218476.39 |
| 8 | Hidalgo | 18 | 5.1 | 46324551.28 | 1.21 | 3767543027.67 |
| 9 | Guanajuato | 3 | 4.1 | 26908610.82 | 0.70 | 3794451638.49 |
| 10 | Colima | 40 | 6.9 | 23888796.96 | 0.62 | 3818340435.45 |

---

## Consulta Analítica S-2: Serie Anual con Acumulado Histórico (`SUM OVER`) y Variación Interanual (`LAG`) sobre `dim_tiempo`

### 1. Pregunta analítica
¿Cuál es la evolución anual de eventos e impacto económico en la tabla de hechos, su variación respecto al año con registro inmediato anterior (`LAG`) y el saldo histórico acumulado?

### 2. Sentencia SQL ejecutada
```sql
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
```

### 3. Resultado real devuelto por PostgreSQL (primeros 12 años con eventos en la muestra imputada)

| anio | total_eventos | magnitud_promedio | impacto_anual | impacto_anio_previo | variacion_interanual | impacto_historico_acumulado |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1900 | 2 | 7.15 | 21709446.75 | `NULL` | `NULL` | 21709446.75 |
| 1901 | 2 | 6.95 | 3076774.45 | 21709446.75 | -18632672.30 | 24786221.20 |
| 1902 | 2 | 7.05 | 1692390.37 | 3076774.45 | -1384384.08 | 26478611.57 |
| 1905 | 2 | 6.85 | 1693927.57 | 1692390.37 | 1537.20 | 28172539.14 |
| 1906 | 1 | 7.10 | 846963.78 | 1693927.57 | -846963.79 | 29019502.92 |
| 1907 | 2 | 7.35 | 1692390.37 | 846963.78 | 845426.59 | 30711893.29 |
| 1908 | 2 | 7.25 | 1690853.18 | 1692390.37 | -1537.19 | 32402746.47 |
| 1909 | 4 | 6.90 | 3381706.35 | 1690853.18 | 1690853.17 | 35784452.82 |
| 1910 | 2 | 6.70 | 2178437.63 | 3381706.35 | -1203268.72 | 37962890.45 |
| 1911 | 3 | 6.90 | 3511448.67 | 2178437.63 | 1333011.04 | 41474339.12 |
| 1916 | 1 | 6.80 | 845426.59 | 3511448.67 | -2666022.08 | 42319765.71 |
| 1917 | 1 | 6.90 | 1333011.04 | 845426.59 | 487584.45 | 43652776.75 |

---

## Consulta Analítica S-3: Cuartiles `NTILE(4)` y `DENSE_RANK()` de Presión Económica Sísmica frente a Producción Bruta Estatal (`dim_economia`)

### 1. Pregunta analítica
¿En qué cuartil de vulnerabilidad relativa (`NTILE(4)`) y posición (`DENSE_RANK()`) se ubica cada estado al dividir el impacto sísmico acumulado entre su producción bruta total censal (`produccion_bruta_total`)?

### 2. Sentencia SQL ejecutada
```sql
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
```

### 3. Resultado real devuelto por PostgreSQL

| rk_vulnerabilidad | cuartil_riesgo | nombre_entidad | sismos_imputados | produccion_bruta_estatal | perdida_estimada | ratio_perdida_vs_pbt_pct | riesgo_medio |
| ---: | ---: | :--- | ---: | ---: | ---: | ---: | ---: |
| 1 | 1 | Oaxaca | 890 | 1333011.04 | 1186379827.38 | 89000.0001 | 0.2216 |
| 2 | 1 | Guerrero | 576 | 845426.59 | 486965714.69 | 57599.9999 | 0.1621 |
| 3 | 1 | Baja California Sur | 142 | 846963.78 | 120268857.33 | 14200.0001 | 0.0181 |
| 4 | 1 | Jalisco | 111 | 10854723.37 | 1204874294.51 | 11100.0000 | 1.0000 |
| 5 | 2 | Sonora | 101 | 4086788.04 | 412765592.44 | 10100.0000 | 0.3204 |
| 6 | 2 | Sinaloa | 73 | 2229810.66 | 162776178.33 | 7300.0000 | 0.2160 |
| 7 | 2 | Colima | 40 | 597219.92 | 23888796.96 | 4000.0000 | 0.0000 |
| 8 | 3 | Puebla | 28 | 5256714.70 | 147188011.71 | 2800.0000 | 0.5799 |
| 9 | 3 | Hidalgo | 18 | 2573586.18 | 46324551.28 | 1800.0000 | 0.2391 |
| 10 | 3 | Tabasco | 11 | 1232929.92 | 13562229.12 | 1100.0000 | 0.1249 |

---

## Comparación Crítica con el Artículo (`Azcatl et al.`) y el Tablero PHP del Sistema (`sismos.php`, `aeconomica.php`)

Al contrastar los resultados analíticos devueltos por PostgreSQL con lo que despliega el tablero web del repositorio asignado y lo que describe el manuscrito, identificamos **tres diferencias técnicas fundamentales**:

1. **Artefacto de imputación constante descubierto por la Consulta S-3 (`ratio = 100% × N_sismos`):**  
   Obsérvese en la Consulta S-3 que `ratio_perdida_vs_pbt_pct` vale exactamente `89000%` para Oaxaca (890 sismos), `57600%` para Guerrero (576 sismos) y `11100%` para Jalisco (111 sismos). Esto revela que en el pipeline ETL del proyecto asignado (`05-fact_impacto_sismos_imputed.sql`), la columna `impacto_economico` de **cada sismo individual** fue poblada copiando el 100% de la `produccion_bruta_total` del estado sin ponderarla por una función de atenuación de magnitud/profundidad. Por ello, **Jalisco aparece en 1.er lugar nacional en `SUM(impacto_economico)` (Consulta S-1, 31.36%) a pesar de tener 8 veces menos sismos que Oaxaca (111 vs. 890)**, únicamente porque la producción bruta estatal de Jalisco (`10.85M`) es 8.14 veces mayor que la de Oaxaca (`1.33M`). En cambio, el tablero `aeconomica.php` grafica únicamente `SUM(produccion_bruta_total)` sobre `dim_economia` sin cruzar con la frecuencia sísmica de la tabla de hechos.

2. **Defecto de reunión en el tablero web `sismos.php` (línea 76) y recorte a `LIMIT 500`:**  
   En `src/sismos.php`, el tablero calcula «Total de Sismos» y «Región más Activa» mediante:
   ```sql
   FROM dim_sismos ds JOIN dim_tiempo dt ON ds.id_sismo = dt.id_tiempo ... LIMIT 500
   ```
   Ese `JOIN` une directamente la clave primaria de `dim_sismos` con la clave primaria de `dim_tiempo` **saltándose la tabla central de hechos `fact_impacto_sismos_imputed`** y además trunca la salida a 500 filas. Por eso el conteo por año del tablero difiere de nuestra Consulta S-2, que sí atraviesa el esquema en estrella (`fact_impacto_sismos_imputed -> dim_tiempo` y `dim_sismos`).

3. **Cobertura muestral cargada vs. catálogo histórico completo del artículo:**  
   Mientras que `dim_sismos` almacena **181,713 sismos** y `dim_tiempo` **319,592 estampas temporales** (cifras globales citadas en el artículo del SSN/INEGI), la tabla de hechos imputada `fact_impacto_sismos_imputed` cargada en el contenedor contiene un subconjunto curado de **2,000 eventos de impacto** concentrados inicialmente en sismos históricos de mayor magnitud (como se aprecia en S-2 desde 1900 con magnitudes promedio entre 6.7 y 7.35).
