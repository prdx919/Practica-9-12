# Parte 2. Crear y Editar la Base (`edicion-lote.md`)

*(Nota: El Ejercicio 2.3 se entrega en su propio archivo [`portabilidad.md`](portabilidad.md), tal como solicita la guía).*

---

## Ejercicio 2.1. La Base desde Cero (Doble Ejecución Consecutiva)

El script único [`scripts/reset_and_build.sh`](scripts/reset_and_build.sh) termina cualquier sesión activa, ejecuta `DROP DATABASE IF EXISTS "uif_db"` y `CREATE DATABASE "uif_db"`, carga el esquema y datos normalizados (`init/01_uif_base.sql`), aplica en orden numérico estricto todas las migraciones (`004-vistas.sql` a `008-indices.sql`) y reporta el conteo exacto de renglones por tabla.

Para garantizar idempotencia real en dos corridas consecutivas sobre el mismo clúster de PostgreSQL 17, la creación de roles globales (`rol_admin`, `rol_app`, `rol_consulta`) verifica previamente `pg_roles`.

### Salida real de la terminal en la SEGUNDA corrida consecutiva (`PASO 1B` del contenedor)

```text
>>> [PASO 1B] Segunda corrida consecutiva desde cero (Ejercicio 2.1)...
======================================================================
[1/4] Reiniciando base de datos 'uif_db' desde cero (DROP + CREATE)...
======================================================================
DROP DATABASE
CREATE DATABASE
[2/4] Cargando esquema base normalizado y datos iniciales (01_uif_base.sql)...
[3/4] Ejecutando migraciones numeradas en orden...
  -> Aplicando 004-vistas.sql
  -> Aplicando 005-historico-lote.sql
  -> Aplicando 006-disparadores.sql
  -> Aplicando 007-procedimientos.sql
  -> Aplicando 008-indices.sql
[4/4] Verificando conteo de renglones por tabla en 'uif_db':
             tabla              | renglones 
--------------------------------+-----------
 alerta                         |       200
 bien                           |       200
 bitacora_auditoria_uif         |         0
 contribuyente                  |         2
 contribuyente_copia            |         1
 cuenta_bancaria                |       202
 cuenta_bancaria_copia          |         1
 desglose                       |       400
 desglose_norm                  |         4
 entidad_norm                   |         2
 entidad_reportante             |       201
 expediente                     |       200
 lista_bloqueados               |       200
 operacion_vulnerable           |       200
 operacion_vulnerable_historica |         0
 persona_fisica                 |       200
 persona_moral                  |       200
 reporte_norm                   |         3
 reporte_uif                    |       200
 telefono                       |         0
 transaccion                    |       200
(21 rows)

>>> Reconstruccion completa de 'uif_db' finalizada sin errores.
```

---

## Ejercicio 2.2. Vistas (`migraciones/004-vistas.sql` y `pruebas/01-pruebas-vistas.sql`)

Se crearon tres vistas con propósitos distintos:

### 1. Vista de Reporte (`vw_reporte_expedientes_riesgo` — reunión de 4 tablas)
Oculta la complejidad de reunir `expediente`, `alerta`, `transaccion` y `cuenta_bancaria`:
```sql
CREATE OR REPLACE VIEW public.vw_reporte_expedientes_riesgo AS
SELECT
    e.num_expediente, e.fiscal_asignado, e.fecha_apertura,
    a.id_alerta, a.nivel_riesgo, a.fecha_alerta,
    t.id_transaccion, t.monto AS monto_transaccion, t.fecha_hora AS fecha_transaccion,
    t.cuenta_origen, cb.rfc AS rfc_titular_origen, cb.saldo AS saldo_actual_origen
FROM public.expediente e
JOIN public.alerta a ON e.id_alerta = a.id_alerta
JOIN public.transaccion t ON a.id_transaccion = t.id_transaccion
JOIN public.cuenta_bancaria cb ON t.cuenta_origen = cb.numero_cuenta;
```

### 2. Vista de Seguridad (`vw_contribuyente_publico` — aislamiento para `rol_consulta`)
Expone únicamente `rfc`, `actividad_economica` y `codigo_postal` de `contribuyente`, **omitiendo la columna criptográfica sensible `e_firma` y el domicilio privado `calle`**. Se revocó todo permiso sobre la tabla original a `rol_consulta` y se le otorgó `SELECT` solo sobre la vista:
```sql
CREATE OR REPLACE VIEW public.vw_contribuyente_publico AS
SELECT rfc, actividad_economica, codigo_postal
FROM public.contribuyente;

REVOKE ALL ON TABLE public.contribuyente FROM rol_consulta;
GRANT SELECT ON public.vw_contribuyente_publico TO rol_consulta;
```
**Comprobación ejecutada en PostgreSQL 17:**
- `SET ROLE rol_consulta; SELECT * FROM vw_contribuyente_publico;` $\to$ Devuelve las **2 filas** (`GARM9004128A1`, `TLM8401017H2`) sin exponer `e_firma`.
- `SET ROLE rol_consulta; SELECT e_firma FROM contribuyente;` $\to$ Rechazado por el motor con:  
  `ERROR: permission denied for table contribuyente`

### 3. Vista Actualizable (`vw_bienes_alto_valor`) vs. Vista No Actualizable
```sql
CREATE OR REPLACE VIEW public.vw_bienes_alto_valor AS
SELECT id_bien, tipo_bien, valor_comercial
FROM public.bien
WHERE valor_comercial >= 1000000.00
WITH LOCAL CHECK OPTION;
```
**¿La acepta PostgreSQL 17 como actualizable y por qué?**
Al consultar `information_schema.views`:

| vista | is_updatable | is_insertable_into |
| :--- | :---: | :---: |
| `vw_bienes_alto_valor` | `YES` | `YES` |
| `vw_contribuyente_publico` | `YES` | `YES` |
| `vw_reporte_expedientes_riesgo` | `NO` | `NO` |

- **Por qué `vw_bienes_alto_valor` SÍ admite `UPDATE`:** En PostgreSQL (desde la versión 9.3), una vista simple es **automáticamente actualizable** si tiene exactamente una tabla en su `FROM`, no contiene `DISTINCT`, `GROUP BY`, `HAVING`, `LIMIT`, `UNION`/`EXCEPT`/`INTERSECT` ni funciones agregadas o de ventana en el nivel superior, y cada columna proyectada mapea 1:1 a una columna de la tabla subyacente. Además, al incluir `WITH LOCAL CHECK OPTION`, PostgreSQL acepta `UPDATE vw_bienes_alto_valor SET valor_comercial = valor_comercial + 100 WHERE id_bien = 1` (`1945914.44` $\to$ `1946014.44`), pero rechaza con `new row violates check option for view "vw_bienes_alto_valor"` cualquier `UPDATE` que baje `valor_comercial` a menos de \$1,000,000.
- **Por qué `vw_reporte_expedientes_riesgo` NO admite `UPDATE`:** Al involucrar un `JOIN` de 4 tablas sin un disparador `INSTEAD OF UPDATE`, una fila de la vista no tiene correspondencia unívoca garantizada hacia una sola tabla base, por lo que PostgreSQL rechaza la actualización con `ERROR: cannot update view "vw_reporte_expedientes_riesgo"`.

---

## Ejercicio 2.4. Edición de Valores en Lote dentro de una Transacción

**Situación real del dominio UIF:**  
Al cierre regulatorio, la UIF archiva en la tabla histórica `operacion_vulnerable_historica` todas las operaciones vulnerables anteriores al `2025-03-01`, marca simultáneamente las operaciones vigentes restantes cuyo valor pactado supera el doble (`> 2x`) del valor comercial del bien con `estatus_auditoria = 'REVISION_SOBREPRECIO'`, y purga de la tabla operativa `operacion_vulnerable` exactamente los renglones archivados, todo dentro de una única transacción atómica (`BEGIN ... COMMIT`).

### Script transaccional ejecutado (`pruebas/02-pruebas-lote.sql`)
```sql
BEGIN;

-- 1. INSERT desde consulta
INSERT INTO public.operacion_vulnerable_historica (
    id_operacion, rfc, id_bien, id_notario, valor_pactado, fecha_operacion, fecha_archivado, motivo_archivo
)
SELECT
    ov.id_operacion, ov.rfc, ov.id_bien, ov.id_notario, ov.valor_pactado, ov.fecha_operacion,
    CURRENT_TIMESTAMP,
    'Cierre regulatorio de ejercicio: operacion anterior a 2025-03-01'
FROM public.operacion_vulnerable ov
WHERE ov.fecha_operacion < DATE '2025-03-01';

-- 2. UPDATE con subconsulta
UPDATE public.operacion_vulnerable ov
SET estatus_auditoria = 'REVISION_SOBREPRECIO'
WHERE ov.fecha_operacion >= DATE '2025-03-01'
  AND ov.id_bien IN (
      SELECT b.id_bien
      FROM public.bien b
      WHERE ov.valor_pactado > (b.valor_comercial * 2)
  );

-- 3. DELETE con subconsulta
DELETE FROM public.operacion_vulnerable
WHERE id_operacion IN (
    SELECT h.id_operacion
    FROM public.operacion_vulnerable_historica h
);

COMMIT;
```

### Conteos Reales Antes y Después (Verificación de Cero Pérdida y Cero Duplicidad)

| Métrica auditada | ANTES de la transacción | DESPUÉS de la transacción | Comprobación |
| :--- | ---: | ---: | :--- |
| `COUNT(operacion_vulnerable)` (activas) | **200** | **167** | Se retiraron exactamente 33 filas antiguas (`DELETE 33`). |
| `COUNT(operacion_vulnerable_historica)` | **0** | **33** | Se archivaron exactamente 33 filas (`INSERT 0 33`). |
| **Suma total conservada (`activas + historicas`)** | **200** | **200** | **$167 + 33 = 200$ (0 renglones perdidos).** |
| **Intersección `id_operacion` entre ambas tablas** | **0** | **0** | **`INTERSECT` devuelve `0` (0 renglones duplicados).** |
| Operaciones vigentes en `'REVISION_SOBREPRECIO'` | **0** | **18** | `UPDATE 18` reclasificó las operaciones vigentes con sobreprecio $>2\times$. |
