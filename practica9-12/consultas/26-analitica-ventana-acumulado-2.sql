-- Tema: Consulta analítica con acumulado progresivo y media móvil en ventana (2/3)
-- Pregunta: Para las 10 transferencias de mayor monto que detonaron alerta 'Crítica', ¿cómo evolucionan cronológicamente el monto acumulado progresivo y el promedio móvil de 3 eventos?
-- Verificacion: Verificado a mano fila por fila: el acumulado progresivo de la fila k es igual al de la fila k-1 más monto_k, y la fila 10 acumula la suma exacta de las 10 transferencias.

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
