# UIF Relational Database — Practices 9, 10, 11, and 12

[![Practica 9-12 Database CI](https://github.com/RobertoFunes/Pr-ctica04-05/actions/workflows/practica9-12.yml/badge.svg)](https://github.com/RobertoFunes/Pr-ctica04-05/actions/workflows/practica9-12.yml)

Run the following single command from the root of a freshly cloned repository:

```bash
docker compose up --abort-on-container-exit --exit-code-from runner
```

## What This Single Command Does Automatically

1. **Starts PostgreSQL 17 (`db`)** and waits until the database cluster passes its `pg_isready` healthcheck.
2. **Rebuilds the database from scratch twice in a row (`reset_and_build.sh`, Exercise 2.1)** using `DROP DATABASE` and `CREATE DATABASE`, loads the normalized UIF base schema and data (`init/01_uif_base.sql`), applies all numbered migrations in order (`004-vistas.sql`, `005-historico-lote.sql`, `006-disparadores.sql`, `007-procedimientos.sql`, `008-indices.sql`), and prints the verified row count per table.
3. **Executes all 27 domain SQL queries of Part 3 (`practica9-12/consultas/01..27.sql`)** in strict numerical order, printing each domain question and its live query result.
4. **Runs all automated verification test suites (`practica9-12/pruebas/01..04.sql`)** covering security/updatable views, batch archival transactions, `BEFORE`/`AFTER`/derived-data triggers, `SECURITY DEFINER` stored procedures, and `rol_app`/`rol_consulta` privilege enforcement. If any assertion fails, `psql -v ON_ERROR_STOP=1` exits immediately with a non-zero status code without asking for user input.

## Repository Structure (`practica9-12/`)

- [`practica9-12/calculo.md`](practica9-12/calculo.md) — Part 1: Tuple Relational Calculus (5 safe queries tested in RelaX TRC + SQL), Domain Relational Calculus comparison, and Relational Division across 3 languages.
- [`practica9-12/edicion-lote.md`](practica9-12/edicion-lote.md) — Part 2 (Exercises 2.1, 2.2, 2.4): Double clean rebuild output, 3 views (`CREATE VIEW`), and multi-statement batch archival transaction.
- [`practica9-12/portabilidad.md`](practica9-12/portabilidad.md) — Part 2 (Exercise 2.3): Schema & query portability tested on SQLite 3.45.1 (`scripts/portabilidad_sqlite.py`) and contrasted with MySQL/MariaDB.
- [`practica9-12/consultas.md`](practica9-12/consultas.md) — Part 3 (Exercise 3.1): All 27 domain SQL queries, results, row counts, and correctness checks.
- [`practica9-12/cuestionario-21-40.sql`](practica9-12/cuestionario-21-40.sql) — Part 3 (Exercise 3.2): SQL file for questions 21–40 of `universidad_avanzada`.
- [`practica9-12/rendimiento.md`](practica9-12/rendimiento.md) — Part 3 (Exercise 3.3): Performance benchmark on 120,000 rows (`EXPLAIN ANALYZE` before/after `CREATE INDEX`, non-sargable query, index size, and bulk `INSERT` cost).
- [`practica9-12/almacen-analitico.md`](practica9-12/almacen-analitico.md) — Part 3 (Exercise 3.4): Three analytical window queries on the assigned `DWSismos` warehouse compared against the manuscript and PHP dashboard.
- [`practica9-12/disparadores.md`](practica9-12/disparadores.md) — Part 4 (Exercises 4.1 & 4.2): Three UIF business-rule triggers (`BEFORE`, `AFTER` audit, derived column maintenance) and cascade-delete analysis.
- [`practica9-12/procedimientos.md`](practica9-12/procedimientos.md) — Part 4 (Exercises 4.3 & 4.4): Two `PL/pgSQL` `SECURITY DEFINER` stored procedures, `rol_app` privilege encapsulation, and updated permission matrix.
- [`practica9-12/integrantes/`](practica9-12/integrantes/) — Signed individual deliverables (3 original queries + trigger explanation per team member).
- [`.github/workflows/practica9-12.yml`](.github/workflows/practica9-12.yml) — GitHub Actions CI pipeline triggered on Pull Requests against `main`.

## Team Members (ESCOM IPN — Group 3BV1)

- **Martínez Ruíz César Javier** (`2024630871`)
- **Funes Santamaría José Roberto** (`2024630325`)

## Declaration of Generative AI Usage

Generative AI tools (Gemini / Antigravity) were used during Practices 9–12 as a study, drafting, and verification assistant to structure numbered SQL migrations, format Markdown documentation, review relational calculus equivalences, and automate Docker Compose and GitHub Actions test harnesses. All queries, execution plans, triggers, and stored procedures were executed and verified directly against live PostgreSQL 17 and SQLite 3.45.1 instances.
