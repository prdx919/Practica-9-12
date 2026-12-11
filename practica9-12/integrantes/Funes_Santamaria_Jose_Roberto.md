# Trabajo Individual — Funes Santamaría José Roberto

**Integrante:** Funes Santamaría José Roberto (`2024630325`)  
**Grupo:** 3BV1 — Bases de Datos (ESCOM IPN)  
**Firma de autoría:** *Funes Santamaría José Roberto*

---

## Parte A. Tres Consultas Originales sobre el Dominio UIF

*(Consultas inéditas que no repiten las 27 consultas colectivas del equipo ni las de mi compañero).*

---

### Consulta Individual 1 (Subconsulta Correlacionada con `NOT EXISTS` y promedio temporal): Personas morales antiguas no bloqueadas con operaciones superiores a la media histórica acumulada

1. **Pregunta del dominio:**  
   ¿Qué personas morales constituidas antes del año 2000, que **no** se encuentran en `lista_bloqueados`, realizaron operaciones vulnerables cuyo `valor_pactado` superó el promedio de todas las operaciones vulnerables registradas hasta esa misma `fecha_operacion`?

2. **Expresión en Cálculo Relacional de Tuplas (TRC):**
   $$\{ \, m.\text{rfc},\; m.\text{razon\_social},\; m.\text{fecha\_constitucion},\; o.\text{id\_operacion},\; o.\text{valor\_pactado} \;\mid\; \text{persona\_moral}(m) \land \text{operacion\_vulnerable}(o) \land m.\text{rfc} = o.\text{rfc} \land m.\text{fecha\_constitucion} < \text{'2000-01-01'} \land \neg \exists b \, (\text{lista\_bloqueados}(b) \land b.\text{rfc} = m.\text{rfc}) \land o.\text{valor\_pactado} > \text{AVG}(\{ o_2.\text{valor\_pactado} \mid \text{operacion\_vulnerable}(o_2) \land o_2.\text{fecha\_operacion} \le o.\text{fecha\_operacion} \}) \, \}$$

3. **Sentencia SQL correlacionada ejecutada en PostgreSQL 17:**
   ```sql
   SELECT
       pm.rfc,
       pm.razon_social,
       pm.fecha_constitucion,
       ov.id_operacion,
       ov.valor_pactado
   FROM public.persona_moral pm
   JOIN public.operacion_vulnerable ov ON pm.rfc = ov.rfc
   WHERE pm.fecha_constitucion < DATE '2000-01-01'
     AND NOT EXISTS (
         SELECT 1
         FROM public.lista_bloqueados lb
         WHERE lb.rfc = pm.rfc
     )
     AND ov.valor_pactado > (
         SELECT AVG(ov2.valor_pactado)
         FROM public.operacion_vulnerable ov2
         WHERE ov2.fecha_operacion <= ov.fecha_operacion
     )
   ORDER BY ov.valor_pactado DESC;
   ```

4. **Resultado real devuelto por PostgreSQL 17 (12 filas):**

   | rfc | razon_social | fecha_constitucion | id_operacion | valor_pactado |
   | :--- | :--- | :---: | ---: | ---: |
   | `TIC110701ALM` | Cornejo-Espinosa | 1978-09-20 | 67 | 4,570,951.02 |
   | `LPI04032800E` | Aparicio S.C. | 1984-12-10 | 113 | 4,251,147.27 |
   | `NKK090528FV1` | Caballero Ozuna y Herrera | 1988-12-12 | 58 | 4,213,768.98 |
   | `PFD210901F0V` | Tejeda y Noriega e Hijos | 1984-07-09 | 79 | 4,043,988.33 |
   | `LAP030128HVN` | Ruiz A.C. | 1977-04-07 | 71 | 3,938,653.12 |
   | `YYK10041998B` | Club Frías y Lebrón | 1980-06-12 | 114 | 3,762,297.15 |
   | `NKE990815LH6` | Arevalo y Navarrete S.A. de C.V. | 1988-10-05 | 2 | 3,661,267.63 |
   | `IHL05022152W` | Grupo Rentería Cardenas y Casillas | 1993-11-22 | 192 | 3,615,326.65 |
   | `NKE990815LH6` | Arevalo y Navarrete S.A. de C.V. | 1988-10-05 | 143 | 2,932,575.10 |
   | `ZDN230719AXP` | Despacho Acevedo y Corrales | 1994-09-16 | 166 | 2,910,121.56 |
   | `CGF050914SA7` | Mejía-Corrales | 1978-10-19 | 118 | 2,590,892.33 |
   | `BAE160608RP2` | Vanegas y Chapa S.A. | 1989-06-29 | 34 | 2,190,716.92 |

---

### Consulta Individual 2: Exposición por divisa extranjera en desgloses de «Operación Preocupante»

1. **Pregunta del dominio:**  
   ¿Cuál es el número de renglones, el monto total y el promedio por partida para cada divisa extranjera (distinta de `'MXN'`) involucrada en reportes clasificados como `'Operación Preocupante'`?

2. **Expresión en Álgebra Relacional:**
   $$D_{\text{preoc}} = \sigma_{\text{tipo\_reporte} = \text{'Operación Preocupante'} \land \text{divisa} \neq \text{'MXN'}}\big(\text{desglose} \bowtie \text{reporte\_uif}\big)$$
   $$\gamma_{\text{divisa};\; \text{COUNT(numero\_renglon)} \to \text{renglones\_preocupantes},\; \text{SUM(monto)} \to \text{monto\_divisa},\; \text{AVG(monto)} \to \text{promedio\_renglon}}\big(D_{\text{preoc}}\big)$$

3. **Sentencia SQL ejecutada en PostgreSQL 17:**
   ```sql
   SELECT
       d.divisa,
       COUNT(*) AS renglones_preocupantes,
       SUM(d.monto) AS monto_divisa,
       ROUND(AVG(d.monto), 2) AS promedio_renglon
   FROM public.desglose d
   JOIN public.reporte_uif r ON d.id_reporte = r.id_reporte
   WHERE r.tipo_reporte = 'Operación Preocupante'
     AND d.divisa <> 'MXN'
   GROUP BY d.divisa
   ORDER BY monto_divisa DESC;
   ```

4. **Resultado real devuelto por PostgreSQL 17 (5 filas):**

   | divisa | renglones_preocupantes | monto_divisa | promedio_renglon |
   | :--- | ---: | ---: | ---: |
   | `EUR` | 20 | 484,851.20 | 24,242.56 |
   | `CHF` | 16 | 469,709.62 | 29,356.85 |
   | `USD` | 15 | 419,504.48 | 27,966.97 |
   | `CAD` | 11 | 300,151.06 | 27,286.46 |
   | `GBP` | 5 | 101,319.51 | 20,263.90 |

---

### Consulta Individual 3 (Correlacionada doble `EXISTS`): Casas de apuestas con doble actividad regulatoria

1. **Pregunta del dominio:**  
   ¿Qué entidades del sector `'Juegos con Apuesta y Sorteos'` registran simultáneamente reportes enviados a la UIF y operaciones vulnerables, y cuántos registros tienen en cada padrón?

2. **Expresión en Cálculo Relacional de Tuplas (TRC para las entidades calificadas):**
   $$\{ \, e.\text{id\_notario},\; e.\text{nombre\_institucion} \;\mid\; \text{entidad\_reportante}(e) \land e.\text{sector\_economico} = \text{'Juegos con Apuesta y Sorteos'} \land \exists r \, (\text{reporte\_uif}(r) \land r.\text{id\_notario} = e.\text{id\_notario}) \land \exists o \, (\text{operacion\_vulnerable}(o) \land o.\text{id\_notario} = e.\text{id\_notario}) \, \}$$

3. **Sentencia SQL ejecutada en PostgreSQL 17:**
   ```sql
   SELECT
       er.id_notario,
       er.nombre_institucion,
       (SELECT COUNT(*) FROM public.reporte_uif r WHERE r.id_notario = er.id_notario) AS num_reportes,
       (SELECT COUNT(*) FROM public.operacion_vulnerable ov WHERE ov.id_notario = er.id_notario) AS num_op_vulnerables
   FROM public.entidad_reportante er
   WHERE er.sector_economico = 'Juegos con Apuesta y Sorteos'
     AND EXISTS (SELECT 1 FROM public.reporte_uif r WHERE r.id_notario = er.id_notario)
     AND EXISTS (SELECT 1 FROM public.operacion_vulnerable ov WHERE ov.id_notario = er.id_notario)
   ORDER BY er.id_notario ASC;
   ```

4. **Resultado real devuelto por PostgreSQL 17 (9 filas):**

   | id_notario | nombre_institucion | num_reportes | num_op_vulnerables |
   | ---: | :--- | ---: | ---: |
   | 87 | Maestas y Cabán S.A. SA de CV | 1 | 3 |
   | 95 | Partida-Ornelas S.A. SA de CV | 1 | 1 |
   | 99 | Roldán Covarrubias y Zayas SA de CV | 3 | 1 |
   | 136 | Laboratorios Barajas y Garay SA de CV | 1 | 1 |
   | 144 | Ordóñez S.A. SA de CV | 2 | 1 |
   | 145 | Garay y Barraza e Hijos SA de CV | 1 | 2 |
   | 151 | Laboratorios Matías-Rosario SA de CV | 1 | 1 |
   | 160 | Laboratorios Zamora y Quiroz SA de CV | 1 | 1 |
   | 198 | Despacho Carrión-Caballero SA de CV | 2 | 2 |

---

## Parte B. Explicación Personal de un Disparador del Equipo (`trg_after_desglose_reporte`)

Elegí explicar con mis propias palabras el disparador de mantenimiento de datos derivados **`trg_after_desglose_reporte`** (`AFTER INSERT OR UPDATE OR DELETE ON desglose FOR EACH ROW`):

En nuestra base de datos, un reporte enviado a la UIF (`reporte_uif`) tiene un encabezado con el `monto_total` declarado por la institución, y sus operaciones individuales se guardan en la tabla hija `desglose`. Para detectar rápidamente reportes incompletos o descuadrados sin tener que agrupar y sumar toda la tabla `desglose` cada vez que se abre un tablero de supervisión, agregamos en `reporte_uif` dos columnas derivadas: `total_desglosado` y `num_renglones_desglose`. Primero las inicializamos con la suma y el conteo real existentes para partir de un estado coherente.

Después, el disparador `trg_after_desglose_reporte` vigila cualquier cambio fila por fila sobre `desglose`:
- Si entra un renglón nuevo (`INSERT`), le suma `NEW.monto` a `total_desglosado` e incrementa en `+1` `num_renglones_desglose` del `NEW.id_reporte`.
- Si se borra un renglón (`DELETE`), le resta `OLD.monto` y descuenta `-1` al `OLD.id_reporte`.
- Si se edita un renglón (`UPDATE`), distingue dos casos: cuando sigue perteneciendo al mismo reporte (`OLD.id_reporte = NEW.id_reporte`), solo ajusta la diferencia `total_desglosado - OLD.monto + NEW.monto`; y si el renglón cambiara de un reporte a otro, descuenta monto y conteo del reporte viejo y los acredita en el reporte nuevo. De esa forma ningún reporte queda jamás descuadrado.
