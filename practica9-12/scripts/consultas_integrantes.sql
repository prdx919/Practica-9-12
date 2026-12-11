\set ON_ERROR_STOP on
\pset pager off

\echo '=== INTEGRANTE 1: MARTINEZ RUIZ CESAR JAVIER (3 CONSULTAS INEDITAS) ==='

\echo '--- [Cesar-1] Correlacionada (EXISTS + umbral propio): Cuentas cuyo saldo es menor a la suma de lo que han recibido como cuenta_destino en transferencias alertadas ---'
SELECT
    cb.numero_cuenta,
    cb.rfc,
    cb.saldo,
    (
        SELECT SUM(t.monto)
        FROM public.transaccion t
        WHERE t.cuenta_destino = cb.numero_cuenta
          AND EXISTS (SELECT 1 FROM public.alerta a WHERE a.id_transaccion = t.id_transaccion)
    ) AS recibido_alertado
FROM public.cuenta_bancaria cb
WHERE cb.saldo < (
    SELECT SUM(t2.monto)
    FROM public.transaccion t2
    WHERE t2.cuenta_destino = cb.numero_cuenta
      AND EXISTS (SELECT 1 FROM public.alerta a2 WHERE a2.id_transaccion = t2.id_transaccion)
)
ORDER BY recibido_alertado DESC;

\echo '--- [Cesar-2] Personas fisicas que compraron Aeronaves o Embarcaciones en operaciones vulnerables con valor pactado > 2,000,000 ---'
SELECT
    pf.rfc,
    pf.nombre,
    pf.ingresos,
    b.tipo_bien,
    ov.valor_pactado,
    ROUND(ov.valor_pactado / NULLIF(pf.ingresos, 0), 2) AS anios_ingreso_equivalentes
FROM public.persona_fisica pf
JOIN public.operacion_vulnerable ov ON pf.rfc = ov.rfc
JOIN public.bien b ON ov.id_bien = b.id_bien
WHERE b.tipo_bien IN ('Aeronave', 'Embarcación')
  AND ov.valor_pactado > 2000000.00
ORDER BY anios_ingreso_equivalentes DESC;

\echo '--- [Cesar-3] Capital bancario inmovilizado por causal juridica de bloqueo ---'
SELECT
    lb.motivo,
    COUNT(DISTINCT cb.numero_cuenta) AS cuentas_congeladas,
    ROUND(SUM(cb.saldo), 2) AS capital_inmovilizado
FROM public.lista_bloqueados lb
JOIN public.cuenta_bancaria cb ON lb.rfc = cb.rfc
GROUP BY lb.motivo
HAVING COUNT(DISTINCT cb.numero_cuenta) >= 5
ORDER BY capital_inmovilizado DESC;

\echo '=== INTEGRANTE 2: FUNES SANTAMARIA JOSE ROBERTO (3 CONSULTAS INEDITAS) ==='

\echo '--- [Roberto-1] Correlacionada (NOT EXISTS + comparacion): Personas morales constituidas antes del anio 2000 que adquirieron bienes vulnerables sin estar en lista_bloqueados ---'
SELECT
    pm.rfc,
    pm.razon_social,
    pm.fecha_constitucion,
    ov.id_operacion,
    ov.valor_pactado
FROM public.persona_moral pm
JOIN public.operacion_vulnerable ov ON pm.rfc = ov.rfc
WHERE pm.fecha_constitucion < DATE '2000-01-01'
  AND NOT EXISTS (
      SELECT 1
      FROM public.lista_bloqueados lb
      WHERE lb.rfc = pm.rfc
  )
  AND ov.valor_pactado > (
      SELECT AVG(ov2.valor_pactado)
      FROM public.operacion_vulnerable ov2
      WHERE ov2.fecha_operacion <= ov.fecha_operacion
  )
ORDER BY ov.valor_pactado DESC;

\echo '--- [Roberto-2] Concentracion de divisas extranjeras distintas de MXN en desgloses de reportes de Operacion Preocupante ---'
SELECT
    d.divisa,
    COUNT(*) AS renglones_preocupantes,
    SUM(d.monto) AS monto_divisa,
    ROUND(AVG(d.monto), 2) AS promedio_renglon
FROM public.desglose d
JOIN public.reporte_uif r ON d.id_reporte = r.id_reporte
WHERE r.tipo_reporte = 'Operación Preocupante'
  AND d.divisa <> 'MXN'
GROUP BY d.divisa
ORDER BY monto_divisa DESC;

\echo '--- [Roberto-3] Entidades del sector Juegos con Apuesta y Sorteos que registran tanto reportes UIF como operaciones vulnerables ---'
SELECT
    er.id_notario,
    er.nombre_institucion,
    (SELECT COUNT(*) FROM public.reporte_uif r WHERE r.id_notario = er.id_notario) AS num_reportes,
    (SELECT COUNT(*) FROM public.operacion_vulnerable ov WHERE ov.id_notario = er.id_notario) AS num_op_vulnerables
FROM public.entidad_reportante er
WHERE er.sector_economico = 'Juegos con Apuesta y Sorteos'
  AND EXISTS (SELECT 1 FROM public.reporte_uif r WHERE r.id_notario = er.id_notario)
  AND EXISTS (SELECT 1 FROM public.operacion_vulnerable ov WHERE ov.id_notario = er.id_notario)
ORDER BY er.id_notario ASC;
