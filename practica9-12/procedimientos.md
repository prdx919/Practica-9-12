# Parte 4. Procedimientos Almacenados y Permisos (`procedimientos.md`)

**Proyecto Propio:** Sistema de Inteligencia Financiera (UIF)  
**Gestor:** PostgreSQL 17 (`PL/pgSQL`)  
**Migración asociada:** [`migraciones/007-procedimientos.sql`](migraciones/007-procedimientos.sql)  
**Batería de pruebas automatizadas:** [`pruebas/04-pruebas-procedimientos-permisos.sql`](pruebas/04-pruebas-procedimientos-permisos.sql)

---

## Ejercicio 4.3. Procedimientos Almacenados del Dominio UIF

### Procedimiento 1: `sp_registrar_transferencia_segura` (Multi-tabla con validación y alerta PLD automática)

1. **Operación real del dominio:**  
   Procesa de forma atómica una transferencia electrónica entre dos cuentas bancarias registradas:
   - Valida que `p_monto > 0`, que `p_cuenta_origen <> p_cuenta_destino`, que ambas cuentas existan (bloqueando sus renglones con `FOR UPDATE` para evitar condiciones de carrera) y que el saldo de la cuenta emisora cubra el monto.
   - **Toca hasta 3 tablas en una sola transacción:**
     1. Inserta el movimiento en `transaccion` (lo cual activa también el disparador `BEFORE` que verifica que ninguno de los titulares esté en `lista_bloqueados`).
     2. Debita `saldo - p_monto` en `cuenta_bancaria` origen y acredita `saldo + p_monto` en `cuenta_bancaria` destino.
     3. Si `p_monto >= 500000.00` (umbral regulatorio de operación relevante PLD/FT), inserta automáticamente una alerta en `alerta` con nivel `'Alto'` (`< 1,000,000`) o `'Crítico'` (`>= 1,000,000`) y estado `'PRIORIDAD_FISCAL'`.

2. **Código en `PL/pgSQL` (`007-procedimientos.sql`):**
   ```sql
   CREATE OR REPLACE PROCEDURE public.sp_registrar_transferencia_segura(
       p_id_transaccion INTEGER,
       p_cuenta_origen  VARCHAR(16),
       p_cuenta_destino VARCHAR(16),
       p_monto          NUMERIC(20, 2)
   )
   LANGUAGE plpgsql
   SECURITY DEFINER
   SET search_path = public, pg_temp
   AS $$
   DECLARE
       v_saldo_origen NUMERIC(20, 2);
       v_next_alerta  INTEGER;
       v_nivel        VARCHAR(20);
   BEGIN
       IF p_monto IS NULL OR p_monto <= 0 THEN
           RAISE EXCEPTION 'SP-VAL-01: El monto de la transferencia (%) debe ser estrictamente positivo.', p_monto;
       END IF;
       IF p_cuenta_origen = p_cuenta_destino THEN
           RAISE EXCEPTION 'SP-VAL-02: La cuenta origen y destino no pueden ser la misma (%).', p_cuenta_origen;
       END IF;

       SELECT saldo INTO v_saldo_origen
       FROM public.cuenta_bancaria WHERE numero_cuenta = p_cuenta_origen FOR UPDATE;
       IF NOT FOUND THEN
           RAISE EXCEPTION 'SP-VAL-03: No existe la cuenta bancaria de origen %.', p_cuenta_origen;
       END IF;

       PERFORM 1 FROM public.cuenta_bancaria WHERE numero_cuenta = p_cuenta_destino FOR UPDATE;
       IF NOT FOUND THEN
           RAISE EXCEPTION 'SP-VAL-04: No existe la cuenta bancaria de destino %.', p_cuenta_destino;
       END IF;

       IF v_saldo_origen < p_monto THEN
           RAISE EXCEPTION 'SP-VAL-05: Fondos insuficientes en cuenta % (saldo disponible: %, requerido: %).',
               p_cuenta_origen, v_saldo_origen, p_monto;
       END IF;

       INSERT INTO public.transaccion (id_transaccion, cuenta_origen, cuenta_destino, monto, fecha_hora)
       VALUES (p_id_transaccion, p_cuenta_origen, p_cuenta_destino, p_monto, CURRENT_TIMESTAMP);

       UPDATE public.cuenta_bancaria SET saldo = saldo - p_monto WHERE numero_cuenta = p_cuenta_origen;
       UPDATE public.cuenta_bancaria SET saldo = saldo + p_monto WHERE numero_cuenta = p_cuenta_destino;

       IF p_monto >= 500000.00 THEN
           SELECT COALESCE(MAX(id_alerta), 0) + 1 INTO v_next_alerta FROM public.alerta;
           v_nivel := CASE WHEN p_monto >= 1000000.00 THEN 'Crítico' ELSE 'Alto' END;
           INSERT INTO public.alerta (id_alerta, id_transaccion, fecha_alerta, nivel_riesgo, estado_revision)
           VALUES (v_next_alerta, p_id_transaccion, CURRENT_TIMESTAMP, v_nivel, 'PRIORIDAD_FISCAL');
       END IF;
   END;
   $$;
   ```

3. **Comprobación con llamada exitosa y llamada rechazada (conteos y saldos antes y después):**
   - **Llamada exitosa (`SET ROLE rol_app; CALL sp_registrar_transferencia_segura(9501, '1869227312067828', '3703683041021228', 600000.00);`):**

     | Momento | `COUNT(transaccion)` | `COUNT(alerta)` | Saldo origen (`1869227312067828`) | Saldo destino (`3703683041021228`) |
     | :--- | ---: | ---: | ---: | ---: |
     | **Antes** | 200 | 200 | 5,822,475.00 | 4,137,176.32 |
     | **Después** | **201** | **201** | **5,222,475.00** (`-600,000`) | **4,737,176.32** (`+600,000`) |

   - **Llamada rechazada (`CALL sp_registrar_transferencia_segura(9502, '1869227312067828', '3703683041021228', 999999999.00);`):**
     - Mensaje devuelto por el gestor:  
       `SP-VAL-05: Fondos insuficientes en cuenta 1869227312067828 (saldo disponible: 5222475.00, requerido: 999999999.00).`
     - **Estado verificado tras el fallo:** `COUNT(transaccion)` permaneció en `201` y el saldo de `1869227312067828` permaneció intacto en `5,222,475.00` (atomicidad total).

---

### Procedimiento 2: `sp_escalar_alerta_a_expediente`

1. **Operación real del dominio:**  
   Formaliza la apertura de una carpeta de investigación ministerial (`expediente`) a partir de una `alerta` existente, verificando que el fiscal asignado no sea vacío, que la alerta exista, que su severidad sea estrictamente `'Alto'` o `'Crítico'` (prohibiendo judicializar alertas preliminares de nivel `'Bajo'` o `'Medio'`) y que no tenga ya un expediente previo abierto; inserta en `expediente` y actualiza `alerta.estado_revision = 'EN_EXPEDIENTE'`.

2. **Comprobación con llamada exitosa y llamada rechazada:**
   - **Llamada exitosa (`CALL sp_escalar_alerta_a_expediente(201, 9801, 'Fiscal Esp. Ana Sofia Mendoza');`):**
     - Conteo `expediente`: pasó de **200 $\to$ 201** y `alerta(201).estado_revision` quedó en `'EN_EXPEDIENTE'`.
   - **Llamada rechazada (intento de abrir segundo expediente duplicado sobre la alerta `201` o sobre alerta `'Bajo'`):**
     - Mensaje devuelto: `SP-EXP-04: La alerta 201 ya cuenta con un expediente abierto.` (o `SP-EXP-03` si es de riesgo `'Bajo'`), conservando `COUNT(expediente) = 201`.

---

### Portabilidad de Procedimientos Almacenados respecto al Segundo Gestor (Ejercicio 2.3)

En el Ejercicio 2.3 utilizamos **SQLite 3.45.1** como segundo gestor (y contrastamos con **MySQL / MariaDB**):
1. **Reescritura hacia SQLite 3.45.1:**  
   SQLite es una biblioteca embebida y **no posee ningún lenguaje de procedimientos almacenados en el motor** (no existen `CREATE PROCEDURE` ni `CALL`). Para portar ambos procedimientos a SQLite sería obligatorio **reescribir la lógica procedural en la capa de aplicación anfitriona** (por ejemplo, funciones en Python con transacciones explícitas `with conn:` ejecutando `BEGIN IMMEDIATE ... COMMIT` / `ROLLBACK`), manteniendo únicamente validaciones reactivas mediante `CREATE TRIGGER ... SELECT RAISE(ABORT, 'mensaje');`.
2. **Si se portara hacia MySQL / MariaDB (SQL/PSM):**  
   Habría que cambiar toda la sintaxis `PL/pgSQL`: eliminar `$$` y usar `DELIMITER //`, quitar `LANGUAGE plpgsql`, sustituir `SECURITY DEFINER` al final por `SQL SECURITY DEFINER` antes del cuerpo, reemplazar `SELECT ... INTO v_var` + `IF NOT FOUND` por cursores o `ROW_COUNT()`, y reemplazar `RAISE EXCEPTION '...'` por el estándar `SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = '...';`.

---

## Ejercicio 4.4. Permisos sobre Procedimientos (`SECURITY DEFINER`) y Matriz Actualizada

### 1. Configuración de privilegios aplicada (`007-procedimientos.sql`)
```sql
-- 1. Retirar permiso directo de escritura en la tabla transaccion al rol de la aplicación
REVOKE INSERT, UPDATE, DELETE ON TABLE public.transaccion FROM rol_app;

-- 2. Revocar ejecución pública por defecto y otorgar EXECUTE exclusivamente a rol_app y rol_admin
REVOKE ALL ON PROCEDURE public.sp_registrar_transferencia_segura(INTEGER, VARCHAR, VARCHAR, NUMERIC) FROM PUBLIC;
REVOKE ALL ON PROCEDURE public.sp_escalar_alerta_a_expediente(INTEGER, INTEGER, VARCHAR) FROM PUBLIC;

GRANT EXECUTE ON PROCEDURE public.sp_registrar_transferencia_segura(INTEGER, VARCHAR, VARCHAR, NUMERIC) TO rol_app, rol_admin;
GRANT EXECUTE ON PROCEDURE public.sp_escalar_alerta_a_expediente(INTEGER, INTEGER, VARCHAR) TO rol_app, rol_admin;
```
> **Seguridad adicional aplicada en PostgreSQL:** Ambos procedimientos con `SECURITY DEFINER` fijan explícitamente `SET search_path = public, pg_temp` para impedir ataques de secuestro de esquema (*search_path hijacking*).

### 2. Demostración comprobada en el contenedor (`04-pruebas-procedimientos-permisos.sql`)
1. **Intento de escritura directa en la tabla por `rol_app`:**
   ```sql
   SET ROLE rol_app;
   INSERT INTO public.transaccion (id_transaccion, cuenta_origen, cuenta_destino, monto, fecha_hora)
   VALUES (9500, '1869227312067828', '3703683041021228', 100.00, CURRENT_TIMESTAMP);
   -- Resultado: ERROR: permission denied for table transaccion
   ```
2. **Llamada al procedimiento por `rol_app`:**
   ```sql
   SET ROLE rol_app;
   CALL public.sp_registrar_transferencia_segura(9501, '1869227312067828', '3703683041021228', 600000.00);
   -- Resultado: CALL exitoso (inserta transacción 9501, ajusta saldos y crea alerta 201 con permisos del dueño postgres)
   ```

### 3. Matriz de Permisos Actualizada (Evolución desde la Práctica 4)

| Objeto / Tabla / Vista / Procedimiento | Tipo | `rol_admin` | `rol_app` | `rol_consulta` | Cambio respecto a Práctica 4 |
| :--- | :---: | :--- | :--- | :--- | :--- |
| `contribuyente` | Tabla | `ALL PRIVILEGES` | `SELECT, INSERT, UPDATE` | *(Ninguno — revocado)* | **Ej. 2.2:** Se revocó `SELECT` a `rol_consulta` para proteger `e_firma` y `calle`. |
| `vw_contribuyente_publico` | Vista | `ALL` (vía dueño) | `SELECT` | `SELECT` | **Ej. 2.2:** Vista segura de lectura para `rol_consulta`. |
| `vw_reporte_expedientes_riesgo` | Vista | `ALL` (vía dueño) | `SELECT` | `SELECT` | **Ej. 2.2:** Vista de reporte de 4 tablas. |
| `vw_bienes_alto_valor` | Vista | `ALL` (vía dueño) | `SELECT, UPDATE` | *(Sin acceso directo)* | **Ej. 2.2:** Vista actualizable con `CHECK OPTION`. |
| `transaccion` | Tabla | `ALL PRIVILEGES` | **`SELECT` únicamente** | `SELECT` | **Ej. 4.4:** Se revocó `INSERT, UPDATE, DELETE` directo a `rol_app`. |
| `sp_registrar_transferencia_segura` | Procedimiento | `EXECUTE` | **`EXECUTE` (`SECURITY DEFINER`)** | *(Ninguno)* | **Ej. 4.4:** Única vía autorizada para que `rol_app` registre transferencias. |
| `sp_escalar_alerta_a_expediente` | Procedimiento | `EXECUTE` | **`EXECUTE` (`SECURITY DEFINER`)** | *(Ninguno)* | **Ej. 4.3/4.4:** Escalamiento validado de alertas a expedientes. |
| `operacion_vulnerable_historica` | Tabla | `ALL PRIVILEGES` | `SELECT, INSERT` | `SELECT` | **Ej. 2.4:** Tabla de archivo histórico por lotes. |
| `bitacora_auditoria_uif` | Tabla | `ALL PRIVILEGES` | `SELECT, INSERT` | `SELECT` | **Ej. 4.2:** Bitácora forense alimentada por trigger `AFTER`. |
| `persona_fisica`, `persona_moral`, `telefono` | Tabla | `ALL PRIVILEGES` | `SELECT, INSERT, UPDATE` | `SELECT` | Sin cambio respecto a Práctica 4. |
| `lista_bloqueados`, `cuenta_bancaria`, `entidad_reportante` | Tabla | `ALL PRIVILEGES` | `SELECT, INSERT, UPDATE` | `SELECT` | Sin cambio respecto a Práctica 4. |
| `bien` | Tabla | `ALL PRIVILEGES` | `SELECT, UPDATE` | `SELECT` | Mantiene retiro de `INSERT` directo de Práctica 4. |
| `operacion_vulnerable`, `reporte_uif`, `desglose`, `alerta`, `expediente` | Tabla | `ALL PRIVILEGES` | `SELECT, INSERT, UPDATE` | `SELECT` | Sin cambio en privilegios base. |
