-- Tema: Agrupación por categoría y umbral promedio (3/3)
-- Pregunta: Entre los bienes valuados en al menos $1,000,000 MXN, ¿qué categorías de bien registran al menos 20 unidades y un valor comercial promedio superior a $5,300,000 MXN?
-- Verificacion: Verificado comparando contra la agrupación total de bien sin WHERE: al excluir en WHERE los bienes menores a $1M sube el promedio por grupo antes de evaluar la cláusula HAVING.

SELECT
    tipo_bien,
    COUNT(*) AS unidades_millonarias,
    ROUND(AVG(valor_comercial), 2) AS promedio_categoria,
    MAX(valor_comercial) AS maximo_categoria
FROM public.bien
WHERE valor_comercial >= 1000000.00
GROUP BY tipo_bien
HAVING COUNT(*) >= 20
   AND AVG(valor_comercial) > 5300000.00
ORDER BY promedio_categoria DESC;
