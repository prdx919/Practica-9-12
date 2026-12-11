# Parte 4. Disparadores (`disparadores.md`)

**Proyecto Propio:** Sistema de Inteligencia Financiera (UIF)  
**Gestor:** PostgreSQL 17  
**Migración asociada:** [`migraciones/006-disparadores.sql`](migraciones/006-disparadores.sql)  
**Batería de pruebas automatizadas:** [`pruebas/03-pruebas-disparadores.sql`](pruebas/03-pruebas-disparadores.sql)

---

## Ejercicio 4.1. El Dato Derivado de la Práctica 5.1 (`universidad_avanzada`)

> **Nota sobre la base `universidad_avanzada`:** Como el archivo SQL fuente de `universidad_avanzada` (Práctica 5.1, versión 2027-1) no estaba descargado localmente en este equipo, dejamos aquí la **implementación completa y lista en PostgreSQL 17** para pegarla y ejecutarla sobre su copia de `universidad_avanzada` en cuanto la carguen.

### 1. Recalcular el punto de partida coherente y crear el disparador en PostgreSQL 17
```sql
-- Paso 0: Recalcular grupos.inscritos con el conteo real de inscripciones
UPDATE grupos g
SET inscritos = COALESCE(sub.total, 0)
FROM (
    SELECT id_grupo, COUNT(*)::INTEGER AS total
    FROM inscripciones
    GROUP BY id_grupo
) sub
WHERE g.id_grupo = sub.id_grupo;

UPDATE grupos g
SET inscritos = 0
WHERE NOT EXISTS (
    SELECT 1 FROM inscripciones i WHERE i.id_grupo = g.id_grupo
);

-- Paso 1: Función de disparador que cubre ALTA (INSERT), BAJA (DELETE) y CAMBIO DE GRUPO (UPDATE)
CREATE OR REPLACE FUNCTION fn_mantener_inscritos_grupo()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE grupos SET inscritos = inscritos + 1 WHERE id_grupo = NEW.id_grupo;
        RETURN NEW;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE grupos SET inscritos = inscritos - 1 WHERE id_grupo = OLD.id_grupo;
        RETURN OLD;
    ELSIF TG_OP = 'UPDATE' THEN
        IF OLD.id_grupo IS DISTINCT FROM NEW.id_grupo THEN
            UPDATE grupos SET inscritos = inscritos - 1 WHERE id_grupo = OLD.id_grupo;
            UPDATE grupos SET inscritos = inscritos + 1 WHERE id_grupo = NEW.id_grupo;
        END IF;
        RETURN NEW;
    END IF;
    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_mantener_inscritos ON inscripciones;
CREATE TRIGGER trg_mantener_inscritos
AFTER INSERT OR UPDATE OF id_grupo OR DELETE ON inscripciones
FOR EACH ROW
EXECUTE FUNCTION fn_mantener_inscritos_grupo();
```

### 2. Consulta de comprobación de cuadre (0 grupos descuadrados)
```sql
SELECT g.id_grupo,
       g.inscritos AS inscritos_almacenados,
       COUNT(i.id_estudiante) AS inscritos_reales
FROM grupos g
LEFT JOIN inscripciones i ON g.id_grupo = i.id_grupo
GROUP BY g.id_grupo, g.inscritos
HAVING g.inscritos <> COUNT(i.id_estudiante);
-- Debe devolver siempre 0 filas tras alta, baja, cambio de grupo y borrado de estudiante.
```

### 3. Comportamiento ante el Experimento (d) — Borrado en cascada de un estudiante
En **PostgreSQL 17 / 18**, las acciones referenciales `ON DELETE CASCADE` (al ejecutar `DELETE FROM estudiantes WHERE ...`, que borra automáticamente sus filas hijas en `inscripciones`) **SÍ activan los disparadores `FOR EACH ROW` definidos sobre la tabla hija (`inscripciones`)**. Por lo tanto, al borrar un estudiante en PostgreSQL, `trg_mantener_inscritos` se dispara por cada inscripción eliminada en cascada y **ningún grupo queda descuadrado (`0 filas`)** — a diferencia de MySQL/MariaDB (InnoDB), donde el borrado en cascada interno del motor de almacenamiento omite los triggers de la tabla hija y obligaría a declarar un trigger `BEFORE DELETE ON estudiantes` adicional.

---

## Ejercicio 4.2. Tres Disparadores del Proyecto Propio (UIF)

En los tres casos siguientes se justifica rigurosamente por qué una restricción declarativa (`CHECK`, `UNIQUE` o `FOREIGN KEY`) **no bastaba** para expresar la regla en el motor relacional.

---

### Disparador 1 (`BEFORE`): Bloqueo preventivo de transferencias de sujetos congelados y validación de fondos (`trg_before_validar_transaccion_uif`)

1. **Regla del dominio UIF:**  
   Ninguna cuenta bancaria cuyo titular (`cuenta_bancaria.rfc`), ya sea como ordenante (`cuenta_origen`) o beneficiario (`cuenta_destino`), aparezca activo en el padrón oficial `lista_bloqueados` puede registrar transferencias en `transaccion`. Además, en toda alta (`INSERT`), el `saldo` actual de `cuenta_origen` debe ser mayor o igual al `monto` transferido.

2. **¿Por qué `CHECK`, `UNIQUE` o `FOREIGN KEY` no bastaban?**
   - `FOREIGN KEY` solo garantiza que `cuenta_origen` y `cuenta_destino` existan en `cuenta_bancaria`, pero no puede consultar su `saldo` ni cruzar su `rfc` contra una tercera tabla (`lista_bloqueados`).
   - `CHECK` en PostgreSQL únicamente puede evaluar columnas de la **misma fila** que se está escribiendo; el estándar SQL con `CHECK` de subconsulta no está soportado en PostgreSQL porque violaría el aislamiento ante cambios concurrentes en la otra tabla.
   - `UNIQUE` solo restringe duplicidad de claves.

3. **Definición del disparador (`006-disparadores.sql`):**
   ```sql
   CREATE TRIGGER trg_before_validar_transaccion_uif
   BEFORE INSERT OR UPDATE ON public.transaccion
   FOR EACH ROW
   EXECUTE FUNCTION public.fn_validar_transaccion_uif();
   ```

4. **Nivel de ejecución e impacto ante una carga masiva de 100,000 filas:**
   - **Es `FOR EACH ROW` (por fila)** porque cada renglón insertado tiene distintas cuentas (`NEW.cuenta_origen`, `NEW.cuenta_destino`) y distinto `NEW.monto` que deben validarse individualmente antes de escribir la tupla en el heap.
   - **¿Qué pasaría si una carga masiva lo activa 100,000 veces?** La función ejecutaría **400,000 consultas internas con índice** (2 hacia `cuenta_bancaria` por PK `numero_cuenta` y 2 hacia `lista_bloqueados` usando el índice `idx_lista_bloqueados_rfc`). Con índices B-Tree toma pocos segundos, pero sin `idx_lista_bloqueados_rfc` realizaría 200,000 *Seq Scans* sobre `lista_bloqueados`, degradando cuadráticamente la carga. Además, basta con que la fila 99,999 pertenezca a un RFC bloqueado para que `RAISE EXCEPTION` aborte y revierta toda la sentencia masiva.

5. **Pruebas comprobadas en PostgreSQL 17 (`03-pruebas-disparadores.sql`):**
   - **Prueba en que NO bloquea (operación lícita):** Transferencia `9001` por \$1,500.00 entre cuentas cuyos titulares no están en `lista_bloqueados` (`1092525052752289` $\to$ `1158031497427759`) $\to$ `NOTICE: OK [BEFORE no bloquea]: Transferencia licita 9001 entre 1092525052752289 y 1158031497427759 aceptada.`
   - **Prueba en que SÍ actúa y rechaza (titular congelado):** Transferencia `9002` desde cuenta cuyo titular `YYO060712DKT` figura en `lista_bloqueados` $\to$ abortada inmediatamente con el mensaje claro:  
     `UIF-BLOQUEO-ORIGEN: Operacion rechazada. El titular origen (YYO060712DKT) esta bloqueado por: Financiamiento ilícito.`

---

### Disparador 2 (`AFTER` de Auditoría): Bitácora forense inmutable sobre `lista_bloqueados` (`trg_after_auditar_lista_bloqueados`)

1. **Regla del dominio UIF:**  
   Cualquier inclusión (`INSERT`), cambio de motivo jurídico (`UPDATE`) o levantamiento de bloqueo (`DELETE`) sobre el padrón `lista_bloqueados` debe registrar automáticamente en `bitacora_auditoria_uif` qué rol de base de datos ejecutó la acción (`CURRENT_USER`), la operación (`TG_OP`), el `rfc` afectado, los valores anteriores (`OLD`), los valores nuevos (`NEW`) y la estampa de tiempo exacta (`CURRENT_TIMESTAMP`).

2. **¿Por qué `CHECK`, `UNIQUE` o `FOREIGN KEY` no bastaban?**
   Las restricciones declarativas solo aceptan o rechazan estados de una tabla; **no pueden generar efectos secundarios ni insertar registros históricos en una segunda tabla de auditoría**.

3. **Definición del disparador (`006-disparadores.sql`):**
   ```sql
   CREATE TRIGGER trg_after_auditar_lista_bloqueados
   AFTER INSERT OR UPDATE OR DELETE ON public.lista_bloqueados
   FOR EACH ROW
   EXECUTE FUNCTION public.fn_auditar_lista_bloqueados();
   ```

4. **Nivel de ejecución e impacto ante una carga masiva de 100,000 filas:**
   - **Es `FOR EACH ROW` (por fila)** porque necesita capturar la imagen exacta `OLD` y `NEW` de cada sujeto bloqueado o modificado.
   - **¿Qué pasaría si una carga masiva lo activa 100,000 veces?** Duplicaría el volumen de escrituras físicas y de registro WAL (*Write-Ahead Log*): además de las 100,000 modificaciones en `lista_bloqueados`, realizaría **100,000 `INSERT` individuales** en `bitacora_auditoria_uif` (y 100,000 actualizaciones de su secuencia `BIGSERIAL` e índice primario). En PostgreSQL, si se requiriera auditar cargas masivas frecuentes, podría optimizarse usando un trigger `FOR EACH STATEMENT` con tablas de transición (`REFERENCING NEW TABLE AS nuevas OLD TABLE AS viejas`) para hacer un solo `INSERT INTO bitacora ... SELECT ... FROM nuevas`.

5. **Pruebas comprobadas en PostgreSQL 17 (`03-pruebas-disparadores.sql`):**
   - **Prueba en que actúa:** Se insertó `id_bloqueo = 9901` (`GARM9004128A1`), se actualizó su motivo a `'Orden judicial confirmada'` y se eliminó; la tabla `bitacora_auditoria_uif` registró las **3 filas exactas**:

     | id_evento | tabla_afectada | operacion | rfc_afectado | usuario_bd | detalle_anterior | detalle_nuevo |
     | ---: | :--- | :--- | :--- | :--- | :--- | :--- |
     | 1 | `lista_bloqueados` | `INSERT` | `GARM9004128A1` | `postgres` | `NULL` | `id_bloqueo=9901, motivo=Investigacion preliminar, fecha=2026-12-09` |
     | 2 | `lista_bloqueados` | `UPDATE` | `GARM9004128A1` | `postgres` | `id_bloqueo=9901, motivo=Investigacion preliminar, fecha=2026-12-09` | `id_bloqueo=9901, motivo=Orden judicial confirmada, fecha=2026-12-09` |
     | 3 | `lista_bloqueados` | `DELETE` | `GARM9004128A1` | `postgres` | `id_bloqueo=9901, motivo=Orden judicial confirmada, fecha=2026-12-09` | `NULL` |

   - **Prueba en que NO debe actuar:** Un `UPDATE public.lista_bloqueados SET motivo = 'Sin efecto' WHERE id_bloqueo = -99999;` (0 filas afectadas) **no dispara** el trigger `FOR EACH ROW`, dejando intacta la bitácora sin falsos positivos.

---

### Disparador 3 (Mantenimiento de Dato Derivado): Sincronización de `total_desglosado` y `num_renglones_desglose` en `reporte_uif` (`trg_after_desglose_reporte`)

1. **Regla del dominio y justificación de almacenar el dato derivado en lugar de calcularlo al vuelo:**  
   La tabla `reporte_uif` almacena el encabezado legal enviado por el sujeto obligado (`monto_total` declarado) y mantiene dos columnas derivadas: `total_desglosado` (suma exacta de `desglose.monto`) y `num_renglones_desglose` (conteo de partidas en `desglose`).
   - **¿Por qué guardarlo en lugar de calcularlo con `SUM()` en cada lectura?** En operación real de inteligencia financiera, un reporte regulatorio de banca múltiple puede contener decenas de miles de partidas en `desglose`, mientras que los analistas de la UIF consultan continuamente tableros paginados sobre `reporte_uif` filtrando discrepancias (`WHERE monto_total <> total_desglosado` o `num_renglones_desglose = 0`). Materializar ambos acumulados en `reporte_uif` convierte una agregación costosa $O(N_{\text{desglose}})$ en una lectura directa $O(1)$ indexable sobre el encabezado, donde las lecturas superan por órdenes de magnitud a las modificaciones de partidas.

2. **¿Por qué `CHECK`, `UNIQUE` o `FOREIGN KEY` no bastaban?**
   Las columnas generadas (`GENERATED ALWAYS AS ... STORED`) de SQL solo pueden depender de columnas de la **misma fila**, nunca de una agregación `SUM`/`COUNT` sobre una tabla hija (`desglose`).

3. **Definición del disparador (`006-disparadores.sql`):**
   ```sql
   CREATE TRIGGER trg_after_desglose_reporte
   AFTER INSERT OR UPDATE OR DELETE ON public.desglose
   FOR EACH ROW
   EXECUTE FUNCTION public.fn_actualizar_derivados_reporte();
   ```

4. **Nivel de ejecución e impacto ante una carga masiva de 100,000 filas:**
   - **Es `FOR EACH ROW` (por fila)** para aplicar deltas incrementales (`+ NEW.monto`, `- OLD.monto`) únicamente al `id_reporte` tocado.
   - **¿Qué pasaría si una carga masiva inserta 100,000 renglones en `desglose`?** Ejecutaría **100,000 sentencias `UPDATE reporte_uif`** dentro de la misma transacción. Si muchos renglones pertenecen al mismo `id_reporte`, en arquitectura MVCC de PostgreSQL se generarían **miles de versiones muertas de tupla (*dead tuples* / *table bloat*)** sobre esa fila de `reporte_uif` y contención de bloqueo de fila (`ROW EXCLUSIVE`), obligando a `AUTOVACUUM` a limpiar posteriormente. Para cargas masivas ETL convendría un trigger `FOR EACH STATEMENT` con tablas de transición (`NEW TABLE`) que agrupe los deltas por `id_reporte` y ejecute un único `UPDATE` consolidado por reporte.

5. **Pruebas comprobadas en PostgreSQL 17 (`03-pruebas-disparadores.sql`):**
   - **Prueba en que actúa:** Al insertar el renglón `(id_reporte=1, numero_renglon=99, monto=25000.00)`, `reporte_uif.total_desglosado` del reporte `1` subió exactamente `+$25,000.00`; al actualizarlo a `40000.00`, ajustó `+$15,000.00` netos; al eliminarlo, regresó al centavo a su valor inicial, verificando `0` reportes descuadrados en toda la base.
   - **Prueba en que NO debe afectar otros registros:** Durante las tres operaciones sobre `id_reporte = 1`, se verificó que `reporte_uif.total_desglosado` de `id_reporte = 2` permaneció estrictamente inalterado.
