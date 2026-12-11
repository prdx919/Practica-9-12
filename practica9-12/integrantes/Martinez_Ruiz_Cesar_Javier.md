# Trabajo Individual — Martínez Ruíz César Javier

**Integrante:** Martínez Ruíz César Javier (`2024630871`)  
**Grupo:** 3BV1 — Bases de Datos (ESCOM IPN)  
**Firma de autoría:** *Martínez Ruíz César Javier*

---

## Parte A. Tres Consultas Originales sobre el Dominio UIF

*(Ninguna de estas tres consultas repite las 27 consultas colectivas del equipo ni las de mi compañero).*

---

### Consulta Individual 1 (Subconsulta Correlacionada): Cuentas «embudo» con vaciamiento rápido de fondos alertados

1. **Pregunta del dominio:**  
   ¿Qué cuentas bancarias receptoras mantienen actualmente un `saldo` estrictamente menor a la suma acumulada del dinero que han recibido como `cuenta_destino` en transferencias que detonaron alertas UIF (patrón típico de cuenta puente o vaciamiento inmediato)?

2. **Expresión en Cálculo Relacional de Tuplas (con función agregada correlacionada) / Álgebra Relacional:**  
   En álgebra relacional extendida:
   $$T_{\text{alertadas}} = \text{transaccion} \ltimes \text{alerta}$$
   $$R_{\text{recibido}} = \gamma_{\text{cuenta\_destino};\; \text{SUM(monto)} \to \text{recibido\_alertado}}(T_{\text{alertadas}})$$
   $$\pi_{\text{numero\_cuenta, rfc, saldo, recibido\_alertado}}\Big( \sigma_{\text{saldo} < \text{recibido\_alertado}}\big( \text{cuenta\_bancaria} \bowtie_{\text{numero\_cuenta} = \text{cuenta\_destino}} R_{\text{recibido}} \big) \Big)$$

3. **Sentencia SQL correlacionada ejecutada en PostgreSQL 17:**
   ```sql
   SELECT
       cb.numero_cuenta,
       cb.rfc,
       cb.saldo,
       (
           SELECT SUM(t.monto)
           FROM public.transaccion t
           WHERE t.cuenta_destino = cb.numero_cuenta
             AND EXISTS (
                 SELECT 1 FROM public.alerta a WHERE a.id_transaccion = t.id_transaccion
             )
       ) AS recibido_alertado
   FROM public.cuenta_bancaria cb
   WHERE cb.saldo < (
       SELECT SUM(t2.monto)
       FROM public.transaccion t2
       WHERE t2.cuenta_destino = cb.numero_cuenta
         AND EXISTS (
             SELECT 1 FROM public.alerta a2 WHERE a2.id_transaccion = t2.id_transaccion
         )
   )
   ORDER BY recibido_alertado DESC;
   ```

4. **Resultado real devuelto por PostgreSQL 17 (6 filas):**

   | numero_cuenta | rfc | saldo | recibido_alertado |
   | :--- | :--- | ---: | ---: |
   | `4825397826212336` | `ISH220621J49` | 589,969.37 | 1,893,269.95 |
   | `9837046094658472` | `ILB260220MAE` | 1,202,021.46 | 1,496,173.49 |
   | `1966693877642406` | `QWT160405DNT` | 1,171,271.55 | 1,464,407.16 |
   | `8382177329118578` | `IVNS661005K3N` | 71,291.02 | 1,422,671.83 |
   | `8996635230804221` | `OCL150413MRU` | 853,055.17 | 1,202,400.48 |
   | `3607252946789883` | `OYG110309OGX` | 241,226.62 | 988,244.49 |

---

### Consulta Individual 2: Desproporción patrimonial en compra de aeronaves y embarcaciones por personas físicas

1. **Pregunta del dominio:**  
   ¿Qué personas físicas adquirieron bienes de transporte de lujo (`'Aeronave'` o `'Embarcación'`) con valor pactado mayor a \$2,000,000 MXN y a cuántos años íntegros de sus ingresos declarados equivale dicha operación?

2. **Expresión en Cálculo Relacional de Tuplas (TRC):**
   $$\{ \, p.\text{rfc},\; p.\text{nombre},\; p.\text{ingresos},\; b.\text{tipo\_bien},\; o.\text{valor\_pactado} \;\mid\; \text{persona\_fisica}(p) \land \text{operacion\_vulnerable}(o) \land \text{bien}(b) \land p.\text{rfc} = o.\text{rfc} \land o.\text{id\_bien} = b.\text{id\_bien} \land (b.\text{tipo\_bien} = \text{'Aeronave'} \lor b.\text{tipo\_bien} = \text{'Embarcación'}) \land o.\text{valor\_pactado} > 2000000 \, \}$$

3. **Sentencia SQL ejecutada en PostgreSQL 17:**
   ```sql
   SELECT
       pf.rfc,
       pf.nombre,
       pf.ingresos,
       b.tipo_bien,
       ov.valor_pactado,
       ROUND(ov.valor_pactado / NULLIF(pf.ingresos, 0), 2) AS anios_ingreso_equivalentes
   FROM public.persona_fisica pf
   JOIN public.operacion_vulnerable ov ON pf.rfc = ov.rfc
   JOIN public.bien b ON ov.id_bien = b.id_bien
   WHERE b.tipo_bien IN ('Aeronave', 'Embarcación')
     AND ov.valor_pactado > 2000000.00
   ORDER BY anios_ingreso_equivalentes DESC;
   ```

4. **Resultado real devuelto por PostgreSQL 17 (7 filas):**

   | rfc | nombre | ingresos | tipo_bien | valor_pactado | anios_ingreso_equivalentes |
   | :--- | :--- | ---: | :--- | ---: | ---: |
   | `WOKD730105WB0` | Luisa Leonor Barrios Toledo | 76,300.27 | Aeronave | 4,173,955.34 | **54.70** |
   | `FFLA020410MYO` | Renato José Preciado | 255,893.33 | Aeronave | 4,842,237.69 | 18.92 |
   | `HOAH690329PUX` | Ing. Adalberto Carrasco | 289,313.56 | Embarcación | 4,416,678.66 | 15.27 |
   | `OVPD740805EL6` | Cristobal Alcaraz | 177,267.18 | Embarcación | 2,434,768.45 | 13.74 |
   | `QWQD990926CPK` | Nicolás César Montoya | 465,559.78 | Embarcación | 4,994,118.05 | 10.73 |
   | `ATUC950629PG8` | Gregorio Jaimes Domínguez | 391,762.86 | Embarcación | 3,179,497.70 | 8.12 |
   | `MSQV460120C1Q` | Ing. Rosario Matías | 485,075.71 | Embarcación | 2,832,878.17 | 5.84 |

---

### Consulta Individual 3: Capital bancario inmovilizado por causal jurídica de bloqueo

1. **Pregunta del dominio:**  
   ¿Cuántas cuentas bancarias distintas y cuánto capital total permanece inmovilizado en el sistema financiero por cada causal jurídica de la `lista_bloqueados` (para causales con al menos 5 cuentas congeladas)?

2. **Expresión en Álgebra Relacional:**
   $$C_{\text{bloq}} = \pi_{\text{motivo, numero\_cuenta, saldo}}\big( \text{lista\_bloqueados} \bowtie \text{cuenta\_bancaria} \big)$$
   $$\sigma_{\text{cuentas\_congeladas} \ge 5}\Big( \gamma_{\text{motivo};\; \text{COUNT(numero\_cuenta)} \to \text{cuentas\_congeladas},\; \text{SUM(saldo)} \to \text{capital\_inmovilizado}}\big(C_{\text{bloq}}\big) \Big)$$

3. **Sentencia SQL ejecutada en PostgreSQL 17:**
   ```sql
   SELECT
       lb.motivo,
       COUNT(DISTINCT cb.numero_cuenta) AS cuentas_congeladas,
       ROUND(SUM(cb.saldo), 2) AS capital_inmovilizado
   FROM public.lista_bloqueados lb
   JOIN public.cuenta_bancaria cb ON lb.rfc = cb.rfc
   GROUP BY lb.motivo
   HAVING COUNT(DISTINCT cb.numero_cuenta) >= 5
   ORDER BY capital_inmovilizado DESC;
   ```

4. **Resultado real devuelto por PostgreSQL 17 (4 filas):**

   | motivo | cuentas_congeladas | capital_inmovilizado |
   | :--- | ---: | ---: |
   | Operaciones inusuales | 26 | 140,259,203.78 |
   | Orden judicial | 27 | 128,940,728.80 |
   | Financiamiento ilícito | 25 | 116,659,378.07 |
   | Fraude fiscal | 26 | 114,738,577.14 |

---

## Parte B. Explicación Personal de un Disparador del Equipo (`trg_before_validar_transaccion_uif`)

Elegí explicar con mis propias palabras nuestro disparador **`BEFORE INSERT OR UPDATE ON transaccion`** (`trg_before_validar_transaccion_uif`):

En el dominio real de la Unidad de Inteligencia Financiera, cuando un contribuyente cae en la `lista_bloqueados`, sus cuentas deben quedar congeladas de inmediato sin importar si la transferencia intenta entrar desde la página web, desde un script administrativo por lotes o desde otra aplicación conectada a la base. No podíamos resolver esto con un `CHECK` normal porque en PostgreSQL un `CHECK` solo ve las columnas del propio renglón de `transaccion` (como `cuenta_origen <> cuenta_destino` o `monto > 0`), pero no sabe quién es el dueño (`rfc`) de esa cuenta ni si ese `rfc` aparece en `lista_bloqueados`. Tampoco servía una `FOREIGN KEY`, porque la cuenta bancaria sí existe legalmente en `cuenta_bancaria`.

Lo que hace nuestro disparador `BEFORE FOR EACH ROW` es interceptar cada fila nueva o editada justo **antes** de que se guarde en `transaccion`: busca en `cuenta_bancaria` el RFC y el saldo de la cuenta origen y el RFC de la cuenta destino, y revisa si alguno de los dos RFC aparece en `lista_bloqueados`. Si cualquiera de los dos está bloqueado (o si en un `INSERT` el saldo de la cuenta origen no alcanza para cubrir `NEW.monto`), ejecuta `RAISE EXCEPTION` con el código exacto del bloqueo. Al ser `BEFORE`, PostgreSQL aborta la operación al instante antes de ensuciar la tabla o los índices y deshace cualquier cambio pendiente de esa transacción.
