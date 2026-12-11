# Parte 3. Consultas en SQL (`consultas.md`)

**Proyecto Propio:** Sistema de Prevención y Detección de Lavado de Dinero (UIF)  
**Gestor de ejecución:** PostgreSQL 17.11 (`uif_db`, ejecutadas automáticamente desde `practica9-12/consultas/`)  
**Consultas analíticas del almacén asignado (`DWSismos` — Ejercicio 3.4):** documentadas a detalle en [`almacen-analitico.md`](almacen-analitico.md).

## Resumen de Cobertura de la Tabla del Ejercicio 3.1

| Tema solicitado | Mínimo pedido | Entregadas | Archivos en `consultas/` |
| :--- | :---: | :---: | :--- |
| Proyección, duplicados (`DISTINCT`) y `ORDER BY` multicolumna | 2 | **2** | `01`, `02` |
| Condiciones (`LIKE`, `BETWEEN`, `IN` y manejo de `NULL`) | 3 | **3** | `03`, `04`, `05` |
| Funciones agregadas (`COUNT`, `SUM`, `AVG`, `MIN`, `MAX` y nulos) | 2 | **2** | `06`, `07` |
| Agrupación (`GROUP BY` con `HAVING` vs `WHERE`) | 3 | **3** | `08`, `09`, `10` |
| Reunión (interna, externa, autoreunión y $\ge 3$ tablas) | 4 | **4** | `11`, `12`, `13`, `14` |
| Operaciones de conjuntos (`INTERSECT`, `EXCEPT`) | 2 | **2** | `15`, `16` |
| Subconsultas en `WHERE` (escalar 1 fila, `IN`/`ANY`, `ALL`) | 3 | **3** | `17`, `18`, `19` |
| Subconsultas en `FROM` (tablas derivadas) | 2 | **2** | `20`, `21` |
| Subconsultas correlacionadas (`EXISTS`, `NOT EXISTS`, «todos») | 3 | **3** | `22`, `23`, `24` |
| Consultas analíticas (`WITH` y funciones de ventana) | 3 | **3** | `25`, `26`, `27` |
| **Total** | **27** | **27** | `01` a `27` |

> **Nota explícita sobre pérdida de filas en reunión interna frente a externa:** En las consultas **`05-condiciones-null.sql`**, **`07-agregadas-nulos.sql`** y especialmente **`12-reunion-externa.sql`**, el uso de `INNER JOIN` eliminaría silenciosamente a los titulares sin bloqueo judicial (`05`) y a las instituciones / notarías registradas que aún tienen **0 reportes emitidos** ante la UIF (`07` y `12`: las primeras 10 notarías con `total_reportes = 0` desaparecerían del padrón de supervisión). `LEFT OUTER JOIN` conserva esas filas rellenando con `NULL` el lado derecho.

---

## Consulta 01 — Proyección, duplicados y orden (1/2) (`consultas/01-proyeccion-orden-1.sql`)

1. **Pregunta del dominio:** ¿Qué combinaciones únicas de sector económico y tipo de reporte regulatorio se han recibido en la UIF, ordenadas alfabéticamente por sector y en orden inverso por tipo de reporte?
2. **Sentencia SQL (`consultas/01-proyeccion-orden-1.sql`):**
```sql
SELECT DISTINCT
    e.sector_economico,
    r.tipo_reporte
FROM public.entidad_reportante e
JOIN public.reporte_uif r ON e.id_notario = r.id_notario
ORDER BY e.sector_economico ASC, r.tipo_reporte DESC;
```
3. **Resultado devuelto por PostgreSQL 17 (28 filas):**
```text
sector_economico       |         tipo_reporte          
------------------------------+-------------------------------
 Activos Virtuales y Fintech  | Operación Relevante
 Activos Virtuales y Fintech  | Operación Preocupante
 Activos Virtuales y Fintech  | Operación Inusual
 Activos Virtuales y Fintech  | Aviso de Actividad Vulnerable
 Bancario y Financiero        | Operación Relevante
 Bancario y Financiero        | Operación Preocupante
 Bancario y Financiero        | Operación Inusual
 Bancario y Financiero        | Aviso de Actividad Vulnerable
 Inmobiliario y Construcción  | Operación Relevante
 Inmobiliario y Construcción  | Operación Preocupante
 Inmobiliario y Construcción  | Operación Inusual
 Inmobiliario y Construcción  | Aviso de Actividad Vulnerable
 Juegos con Apuesta y Sorteos | Operación Relevante
 Juegos con Apuesta y Sorteos | Operación Preocupante
 Juegos con Apuesta y Sorteos | Operación Inusual
 Juegos con Apuesta y Sorteos | Aviso de Actividad Vulnerable
 Metales Preciosos y Joyería  | Operación Relevante
 Metales Preciosos y Joyería  | Operación Preocupante
 Metales Preciosos y Joyería  | Operación Inusual
 Metales Preciosos y Joyería  | Aviso de Actividad Vulnerable
 Notarial y Fe Pública        | Operación Relevante
 Notarial y Fe Pública        | Operación Preocupante
 Notarial y Fe Pública        | Operación Inusual
 Notarial y Fe Pública        | Aviso de Actividad Vulnerable
 Vehículos y Blindaje         | Operación Relevante
 Vehículos y Blindaje         | Operación Preocupante
 Vehículos y Blindaje         | Operación Inusual
 Vehículos y Blindaje         | Aviso de Actividad Vulnerable
(28 rows)
```
4. **Por qué es correcto / comprobación:** Existen 7 sectores en el dominio y 4 tipos de reporte (máximo teórico 28 pares); al verificar contra COUNT(DISTINCT (sector_economico, tipo_reporte)) sobre la unión se obtiene exactamente el mismo número de combinaciones sin duplicados.

---

## Consulta 02 — Proyección, duplicados y orden (2/2) (`consultas/02-proyeccion-orden-2.sql`)

1. **Pregunta del dominio:** ¿En qué combinaciones únicas de divisa y tipo de reporte existen desgloses individuales mayores a $45,000, ordenadas por divisa ascendente y tipo de reporte ascendente?
2. **Sentencia SQL (`consultas/02-proyeccion-orden-2.sql`):**
```sql
SELECT DISTINCT
    d.divisa,
    r.tipo_reporte
FROM public.desglose d
JOIN public.reporte_uif r ON d.id_reporte = r.id_reporte
WHERE d.monto > 45000.00
ORDER BY d.divisa ASC, r.tipo_reporte ASC;
```
3. **Resultado devuelto por PostgreSQL 17 (17 filas):**
```text
divisa |         tipo_reporte          
--------+-------------------------------
 CAD    | Aviso de Actividad Vulnerable
 CAD    | Operación Preocupante
 CAD    | Operación Relevante
 CHF    | Aviso de Actividad Vulnerable
 CHF    | Operación Preocupante
 CHF    | Operación Relevante
 EUR    | Aviso de Actividad Vulnerable
 EUR    | Operación Preocupante
 EUR    | Operación Relevante
 GBP    | Aviso de Actividad Vulnerable
 GBP    | Operación Inusual
 GBP    | Operación Relevante
 MXN    | Operación Inusual
 MXN    | Operación Relevante
 USD    | Operación Inusual
 USD    | Operación Preocupante
 USD    | Operación Relevante
(17 rows)
```
4. **Por qué es correcto / comprobación:** Sin DISTINCT la consulta devuelve múltiples renglones repetidos por divisa; al proyectar DISTINCT y ordenar por dos columnas se obtiene cada par (divisa, tipo_reporte) una sola vez.

---

## Consulta 03 — Condiciones: LIKE (1/3) (`consultas/03-condiciones-like.sql`)

1. **Pregunta del dominio:** ¿Qué personas morales tienen razón social iniciada en 'Despacho' o 'Laboratorios' y su representante legal ostenta título profesional abreviado ('Lic.' o 'Ing.')?
2. **Sentencia SQL (`consultas/03-condiciones-like.sql`):**
```sql
SELECT
    rfc,
    razon_social,
    representante_legal,
    fecha_constitucion
FROM public.persona_moral
WHERE (razon_social LIKE 'Despacho%' OR razon_social LIKE 'Laboratorios%')
  AND (representante_legal LIKE 'Lic.%' OR representante_legal LIKE 'Ing.%')
ORDER BY fecha_constitucion ASC, rfc ASC;
```
3. **Resultado devuelto por PostgreSQL 17 (4 filas):**
```text
rfc      |            razon_social             | representante_legal | fecha_constitucion 
--------------+-------------------------------------+---------------------+--------------------
 ZDN230719AXP | Despacho Acevedo y Corrales         | Lic. Rolando Rivas  | 1994-09-16
 JXE090922OKZ | Despacho Nazario-de la Rosa         | Ing. Pilar Hurtado  | 2015-06-08
 EDI110325IJI | Despacho Sevilla-Escobar            | Lic. María Trujillo | 2016-02-02
 SJL220917JRH | Despacho Casanova Garibay y Cazares | Lic. Indira de León | 2024-01-29
(4 rows)
```
4. **Por qué es correcto / comprobación:** Comprobado inspeccionando manualmente cada fila devuelta: todas inician con el prefijo exigido en razon_social y contienen el prefijo profesional en representante_legal.

---

## Consulta 04 — Condiciones: BETWEEN e IN (2/3) (`consultas/04-condiciones-between-in.sql`)

1. **Pregunta del dominio:** ¿Cuáles son los reportes de tipo 'Operación Preocupante' u 'Operación Inusual' recibidos durante el tercer trimestre de 2026 con monto total entre $2,000,000 y $10,000,000 MXN?
2. **Sentencia SQL (`consultas/04-condiciones-between-in.sql`):**
```sql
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
```
3. **Resultado devuelto por PostgreSQL 17 (11 filas):**
```text
id_reporte | id_notario |     tipo_reporte      | fecha_recepcion | monto_total 
------------+------------+-----------------------+-----------------+-------------
         78 |        198 | Operación Inusual     | 2026-07-04      |  5014095.88
        103 |        141 | Operación Inusual     | 2026-07-07      |  3582836.42
         44 |         30 | Operación Inusual     | 2026-07-15      |  4940299.92
        151 |        181 | Operación Inusual     | 2026-07-15      |  3010406.91
         97 |        179 | Operación Inusual     | 2026-08-05      |  9140544.81
        132 |          9 | Operación Preocupante | 2026-08-13      |  9482743.07
         98 |         98 | Operación Preocupante | 2026-08-15      |  2794004.83
         82 |        164 | Operación Inusual     | 2026-09-04      |  7576129.66
        108 |        115 | Operación Inusual     | 2026-09-09      |  4114318.73
        176 |        193 | Operación Inusual     | 2026-09-25      |  5558026.93
        128 |        193 | Operación Preocupante | 2026-09-27      |  7668645.03
(11 rows)
```
4. **Por qué es correcto / comprobación:** Comprobado verificando que todas las fechas caen entre julio y septiembre de 2026 inclusive (BETWEEN incluye extremos) y que ningún tipo_reporte ajeno a los dos listados aparece.

---

## Consulta 05 — Condiciones: Manejo correcto de NULL (3/3) (`consultas/05-condiciones-null.sql`)

1. **Pregunta del dominio:** ¿Qué cuentas bancarias con saldo superior a $8,300,000 MXN pertenecen a titulares que NO registran ningún oficio en lista_bloqueados (comprobación mediante IS NULL tras reunión externa)?
2. **Sentencia SQL (`consultas/05-condiciones-null.sql`):**
```sql
SELECT
    cb.numero_cuenta,
    cb.rfc,
    cb.saldo,
    COALESCE(lb.motivo, 'SIN BLOQUEO ACTIVO') AS situacion_juridica
FROM public.cuenta_bancaria cb
LEFT JOIN public.lista_bloqueados lb ON cb.rfc = lb.rfc
WHERE cb.saldo > 8300000.00
  AND lb.id_bloqueo IS NULL
ORDER BY cb.saldo DESC;
```
3. **Resultado devuelto por PostgreSQL 17 (4 filas):**
```text
numero_cuenta   |      rfc      |   saldo    | situacion_juridica 
------------------+---------------+------------+--------------------
 2100590128581265 | LPI04032800E  | 8921642.31 | SIN BLOQUEO ACTIVO
 9894818877545874 | ZNYC5210158G8 | 8502842.02 | SIN BLOQUEO ACTIVO
 7260337461383218 | WLRQ721003VA2 | 8434497.75 | SIN BLOQUEO ACTIVO
 7562694668764235 | LAP030128HVN  | 8347602.85 | SIN BLOQUEO ACTIVO
(4 rows)
```
4. **Por qué es correcto / comprobación:** Usar lb.id_bloqueo = NULL habría devuelto 0 filas por lógica trivaluada (UNKNOWN); con IS NULL se obtienen las cuentas de alto saldo cuyo RFC verificado con NOT IN (SELECT rfc FROM lista_bloqueados) devuelve exactamente el mismo conteo.

---

## Consulta 06 — Funciones agregadas (1/2) (`consultas/06-agregadas-estadisticas.sql`)

1. **Pregunta del dominio:** ¿Cuál es el volumen total de transferencias monitoreadas, el flujo monetario acumulado, el ticket promedio, la transferencia mínima y la máxima en la tabla transaccion?
2. **Sentencia SQL (`consultas/06-agregadas-estadisticas.sql`):**
```sql
SELECT
    COUNT(*) AS total_transferencias,
    SUM(monto) AS flujo_acumulado,
    ROUND(AVG(monto), 2) AS monto_promedio,
    MIN(monto) AS monto_minimo,
    MAX(monto) AS monto_maximo
FROM public.transaccion;
```
3. **Resultado devuelto por PostgreSQL 17 (1 fila):**
```text
total_transferencias | flujo_acumulado | monto_promedio | monto_minimo | monto_maximo 
----------------------+-----------------+----------------+--------------+--------------
                  200 |    100224156.75 |      501120.78 |     12032.35 |    997010.99
(1 row)
```
4. **Por qué es correcto / comprobación:** Comprobado verificando que SUM(monto) / COUNT(*) coincide exactamente al centavo con ROUND(AVG(monto), 2) porque monto es NOT NULL en todas las 200 filas.

---

## Consulta 07 — Funciones agregadas y comportamiento ante NULL (2/2) (`consultas/07-agregadas-nulos.sql`)

1. **Pregunta del dominio:** Al cruzar todas las entidades reportantes contra reporte_uif, ¿cómo difieren COUNT(*) frente a COUNT(r.id_reporte) y AVG(r.monto_total) frente a AVG(COALESCE(r.monto_total, 0)) debido a las entidades sin reportes (NULL)?
2. **Sentencia SQL (`consultas/07-agregadas-nulos.sql`):**
```sql
SELECT
    COUNT(*) AS filas_totales_con_nulos,
    COUNT(r.id_reporte) AS reportes_no_nulos,
    COUNT(*) - COUNT(r.id_reporte) AS entidades_sin_reporte_nulas,
    SUM(r.monto_total) AS suma_ignora_nulos,
    ROUND(AVG(r.monto_total), 2) AS promedio_solo_no_nulos,
    ROUND(AVG(COALESCE(r.monto_total, 0)), 2) AS promedio_tratando_nulo_como_cero
FROM public.entidad_reportante e
LEFT JOIN public.reporte_uif r ON e.id_notario = r.id_notario;
```
3. **Resultado devuelto por PostgreSQL 17 (1 fila):**
```text
filas_totales_con_nulos | reportes_no_nulos | entidades_sin_reporte_nulas | suma_ignora_nulos | promedio_solo_no_nulos | promedio_tratando_nulo_como_cero 
-------------------------+-------------------+-----------------------------+-------------------+------------------------+----------------------------------
                     276 |               200 |                          76 |     1468616495.28 |             7343082.48 |                       5321074.26
(1 row)
```
4. **Por qué es correcto / comprobación:** Demuestra que COUNT(col) y AVG(col) ignoran NULL: SUM(monto_total)/COUNT(id_reporte) = promedio_solo_no_nulos, mientras que SUM(monto_total)/COUNT(*) = promedio_tratando_nulo_como_cero (menor al incluir las entidades con 0 reportes en el denominador).

---

## Consulta 08 — Agrupación con HAVING (1/3) (`consultas/08-agrupacion-having-1.sql`)

1. **Pregunta del dominio:** ¿Qué entidades reportantes han presentado al menos 3 reportes ante la UIF cuyo monto total acumulado rebasa los $28,000,000 MXN?
2. **Sentencia SQL (`consultas/08-agrupacion-having-1.sql`):**
```sql
SELECT
    e.id_notario,
    e.nombre_institucion,
    e.sector_economico,
    COUNT(r.id_reporte) AS cantidad_reportes,
    SUM(r.monto_total) AS monto_acumulado
FROM public.entidad_reportante e
JOIN public.reporte_uif r ON e.id_notario = r.id_notario
GROUP BY e.id_notario, e.nombre_institucion, e.sector_economico
HAVING COUNT(r.id_reporte) >= 3
   AND SUM(r.monto_total) > 28000000.00
ORDER BY monto_acumulado DESC;
```
3. **Resultado devuelto por PostgreSQL 17 (5 filas):**
```text
id_notario |          nombre_institucion           |      sector_economico       | cantidad_reportes | monto_acumulado 
------------+---------------------------------------+-----------------------------+-------------------+-----------------
         25 | Esquivel y Vigil y Asociados SA de CV | Bancario y Financiero       |                 3 |     36090878.63
        179 | Santiago Prieto y Cortés SA de CV     | Vehículos y Blindaje        |                 3 |     30217199.42
         18 | Gaona y Acosta e Hijos SA de CV       | Metales Preciosos y Joyería |                 3 |     29782798.65
        148 | Canales y Terán y Asociados SA de CV  | Vehículos y Blindaje        |                 3 |     29583099.61
         85 | Téllez-Olvera SA de CV                | Bancario y Financiero       |                 3 |     28514662.88
(5 rows)
```
4. **Por qué es correcto / comprobación:** Comprobado consultando individualmente en reporte_uif los id_notario devueltos y sumando sus renglones a mano; una condición sobre COUNT o SUM no puede ir en WHERE porque actúa después de formar los grupos.

---

## Consulta 09 — Agrupación combinando WHERE y HAVING (2/3) (`consultas/09-agrupacion-having-2.sql`)

1. **Pregunta del dominio:** Considerando únicamente transferencias individuales mayores a $300,000 MXN (filtro WHERE previo), ¿qué cuentas emisoras acumulan 2 o más envíos de ese calibre con suma superior a $1,100,000 MXN (filtro HAVING posterior)?
2. **Sentencia SQL (`consultas/09-agrupacion-having-2.sql`):**
```sql
SELECT
    t.cuenta_origen,
    cb.rfc AS rfc_emisor,
    COUNT(*) AS envios_altos,
    SUM(t.monto) AS total_enviado_alto
FROM public.transaccion t
JOIN public.cuenta_bancaria cb ON t.cuenta_origen = cb.numero_cuenta
WHERE t.monto > 300000.00
GROUP BY t.cuenta_origen, cb.rfc
HAVING COUNT(*) >= 2
   AND SUM(t.monto) > 1100000.00
ORDER BY total_enviado_alto DESC;
```
3. **Resultado devuelto por PostgreSQL 17 (25 filas):**
```text
cuenta_origen   |  rfc_emisor   | envios_altos | total_enviado_alto 
------------------+---------------+--------------+--------------------
 5446967597850399 | SJL220917JRH  |            3 |         2785974.58
 8161682681664771 | OYG110309OGX  |            3 |         2388117.68
 2294493794222726 | QOFP4707153A3 |            4 |         2363328.52
 6998014831282551 | AUXR490822FPM |            3 |         2045395.48
 5707724124526482 | WVCW980610IQV |            3 |         2007861.23
 7887706695651033 | LKHG9407237P5 |            2 |         1809128.34
 8229000143163782 | OEJ120920EKR  |            3 |         1780709.25
 6733630304384053 | ZHQP56112508H |            2 |         1743536.32
 2667463454500130 | COP000307TYT  |            2 |         1742823.94
 3731260790264202 | JNR191022J9B  |            2 |         1679608.54
 6385728302345922 | PPM970223B7F  |            2 |         1663336.53
 2615639639411028 | GPF0408156T1  |            2 |         1607308.18
 7040232345328795 | NKD111129NGW  |            2 |         1601463.36
 8496544091512283 | PXZ010414HU7  |            2 |         1568512.09
 2801661046809953 | RRPV8406067DI |            2 |         1554385.53
 2115032704873526 | IMGG451115DKN |            2 |         1468483.52
 7188366313795421 | ABX001128PE6  |            2 |         1443056.43
 3905783934171980 | PCIZ870411ZS1 |            2 |         1419515.44
 8611037787003687 | SED1607152J5  |            2 |         1387634.96
 2100590128581265 | LPI04032800E  |            2 |         1373044.84
 6221936982655407 | BTK080502IH5  |            2 |         1369676.35
 5631959940278586 | TMNM671122LA8 |            2 |         1368680.84
 4759119075699849 | DTG1909089G5  |            2 |         1345414.28
 7645495950711693 | VZN251215RYO  |            2 |         1302201.38
 6942850869373460 | VWAT560531L72 |            2 |         1256770.33
(25 rows)
```
4. **Por qué es correcto / comprobación:** Ilustra la diferencia exacta entre WHERE y HAVING: WHERE descarta transferencias <= 300,000 antes de agrupar, y HAVING descarta cuentas cuyo grupo resultante no alcanza al menos 2 envíos y > $1.1M.

---

## Consulta 10 — Agrupación por categoría y umbral promedio (3/3) (`consultas/10-agrupacion-where-vs-having.sql`)

1. **Pregunta del dominio:** Entre los bienes valuados en al menos $1,000,000 MXN, ¿qué categorías de bien registran al menos 20 unidades y un valor comercial promedio superior a $5,300,000 MXN?
2. **Sentencia SQL (`consultas/10-agrupacion-where-vs-having.sql`):**
```sql
SELECT
    tipo_bien,
    COUNT(*) AS unidades_millonarias,
    ROUND(AVG(valor_comercial), 2) AS promedio_categoria,
    MAX(valor_comercial) AS maximo_categoria
FROM public.bien
WHERE valor_comercial >= 1000000.00
GROUP BY tipo_bien
HAVING COUNT(*) >= 20
   AND AVG(valor_comercial) > 5300000.00
ORDER BY promedio_categoria DESC;
```
3. **Resultado devuelto por PostgreSQL 17 (2 filas):**
```text
tipo_bien | unidades_millonarias | promedio_categoria | maximo_categoria 
-----------+----------------------+--------------------+------------------
 Blindaje  |                   24 |         6331952.88 |       9795895.03
 Vehículo  |                   20 |         5482507.83 |       9747864.58
(2 rows)
```
4. **Por qué es correcto / comprobación:** Verificado comparando contra la agrupación total de bien sin WHERE: al excluir en WHERE los bienes menores a $1M sube el promedio por grupo antes de evaluar la cláusula HAVING.

---

## Consulta 11 — Reunión interna (1/4) (`consultas/11-reunion-interna.sql`)

1. **Pregunta del dominio:** ¿Qué operaciones vulnerables se pactaron por más del cuádruple (4x) del valor comercial real del bien involucrado (alerta de lavado por sobrevaluación extrema)?
2. **Sentencia SQL (`consultas/11-reunion-interna.sql`):**
```sql
SELECT
    ov.id_operacion,
    ov.rfc AS rfc_comprador,
    b.tipo_bien,
    b.valor_comercial,
    ov.valor_pactado,
    ROUND(ov.valor_pactado / b.valor_comercial, 2) AS factor_sobreprecio
FROM public.operacion_vulnerable ov
INNER JOIN public.bien b ON ov.id_bien = b.id_bien
WHERE ov.valor_pactado > (b.valor_comercial * 4)
ORDER BY factor_sobreprecio DESC;
```
3. **Resultado devuelto por PostgreSQL 17 (12 filas):**
```text
id_operacion | rfc_comprador |       tipo_bien       | valor_comercial | valor_pactado | factor_sobreprecio 
--------------+---------------+-----------------------+-----------------+---------------+--------------------
          172 | EZW070806RLR  | Inmueble              |       103341.80 |    2228081.52 |              21.56
           19 | VHH150425RZD  | Inmueble              |       108178.34 |    2255147.66 |              20.85
          106 | KZD0304217FL  | Obra de arte          |       308323.58 |    3880989.86 |              12.59
            7 | VELK920216YIP | Joya o metal precioso |       418321.29 |    4609269.80 |              11.02
           40 | ECLL840110Q0Y | Activo virtual        |       455877.50 |    3569370.11 |               7.83
           97 | YLR000217XDW  | Activo virtual        |       245296.40 |    1588047.40 |               6.47
          100 | KNX080517YT2  | Inmueble              |       878741.12 |    4585806.16 |               5.22
          130 | OWC121130TBH  | Joya o metal precioso |       418321.29 |    2116085.09 |               5.06
          183 | DEY07071028X  | Aeronave              |       898076.92 |    4228786.69 |               4.71
          139 | ILB260220MAE  | Aeronave              |       898076.92 |    4038283.82 |               4.50
            3 | OAF130120UKW  | Activo virtual        |       579560.77 |    2533871.60 |               4.37
          125 | VQV260802ZKW  | Embarcación           |       906630.79 |    3774324.44 |               4.16
(12 rows)
```
4. **Por qué es correcto / comprobación:** Como id_bien es NOT NULL con clave foránea hacia bien, la reunión interna no pierde ninguna operación válida y cada factor_sobreprecio verificado cumple estrictamente > 4.00.

---

## Consulta 12 — Reunión externa izquierda vs pérdida en reunión interna (2/4) (`consultas/12-reunion-externa.sql`)

1. **Pregunta del dominio:** ¿Cuántos reportes UIF y qué monto acumulado registra cada entidad del sector 'Notarial y Fe Pública', conservando explícitamente a las notarías que tienen 0 reportes?
2. **Sentencia SQL (`consultas/12-reunion-externa.sql`):**
```sql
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
```
3. **Resultado devuelto por PostgreSQL 17 (21 filas):**
```text
id_notario |               nombre_institucion                | total_reportes | monto_reportado 
------------+-------------------------------------------------+----------------+-----------------
          6 | Balderas S.A. SA de CV                          |              0 |            0.00
         19 | Laboratorios Godínez y Robledo SA de CV         |              0 |            0.00
         31 | Chapa S.C. SA de CV                             |              0 |            0.00
         83 | Vanegas-Zavala S. R.L. de C.V. SA de CV         |              0 |            0.00
        113 | Cantú-Santana SA de CV                          |              0 |            0.00
        152 | Meza-Almanza SA de CV                           |              0 |            0.00
       9001 | Notaria Publica No. 182 de la CDMX              |              0 |            0.00
         39 | Proyectos Córdova Menchaca y Gutiérrez SA de CV |              1 |      3105560.68
         64 | Estrada-Mendoza S.A. de C.V. SA de CV           |              1 |      4316025.71
         69 | Rodríquez e Hijos SA de CV                      |              1 |     13953752.15
        162 | Soliz y Asociados SA de CV                      |              1 |      1016022.36
        167 | Elizondo-Quintanilla e Hijos SA de CV           |              1 |     13901455.41
        178 | de la Fuente Rodríguez y Quintana SA de CV      |              1 |     13085512.07
        187 | Alcántar y Asociados SA de CV                   |              1 |      1683647.37
         97 | Romo Barrientos y Ordóñez SA de CV              |              2 |     14013693.69
        106 | Montenegro y Luevano S.C. SA de CV              |              2 |     17327659.95
        141 | Porras Casárez y Gómez SA de CV                 |              2 |      6145226.55
        172 | Industrias Berríos y Polanco SA de CV           |              2 |     20175749.67
          5 | Escamilla y Guerra S.A. SA de CV                |              3 |      8933904.99
         93 | Rentería-Báez SA de CV                          |              3 |     25949973.92
        189 | Niño Olivo y Saiz SA de CV                      |              3 |     25229044.08
(21 rows)
```
4. **Por qué es correcto / comprobación:** NOTA DE PÉRDIDA EN INNER JOIN: Un INNER JOIN perdería todas las notarías con total_reportes = 0 (filas al inicio del resultado); LEFT OUTER JOIN conserva el padrón completo del sector Notarial.

---

## Consulta 13 — Autoreunión / Self-Join (3/4) (`consultas/13-reunion-self-join.sql`)

1. **Pregunta del dominio:** ¿Qué contribuyentes poseen dos cuentas bancarias distintas registradas bajo el mismo RFC (posible esquema de dispersión o fraccionamiento de saldos)?
2. **Sentencia SQL (`consultas/13-reunion-self-join.sql`):**
```sql
SELECT
    c1.rfc,
    c1.numero_cuenta AS cuenta_a,
    c1.saldo AS saldo_a,
    c2.numero_cuenta AS cuenta_b,
    c2.saldo AS saldo_b,
    (c1.saldo + c2.saldo) AS patrimonio_combinado
FROM public.cuenta_bancaria c1
JOIN public.cuenta_bancaria c2
  ON c1.rfc = c2.rfc
 AND c1.numero_cuenta < c2.numero_cuenta
ORDER BY patrimonio_combinado DESC, c1.rfc ASC;
```
3. **Resultado devuelto por PostgreSQL 17 (48 filas):**
```text
rfc      |     cuenta_a     |  saldo_a   |     cuenta_b     |  saldo_b   | patrimonio_combinado 
---------------+------------------+------------+------------------+------------+----------------------
 ISTW920603BCW | 3591273567853235 | 8308049.61 | 6115334869827455 | 8871890.15 |          17179939.76
 MPM1312101H6  | 1438783977834992 | 8161569.03 | 7504429714945520 | 7475677.12 |          15637246.15
 RCI140116T8V  | 5418802171918600 | 6764611.91 | 8575866941300411 | 8659072.61 |          15423684.52
 SED1607152J5  | 8525616525686056 | 8800057.61 | 8611037787003687 | 5800043.29 |          14600100.90
 SJL220917JRH  | 5446967597850399 | 7764456.91 | 5495584038141301 | 6422218.69 |          14186675.60
 XEC120604HGZ  | 6420463132740625 | 6006654.30 | 8667798689116415 | 8022140.34 |          14028794.64
 VWZ190929EL8  | 4384656520065231 | 6257043.29 | 4854736821927577 | 7445403.44 |          13702446.73
 JAWE650711H2M | 3534784549443219 | 7736326.23 | 7678223610607232 | 5951329.43 |          13687655.66
 ZNYC5210158G8 | 8032839298716593 | 5133396.69 | 9894818877545874 | 8502842.02 |          13636238.71
 EPRG760527E6I | 1615527097233863 | 7962359.71 | 9737989689252528 | 5597889.87 |          13560249.58
 SED1607152J5  | 3461930721037934 | 4429941.53 | 8525616525686056 | 8800057.61 |          13229999.14
 RCI140116T8V  | 7004894604443727 | 4481342.45 | 8575866941300411 | 8659072.61 |          13140415.06
 HVZG561214TN7 | 1691996267280637 | 8724865.06 | 9324742260160401 | 4162648.93 |          12887513.99
 JAWE650711H2M | 2182034351345457 | 4413482.04 | 3534784549443219 | 7736326.23 |          12149808.27
 OEJ120920EKR  | 7288220242347356 | 4633081.03 | 8229000143163782 | 7210770.45 |          11843851.48
 GPF0408156T1  | 2615639639411028 | 4854761.78 | 7899266730035121 | 6889887.97 |          11744649.75
 RCI140116T8V  | 5418802171918600 | 6764611.91 | 7004894604443727 | 4481342.45 |          11245954.36
 OIDJ960901X15 | 5094988327296610 | 8669856.40 | 9838773636178697 | 2111981.48 |          10781837.88
 GVK2404226L1  | 9038275786724196 | 8338511.73 | 9871750119198657 | 2402779.36 |          10741291.09
 BHQO620813L9T | 4265316267719762 | 2708342.92 | 6342855622254409 | 7766167.95 |          10474510.87
 JAWE650711H2M | 2182034351345457 | 4413482.04 | 7678223610607232 | 5951329.43 |          10364811.47
 SED1607152J5  | 3461930721037934 | 4429941.53 | 8611037787003687 | 5800043.29 |          10229984.82
 BAE160608RP2  | 9603287267815461 | 4240086.00 | 9895349242796968 | 5940877.26 |          10180963.26
 VBO990723P8I  | 1869227312067828 | 5822475.00 | 5225114202440119 | 4273949.69 |          10096424.69
 NDW2404175BG  | 4556143342533774 | 2355356.63 | 8014877197360049 | 7237238.34 |           9592594.97
 EDI110325IJI  | 1295369658985347 | 8737851.39 | 7679088370052320 |  406543.51 |           9144394.90
 SFT0604233CD  | 2233527547708157 | 3106614.68 | 4730728407555074 | 5403734.38 |           8510349.06
 XEC120604HGZ  | 8490149035992317 |  284870.91 | 8667798689116415 | 8022140.34 |           8307011.25
 OEJ120920EKR  | 8229000143163782 | 7210770.45 | 8518688920737506 | 1056595.99 |           8267366.44
 TYFA700611FEY | 6393169364662274 | 2963908.56 | 7418053520124860 | 5182496.20 |           8146404.76
 YYO060712DKT  | 1038992020053813 | 5917046.71 | 9775341784813012 | 2157462.62 |           8074509.33
 GPF0408156T1  | 4276008057789597 | 1098922.89 | 7899266730035121 | 6889887.97 |           7988810.86
 VBO990723P8I  | 1263540703108165 | 1962466.46 | 1869227312067828 | 5822475.00 |           7784941.46
 TYFA700611FEY | 7418053520124860 | 5182496.20 | 9085975887089299 | 1801092.83 |           6983589.03
 CXDL670401Y08 | 4819881118987207 | 1420823.04 | 9579316708782282 | 5119912.58 |           6540735.62
 XEC120604HGZ  | 6420463132740625 | 6006654.30 | 8490149035992317 |  284870.91 |           6291525.21
 VBO990723P8I  | 1263540703108165 | 1962466.46 | 5225114202440119 | 4273949.69 |           6236416.15
 QWT160405DNT  | 1966693877642406 | 1171271.55 | 2316283173472659 | 4928288.62 |           6099560.17
 GPF0408156T1  | 2615639639411028 | 4854761.78 | 4276008057789597 | 1098922.89 |           5953684.67
 TWYK6510130TV | 1256187260466201 | 3572357.01 | 4668471385517723 | 2143072.66 |           5715429.67
 ILB260220MAE  | 8411116574492332 | 4502486.63 | 9837046094658472 | 1202021.46 |           5704508.09
 OEJ120920EKR  | 7288220242347356 | 4633081.03 | 8518688920737506 | 1056595.99 |           5689677.02
 QWT160405DNT  | 2316283173472659 | 4928288.62 | 4253069530642795 |  469363.36 |           5397651.98
 TYFA700611FEY | 6393169364662274 | 2963908.56 | 9085975887089299 | 1801092.83 |           4765001.39
 TJKO530612HTC | 4671132863528505 | 1007835.31 | 9240434872035169 | 3653090.52 |           4660925.83
 OYG110309OGX  | 3607252946789883 |  241226.62 | 8161682681664771 | 2942939.49 |           3184166.11
 AWOX050621HC3 | 2068226289593803 | 1637412.34 | 9167668404995589 | 1531520.89 |           3168933.23
 QWT160405DNT  | 1966693877642406 | 1171271.55 | 4253069530642795 |  469363.36 |           1640634.91
(48 rows)
```
4. **Por qué es correcto / comprobación:** La desigualdad estricta c1.numero_cuenta < c2.numero_cuenta evita emparejar una cuenta consigo misma y elimina pares espejo (A,B)/(B,A); comprobado con GROUP BY rfc HAVING COUNT(*) > 1.

---

## Consulta 14 — Reunión de cuatro tablas (4/4) (`consultas/14-reunion-cuatro-tablas.sql`)

1. **Pregunta del dominio:** ¿Qué expedientes judiciales abiertos derivan de alertas de riesgo 'Crítico' sobre transferencias mayores a $850,000 MXN, indicando el fiscal, el monto y el RFC titular de la cuenta emisora?
2. **Sentencia SQL (`consultas/14-reunion-cuatro-tablas.sql`):**
```sql
SELECT
    e.num_expediente,
    e.fiscal_asignado,
    a.id_alerta,
    a.nivel_riesgo,
    t.id_transaccion,
    t.monto,
    cb.numero_cuenta AS cuenta_emisora,
    cb.rfc AS rfc_emisor
FROM public.expediente e
JOIN public.alerta a ON e.id_alerta = a.id_alerta
JOIN public.transaccion t ON a.id_transaccion = t.id_transaccion
JOIN public.cuenta_bancaria cb ON t.cuenta_origen = cb.numero_cuenta
WHERE a.nivel_riesgo = 'Crítico'
  AND t.monto > 850000.00
ORDER BY t.monto DESC, e.num_expediente ASC;
```
3. **Resultado devuelto por PostgreSQL 17 (6 filas):**
```text
num_expediente |          fiscal_asignado           | id_alerta | nivel_riesgo | id_transaccion |   monto   |  cuenta_emisora  |  rfc_emisor   
----------------+------------------------------------+-----------+--------------+----------------+-----------+------------------+---------------
              1 | Violeta Cantú Muñoz                |       176 | Crítico      |            133 | 939647.00 | 2100590128581265 | LPI04032800E
             13 | María Cristina Ortiz de Jesús      |       125 | Crítico      |            133 | 939647.00 | 2100590128581265 | LPI04032800E
            193 | Martín Frías Olivares              |       200 | Crítico      |              3 | 931484.51 | 9059231552006101 | NXJS56032633I
             70 | Gabriela Lovato Mascareñas         |       197 | Crítico      |            111 | 896706.59 | 9458497750856794 | MCBL930804LJD
             73 | Lic. Genaro Núñez                  |       119 | Crítico      |            167 | 894657.49 | 1169389549057533 | YJY130510LA1
            121 | María Cristina Ofelia Alcala Soria |       191 | Crítico      |             85 | 871353.49 | 2801661046809953 | RRPV8406067DI
(6 rows)
```
4. **Por qué es correcto / comprobación:** Comprobado siguiendo manualmente la cadena de claves foráneas expediente -> alerta -> transaccion -> cuenta_bancaria para cada expediente listado.

---

## Consulta 15 — Operaciones de conjuntos: INTERSECT (1/2) (`consultas/15-conjuntos-intersect.sql`)

1. **Pregunta del dominio:** ¿Qué RFCs aparecen simultáneamente como titulares de cuenta bancaria, participantes en operaciones vulnerables y fichados en la lista de bloqueados de la UIF?
2. **Sentencia SQL (`consultas/15-conjuntos-intersect.sql`):**
```sql
(
    SELECT rfc FROM public.cuenta_bancaria
    INTERSECT
    SELECT rfc FROM public.operacion_vulnerable
    INTERSECT
    SELECT rfc FROM public.lista_bloqueados
)
ORDER BY rfc ASC;
```
3. **Resultado devuelto por PostgreSQL 17 (34 filas):**
```text
rfc      
---------------
 BCU100623QE4
 BDDE710412LZM
 CLHA5609121WJ
 CXDL670401Y08
 CZDZ600311409
 ECLL840110Q0Y
 EZS04121472I
 GBG070115DAN
 GMR0005103OD
 GVK2404226L1
 HBF0302262VF
 IIZK890116S9X
 ILB260220MAE
 ISTW920603BCW
 JJFG5505017XV
 KLT260226IQ2
 MPM1312101H6
 OCL150413MRU
 OVPD740805EL6
 PEH051113YE0
 QRSR6704204W6
 RRPV8406067DI
 SCU010209AT7
 USC190403FZW
 VELK920216YIP
 VTRN621210XPN
 VWAT560531L72
 VWZ190929EL8
 WPUS640719T9N
 XEC120604HGZ
 YIQ9809042LM
 YYO060712DKT
 ZNHC710914GIG
 ZVY9903102KK
(34 rows)
```
4. **Por qué es correcto / comprobación:** Verificado consultando cada RFC devuelto en las tres tablas por separado: todos tienen al menos 1 cuenta, 1 operación vulnerable y 1 bloqueo activo.

---

## Consulta 16 — Operaciones de conjuntos: EXCEPT (2/2) (`consultas/16-conjuntos-except.sql`)

1. **Pregunta del dominio:** ¿Qué identificadores de notario/entidad registraron operaciones vulnerables pero jamás han enviado un solo reporte oficial a la UIF (omisión de aviso regulatorio)?
2. **Sentencia SQL (`consultas/16-conjuntos-except.sql`):**
```sql
(
    SELECT id_notario FROM public.operacion_vulnerable
    EXCEPT
    SELECT id_notario FROM public.reporte_uif
)
ORDER BY id_notario ASC;
```
3. **Resultado devuelto por PostgreSQL 17 (42 filas):**
```text
id_notario 
------------
          1
          3
          7
         16
         19
         22
         28
         37
         38
         46
         48
         52
         54
         58
         61
         67
         70
         73
         82
         83
         86
         90
         92
        104
        108
        113
        114
        116
        119
        120
        127
        128
        131
        133
        140
        143
        150
        152
        182
        186
        190
        196
(42 rows)
```
4. **Por qué es correcto / comprobación:** Comprobado verificando con COUNT(*) en reporte_uif para los id_notario resultantes que todos devuelven 0 reportes, mientras que en operacion_vulnerable tienen >= 1 registro.

---

## Consulta 17 — Subconsulta escalar de una sola fila en WHERE (1/3) (`consultas/17-subconsulta-where-escalar.sql`)

1. **Pregunta del dominio:** ¿Qué transferencias bancarias superan en más del 90% (1.9x) al monto promedio global de todas las transacciones registradas?
2. **Sentencia SQL (`consultas/17-subconsulta-where-escalar.sql`):**
```sql
SELECT
    id_transaccion,
    cuenta_origen,
    cuenta_destino,
    monto,
    ROUND((SELECT AVG(monto) FROM public.transaccion), 2) AS promedio_global
FROM public.transaccion
WHERE monto > 1.9 * (SELECT AVG(monto) FROM public.transaccion)
ORDER BY monto DESC;
```
3. **Resultado devuelto por PostgreSQL 17 (13 filas):**
```text
id_transaccion |  cuenta_origen   |  cuenta_destino  |   monto   | promedio_global 
----------------+------------------+------------------+-----------+-----------------
             42 | 2745730319204663 | 5450459302319412 | 997010.99 |       501120.78
             44 | 5631959940278586 | 7533366698248281 | 994407.33 |       501120.78
            103 | 9894818877545874 | 3607252946789883 | 988244.49 |       501120.78
             97 | 8575866941300411 | 2115032704873526 | 986374.76 |       501120.78
             79 | 6221936982655407 | 3534784549443219 | 978571.54 |       501120.78
             52 | 7887706695651033 | 4826300802266222 | 978494.52 |       501120.78
            145 | 3731260790264202 | 4980622148760275 | 977366.96 |       501120.78
              7 | 4465798586728229 | 6521020379366730 | 975999.40 |       501120.78
             54 | 5407595300107752 | 8525616525686056 | 971694.81 |       501120.78
            192 | 2068226289593803 | 4884333020521633 | 961890.36 |       501120.78
            140 | 8602343777360470 | 4825397826212336 | 959181.01 |       501120.78
             43 | 8611037787003687 | 1615527097233863 | 958036.64 |       501120.78
             33 | 7533366698248281 | 9579316708782282 | 952841.89 |       501120.78
(13 rows)
```
4. **Por qué es correcto / comprobación:** La subconsulta escalar devuelve un único valor numérico (promedio_global); cada fila devuelta cumple monto > 1.9 * promedio_global al verificar la multiplicación manualmente.

---

## Consulta 18 — Subconsulta multifila con IN y > ANY en WHERE (2/3) (`consultas/18-subconsulta-where-in-any.sql`)

1. **Pregunta del dominio:** ¿Qué cuentas bancarias pertenecen a sujetos bloqueados por 'Financiamiento ilícito' (IN) y tienen un saldo superior a cualquiera (> ANY) de los saldos de cuentas emisoras en alertas críticas mayores a $900,000?
2. **Sentencia SQL (`consultas/18-subconsulta-where-in-any.sql`):**
```sql
SELECT
    cb.numero_cuenta,
    cb.rfc,
    cb.saldo
FROM public.cuenta_bancaria cb
WHERE cb.rfc IN (
    SELECT lb.rfc
    FROM public.lista_bloqueados lb
    WHERE lb.motivo = 'Financiamiento ilícito'
)
AND cb.saldo > ANY (
    SELECT cb2.saldo
    FROM public.cuenta_bancaria cb2
    JOIN public.transaccion t ON t.cuenta_origen = cb2.numero_cuenta
    JOIN public.alerta a ON a.id_transaccion = t.id_transaccion
    WHERE a.nivel_riesgo = 'Crítico' AND t.monto > 900000.00
)
ORDER BY cb.saldo DESC;
```
3. **Resultado devuelto por PostgreSQL 17 (12 filas):**
```text
numero_cuenta   |      rfc      |   saldo    
------------------+---------------+------------
 1295369658985347 | EDI110325IJI  | 8737851.39
 7178154238728514 | VUK100713RWI  | 8547095.67
 4465798586728229 | KLT260226IQ2  | 7770385.01
 7197376426551639 | FVLH9710152IA | 7718895.43
 6521020379366730 | KQE070215H30  | 7666551.93
 2794751456978560 | ZPYX820429WZS | 7285429.64
 4884333020521633 | IIZK890116S9X | 7160967.92
 3323061345610514 | WBAX9704075UU | 5928207.08
 1038992020053813 | YYO060712DKT  | 5917046.71
 7557250290225738 | TEDO6401208T6 | 5814560.86
 4258440270832295 | KTEK600420DRO | 5654852.31
 3596516915658436 | VCCT6309183UV | 5621338.32
(12 rows)
```
4. **Por qué es correcto / comprobación:** Equivalente a superar el mínimo (MIN) del conjunto de la segunda subconsulta y pertenecer al conjunto de RFCs bloqueados por financiamiento ilícito.

---

## Consulta 19 — Subconsulta multifila con > ALL en WHERE (3/3) (`consultas/19-subconsulta-where-all.sql`)

1. **Pregunta del dominio:** ¿Qué reportes UIF registran un monto_total estrictamente mayor que TODOS los reportes individuales emitidos por entidades del sector 'Metales Preciosos y Joyería'?
2. **Sentencia SQL (`consultas/19-subconsulta-where-all.sql`):**
```sql
SELECT
    r.id_reporte,
    r.id_notario,
    r.tipo_reporte,
    r.monto_total
FROM public.reporte_uif r
WHERE r.monto_total > ALL (
    SELECT r2.monto_total
    FROM public.reporte_uif r2
    JOIN public.entidad_reportante e2 ON r2.id_notario = e2.id_notario
    WHERE e2.sector_economico = 'Metales Preciosos y Joyería'
)
ORDER BY r.monto_total DESC;
```
3. **Resultado devuelto por PostgreSQL 17 (12 filas):**
```text
id_reporte | id_notario |         tipo_reporte          | monto_total 
------------+------------+-------------------------------+-------------
         36 |        106 | Operación Relevante           | 14929979.90
         74 |        154 | Aviso de Actividad Vulnerable | 14747382.27
        155 |         50 | Operación Preocupante         | 14745059.52
         76 |         25 | Operación Preocupante         | 14722167.63
          3 |         85 | Aviso de Actividad Vulnerable | 14703573.13
         79 |        163 | Operación Preocupante         | 14671421.89
        122 |        107 | Aviso de Actividad Vulnerable | 14558864.92
        180 |         93 | Operación Relevante           | 14545483.77
        100 |        126 | Operación Relevante           | 14307234.79
        175 |        136 | Operación Preocupante         | 14268375.99
        109 |        124 | Operación Relevante           | 14267647.23
        101 |         14 | Operación Inusual             | 14077204.17
(12 rows)
```
4. **Por qué es correcto / comprobación:** Comprobado obteniendo SELECT MAX(r2.monto_total) del sector 'Metales Preciosos y Joyería' ($14,018,194.15): las 12 filas devueltas superan estrictamente ese máximo sectorial.

---

## Consulta 20 — Subconsulta en FROM / Tabla derivada (1/2) (`consultas/20-subconsulta-from-1.sql`)

1. **Pregunta del dominio:** ¿Cuál es el promedio y el máximo del monto total acumulado por institución reportante dentro de cada sector económico (agregación en dos niveles)?
2. **Sentencia SQL (`consultas/20-subconsulta-from-1.sql`):**
```sql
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
```
3. **Resultado devuelto por PostgreSQL 17 (7 filas):**
```text
sector_economico       | entidades_activas | promedio_acumulado_por_entidad | mayor_acumulado_entidad 
------------------------------+-------------------+--------------------------------+-------------------------
 Vehículos y Blindaje         |                23 |                    14035110.83 |             30217199.42
 Bancario y Financiero        |                18 |                    12753417.05 |             36090878.63
 Inmobiliario y Construcción  |                15 |                    12627532.51 |             25849254.03
 Notarial y Fe Pública        |                14 |                    12059802.04 |             25949973.92
 Juegos con Apuesta y Sorteos |                19 |                    10586853.82 |             27375835.90
 Activos Virtuales y Fintech  |                20 |                    10149048.49 |             27669816.08
 Metales Preciosos y Joyería  |                16 |                     9616626.91 |             29782798.65
(7 rows)
```
4. **Por qué es correcto / comprobación:** Una consulta simple de un solo nivel no puede calcular AVG(SUM(monto_total)) con distinta granularidad (primero sumar por notario y luego promediar entre notarios del sector).

---

## Consulta 21 — Subconsulta en FROM / Tabla derivada (2/2) (`consultas/21-subconsulta-from-2.sql`)

1. **Pregunta del dominio:** ¿Qué reportes UIF contienen desgloses en 3 o más divisas distintas y presentan una brecha mayor a $10,000,000 entre el monto_total del encabezado y la suma de sus renglones en desglose?
2. **Sentencia SQL (`consultas/21-subconsulta-from-2.sql`):**
```sql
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
```
3. **Resultado devuelto por PostgreSQL 17 (12 filas):**
```text
id_reporte |         tipo_reporte          | monto_total | renglones | divisas_distintas | suma_desglose | brecha_no_desglosada 
------------+-------------------------------+-------------+-----------+-------------------+---------------+----------------------
        145 | Operación Inusual             | 13953752.15 |         3 |                 3 |      50396.54 |          13903355.61
         58 | Operación Inusual             | 13935867.26 |         3 |                 3 |      45107.92 |          13890759.34
         35 | Operación Inusual             | 13635610.24 |         3 |                 3 |      54298.05 |          13581312.19
         53 | Operación Relevante           | 13395681.20 |         3 |                 3 |      59963.93 |          13335717.27
        144 | Operación Preocupante         | 12222708.92 |         3 |                 3 |      71743.40 |          12150965.52
        154 | Operación Inusual             | 12147220.46 |         3 |                 3 |      51833.32 |          12095387.14
        127 | Operación Preocupante         | 11580492.16 |         3 |                 3 |      58843.33 |          11521648.83
        104 | Aviso de Actividad Vulnerable | 10888587.12 |         3 |                 3 |      86323.28 |          10802263.84
        133 | Operación Relevante           | 10477197.77 |         3 |                 3 |      55612.56 |          10421585.21
         31 | Aviso de Actividad Vulnerable | 10494739.12 |         3 |                 3 |      86833.69 |          10407905.43
         77 | Aviso de Actividad Vulnerable | 10184612.81 |         3 |                 3 |      59428.85 |          10125183.96
        181 | Operación Preocupante         | 10185044.82 |         3 |                 3 |      93813.06 |          10091231.76
(12 rows)
```
4. **Por qué es correcto / comprobación:** La tabla derivada pre-agrega la granularidad de detalle (desglose) antes de cruzarla 1 a 1 contra el encabezado (reporte_uif), evitando multiplicar monto_total por el número de renglones.

---

## Consulta 22 — Subconsulta correlacionada con EXISTS (1/3) (`consultas/22-correlacionada-exists.sql`)

1. **Pregunta del dominio:** ¿Qué operaciones vulnerables superan el valor pactado promedio histórico de su misma notaría y además involucran a un contribuyente que existe en lista_bloqueados?
2. **Sentencia SQL (`consultas/22-correlacionada-exists.sql`):**
```sql
SELECT
    ov.id_operacion,
    ov.id_notario,
    ov.rfc,
    ov.valor_pactado
FROM public.operacion_vulnerable ov
WHERE ov.valor_pactado > (
    SELECT AVG(ov2.valor_pactado)
    FROM public.operacion_vulnerable ov2
    WHERE ov2.id_notario = ov.id_notario
)
AND EXISTS (
    SELECT 1
    FROM public.lista_bloqueados lb
    WHERE lb.rfc = ov.rfc
)
ORDER BY ov.valor_pactado DESC;
```
3. **Resultado devuelto por PostgreSQL 17 (28 filas):**
```text
id_operacion | id_notario |      rfc      | valor_pactado 
--------------+------------+---------------+---------------
          144 |         12 | XEC120604HGZ  |    4876793.28
          159 |        131 | FFLA020410MYO |    4842237.69
          168 |        116 | RHOR4801070BV |    4317209.64
           31 |        181 | VIJB030209T64 |    4196198.03
          105 |         14 | RVUF521022BLJ |    4109952.64
          139 |         85 | ILB260220MAE  |    4038283.82
           32 |         22 | OCL150413MRU  |    4036535.91
          125 |        167 | VQV260802ZKW  |    3774324.44
          164 |         83 | IQX190413DUT  |    3565309.50
          137 |         58 | YAJL90060984D |    3469170.58
           92 |        165 | YAJL90060984D |    3368767.93
          151 |         96 | RVUF521022BLJ |    3307934.49
           55 |         75 | IQX190413DUT  |    3268763.66
          121 |         33 | MSQV460120C1Q |    3190445.04
           68 |          1 | VWAT560531L72 |    3047845.88
          155 |         82 | TRM020628UJO  |    3001750.32
           33 |        103 | SCU010209AT7  |    2948576.20
           85 |        190 | MSQV460120C1Q |    2832878.17
          163 |         96 | EZW070806RLR  |    2497953.00
          136 |         11 | YCAI050801FYO |    2484694.06
          174 |         87 | KOM200421TXH  |    2136250.69
          175 |        105 | PRI161106KFX  |    1843884.59
          150 |         54 | CXDL670401Y08 |    1532311.17
           23 |        189 | YYO060712DKT  |    1394101.75
           49 |         26 | RSU210810C9R  |    1239117.32
           69 |        173 | DWLX660221QDY |     875944.74
           18 |        196 | SCU010209AT7  |     701226.21
          104 |         64 | KQFS481015RIX |     548124.86
(28 rows)
```
4. **Por qué es correcto / comprobación:** Doble correlación por fila externa (ov.id_notario y ov.rfc); comprobado verificando que cada RFC aparece en lista_bloqueados y su valor_pactado rebasa la media de su id_notario.

---

## Consulta 23 — Subconsulta correlacionada con NOT EXISTS (2/3) (`consultas/23-correlacionada-not-exists.sql`)

1. **Pregunta del dominio:** ¿Qué transferencias bancarias superiores a $900,000 MXN aún NO han generado ninguna alerta en la tabla alerta (punto ciego de monitoreo)?
2. **Sentencia SQL (`consultas/23-correlacionada-not-exists.sql`):**
```sql
SELECT
    t.id_transaccion,
    t.cuenta_origen,
    t.cuenta_destino,
    t.monto,
    t.fecha_hora
FROM public.transaccion t
WHERE t.monto > 900000.00
  AND NOT EXISTS (
      SELECT 1
      FROM public.alerta a
      WHERE a.id_transaccion = t.id_transaccion
  )
ORDER BY t.monto DESC, t.id_transaccion ASC;
```
3. **Resultado devuelto por PostgreSQL 17 (10 filas):**
```text
id_transaccion |  cuenta_origen   |  cuenta_destino  |   monto   |     fecha_hora      
----------------+------------------+------------------+-----------+---------------------
             42 | 2745730319204663 | 5450459302319412 | 997010.99 | 2026-10-24 04:27:15
             97 | 8575866941300411 | 2115032704873526 | 986374.76 | 2026-04-25 02:02:19
             79 | 6221936982655407 | 3534784549443219 | 978571.54 | 2025-07-05 09:13:30
             52 | 7887706695651033 | 4826300802266222 | 978494.52 | 2024-12-31 14:30:10
            145 | 3731260790264202 | 4980622148760275 | 977366.96 | 2025-11-26 17:11:15
              7 | 4465798586728229 | 6521020379366730 | 975999.40 | 2026-05-22 16:53:38
            192 | 2068226289593803 | 4884333020521633 | 961890.36 | 2025-03-18 14:14:17
             33 | 7533366698248281 | 9579316708782282 | 952841.89 | 2026-10-08 09:42:40
             22 | 5446967597850399 | 9579316708782282 | 943537.39 | 2026-01-22 07:26:25
            173 | 5446967597850399 | 3731260790264202 | 908348.25 | 2025-11-17 00:18:13
(10 rows)
```
4. **Por qué es correcto / comprobación:** Comprobado buscando cada id_transaccion devuelto en la tabla alerta (0 coincidencias en las 10 transferencias listadas) y confirmando que todas superan $900,000.00.

---

## Consulta 24 — Subconsulta correlacionada con cuantificador universal «todos» / doble NOT EXISTS (3/3) (`consultas/24-correlacionada-todos.sql`)

1. **Pregunta del dominio:** ¿Qué entidades reportantes han emitido reportes en TODOS los tipos de reporte de riesgo especial ('Operación Inusual', 'Operación Preocupante' y 'Aviso de Actividad Vulnerable')?
2. **Sentencia SQL (`consultas/24-correlacionada-todos.sql`):**
```sql
SELECT
    e.id_notario,
    e.nombre_institucion,
    e.sector_economico
FROM public.entidad_reportante e
WHERE NOT EXISTS (
    SELECT 1
    FROM (
        VALUES
            ('Operación Inusual'),
            ('Operación Preocupante'),
            ('Aviso de Actividad Vulnerable')
    ) AS tipos_requeridos(tipo)
    WHERE NOT EXISTS (
        SELECT 1
        FROM public.reporte_uif r
        WHERE r.id_notario = e.id_notario
          AND r.tipo_reporte = tipos_requeridos.tipo
    )
)
ORDER BY e.id_notario ASC;
```
3. **Resultado devuelto por PostgreSQL 17 (4 filas):**
```text
id_notario |          nombre_institucion           |       sector_economico       
------------+---------------------------------------+------------------------------
         25 | Esquivel y Vigil y Asociados SA de CV | Bancario y Financiero
         99 | Roldán Covarrubias y Zayas SA de CV   | Juegos con Apuesta y Sorteos
        164 | Monroy-Guerra S.A. SA de CV           | Metales Preciosos y Joyería
        189 | Niño Olivo y Saiz SA de CV            | Notarial y Fe Pública
(4 rows)
```
4. **Por qué es correcto / comprobación:** Comprobado listando los reportes de las 4 entidades devueltas (id_notario 25, 99, 164 y 189): cada una posee al menos un reporte en las 3 categorías exigidas.

---

## Consulta 25 — Consulta analítica con WITH y funciones de ventana RANK y SUM OVER (1/3) (`consultas/25-analitica-cte-ventana-1.sql`)

1. **Pregunta del dominio:** ¿Cuáles son las 2 entidades con mayor monto reportado dentro de cada sector económico y qué porcentaje representan respecto al total de su sector?
2. **Sentencia SQL (`consultas/25-analitica-cte-ventana-1.sql`):**
```sql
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
```
3. **Resultado devuelto por PostgreSQL 17 (14 filas):**
```text
sector_economico       | pos_sector | id_notario |              nombre_institucion               | total_entidad | pct_sector 
------------------------------+------------+------------+-----------------------------------------------+---------------+------------
 Activos Virtuales y Fintech  |          1 |         53 | Club Solano Mora y Godínez SA de CV           |   27669816.08 |      13.63
 Activos Virtuales y Fintech  |          2 |         12 | Pichardo S.A. de C.V. SA de CV                |   21450158.98 |      10.57
 Bancario y Financiero        |          1 |         25 | Esquivel y Vigil y Asociados SA de CV         |   36090878.63 |      15.72
 Bancario y Financiero        |          2 |         85 | Téllez-Olvera SA de CV                        |   28514662.88 |      12.42
 Inmobiliario y Construcción  |          1 |        154 | Industrias Villagómez y Alcántar SA de CV     |   25849254.03 |      13.65
 Inmobiliario y Construcción  |          2 |        124 | Zepeda A.C. SA de CV                          |   25708490.25 |      13.57
 Juegos con Apuesta y Sorteos |          1 |          2 | Villaseñor-Esquibel SA de CV                  |   27375835.90 |      13.61
 Juegos con Apuesta y Sorteos |          2 |         99 | Roldán Covarrubias y Zayas SA de CV           |   20881758.86 |      10.38
 Metales Preciosos y Joyería  |          1 |         18 | Gaona y Acosta e Hijos SA de CV               |   29782798.65 |      19.36
 Metales Preciosos y Joyería  |          2 |         10 | Corporacin Aguilera Sisneros y Villa SA de CV |   19658115.51 |      12.78
 Notarial y Fe Pública        |          1 |         93 | Rentería-Báez SA de CV                        |   25949973.92 |      15.37
 Notarial y Fe Pública        |          2 |        189 | Niño Olivo y Saiz SA de CV                    |   25229044.08 |      14.94
 Vehículos y Blindaje         |          1 |        179 | Santiago Prieto y Cortés SA de CV             |   30217199.42 |       9.36
 Vehículos y Blindaje         |          2 |        148 | Canales y Terán y Asociados SA de CV          |   29583099.61 |       9.16
(14 rows)
```
4. **Por qué es correcto / comprobación:** Usa CTE (WITH) y dos funciones de ventana (RANK y SUM OVER particionadas por sector): devuelve exactamente los líderes 1 y 2 de cada uno de los 7 sectores (14 filas).

---

## Consulta 26 — Consulta analítica con acumulado progresivo y media móvil en ventana (2/3) (`consultas/26-analitica-ventana-acumulado-2.sql`)

1. **Pregunta del dominio:** Para las 10 transferencias de mayor monto que detonaron alerta 'Crítica', ¿cómo evolucionan cronológicamente el monto acumulado progresivo y el promedio móvil de 3 eventos?
2. **Sentencia SQL (`consultas/26-analitica-ventana-acumulado-2.sql`):**
```sql
WITH top_criticas AS (
    SELECT DISTINCT
        t.id_transaccion,
        t.fecha_hora,
        t.cuenta_origen,
        t.monto
    FROM public.transaccion t
    JOIN public.alerta a ON a.id_transaccion = t.id_transaccion
    WHERE a.nivel_riesgo = 'Crítico'
    ORDER BY t.monto DESC
    LIMIT 10
)
SELECT
    id_transaccion,
    fecha_hora,
    cuenta_origen,
    monto,
    SUM(monto) OVER (
        ORDER BY fecha_hora ASC, id_transaccion ASC
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS monto_acumulado_progresivo,
    ROUND(AVG(monto) OVER (
        ORDER BY fecha_hora ASC, id_transaccion ASC
        ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
    ), 2) AS media_movil_3_eventos
FROM top_criticas
ORDER BY fecha_hora ASC, id_transaccion ASC;
```
3. **Resultado devuelto por PostgreSQL 17 (10 filas):**
```text
id_transaccion |     fecha_hora      |  cuenta_origen   |   monto   | monto_acumulado_progresivo | media_movil_3_eventos 
----------------+---------------------+------------------+-----------+----------------------------+-----------------------
              3 | 2024-12-31 08:41:59 | 9059231552006101 | 931484.51 |                  931484.51 |             931484.51
            101 | 2025-02-02 13:52:21 | 3034484965218178 | 792120.81 |                 1723605.32 |             861802.66
             14 | 2025-02-07 14:22:32 | 6385728302345922 | 846685.97 |                 2570291.29 |             856763.76
             85 | 2025-04-16 07:48:48 | 2801661046809953 | 871353.49 |                 3441644.78 |             836720.09
            133 | 2025-08-08 13:48:26 | 2100590128581265 | 939647.00 |                 4381291.78 |             885895.49
             34 | 2025-11-03 21:23:00 | 1691996267280637 | 807572.30 |                 5188864.08 |             872857.60
            148 | 2026-02-15 11:32:06 | 2615639639411028 | 801271.39 |                 5990135.47 |             849496.90
            167 | 2026-05-12 21:28:49 | 1169389549057533 | 894657.49 |                 6884792.96 |             834500.39
            111 | 2026-08-27 13:44:09 | 9458497750856794 | 896706.59 |                 7781499.55 |             864211.82
            193 | 2026-09-08 15:26:21 | 7188366313795421 | 793256.66 |                 8574756.21 |             861540.25
(10 rows)
```
4. **Por qué es correcto / comprobación:** Verificado a mano fila por fila: el acumulado progresivo de la fila k es igual al de la fila k-1 más monto_k, y la fila 10 acumula la suma exacta de las 10 transferencias.

---

## Consulta 27 — Consulta analítica con LAG y DENSE_RANK en ventana (3/3) (`consultas/27-analitica-ventana-lag-3.sql`)

1. **Pregunta del dominio:** En las entidades con 3 o más reportes emitidos, ¿cuál fue la variación monetaria respecto al reporte inmediato anterior de esa misma entidad (LAG) y su rango interno (DENSE_RANK)?
2. **Sentencia SQL (`consultas/27-analitica-ventana-lag-3.sql`):**
```sql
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
```
3. **Resultado devuelto por PostgreSQL 17 (63 filas):**
```text
id_notario | id_reporte | fecha_recepcion | monto_total | monto_reporte_previo | variacion_respecto_previo | rango_monto_en_entidad 
------------+------------+-----------------+-------------+----------------------+---------------------------+------------------------
          2 |         57 | 2025-11-11      | 11597524.94 |                      |                           |                      1
          2 |        165 | 2026-09-21      |  9064623.83 |          11597524.94 |               -2532901.11 |                      2
          2 |         22 | 2026-10-06      |  6713687.13 |           9064623.83 |               -2350936.70 |                      3
          5 |         81 | 2025-12-05      |  5766452.42 |                      |                           |                      1
          5 |         49 | 2026-01-05      |  2699687.23 |           5766452.42 |               -3066765.19 |                      2
          5 |         60 | 2026-10-26      |   467765.34 |           2699687.23 |               -2231921.89 |                      3
         12 |         32 | 2025-12-03      | 13288850.18 |                      |                           |                      1
         12 |         64 | 2026-08-24      |  7711876.50 |          13288850.18 |               -5576973.68 |                      2
         12 |         40 | 2026-10-14      |   449432.30 |           7711876.50 |               -7262444.20 |                      3
         18 |         46 | 2026-02-01      |  8249006.68 |                      |                           |                      2
         18 |         35 | 2026-07-19      | 13635610.24 |           8249006.68 |                5386603.56 |                      1
         18 |        148 | 2026-09-05      |  7898181.73 |          13635610.24 |               -5737428.51 |                      3
         25 |         63 | 2026-03-28      | 10873971.88 |                      |                           |                      2
         25 |         31 | 2026-09-05      | 10494739.12 |          10873971.88 |                -379232.76 |                      3
         25 |         76 | 2026-10-24      | 14722167.63 |          10494739.12 |                4227428.51 |                      1
         43 |         39 | 2026-01-04      |  3150212.83 |                      |                           |                      3
         43 |        140 | 2026-03-30      |  3830424.97 |           3150212.83 |                 680212.14 |                      2
         43 |        158 | 2026-05-28      |  4432227.50 |           3830424.97 |                 601802.53 |                      1
         44 |        191 | 2026-05-04      |  1626771.67 |                      |                           |                      2
         44 |        150 | 2026-05-20      |  5651038.26 |           1626771.67 |                4024266.59 |                      1
         44 |        147 | 2026-10-28      |    73599.73 |           5651038.26 |               -5577438.53 |                      3
         45 |         28 | 2025-11-12      |  3774565.52 |                      |                           |                      3
         45 |        116 | 2025-12-04      |  5737731.05 |           3774565.52 |                1963165.53 |                      2
         45 |         69 | 2026-07-16      |  6061985.37 |           5737731.05 |                 324254.32 |                      1
         53 |         17 | 2026-01-14      | 13063213.56 |                      |                           |                      2
         53 |         95 | 2026-03-26      | 13604149.26 |          13063213.56 |                 540935.70 |                      1
         53 |          4 | 2026-10-27      |  1002453.26 |          13604149.26 |              -12601696.00 |                      3
         85 |         91 | 2026-06-21      |  4207990.33 |                      |                           |                      3
         85 |          6 | 2026-10-27      |  9603099.42 |           4207990.33 |                5395109.09 |                      2
         85 |          3 | 2026-10-30      | 14703573.13 |           9603099.42 |                5100473.71 |                      1
         93 |        180 | 2025-11-13      | 14545483.77 |                      |                           |                      1
         93 |        170 | 2025-12-27      |  5707613.69 |          14545483.77 |               -8837870.08 |                      2
         93 |        110 | 2026-01-25      |  5696876.46 |           5707613.69 |                 -10737.23 |                      3
         96 |         59 | 2026-10-26      |  3039786.08 |                      |                           |                      3
         96 |         87 | 2026-10-27      |  4484390.22 |           3039786.08 |                1444604.14 |                      2
         96 |        123 | 2026-10-31      |  7368789.16 |           4484390.22 |                2884398.94 |                      1
         99 |        138 | 2026-01-12      | 10605743.09 |                      |                           |                      1
         99 |         11 | 2026-10-17      |  3128089.83 |          10605743.09 |               -7477653.26 |                      3
         99 |          5 | 2026-10-31      |  7147925.94 |           3128089.83 |                4019836.11 |                      2
        102 |         43 | 2026-05-06      |   210523.55 |                      |                           |                      2
        102 |        146 | 2026-07-21      |   145983.59 |            210523.55 |                 -64539.96 |                      3
        102 |         67 | 2026-08-06      |  1856019.22 |            145983.59 |                1710035.63 |                      1
        148 |        198 | 2026-03-26      |  9677598.78 |                      |                           |                      2
        148 |         25 | 2026-09-28      | 11072496.13 |           9677598.78 |                1394897.35 |                      1
        148 |         20 | 2026-10-03      |  8833004.70 |          11072496.13 |               -2239491.43 |                      3
        159 |         29 | 2025-12-19      |  6894530.87 |                      |                           |                      2
        159 |         86 | 2026-01-25      |   945849.10 |           6894530.87 |               -5948681.77 |                      3
        159 |        177 | 2026-09-07      |  7747964.32 |            945849.10 |                6802115.22 |                      1
        164 |         41 | 2026-04-22      |  5748275.74 |                      |                           |                      2
        164 |        179 | 2026-07-31      |   298623.05 |           5748275.74 |               -5449652.69 |                      3
        164 |         82 | 2026-09-04      |  7576129.66 |            298623.05 |                7277506.61 |                      1
        171 |         19 | 2025-12-25      |  2423779.69 |                      |                           |                      2
        171 |         80 | 2026-05-10      |  1059326.58 |           2423779.69 |               -1364453.11 |                      3
        171 |         96 | 2026-10-19      | 12031704.52 |           1059326.58 |               10972377.94 |                      1
        179 |        173 | 2025-12-26      | 10892041.80 |                      |                           |                      1
        179 |         77 | 2026-05-26      | 10184612.81 |          10892041.80 |                -707428.99 |                      2
        179 |         97 | 2026-08-05      |  9140544.81 |          10184612.81 |               -1044068.00 |                      3
        189 |        131 | 2026-06-12      |  3673175.39 |                      |                           |                      3
        189 |        181 | 2026-06-20      | 10185044.82 |           3673175.39 |                6511869.43 |                      2
        189 |         85 | 2026-10-04      | 11370823.87 |          10185044.82 |                1185779.05 |                      1
        193 |        163 | 2026-09-12      |  9996568.06 |                      |                           |                      1
        193 |        176 | 2026-09-25      |  5558026.93 |           9996568.06 |               -4438541.13 |                      3
        193 |        128 | 2026-09-27      |  7668645.03 |           5558026.93 |                2110618.10 |                      2
(63 rows)
```
4. **Por qué es correcto / comprobación:** En el primer reporte cronológico de cada id_notario, LAG devuelve NULL correctamente; en los subsecuentes, monto_total - monto_reporte_previo cuadra exactamente con variacion_respecto_previo.

---
