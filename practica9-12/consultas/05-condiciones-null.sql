-- Tema: Condiciones: Manejo correcto de NULL (3/3)
-- Pregunta: ¿Qué cuentas bancarias con saldo superior a $8,300,000 MXN pertenecen a titulares que NO registran ningún oficio en lista_bloqueados (comprobación mediante IS NULL tras reunión externa)?
-- Verificacion: Usar lb.id_bloqueo = NULL habría devuelto 0 filas por lógica trivaluada (UNKNOWN); con IS NULL se obtienen las cuentas de alto saldo cuyo RFC verificado con NOT IN (SELECT rfc FROM lista_bloqueados) devuelve exactamente el mismo conteo.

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
