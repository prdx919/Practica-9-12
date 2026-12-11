-- Tema: Subconsulta correlacionada con NOT EXISTS (2/3)
-- Pregunta: ¿Qué transferencias bancarias superiores a $900,000 MXN aún NO han generado ninguna alerta en la tabla alerta (punto ciego de monitoreo)?
-- Verificacion: Comprobado buscando cada id_transaccion devuelto en la tabla alerta (0 coincidencias en las 10 transferencias listadas) y confirmando que todas superan $900,000.00.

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
