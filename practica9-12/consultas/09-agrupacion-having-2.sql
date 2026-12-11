-- Tema: Agrupación combinando WHERE y HAVING (2/3)
-- Pregunta: Considerando únicamente transferencias individuales mayores a $300,000 MXN (filtro WHERE previo), ¿qué cuentas emisoras acumulan 2 o más envíos de ese calibre con suma superior a $1,100,000 MXN (filtro HAVING posterior)?
-- Verificacion: Ilustra la diferencia exacta entre WHERE y HAVING: WHERE descarta transferencias <= 300,000 antes de agrupar, y HAVING descarta cuentas cuyo grupo resultante no alcanza al menos 2 envíos y > $1.1M.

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
