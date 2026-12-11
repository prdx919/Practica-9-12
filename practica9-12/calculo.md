# Parte 1. Cálculo Relacional

**Proyecto Propio:** Sistema de Prevención y Detección de Operaciones con Recursos de Procedencia Ilícita (UIF)  
**Grupo RelaX utilizado:** `UIF_Normalizada` (`./output/grupo_relax.txt`, generado automáticamente desde la base normalizada de las Prácticas 6–8).  
**Gestor de comprobación:** PostgreSQL 17.

---

## Ejercicio 1.1. Consultas en Cálculo Relacional de Tuplas (TRC)

Todas las consultas cumplen la **condición de seguridad de dominio**: cada variable libre o ligada aparece explícitamente atada a un predicado de relación $R(t)$, evitando dominios infinitos como $\{ t \mid t.\text{ingresos} > 350000 \}$. Para compatibilidad con la pestaña **TRC** de RelaX, el cuantificador universal $\forall x \, (P(x) \Rightarrow Q(x))$ se reescribe mediante la equivalencia lógica de De Morgan $\neg \exists x \, (P(x) \land \neg Q(x))$.

> **Nota para capturas en RelaX:** Cargue el contenido de `practica9-12/output/grupo_relax.txt` en *Group Editor* de [RelaX Calculator](https://dbis-uibk.github.io/relax/calc), cambie a la pestaña **TRC** y pegue cada bloque `RelaX (TRC)` tal cual aparece abajo; guarde las capturas en `evidencias/trc-01.png` … `evidencias/trc-05.png`.

---

### Consulta 1.1.1 — Selección y proyección segura sobre personas físicas de altos ingresos

1. **Pregunta del dominio:**  
   ¿Cuál es el RFC, el nombre completo y los ingresos declarados de las personas físicas cuyos ingresos superan los \$350,000.00 MXN?

2. **Expresión formal en Cálculo de Tuplas:**
   $$\{ \, p.\text{rfc},\; p.\text{nombre},\; p.\text{ingresos} \;\mid\; \text{persona\_fisica}(p) \land p.\text{ingresos} > 350000 \, \}$$

3. **Expresión ejecutable en pestaña TRC de RelaX:**
   ```text
   { p.rfc, p.nombre, p.ingresos | persona_fisica(p) and p.ingresos > 350000 }
   ```
   *(Captura: `evidencias/trc-01.png`)*

4. **Consulta SQL equivalente en PostgreSQL:**
   ```sql
   SELECT p.rfc, p.nombre, p.ingresos
   FROM persona_fisica p
   WHERE p.ingresos > 350000
   ORDER BY p.rfc;
   ```

5. **Comprobación de igualdad de filas (Muestra `UIF_Normalizada` — 5 filas en RelaX y en PostgreSQL):**

   | rfc | nombre | ingresos |
   | :--- | :--- | ---: |
   | `ABUJ071209NUV` | Serafín Abraham Segovia | 483107.76 |
   | `CZDZ600311409` | Carlos Olivera Ayala | 428938.69 |
   | `PGEO950614TD9` | Reynaldo Iván Sanabria | 350363.52 |
   | `WLRQ721003VA2` | Laura María José Madera Rolón | 398523.06 |
   | `WVGU600626D54` | Débora Espinoza Llamas | 461998.97 |

---

### Consulta 1.1.2 — Cuantificador existencial ($\exists \to \text{EXISTS}$): Personas físicas bloqueadas

1. **Pregunta del dominio:**  
   ¿Qué personas físicas (RFC y nombre) tienen al menos un oficio activo de congelamiento en la `lista_bloqueados` de la UIF?

2. **Expresión formal en Cálculo de Tuplas:**
   $$\{ \, p.\text{rfc},\; p.\text{nombre} \;\mid\; \text{persona\_fisica}(p) \land \exists b \, (\text{lista\_bloqueados}(b) \land b.\text{rfc} = p.\text{rfc}) \, \}$$

3. **Expresión ejecutable en pestaña TRC de RelaX:**
   ```text
   { p.rfc, p.nombre | persona_fisica(p) and exists b (lista_bloqueados(b) and b.rfc = p.rfc) }
   ```
   *(Captura: `evidencias/trc-02.png`)*

4. **Consulta SQL equivalente en PostgreSQL:**
   ```sql
   SELECT p.rfc, p.nombre
   FROM persona_fisica p
   WHERE EXISTS (
       SELECT 1
       FROM lista_bloqueados b
       WHERE b.rfc = p.rfc
   )
   ORDER BY p.rfc;
   ```

5. **Comprobación de igualdad de filas (Muestra `UIF_Normalizada` — 7 filas en RelaX y en PostgreSQL):**

   | rfc | nombre |
   | :--- | :--- |
   | `DWLX660221QDY` | Andrés Jos Arce Colunga |
   | `IVNS661005K3N` | Javier Fidel Armenta Villaseñor |
   | `JEFY830625RIE` | Ernesto Urrutia |
   | `TJKO530612HTC` | Modesto Rendón Sepúlveda |
   | `VTRN621210XPN` | Lic. Alicia del Río |
   | `VWAT560531L72` | Eloisa Elena Colón Holguín |
   | `WVGU600626D54` | Débora Espinoza Llamas |

---

### Consulta 1.1.3 — Existenciales anidados ($\exists \dots \exists$): Cuentas emisoras con alerta de riesgo Crítico

1. **Pregunta del dominio:**  
   ¿Cuáles son los números de cuenta bancaria, el RFC del titular y el saldo actual de las cuentas que han originado al menos una transferencia vinculada a una alerta de nivel `'Crítico'`?

2. **Expresión formal en Cálculo de Tuplas:**
   $$\{ \, c.\text{numero\_cuenta},\; c.\text{rfc},\; c.\text{saldo} \;\mid\; \text{cuenta\_bancaria}(c) \land \exists t \, (\text{transaccion}(t) \land t.\text{cuenta\_origen} = c.\text{numero\_cuenta} \land \exists a \, (\text{alerta}(a) \land a.\text{id\_transaccion} = t.\text{id\_transaccion} \land a.\text{nivel\_riesgo} = \text{'Crítico'})) \, \}$$

3. **Expresión ejecutable en pestaña TRC de RelaX:**
   ```text
   { c.numero_cuenta, c.rfc, c.saldo | cuenta_bancaria(c) and exists t (transaccion(t) and t.cuenta_origen = c.numero_cuenta and exists a (alerta(a) and a.id_transaccion = t.id_transaccion and a.nivel_riesgo = 'Crítico')) }
   ```
   *(Captura: `evidencias/trc-03.png`)*

4. **Consulta SQL equivalente en PostgreSQL:**
   ```sql
   SELECT c.numero_cuenta, c.rfc, c.saldo
   FROM cuenta_bancaria c
   WHERE EXISTS (
       SELECT 1
       FROM transaccion t
       WHERE t.cuenta_origen = c.numero_cuenta
         AND EXISTS (
             SELECT 1
             FROM alerta a
             WHERE a.id_transaccion = t.id_transaccion
               AND a.nivel_riesgo = 'Crítico'
         )
   )
   ORDER BY c.numero_cuenta;
   ```

5. **Comprobación de igualdad de filas (Muestra `UIF_Normalizada` — 2 filas en RelaX y en PostgreSQL):**

   | numero_cuenta | rfc | saldo |
   | :--- | :--- | ---: |
   | `6942850869373460` | `VWAT560531L72` | 2812480.85 |
   | `7887706695651033` | `LKHG9407237P5` | 6459502.73 |

   *Verificación manual:* En `alerta`, solo `id_alerta=2` (`id_transaccion=151`, cuenta origen `7887706695651033`) e `id_alerta=6` (`id_transaccion=83`, cuenta origen `6942850869373460`) tienen `nivel_riesgo = 'Crítico'`.

---

### Consulta 1.1.4 — Negación existencial ($\neg\exists \to \text{NOT EXISTS}$): Entidades Fintech sin operaciones vulnerables

1. **Pregunta del dominio:**  
   ¿Qué instituciones reportantes del sector `'Activos Virtuales y Fintech'` no tienen ninguna operación vulnerable registrada a su nombre?

2. **Expresión formal en Cálculo de Tuplas:**
   $$\{ \, e.\text{id\_notario},\; e.\text{nombre\_institucion} \;\mid\; \text{entidad\_reportante}(e) \land e.\text{sector\_economico} = \text{'Activos Virtuales y Fintech'} \land \neg \exists o \, (\text{operacion\_vulnerable}(o) \land o.\text{id\_notario} = e.\text{id\_notario}) \, \}$$

3. **Expresión ejecutable en pestaña TRC de RelaX:**
   ```text
   { e.id_notario, e.nombre_institucion | entidad_reportante(e) and e.sector_economico = 'Activos Virtuales y Fintech' and not exists o (operacion_vulnerable(o) and o.id_notario = e.id_notario) }
   ```
   *(Captura: `evidencias/trc-04.png`)*

4. **Consulta SQL equivalente en PostgreSQL:**
   ```sql
   SELECT e.id_notario, e.nombre_institucion
   FROM entidad_reportante e
   WHERE e.sector_economico = 'Activos Virtuales y Fintech'
     AND NOT EXISTS (
         SELECT 1
         FROM operacion_vulnerable o
         WHERE o.id_notario = e.id_notario
     )
   ORDER BY e.id_notario;
   ```

5. **Comprobación de igualdad de filas (Muestra `UIF_Normalizada` — 1 fila en RelaX y en PostgreSQL):**

   | id_notario | nombre_institucion |
   | ---: | :--- |
   | 53 | Club Solano Mora y Godínez SA de CV |

   *Verificación manual:* En la muestra hay 5 entidades de `'Activos Virtuales y Fintech'` (`12, 53, 78, 82, 173`); cuatro aparecen en `operacion_vulnerable` (`12, 78, 82, 173`) y únicamente la `53` solo emitió `reporte_uif` sin `operacion_vulnerable`.

---

### Consulta 1.1.5 — Cuantificador universal ($\forall$ como $\neg\exists\dots\neg \to$ doble `NOT EXISTS`): Pregunta con «todos»

1. **Pregunta del dominio:**  
   ¿Qué reportes de inteligencia financiera (`id_reporte`, `tipo_reporte`, `monto_total`) incluyen renglones de desglose en **todas** las divisas europeas continentales presentes en el sistema (`'EUR'` y `'CHF'`)?

2. **Expresión formal en Cálculo de Tuplas (con $\forall$ y su reescritura $\neg\exists\dots\neg$):**
   - Con $\forall$:
     $$\{ \, r.\text{id\_reporte},\; r.\text{tipo\_reporte},\; r.\text{monto\_total} \;\mid\; \text{reporte\_uif}(r) \land \forall req \, \big( (\text{desglose}(req) \land req.\text{divisa} \in \{\text{'EUR'}, \text{'CHF'}\}) \Rightarrow \exists d \, (\text{desglose}(d) \land d.\text{id\_reporte} = r.\text{id\_reporte} \land d.\text{divisa} = req.\text{divisa}) \big) \, \}$$
   - Reescritura segura con $\neg\exists\dots\neg$ («no existe una divisa europea requerida que el reporte no tenga»):
     $$\{ \, r.\text{id\_reporte},\; r.\text{tipo\_reporte},\; r.\text{monto\_total} \;\mid\; \text{reporte\_uif}(r) \land \neg \exists req \, \big( \text{desglose}(req) \land (req.\text{divisa} = \text{'EUR'} \lor req.\text{divisa} = \text{'CHF'}) \land \neg \exists d \, (\text{desglose}(d) \land d.\text{id\_reporte} = r.\text{id\_reporte} \land d.\text{divisa} = req.\text{divisa}) \big) \, \}$$

3. **Expresión ejecutable en pestaña TRC de RelaX:**
   ```text
   { r.id_reporte, r.tipo_reporte, r.monto_total | reporte_uif(r) and not exists req (desglose(req) and (req.divisa = 'EUR' or req.divisa = 'CHF') and not exists d (desglose(d) and d.id_reporte = r.id_reporte and d.divisa = req.divisa)) }
   ```
   *(Captura: `evidencias/trc-05.png`)*

4. **Consulta SQL equivalente en PostgreSQL:**
   ```sql
   SELECT r.id_reporte, r.tipo_reporte, r.monto_total
   FROM reporte_uif r
   WHERE NOT EXISTS (
       SELECT 1
       FROM desglose req
       WHERE req.divisa IN ('EUR', 'CHF')
         AND NOT EXISTS (
             SELECT 1
             FROM desglose d
             WHERE d.id_reporte = r.id_reporte
               AND d.divisa = req.divisa
         )
   )
   ORDER BY r.id_reporte;
   ```

5. **Comprobación de igualdad de filas (Muestra `UIF_Normalizada` — 2 filas en RelaX y en PostgreSQL):**

   | id_reporte | tipo_reporte | monto_total |
   | ---: | :--- | ---: |
   | 6 | Aviso de Actividad Vulnerable | 9603099.42 |
   | 11 | Operación Preocupante | 3128089.83 |

   *Verificación manual:* Revisando `desglose` en `grupo_relax.txt`, el reporte `6` tiene renglón 1 en `'EUR'` y renglón 2 en `'CHF'`; el reporte `11` tiene renglones 1 y 3 en `'CHF'` y renglón 2 en `'EUR'`. Ningún otro de los 12 reportes combina ambas divisas.

---

## Ejercicio 1.2. Cálculo Relacional de Dominios (DRC)

Tomamos la **Consulta 1.1.2** (*"¿Qué personas físicas tienen al menos un oficio activo de congelamiento en la `lista_bloqueados`?"*) y la expresamos en **Cálculo Relacional de Dominios (DRC)**.

### 1. Expresión en Cálculo de Dominios (DRC)
Recordando que los esquemas son:
- $\text{persona\_fisica}(\text{rfc}, \text{curp}, \text{nombre}, \text{ingresos})$ — aridad 4.
- $\text{lista\_bloqueados}(\text{id\_bloqueo}, \text{rfc}, \text{fecha\_bloqueo}, \text{motivo})$ — aridad 4.

$$\{ \, \langle v_{\text{rfc}},\; v_{\text{nom}} \rangle \;\mid\; \exists v_{\text{curp}} \, \exists v_{\text{ing}} \, \big( \text{persona\_fisica}(v_{\text{rfc}}, v_{\text{curp}}, v_{\text{nom}}, v_{\text{ing}}) \land \exists v_{\text{idb}} \, \exists v_{\text{fec}} \, \exists v_{\text{mot}} \, (\text{lista\_bloqueados}(v_{\text{idb}}, v_{\text{rfc}}, v_{\text{fec}}, v_{\text{mot}})) \big) \, \}$$

### 2. Comparación Razonada: Cálculo de Tuplas (TRC) vs. Cálculo de Dominios (DRC)

| Criterio | Cálculo de Tuplas (TRC) | Cálculo de Dominios (DRC) |
| :--- | :--- | :--- |
| **Naturaleza de las variables** | **2 variables de tupla** ($p$ y $b$), donde cada variable representa un renglón completo de su relación (`persona_fisica(p)`, `lista_bloqueados(b)`). | **7 variables escalares de dominio** ($v_{\text{rfc}}, v_{\text{nom}}$ libres; $v_{\text{curp}}, v_{\text{ing}}, v_{\text{idb}}, v_{\text{fec}}, v_{\text{mot}}$ ligadas con $\exists$), una por posición de atributo en las tablas involucradas. |
| **Cómo expresa la condición de enlace** | Mediante igualdad explícita de atributos calificados por nombre: `b.rfc = p.rfc`. | De manera posicional compartiendo la misma variable escalar $v_{\text{rfc}}$ en la 1.ª columna de `persona_fisica` y en la 2.ª columna de `lista_bloqueados`. |
| **Sensibilidad a cambios de esquema** | **Alta resiliencia:** si se añade una columna nueva a `persona_fisica`, la fórmula TRC no cambia. | **Frágil:** si una migración agrega una 5.ª columna a `persona_fisica`, la fórmula DRC queda sintácticamente inválida por desajuste de aridad. |

**¿Cuál resulta más clara?**  
La versión en **Cálculo de Tuplas (TRC)** es sustancialmente más clara y mantenible para esquemas reales como el de la UIF (donde tablas como `operacion_vulnerable` tienen 6 columnas). En DRC es obligatorio cuantificar existencialmente variables «mudas» para cada columna que no interesa proyectar ni filtrar ($v_{\text{curp}}, v_{\text{ing}}, v_{\text{idb}}, v_{\text{fec}}, v_{\text{mot}}$), lo que oscurece la intención del negocio; en cambio, TRC nombra solo las tuplas y atributos relevantes, correspondiendo directamente con los alias de tabla (`FROM persona_fisica p`) que utiliza SQL. *(DRC fue la inspiración histórica de QBE — Query By Example, mientras que TRC fue la base directa de SQL/QUEL).*

---

## Ejercicio 1.3. Una Pregunta en Tres Lenguajes (División Relacional)

**Pregunta del dominio (Prácticas 6, 7 y 8 — Consulta 13):**  
*"¿Qué reportes UIF (`id_reporte`) contienen renglones de desglose en **todas** las divisas registradas en la tabla `desglose`?"*

### 1. En Álgebra Relacional
$$\pi_{\text{id\_reporte, divisa}}(\text{desglose}) \;\div\; \pi_{\text{divisa}}(\text{desglose})$$

*(O expandida en operadores primitivos de Codd con $R = \pi_{\text{id\_reporte, divisa}}(\text{desglose})$ y $S = \pi_{\text{divisa}}(\text{desglose})$):*
$$\pi_{\text{id\_reporte}}(R) \;-\; \pi_{\text{id\_reporte}}\!\Big( \big(\pi_{\text{id\_reporte}}(R) \times S\big) - R \Big)$$

### 2. En Cálculo Relacional de Tuplas (TRC ejecutable en RelaX)
```text
{ d1.id_reporte | desglose(d1) and not exists d2 (desglose(d2) and not exists d3 (desglose(d3) and d3.id_reporte = d1.id_reporte and d3.divisa = d2.divisa)) }
```

### 3. En SQL (PostgreSQL)
```sql
SELECT DISTINCT d1.id_reporte
FROM desglose d1
WHERE NOT EXISTS (
    SELECT 1
    FROM desglose d2
    WHERE NOT EXISTS (
        SELECT 1
        FROM desglose d3
        WHERE d3.id_reporte = d1.id_reporte
          AND d3.divisa = d2.divisa
    )
);
```

### 4. Paradigma de cada lenguaje: ¿Qué frente a Cómo?
- **Lenguaje que dice CÓMO obtener el resultado (Procedimental / Operacional): Álgebra Relacional.**  
  La expresión algebraica prescribe paso a paso un plan de operaciones sobre relaciones intermedias: primero proyectar pares `(id_reporte, divisa)`, luego proyectar el conjunto divisor `(divisa)` y finalmente aplicar el operador cociente (o construir el producto cartesiano de candidatos posibles, restarle los pares reales para hallar los reportes incompletos y restar estos del total).
- **Lenguajes que dicen SOLO QUÉ se quiere (Declarativos / No procedimentales): Cálculo Relacional de Tuplas y SQL.**  
  Tanto TRC como SQL especifican la **propiedad lógica** que debe satisfacer cada `id_reporte` en el conjunto solución (*"no existe ninguna divisa registrada que falte en el desglose de este reporte"*), sin dictar en qué orden escanear índices, si usar *Hash Anti-Join*, *Nested Loop Anti-Join* o materialización. El optimizador de consultas de PostgreSQL traduce internamente la sentencia declarativa SQL a un árbol de operadores físicos equivalentes al álgebra relacional.

### 5. Comprobación en los tres lenguajes
- **Resultado en RelaX (Álgebra Relacional):** `0 filas` ($\emptyset$).
- **Resultado en RelaX (Pestaña TRC):** `0 filas` ($\emptyset$).
- **Resultado en PostgreSQL 17 (tanto en la muestra de 20 renglones como en la tabla completa de 400 renglones):** `0 rows`.
- **Por qué es correcto:** En `desglose` existen **6 divisas distintas** (`'MXN'`, `'USD'`, `'EUR'`, `'CAD'`, `'GBP'`, `'CHF'`), mientras que el reporte con más renglones en la base completa posee como máximo 5 renglones; por el principio del palomar, ningún reporte individual puede cubrir las 6 divisas simultáneamente, por lo que el conjunto cociente exacto es vacío en los tres lenguajes.
