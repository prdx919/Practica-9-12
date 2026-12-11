-- Tema: Autoreunión / Self-Join (3/4)
-- Pregunta: ¿Qué contribuyentes poseen dos cuentas bancarias distintas registradas bajo el mismo RFC (posible esquema de dispersión o fraccionamiento de saldos)?
-- Verificacion: La desigualdad estricta c1.numero_cuenta < c2.numero_cuenta evita emparejar una cuenta consigo misma y elimina pares espejo (A,B)/(B,A); comprobado con GROUP BY rfc HAVING COUNT(*) > 1.

SELECT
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
ORDER BY patrimonio_combinado DESC, c1.rfc ASC;
