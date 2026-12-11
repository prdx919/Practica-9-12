-- Tema: Funciones agregadas y comportamiento ante NULL (2/2)
-- Pregunta: Al cruzar todas las entidades reportantes contra reporte_uif, ¿cómo difieren COUNT(*) frente a COUNT(r.id_reporte) y AVG(r.monto_total) frente a AVG(COALESCE(r.monto_total, 0)) debido a las entidades sin reportes (NULL)?
-- Verificacion: Demuestra que COUNT(col) y AVG(col) ignoran NULL: SUM(monto_total)/COUNT(id_reporte) = promedio_solo_no_nulos, mientras que SUM(monto_total)/COUNT(*) = promedio_tratando_nulo_como_cero (menor al incluir las entidades con 0 reportes en el denominador).

SELECT
    COUNT(*) AS filas_totales_con_nulos,
    COUNT(r.id_reporte) AS reportes_no_nulos,
    COUNT(*) - COUNT(r.id_reporte) AS entidades_sin_reporte_nulas,
    SUM(r.monto_total) AS suma_ignora_nulos,
    ROUND(AVG(r.monto_total), 2) AS promedio_solo_no_nulos,
    ROUND(AVG(COALESCE(r.monto_total, 0)), 2) AS promedio_tratando_nulo_como_cero
FROM public.entidad_reportante e
LEFT JOIN public.reporte_uif r ON e.id_notario = r.id_notario;
