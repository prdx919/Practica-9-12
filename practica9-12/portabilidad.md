# Ejercicio 2.3. Portabilidad del Esquema UIF a un Segundo Gestor (`portabilidad.md`)

**Gestor principal del equipo:** PostgreSQL 17  
**Segundo gestor empleado:** SQLite 3.45.1 (incluido en el catálogo del laboratorio `09-comparacion-gestores`, reproducible mediante `python3 practica9-12/scripts/portabilidad_sqlite.py`)  
**Contraste adicional documentado:** Comportamiento silencioso en MySQL / MariaDB (`||`, `CHECK`, `GROUP BY`).

---

## 1. Registro de Cambios Realizados en el Esquema (DDL) y DCL

Al migrar las **14 tablas normalizadas** y sus **2,405 tuplas totales** desde `init/01_uif_base.sql` (PostgreSQL 17) hacia `output/uif_sqlite.db` (SQLite 3.45.1), fue necesario realizar las siguientes adaptaciones estructurales:

| Elemento en PostgreSQL 17 | Cambio requerido en SQLite 3.45.1 | ¿Estándar ANSI/ISO SQL o Extensión? | Observación técnica |
| :--- | :--- | :--- | :--- |
| `CREATE DOMAIN dominio_rfc AS VARCHAR(13) CHECK (...)` (7 dominios) | Se sustituyeron por tipos base (`TEXT`, `REAL`, `INTEGER`) con restricciones `CHECK (...)` declaradas en línea sobre cada columna. | `CREATE DOMAIN` es parte de **SQL-92 estándar**, pero SQLite (y MySQL/MariaDB) no lo implementan. | En MySQL/MariaDB también habría que expandir cada dominio a `VARCHAR`/`DECIMAL` + `CHECK`. |
| Operador POSIX Regex `VALUE ~ '^[0-9]{5}$'::text` | Se reemplazó por `length(codigo_postal) = 5 AND codigo_postal GLOB '[0-9][0-9][0-9][0-9][0-9]'` y validaciones `length(...)`. | `~` es **extensión propia de PostgreSQL** (SQL estándar define `SIMILAR TO` o `LIKE_REGEX`). | `GLOB` es extensión propia de SQLite; en MySQL 8+ se usaría `REGEXP '^[0-9]{5}$'`. |
| Conversión de tipos `::text`, `::numeric` y `= ANY(ARRAY[...])` | Se eliminaron los casts `::` (extensión PG) y `ANY(ARRAY[...])` se reescribió como `IN ('Bajo','Medio','Alto','Crítico')`. | `::` y `ARRAY[...]` en `CHECK` son **extensión PostgreSQL**; `CAST(x AS ...)` e `IN (...)` son **ANSI SQL estándar**. | Usar `IN (...)` funciona sin cambios tanto en PostgreSQL como en SQLite, MySQL, SQL Server y Oracle. |
| Integridad referencial activa por omisión (`FOREIGN KEY`) | Fue indispensable ejecutar `PRAGMA foreign_keys = ON;` al abrir la conexión. | `FOREIGN KEY` es **ANSI SQL**, pero `PRAGMA` es **directiva específica de SQLite**. | **Peligro silencioso en SQLite:** sin `PRAGMA foreign_keys = ON`, SQLite parsea las FK sin dar error pero **no las valida** al insertar o borrar. |
| Tipos numéricos exactos `NUMERIC(20,2)` y fechas `DATE` / `TIMESTAMP` | En SQLite pasan a afinidad `REAL` (coma flotante IEEE 754) y `TEXT` en formato ISO-8601 (`YYYY-MM-DD HH:MM:SS`), aplicando `ROUND(x, 2)` en sumas monetarias. | `NUMERIC(p,s)` y `DATE`/`TIMESTAMP` son **ANSI SQL**; el tipado dinámico por afinidad es particularidad de SQLite. | En finanzas (UIF), `REAL` puede introducir residuos binarios (ej. `.0000000001`) si no se redondea; PostgreSQL `NUMERIC` es exacto en base 10. |
| `CREATE ROLE rol_admin, rol_app, rol_consulta` y `GRANT / REVOKE` | Se omitieron al cargar en SQLite porque es un motor embebido en archivo sin servidor ni control de usuarios. | `GRANT` / `REVOKE` son **ANSI SQL**; `CREATE ROLE` tiene variaciones por gestor. | El aislamiento de seguridad en SQLite depende de permisos del sistema de archivos del SO. |
| Restricciones `CHECK (fecha_apertura <= CURRENT_DATE)` | En SQLite no se permiten funciones no deterministas (`CURRENT_DATE`, `CURRENT_TIMESTAMP`) dentro de `CHECK` de tabla. | Restricción de implementación de SQLite (y en MySQL `< 8.0.16` los `CHECK` se ignoraban silenciosamente). | En SQLite esa validación temporal debe trasladarse a un `TRIGGER BEFORE INSERT/UPDATE`. |

### Advertencia sobre errores silenciosos entre gestores (Concatenación `||`)
Tal como advierte la guía de prácticas:
- En **PostgreSQL**, **SQLite** y **Oracle** (conforme al **estándar ANSI SQL**), el operador `||` **concatena cadenas**: `'RFC123' || ' [Crítico]'` produce `'RFC123 [Crítico]'`.
- En **MySQL y MariaDB** (con el `sql_mode` predeterminado sin `PIPES_AS_CONCAT`), `||` se interpreta como el **operador lógico `OR` booleano**: evalúa ambas cadenas en contexto numérico (`0 OR 0`) y **devuelve `0` sin lanzar ningún error de sintaxis**, corrompiendo reportes silenciosamente. Para portabilidad universal con MySQL/MariaDB conviene emplear `CONCAT(a, b)` o activar `SET sql_mode = 'PIPES_AS_CONCAT'`.

---

## 2. Ejecución y Comparación de 5 Consultas en PostgreSQL 17 vs. SQLite 3.45.1

Se cargaron exactamente las mismas filas en ambos gestores (`persona_fisica`: 200, `persona_moral`: 200, `lista_bloqueados`: 200, `cuenta_bancaria`: 202, `bien`: 200, `entidad_reportante`: 201, `operacion_vulnerable`: 200, `reporte_uif`: 200, `desglose`: 400, `transaccion`: 200, `alerta`: 200, `expediente`: 200).

---

### Consulta P-1: Top 5 sectores económicos con mayor monto reportado a la UIF
- **Sintaxis:** 100% **ANSI SQL estándar** (`JOIN`, `GROUP BY`, `COUNT`, `SUM`, `ORDER BY`) salvo `LIMIT 5` (extensión ampliamente adoptada; ANSI SQL-2008 define `FETCH FIRST 5 ROWS ONLY`, la cual funciona en PostgreSQL 17 pero **no** en SQLite).
- **Cambio realizado:** Se añadió `ROUND(SUM(r.monto_total), 2)` en SQLite para evitar decimales flotantes de `REAL`.
- **¿Coincidieron los resultados?** **Sí, 100% idénticos (5 filas):**

| sector_economico | num_reportes | monto_acumulado |
| :--- | ---: | ---: |
| Vehículos y Blindaje | 40 | 322807549.16 |
| Bancario y Financiero | 27 | 229561506.97 |
| Activos Virtuales y Fintech | 33 | 202980969.75 |
| Juegos con Apuesta y Sorteos | 31 | 201150222.61 |
| Inmobiliario y Construcción | 22 | 189412987.69 |

---

### Consulta P-2: Extracción de año y concatenación de etiquetas en alertas críticas
- **PostgreSQL 17:**
  ```sql
  SELECT a.id_alerta,
         cb.rfc || ' [' || a.nivel_riesgo || ']' AS etiqueta_riesgo,
         EXTRACT(YEAR FROM a.fecha_alerta)::INT AS anio_alerta,
         t.monto
  FROM alerta a
  JOIN transaccion t ON a.id_transaccion = t.id_transaccion
  JOIN cuenta_bancaria cb ON t.cuenta_origen = cb.numero_cuenta
  WHERE a.nivel_riesgo = 'Crítico'
  ORDER BY t.monto DESC, a.id_alerta ASC
  LIMIT 5;
  ```
- **SQLite 3.45.1 (cambio necesario):**  
  SQLite **no soporta `EXTRACT(YEAR FROM ...)`** (que sí es **ANSI SQL estándar**); fue obligatorio reescribirlo con la función propia de SQLite `strftime('%Y', a.fecha_alerta)`. La concatenación `||` funcionó igual en ambos porque ambos siguen ANSI SQL en ese operador.
- **¿Coincidieron los resultados?** **Sí, las mismas 5 filas exactas** (con diferencia únicamente de formato textual `939647.00` en `NUMERIC` de PG frente a `939647.0` en `REAL` de SQLite):

| id_alerta | etiqueta_riesgo | anio_alerta | monto (PG / SQLite) |
| ---: | :--- | :---: | ---: |
| 125 | `LPI04032800E [Crítico]` | 2026 | 939647.00 / 939647.0 |
| 176 | `LPI04032800E [Crítico]` | 2026 | 939647.00 / 939647.0 |
| 200 | `NXJS56032633I [Crítico]` | 2026 | 931484.51 |
| 197 | `MCBL930804LJD [Crítico]` | 2026 | 896706.59 |
| 119 | `YJY130510LA1 [Crítico]` | 2025 | 894657.49 |

---

### Consulta P-3: Subconsultas correlacionadas (`EXISTS`) — Cuentas de titulares bloqueados con envíos > \$500,000
- **Sintaxis:** **ANSI SQL estándar** (`WHERE EXISTS (...) AND EXISTS (...)`). No requirió ningún cambio sintáctico entre PostgreSQL 17 y SQLite 3.45.1.
- **¿Coincidieron los resultados?** **Sí, exactamente las mismas 35 cuentas bancarias** en el mismo orden descendente de saldo (encabezadas por `8525616525686056 | SED1607152J5 | 8800057.61` y cerrando en `2115032704873526 | IMGG451115DKN | 28180.70`).

---

### Consulta P-4: Detección de sobreprecio en operaciones vulnerables (`valor_pactado > valor_comercial`)
- **Sintaxis:** **ANSI SQL estándar** (`INNER JOIN` y aritmética de columnas `ov.valor_pactado - b.valor_comercial`). En SQLite se envolvió la resta en `ROUND(..., 2)` porque en coma flotante IEEE 754 (`REAL`) `4609269.8 - 418321.29` puede producir `4190948.5100000002`, mientras que `NUMERIC(20,2)` en PostgreSQL entrega aritmética decimal exacta `4190948.51`.
- **¿Coincidieron los resultados?** **Sí, coincidencia exacta en el Top 5:**

| id_operacion | rfc | tipo_bien | valor_comercial | valor_pactado | sobreprecio |
| ---: | :--- | :--- | ---: | ---: | ---: |
| 7 | `VELK920216YIP` | Joya o metal precioso | 418321.29 | 4609269.80 | 4190948.51 |
| 100 | `KNX080517YT2` | Inmueble | 878741.12 | 4585806.16 | 3707065.04 |
| 106 | `KZD0304217FL` | Obra de arte | 308323.58 | 3880989.86 | 3572666.28 |
| 183 | `DEY07071028X` | Aeronave | 898076.92 | 4228786.69 | 3330709.77 |
| 91 | `HOAH690329PUX` | Embarcación | 1250845.93 | 4416678.66 | 3165832.73 |

---

### Consulta P-5: Expresión `WITH` (CTE) y función de ventana `RANK() OVER (PARTITION BY ...)`
- **Sintaxis:** **ANSI SQL:2003 estándar** (`WITH` + `RANK() OVER (PARTITION BY sector_economico ORDER BY total_notario DESC)`). Soportada en SQLite desde la versión 3.25.0 (usamos 3.45.1) y en PostgreSQL desde 8.4.
- **Cambio observado en ordenamiento de texto con tildes (Collation):** En PostgreSQL con `en_US.utf8`, el orden alfabético utiliza reglas Unicode UCA, mientras que SQLite por omisión usa `BINARY` (orden de bytes UTF-8, donde `'Á'` o `'Í'` tienen código mayor que `'Z'`). En los nombres de sector probados (`Activos...`, `Bancario...`, `Inmobiliario...`, `Juegos...`, `Metales...`) las iniciales son ASCII puro, por lo que **ambos gestores devolvieron exactamente las mismas 8 filas en el mismo orden**:

| sector_economico | id_notario | nombre_institucion | total_notario | rk_sector |
| :--- | ---: | :--- | ---: | ---: |
| Activos Virtuales y Fintech | 53 | Club Solano Mora y Godínez SA de CV | 27669816.08 | 1 |
| Bancario y Financiero | 25 | Esquivel y Vigil y Asociados SA de CV | 36090878.63 | 1 |
| Bancario y Financiero | 85 | Téllez-Olvera SA de CV | 28514662.88 | 2 |
| Bancario y Financiero | 107 | Club Haro-Duarte SA de CV | 25829601.04 | 3 |
| Inmobiliario y Construcción | 154 | Industrias Villagómez y Alcántar SA de CV | 25849254.03 | 1 |
| Inmobiliario y Construcción | 124 | Zepeda A.C. SA de CV | 25708490.25 | 2 |
| Juegos con Apuesta y Sorteos | 2 | Villaseñor-Esquibel SA de CV | 27375835.90 | 1 |
| Metales Preciosos y Joyería | 18 | Gaona y Acosta e Hijos SA de CV | 29782798.65 | 1 |
