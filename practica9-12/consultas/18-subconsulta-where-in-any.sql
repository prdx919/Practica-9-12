-- Tema: Subconsulta multifila con IN y > ANY en WHERE (2/3)
-- Pregunta: ¿Qué cuentas bancarias pertenecen a sujetos bloqueados por 'Financiamiento ilícito' (IN) y tienen un saldo superior a cualquiera (> ANY) de los saldos de cuentas emisoras en alertas críticas mayores a $900,000?
-- Verificacion: Equivalente a superar el mínimo (MIN) del conjunto de la segunda subconsulta y pertenecer al conjunto de RFCs bloqueados por financiamiento ilícito.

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
