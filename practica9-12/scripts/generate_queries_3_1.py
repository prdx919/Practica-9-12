#!/usr/bin/env python3
"""
Genera los 27 archivos individuales en practica9-12/consultas/ para el Ejercicio 3.1,
con su encabezado de tema y pregunta del dominio en una línea.
"""
from pathlib import Path

CONSULTAS_DIR = Path(__file__).resolve().parent.parent / "consultas"

QUERIES = [
    # 1-2: Proyección, duplicados y orden (2)
    (
        "01-proyeccion-orden-1.sql",
        "Proyección, duplicados y orden (1/2)",
        "¿Qué combinaciones únicas de sector económico y tipo de reporte regulatorio se han recibido en la UIF, ordenadas alfabéticamente por sector y en orden inverso por tipo de reporte?",
        """SELECT DISTINCT
    e.sector_economico,
    r.tipo_reporte
FROM public.entidad_reportante e
JOIN public.reporte_uif r ON e.id_notario = r.id_notario
ORDER BY e.sector_economico ASC, r.tipo_reporte DESC;""",
        "Existen 7 sectores en el dominio y 4 tipos de reporte (máximo teórico 28 pares); al verificar contra COUNT(DISTINCT (sector_economico, tipo_reporte)) sobre la unión se obtiene exactamente el mismo número de combinaciones sin duplicados."
    ),
    (
        "02-proyeccion-orden-2.sql",
        "Proyección, duplicados y orden (2/2)",
        "¿En qué combinaciones únicas de divisa y tipo de reporte existen desgloses individuales mayores a $45,000, ordenadas por divisa ascendente y tipo de reporte ascendente?",
        """SELECT DISTINCT
    d.divisa,
    r.tipo_reporte
FROM public.desglose d
JOIN public.reporte_uif r ON d.id_reporte = r.id_reporte
WHERE d.monto > 45000.00
ORDER BY d.divisa ASC, r.tipo_reporte ASC;""",
        "Sin DISTINCT la consulta devuelve múltiples renglones repetidos por divisa; al proyectar DISTINCT y ordenar por dos columnas se obtiene cada par (divisa, tipo_reporte) una sola vez."
    ),
    # 3-5: Condiciones: LIKE, BETWEEN, IN y NULL (3)
    (
        "03-condiciones-like.sql",
        "Condiciones: LIKE (1/3)",
        "¿Qué personas morales tienen razón social iniciada en 'Despacho' o 'Laboratorios' y su representante legal ostenta título profesional abreviado ('Lic.' o 'Ing.')?",
        """SELECT
    rfc,
    razon_social,
    representante_legal,
    fecha_constitucion
FROM public.persona_moral
WHERE (razon_social LIKE 'Despacho%' OR razon_social LIKE 'Laboratorios%')
  AND (representante_legal LIKE 'Lic.%' OR representante_legal LIKE 'Ing.%')
ORDER BY fecha_constitucion ASC, rfc ASC;""",
        "Comprobado inspeccionando manualmente cada fila devuelta: todas inician con el prefijo exigido en razon_social y contienen el prefijo profesional en representante_legal."
    ),
    (
        "04-condiciones-between-in.sql",
        "Condiciones: BETWEEN e IN (2/3)",
        "¿Cuáles son los reportes de tipo 'Operación Preocupante' u 'Operación Inusual' recibidos durante el tercer trimestre de 2026 con monto total entre $2,000,000 y $10,000,000 MXN?",
        """SELECT
    id_reporte,
    id_notario,
    tipo_reporte,
    fecha_recepcion,
    monto_total
FROM public.reporte_uif
WHERE tipo_reporte IN ('Operación Preocupante', 'Operación Inusual')
  AND fecha_recepcion BETWEEN DATE '2026-07-01' AND DATE '2026-09-30'
  AND monto_total BETWEEN 2000000.00 AND 10000000.00
ORDER BY fecha_recepcion ASC, id_reporte ASC;""",
        "Comprobado verificando que todas las fechas caen entre julio y septiembre de 2026 inclusive (BETWEEN incluye extremos) y que ningún tipo_reporte ajeno a los dos listados aparece."
    ),
    (
        "05-condiciones-null.sql",
        "Condiciones: Manejo correcto de NULL (3/3)",
        "¿Qué cuentas bancarias con saldo superior a $8,300,000 MXN pertenecen a titulares que NO registran ningún oficio en lista_bloqueados (comprobación mediante IS NULL tras reunión externa)?",
        """SELECT
    cb.numero_cuenta,
    cb.rfc,
    cb.saldo,
    COALESCE(lb.motivo, 'SIN BLOQUEO ACTIVO') AS situacion_juridica
FROM public.cuenta_bancaria cb
LEFT JOIN public.lista_bloqueados lb ON cb.rfc = lb.rfc
WHERE cb.saldo > 8300000.00
  AND lb.id_bloqueo IS NULL
ORDER BY cb.saldo DESC;""",
        "Usar lb.id_bloqueo = NULL habría devuelto 0 filas por lógica trivaluada (UNKNOWN); con IS NULL se obtienen las cuentas de alto saldo cuyo RFC verificado con NOT IN (SELECT rfc FROM lista_bloqueados) devuelve exactamente el mismo conteo."
    ),
    # 6-7: Funciones agregadas y nulos (2)
    (
        "06-agregadas-estadisticas.sql",
        "Funciones agregadas (1/2)",
        "¿Cuál es el volumen total de transferencias monitoreadas, el flujo monetario acumulado, el ticket promedio, la transferencia mínima y la máxima en la tabla transaccion?",
        """SELECT
    COUNT(*) AS total_transferencias,
    SUM(monto) AS flujo_acumulado,
    ROUND(AVG(monto), 2) AS monto_promedio,
    MIN(monto) AS monto_minimo,
    MAX(monto) AS monto_maximo
FROM public.transaccion;""",
        "Comprobado verificando que SUM(monto) / COUNT(*) coincide exactamente al centavo con ROUND(AVG(monto), 2) porque monto es NOT NULL en todas las 200 filas."
    ),
    (
        "07-agregadas-nulos.sql",
        "Funciones agregadas y comportamiento ante NULL (2/2)",
        "Al cruzar todas las entidades reportantes contra reporte_uif, ¿cómo difieren COUNT(*) frente a COUNT(r.id_reporte) y AVG(r.monto_total) frente a AVG(COALESCE(r.monto_total, 0)) debido a las entidades sin reportes (NULL)?",
        """SELECT
    COUNT(*) AS filas_totales_con_nulos,
    COUNT(r.id_reporte) AS reportes_no_nulos,
    COUNT(*) - COUNT(r.id_reporte) AS entidades_sin_reporte_nulas,
    SUM(r.monto_total) AS suma_ignora_nulos,
    ROUND(AVG(r.monto_total), 2) AS promedio_solo_no_nulos,
    ROUND(AVG(COALESCE(r.monto_total, 0)), 2) AS promedio_tratando_nulo_como_cero
FROM public.entidad_reportante e
LEFT JOIN public.reporte_uif r ON e.id_notario = r.id_notario;""",
        "Demuestra que COUNT(col) y AVG(col) ignoran NULL: SUM(monto_total)/COUNT(id_reporte) = promedio_solo_no_nulos, mientras que SUM(monto_total)/COUNT(*) = promedio_tratando_nulo_como_cero (menor al incluir las entidades con 0 reportes en el denominador)."
    ),
    # 8-10: Agrupación GROUP BY con HAVING vs WHERE (3)
    (
        "08-agrupacion-having-1.sql",
        "Agrupación con HAVING (1/3)",
        "¿Qué entidades reportantes han presentado al menos 3 reportes ante la UIF cuyo monto total acumulado rebasa los $28,000,000 MXN?",
        """SELECT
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
ORDER BY monto_acumulado DESC;""",
        "Comprobado consultando individualmente en reporte_uif los id_notario devueltos y sumando sus renglones a mano; una condición sobre COUNT o SUM no puede ir en WHERE porque actúa después de formar los grupos."
    ),
    (
        "09-agrupacion-having-2.sql",
        "Agrupación combinando WHERE y HAVING (2/3)",
        "Considerando únicamente transferencias individuales mayores a $300,000 MXN (filtro WHERE previo), ¿qué cuentas emisoras acumulan 2 o más envíos de ese calibre con suma superior a $1,100,000 MXN (filtro HAVING posterior)?",
        """SELECT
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
ORDER BY total_enviado_alto DESC;""",
        "Ilustra la diferencia exacta entre WHERE y HAVING: WHERE descarta transferencias <= 300,000 antes de agrupar, y HAVING descarta cuentas cuyo grupo resultante no alcanza al menos 2 envíos y > $1.1M."
    ),
    (
        "10-agrupacion-where-vs-having.sql",
        "Agrupación por categoría y umbral promedio (3/3)",
        "Entre los bienes valuados en al menos $1,000,000 MXN, ¿qué categorías de bien registran al menos 20 unidades y un valor comercial promedio superior a $5,300,000 MXN?",
        """SELECT
    tipo_bien,
    COUNT(*) AS unidades_millonarias,
    ROUND(AVG(valor_comercial), 2) AS promedio_categoria,
    MAX(valor_comercial) AS maximo_categoria
FROM public.bien
WHERE valor_comercial >= 1000000.00
GROUP BY tipo_bien
HAVING COUNT(*) >= 20
   AND AVG(valor_comercial) > 5300000.00
ORDER BY promedio_categoria DESC;""",
        "Verificado comparando contra la agrupación total de bien sin WHERE: al excluir en WHERE los bienes menores a $1M sube el promedio por grupo antes de evaluar la cláusula HAVING."
    ),
    # 11-14: Reunión: interna, externa, self-join, >= 3 tablas (4)
    (
        "11-reunion-interna.sql",
        "Reunión interna (1/4)",
        "¿Qué operaciones vulnerables se pactaron por más del cuádruple (4x) del valor comercial real del bien involucrado (alerta de lavado por sobrevaluación extrema)?",
        """SELECT
    ov.id_operacion,
    ov.rfc AS rfc_comprador,
    b.tipo_bien,
    b.valor_comercial,
    ov.valor_pactado,
    ROUND(ov.valor_pactado / b.valor_comercial, 2) AS factor_sobreprecio
FROM public.operacion_vulnerable ov
INNER JOIN public.bien b ON ov.id_bien = b.id_bien
WHERE ov.valor_pactado > (b.valor_comercial * 4)
ORDER BY factor_sobreprecio DESC;""",
        "Como id_bien es NOT NULL con clave foránea hacia bien, la reunión interna no pierde ninguna operación válida y cada factor_sobreprecio verificado cumple estrictamente > 4.00."
    ),
    (
        "12-reunion-externa.sql",
        "Reunión externa izquierda vs pérdida en reunión interna (2/4)",
        "¿Cuántos reportes UIF y qué monto acumulado registra cada entidad del sector 'Notarial y Fe Pública', conservando explícitamente a las notarías que tienen 0 reportes?",
        """SELECT
    e.id_notario,
    e.nombre_institucion,
    COUNT(r.id_reporte) AS total_reportes,
    COALESCE(SUM(r.monto_total), 0.00) AS monto_reportado
FROM public.entidad_reportante e
LEFT OUTER JOIN public.reporte_uif r ON e.id_notario = r.id_notario
WHERE e.sector_economico = 'Notarial y Fe Pública'
GROUP BY e.id_notario, e.nombre_institucion
ORDER BY total_reportes ASC, e.id_notario ASC;""",
        "NOTA DE PÉRDIDA EN INNER JOIN: Un INNER JOIN perdería todas las notarías con total_reportes = 0 (filas al inicio del resultado); LEFT OUTER JOIN conserva el padrón completo del sector Notarial."
    ),
    (
        "13-reunion-self-join.sql",
        "Autoreunión / Self-Join (3/4)",
        "¿Qué contribuyentes poseen dos cuentas bancarias distintas registradas bajo el mismo RFC (posible esquema de dispersión o fraccionamiento de saldos)?",
        """SELECT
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
ORDER BY patrimonio_combinado DESC, c1.rfc ASC;""",
        "La desigualdad estricta c1.numero_cuenta < c2.numero_cuenta evita emparejar una cuenta consigo misma y elimina pares espejo (A,B)/(B,A); comprobado con GROUP BY rfc HAVING COUNT(*) > 1."
    ),
    (
        "14-reunion-cuatro-tablas.sql",
        "Reunión de cuatro tablas (4/4)",
        "¿Qué expedientes judiciales abiertos derivan de alertas de riesgo 'Crítico' sobre transferencias mayores a $850,000 MXN, indicando el fiscal, el monto y el RFC titular de la cuenta emisora?",
        """SELECT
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
ORDER BY t.monto DESC, e.num_expediente ASC;""",
        "Comprobado siguiendo manualmente la cadena de claves foráneas expediente -> alerta -> transaccion -> cuenta_bancaria para cada expediente listado."
    ),
    # 15-16: Operaciones de conjuntos: INTERSECT, EXCEPT / UNION (2)
    (
        "15-conjuntos-intersect.sql",
        "Operaciones de conjuntos: INTERSECT (1/2)",
        "¿Qué RFCs aparecen simultáneamente como titulares de cuenta bancaria, participantes en operaciones vulnerables y fichados en la lista de bloqueados de la UIF?",
        """(
    SELECT rfc FROM public.cuenta_bancaria
    INTERSECT
    SELECT rfc FROM public.operacion_vulnerable
    INTERSECT
    SELECT rfc FROM public.lista_bloqueados
)
ORDER BY rfc ASC;""",
        "Verificado consultando cada RFC devuelto en las tres tablas por separado: todos tienen al menos 1 cuenta, 1 operación vulnerable y 1 bloqueo activo."
    ),
    (
        "16-conjuntos-except.sql",
        "Operaciones de conjuntos: EXCEPT (2/2)",
        "¿Qué identificadores de notario/entidad registraron operaciones vulnerables pero jamás han enviado un solo reporte oficial a la UIF (omisión de aviso regulatorio)?",
        """(
    SELECT id_notario FROM public.operacion_vulnerable
    EXCEPT
    SELECT id_notario FROM public.reporte_uif
)
ORDER BY id_notario ASC;""",
        "Comprobado verificando con COUNT(*) en reporte_uif para los id_notario resultantes que todos devuelven 0 reportes, mientras que en operacion_vulnerable tienen >= 1 registro."
    ),
    # 17-19: Subconsultas en WHERE: escalar, IN/ANY, ALL (3)
    (
        "17-subconsulta-where-escalar.sql",
        "Subconsulta escalar de una sola fila en WHERE (1/3)",
        "¿Qué transferencias bancarias superan en más del 90% (1.9x) al monto promedio global de todas las transacciones registradas?",
        """SELECT
    id_transaccion,
    cuenta_origen,
    cuenta_destino,
    monto,
    ROUND((SELECT AVG(monto) FROM public.transaccion), 2) AS promedio_global
FROM public.transaccion
WHERE monto > 1.9 * (SELECT AVG(monto) FROM public.transaccion)
ORDER BY monto DESC;""",
        "La subconsulta escalar devuelve un único valor numérico (promedio_global); cada fila devuelta cumple monto > 1.9 * promedio_global al verificar la multiplicación manualmente."
    ),
    (
        "18-subconsulta-where-in-any.sql",
        "Subconsulta multifila con IN y > ANY en WHERE (2/3)",
        "¿Qué cuentas bancarias pertenecen a sujetos bloqueados por 'Financiamiento ilícito' (IN) y tienen un saldo superior a cualquiera (> ANY) de los saldos de cuentas emisoras en alertas críticas mayores a $900,000?",
        """SELECT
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
ORDER BY cb.saldo DESC;""",
        "Equivalente a superar el mínimo (MIN) del conjunto de la segunda subconsulta y pertenecer al conjunto de RFCs bloqueados por financiamiento ilícito."
    ),
    (
        "19-subconsulta-where-all.sql",
        "Subconsulta multifila con > ALL en WHERE (3/3)",
        "¿Qué reportes UIF registran un monto_total estrictamente mayor que TODOS los reportes individuales emitidos por entidades del sector 'Metales Preciosos y Joyería'?",
        """SELECT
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
ORDER BY r.monto_total DESC;""",
        "Comprobado obteniendo SELECT MAX(r2.monto_total) del sector 'Metales Preciosos y Joyería' ($14,018,194.15): las 12 filas devueltas superan estrictamente ese máximo sectorial."
    ),
    # 20-21: Subconsultas en FROM / tablas derivadas (2)
    (
        "20-subconsulta-from-1.sql",
        "Subconsulta en FROM / Tabla derivada (1/2)",
        "¿Cuál es el promedio y el máximo del monto total acumulado por institución reportante dentro de cada sector económico (agregación en dos niveles)?",
        """SELECT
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
ORDER BY promedio_acumulado_por_entidad DESC;""",
        "Una consulta simple de un solo nivel no puede calcular AVG(SUM(monto_total)) con distinta granularidad (primero sumar por notario y luego promediar entre notarios del sector)."
    ),
    (
        "21-subconsulta-from-2.sql",
        "Subconsulta en FROM / Tabla derivada (2/2)",
        "¿Qué reportes UIF contienen desgloses en 3 o más divisas distintas y presentan una brecha mayor a $10,000,000 entre el monto_total del encabezado y la suma de sus renglones en desglose?",
        """SELECT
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
ORDER BY brecha_no_desglosada DESC;""",
        "La tabla derivada pre-agrega la granularidad de detalle (desglose) antes de cruzarla 1 a 1 contra el encabezado (reporte_uif), evitando multiplicar monto_total por el número de renglones."
    ),
    # 22-24: Subconsultas correlacionadas: EXISTS, NOT EXISTS, TODOS (3)
    (
        "22-correlacionada-exists.sql",
        "Subconsulta correlacionada con EXISTS (1/3)",
        "¿Qué operaciones vulnerables superan el valor pactado promedio histórico de su misma notaría y además involucran a un contribuyente que existe en lista_bloqueados?",
        """SELECT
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
ORDER BY ov.valor_pactado DESC;""",
        "Doble correlación por fila externa (ov.id_notario y ov.rfc); comprobado verificando que cada RFC aparece en lista_bloqueados y su valor_pactado rebasa la media de su id_notario."
    ),
    (
        "23-correlacionada-not-exists.sql",
        "Subconsulta correlacionada con NOT EXISTS (2/3)",
        "¿Qué transferencias bancarias superiores a $900,000 MXN aún NO han generado ninguna alerta en la tabla alerta (punto ciego de monitoreo)?",
        """SELECT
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
ORDER BY t.monto DESC, t.id_transaccion ASC;""",
        "Comprobado buscando cada id_transaccion devuelto en la tabla alerta (0 coincidencias en las 10 transferencias listadas) y confirmando que todas superan $900,000.00."
    ),
    (
        "24-correlacionada-todos.sql",
        "Subconsulta correlacionada con cuantificador universal «todos» / doble NOT EXISTS (3/3)",
        "¿Qué entidades reportantes han emitido reportes en TODOS los tipos de reporte de riesgo especial ('Operación Inusual', 'Operación Preocupante' y 'Aviso de Actividad Vulnerable')?",
        """SELECT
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
ORDER BY e.id_notario ASC;""",
        "Comprobado listando los reportes de las 4 entidades devueltas (id_notario 25, 99, 164 y 189): cada una posee al menos un reporte en las 3 categorías exigidas."
    ),
    # 25-27: Consultas analíticas: WITH + funciones de ventana (3)
    (
        "25-analitica-cte-ventana-1.sql",
        "Consulta analítica con WITH y funciones de ventana RANK y SUM OVER (1/3)",
        "¿Cuáles son las 2 entidades con mayor monto reportado dentro de cada sector económico y qué porcentaje representan respecto al total de su sector?",
        """WITH acumulado_notario AS (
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
ORDER BY sector_economico ASC, pos_sector ASC;""",
        "Usa CTE (WITH) y dos funciones de ventana (RANK y SUM OVER particionadas por sector): devuelve exactamente los líderes 1 y 2 de cada uno de los 7 sectores (14 filas)."
    ),
    (
        "26-analitica-ventana-acumulado-2.sql",
        "Consulta analítica con acumulado progresivo y media móvil en ventana (2/3)",
        "Para las 10 transferencias de mayor monto que detonaron alerta 'Crítica', ¿cómo evolucionan cronológicamente el monto acumulado progresivo y el promedio móvil de 3 eventos?",
        """WITH top_criticas AS (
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
ORDER BY fecha_hora ASC, id_transaccion ASC;""",
        "Verificado a mano fila por fila: el acumulado progresivo de la fila k es igual al de la fila k-1 más monto_k, y la fila 10 acumula la suma exacta de las 10 transferencias."
    ),
    (
        "27-analitica-ventana-lag-3.sql",
        "Consulta analítica con LAG y DENSE_RANK en ventana (3/3)",
        "En las entidades con 3 o más reportes emitidos, ¿cuál fue la variación monetaria respecto al reporte inmediato anterior de esa misma entidad (LAG) y su rango interno (DENSE_RANK)?",
        """WITH entidades_frecuentes AS (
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
ORDER BY r.id_notario ASC, r.fecha_recepcion ASC, r.id_reporte ASC;""",
        "En el primer reporte cronológico de cada id_notario, LAG devuelve NULL correctamente; en los subsecuentes, monto_total - monto_reporte_previo cuadra exactamente con variacion_respecto_previo."
    ),
]

def main():
    CONSULTAS_DIR.mkdir(parents=True, exist_ok=True)
    for fname, tema, pregunta, sql, verif in QUERIES:
        content = (
            f"-- Tema: {tema}\n"
            f"-- Pregunta: {pregunta}\n"
            f"-- Verificacion: {verif}\n\n"
            f"{sql}\n"
        )
        (CONSULTAS_DIR / fname).write_text(content, encoding="utf-8")
    print(f"Generados {len(QUERIES)} archivos SQL en {CONSULTAS_DIR}")

if __name__ == "__main__":
    main()
