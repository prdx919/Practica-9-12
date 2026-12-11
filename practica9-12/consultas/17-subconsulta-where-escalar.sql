-- Tema: Subconsulta escalar de una sola fila en WHERE (1/3)
-- Pregunta: ¿Qué transferencias bancarias superan en más del 90% (1.9x) al monto promedio global de todas las transacciones registradas?
-- Verificacion: La subconsulta escalar devuelve un único valor numérico (promedio_global); cada fila devuelta cumple monto > 1.9 * promedio_global al verificar la multiplicación manualmente.

SELECT
    id_transaccion,
    cuenta_origen,
    cuenta_destino,
    monto,
    ROUND((SELECT AVG(monto) FROM public.transaccion), 2) AS promedio_global
FROM public.transaccion
WHERE monto > 1.9 * (SELECT AVG(monto) FROM public.transaccion)
ORDER BY monto DESC;
