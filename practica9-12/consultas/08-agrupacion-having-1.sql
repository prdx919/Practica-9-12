-- Tema: Agrupación con HAVING (1/3)
-- Pregunta: ¿Qué entidades reportantes han presentado al menos 3 reportes ante la UIF cuyo monto total acumulado rebasa los $28,000,000 MXN?
-- Verificacion: Comprobado consultando individualmente en reporte_uif los id_notario devueltos y sumando sus renglones a mano; una condición sobre COUNT o SUM no puede ir en WHERE porque actúa después de formar los grupos.

SELECT
    e.id_notario,
    e.nombre_institucion,
    e.sector_economico,
    COUNT(r.id_reporte) AS cantidad_reportes,
    SUM(r.monto_total) AS monto_acumulado
FROM public.entidad_reportante e
JOIN public.reporte_uif r ON e.id_notario = r.id_notario
GROUP BY e.id_notario, e.nombre_institucion, e.sector_economico
HAVING COUNT(r.id_reporte) >= 3
   AND SUM(r.monto_total) > 28000000.00
ORDER BY monto_acumulado DESC;
