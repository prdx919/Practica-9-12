-- Tema: Condiciones: LIKE (1/3)
-- Pregunta: ¿Qué personas morales tienen razón social iniciada en 'Despacho' o 'Laboratorios' y su representante legal ostenta título profesional abreviado ('Lic.' o 'Ing.')?
-- Verificacion: Comprobado inspeccionando manualmente cada fila devuelta: todas inician con el prefijo exigido en razon_social y contienen el prefijo profesional en representante_legal.

SELECT
    rfc,
    razon_social,
    representante_legal,
    fecha_constitucion
FROM public.persona_moral
WHERE (razon_social LIKE 'Despacho%' OR razon_social LIKE 'Laboratorios%')
  AND (representante_legal LIKE 'Lic.%' OR representante_legal LIKE 'Ing.%')
ORDER BY fecha_constitucion ASC, rfc ASC;
