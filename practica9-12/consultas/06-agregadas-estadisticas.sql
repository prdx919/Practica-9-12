-- Tema: Funciones agregadas (1/2)
-- Pregunta: ¿Cuál es el volumen total de transferencias monitoreadas, el flujo monetario acumulado, el ticket promedio, la transferencia mínima y la máxima en la tabla transaccion?
-- Verificacion: Comprobado verificando que SUM(monto) / COUNT(*) coincide exactamente al centavo con ROUND(AVG(monto), 2) porque monto es NOT NULL en todas las 200 filas.

SELECT
    COUNT(*) AS total_transferencias,
    SUM(monto) AS flujo_acumulado,
    ROUND(AVG(monto), 2) AS monto_promedio,
    MIN(monto) AS monto_minimo,
    MAX(monto) AS monto_maximo
FROM public.transaccion;
