-- Tema: Reunión de cuatro tablas (4/4)
-- Pregunta: ¿Qué expedientes judiciales abiertos derivan de alertas de riesgo 'Crítico' sobre transferencias mayores a $850,000 MXN, indicando el fiscal, el monto y el RFC titular de la cuenta emisora?
-- Verificacion: Comprobado siguiendo manualmente la cadena de claves foráneas expediente -> alerta -> transaccion -> cuenta_bancaria para cada expediente listado.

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
