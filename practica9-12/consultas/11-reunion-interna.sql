-- Tema: Reunión interna (1/4)
-- Pregunta: ¿Qué operaciones vulnerables se pactaron por más del cuádruple (4x) del valor comercial real del bien involucrado (alerta de lavado por sobrevaluación extrema)?
-- Verificacion: Como id_bien es NOT NULL con clave foránea hacia bien, la reunión interna no pierde ninguna operación válida y cada factor_sobreprecio verificado cumple estrictamente > 4.00.

SELECT
    ov.id_operacion,
    ov.rfc AS rfc_comprador,
    b.tipo_bien,
    b.valor_comercial,
    ov.valor_pactado,
    ROUND(ov.valor_pactado / b.valor_comercial, 2) AS factor_sobreprecio
FROM public.operacion_vulnerable ov
INNER JOIN public.bien b ON ov.id_bien = b.id_bien
WHERE ov.valor_pactado > (b.valor_comercial * 4)
ORDER BY factor_sobreprecio DESC;
