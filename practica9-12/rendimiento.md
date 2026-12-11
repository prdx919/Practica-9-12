# Ejercicio 3.3. Laboratorio de Rendimiento e Índices (`rendimiento.md`)

**Gestor medido:** PostgreSQL 17.11 (contenedor oficial `postgres:17`)  
**Tabla de prueba del dominio UIF:** `public.movimiento_auditoria_masiva` (**120,000 renglones** generados con `generate_series(1, 120000)` — tamaño en disco de la tabla: **`10,112 kB`** $\approx 9.88\text{ MB}$).  
**Script reproducible:** [`scripts/benchmark_rendimiento.sql`](scripts/benchmark_rendimiento.sql)  
**Bitácora cruda de medición:** [`evidencias/salida_rendimiento_3_3.txt`](evidencias/salida_rendimiento_3_3.txt)

---

## Consulta con Filtro Evaluada

Búsqueda puntual de movimientos críticos de un contribuyente monitoreado por la UIF:
```sql
SELECT id_movimiento, rfc_monitoreado, monto, fecha_operacion
FROM public.movimiento_auditoria_masiva
WHERE rfc_monitoreado = 'UIF004440MX1'
  AND nivel_riesgo = 'Crítico';
```

---

## 1. Plan de Ejecución Real ANTES de Crear el Índice (`EXPLAIN (ANALYZE, BUFFERS)`)

```text
 Seq Scan on movimiento_auditoria_masiva  (cost=0.00..3064.00 rows=1 width=37) (actual time=11.004..11.005 rows=0 loops=1)
   Filter: (((rfc_monitoreado)::text = 'UIF004440MX1'::text) AND ((nivel_riesgo)::text = 'Crítico'::text))
   Rows Removed by Filter: 120000
   Buffers: shared hit=1264
 Planning:
   Buffers: shared hit=20
 Planning Time: 0.080 ms
 Execution Time: 11.015 ms
```
- **Tiempo de ejecución reportado sin índice:** **`11.015 ms`** (leyendo las **1,264 páginas de 8 kB** completas de la tabla y evaluando el predicado fila por fila sobre los 120,000 renglones).

---

## 2. Creación del Índice, `ANALYZE` y Plan de Ejecución Real DESPUÉS

```sql
CREATE INDEX idx_mov_auditoria_rfc_riesgo
    ON public.movimiento_auditoria_masiva (rfc_monitoreado, nivel_riesgo);

ANALYZE public.movimiento_auditoria_masiva;
```

```text
 Index Scan using idx_mov_auditoria_rfc_riesgo on movimiento_auditoria_masiva  (cost=0.29..8.31 rows=1 width=37) (actual time=0.029..0.029 rows=0 loops=1)
   Index Cond: (((rfc_monitoreado)::text = 'UIF004440MX1'::text) AND ((nivel_riesgo)::text = 'Crítico'::text))
   Buffers: shared read=2
 Planning:
   Buffers: shared hit=20 read=1
 Planning Time: 0.143 ms
 Execution Time: 0.040 ms
```
- **Tiempo de ejecución reportado con índice:** **`0.040 ms`** (tocando únicamente **2 páginas** del árbol B-Tree en lugar de 1,264 páginas del heap).

---

## 3. ¿Qué Operador Cambió en el Plan y Cuántas Veces Mejoró el Tiempo?

| Métrica | Antes del índice | Después del índice | Cambio / Factor de mejora |
| :--- | :--- | :--- | :--- |
| **Operador físico del plan** | **`Seq Scan`** (barrido secuencial completo) | **`Index Scan using idx_mov_auditoria_rfc_riesgo`** | Cambio de escaneo completo $O(N)$ a búsqueda logarítmica B-Tree $O(\log N)$ |
| **Costo estimado por el optimizador** | `0.00..3064.00` | `0.29..8.31` | Reducción de costo estimado de **368.7x** |
| **Bloques de memoria/disco leídos (`Buffers`)** | `1,264` páginas (`10,112 kB`) | `2` páginas (`16 kB`) | **632 veces menos bloques leídos** |
| **Tiempo real (`Execution Time`)** | **`11.015 ms`** | **`0.040 ms`** | **Mejoró `275.38 veces` ($\frac{11.015}{0.040} = 275.375\times$)** |

---

## 4. Consulta que NO Aprovecha el Índice y Por Qué

```sql
EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*), SUM(monto)
FROM public.movimiento_auditoria_masiva
WHERE LOWER(rfc_monitoreado) LIKE '%mx1';
```

### Plan devuelto por PostgreSQL 17:
```text
 Aggregate  (cost=3068.80..3068.81 rows=1 width=40) (actual time=100.193..100.194 rows=1 loops=1)
   Buffers: shared hit=1264
   ->  Seq Scan on movimiento_auditoria_masiva  (cost=0.00..3064.00 rows=960 width=8) (actual time=0.064..72.630 rows=120000 loops=1)
         Filter: (lower((rfc_monitoreado)::text) ~~ '%mx1'::text)
         Buffers: shared hit=1264
 Planning Time: 0.093 ms
 Execution Time: 100.218 ms
```

### ¿Por qué el optimizador ignora `idx_mov_auditoria_rfc_riesgo` y regresa a `Seq Scan` (`100.218 ms`)?
Concurren **tres razones técnicas** en los árboles B-Tree:
1. **Predicado no *SARGable* por función sobre la columna (`LOWER(rfc_monitoreado)`):** El índice B-Tree está ordenado por los valores crudos de `rfc_monitoreado`, no por `LOWER(rfc_monitoreado)`. Al envolver la columna en una función sin tener un índice funcional expresional, el motor no puede usar orden lexicográfico del árbol.
2. **Comodín al inicio del patrón (`LIKE '%mx1'`):** Un B-Tree solo puede acotar rangos por prefijo izquierdo (`'UIF004%'`); un sufijo con `%` al inicio obliga a inspeccionar todas las entradas.
3. **Baja selectividad (100% de las filas coinciden):** Incluso si existiera un índice de trigramas (`pg_trgm`), como las 120,000 filas terminan en `'MX1'`, leer las 1,264 páginas secuencialmente en `Seq Scan` es mucho más barato que hacer 120,000 saltos aleatorios índice $\to$ tabla.

---

## 5. El Costo del Índice: Espacio en Disco y Penalización en `INSERT` Masivo

Los índices aceleran drásticamente las lecturas selectivas, pero **no son gratuitos**:

1. **Espacio físico ocupado por el índice (`pg_relation_size`):**
   - Tabla base (`movimiento_auditoria_masiva`, 120,000 filas): **`10,112 kB`**
   - Índice compuesto (`idx_mov_auditoria_rfc_riesgo`): **`1,400 kB`** (`1,433,600 bytes`, equivalente a un **13.84% de sobrecarga adicional de almacenamiento**).
2. **Penalización medida en un `INSERT` masivo de 20,000 renglones nuevos:**
   - Tiempo de `INSERT` de 20,000 filas **SIN el índice secundario**: **`56.976 ms`**
   - Tiempo de `INSERT` de las mismas 20,000 filas **CON `idx_mov_auditoria_rfc_riesgo` activo**: **`178.711 ms`**
   - **Impacto en escritura:** El `INSERT` masivo tardó **`+121.735 ms` adicionales (`3.14 veces más lento`)**, debido a que por cada tupla insertada en el heap PostgreSQL debe localizar la página hoja correspondiente en el B-Tree, insertar la clave ordenada `(rfc_monitoreado, nivel_riesgo)`, realizar divisiones de página (*page splits*) y escribir entradas adicionales en el registro WAL.
