-- Tema: Subconsulta correlacionada con cuantificador universal «todos» / doble NOT EXISTS (3/3)
-- Pregunta: ¿Qué entidades reportantes han emitido reportes en TODOS los tipos de reporte de riesgo especial ('Operación Inusual', 'Operación Preocupante' y 'Aviso de Actividad Vulnerable')?
-- Verificacion: Comprobado listando los reportes de las 4 entidades devueltas (id_notario 25, 99, 164 y 189): cada una posee al menos un reporte en las 3 categorías exigidas.

SELECT
    e.id_notario,
    e.nombre_institucion,
    e.sector_economico
FROM public.entidad_reportante e
WHERE NOT EXISTS (
    SELECT 1
    FROM (
        VALUES
            ('Operación Inusual'),
            ('Operación Preocupante'),
            ('Aviso de Actividad Vulnerable')
    ) AS tipos_requeridos(tipo)
    WHERE NOT EXISTS (
        SELECT 1
        FROM public.reporte_uif r
        WHERE r.id_notario = e.id_notario
          AND r.tipo_reporte = tipos_requeridos.tipo
    )
)
ORDER BY e.id_notario ASC;
