-- Tema: Subconsulta multifila con > ALL en WHERE (3/3)
-- Pregunta: ¿Qué reportes UIF registran un monto_total estrictamente mayor que TODOS los reportes individuales emitidos por entidades del sector 'Metales Preciosos y Joyería'?
-- Verificacion: Comprobado obteniendo SELECT MAX(r2.monto_total) del sector 'Metales Preciosos y Joyería' ($14,018,194.15): las 12 filas devueltas superan estrictamente ese máximo sectorial.

SELECT
    r.id_reporte,
    r.id_notario,
    r.tipo_reporte,
    r.monto_total
FROM public.reporte_uif r
WHERE r.monto_total > ALL (
    SELECT r2.monto_total
    FROM public.reporte_uif r2
    JOIN public.entidad_reportante e2 ON r2.id_notario = e2.id_notario
    WHERE e2.sector_economico = 'Metales Preciosos y Joyería'
)
ORDER BY r.monto_total DESC;
