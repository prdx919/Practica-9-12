#!/usr/bin/env python3
"""
Ejercicio 2.3: Portabilidad del esquema UIF a un segundo gestor (SQLite 3.x).
Carga los datos reales desde 01_uif_base.sql en una base SQLite en memoria/archivo,
aplica las adaptaciones de DDL necesarias y ejecuta 5 consultas comparativas.
"""
import re
import sqlite3
from pathlib import Path

BASE_SQL = Path(__file__).resolve().parent.parent / "init" / "01_uif_base.sql"
OUT_DB = Path(__file__).resolve().parent.parent / "output" / "uif_sqlite.db"

SQLITE_DDL = """
PRAGMA foreign_keys = ON;

CREATE TABLE contribuyente (
    calle TEXT NOT NULL,
    actividad_economica TEXT NOT NULL,
    e_firma TEXT NOT NULL,
    rfc TEXT PRIMARY KEY CHECK (length(rfc) BETWEEN 12 AND 13),
    codigo_postal TEXT CHECK (codigo_postal IS NULL OR (length(codigo_postal) = 5 AND codigo_postal GLOB '[0-9][0-9][0-9][0-9][0-9]'))
);

CREATE TABLE persona_fisica (
    rfc TEXT PRIMARY KEY CHECK (length(rfc) BETWEEN 12 AND 13),
    curp TEXT NOT NULL UNIQUE CHECK (length(curp) = 18),
    nombre TEXT NOT NULL,
    ingresos REAL NOT NULL CHECK (ingresos >= 0.0)
);

CREATE TABLE persona_moral (
    rfc TEXT PRIMARY KEY CHECK (length(rfc) BETWEEN 12 AND 13),
    representante_legal TEXT NOT NULL,
    razon_social TEXT NOT NULL,
    fecha_constitucion TEXT NOT NULL
);

CREATE TABLE telefono (
    rfc TEXT NOT NULL,
    numero TEXT NOT NULL CHECK (length(numero) = 10 AND numero GLOB '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'),
    PRIMARY KEY (rfc, numero)
);

CREATE TABLE lista_bloqueados (
    id_bloqueo INTEGER PRIMARY KEY CHECK (id_bloqueo > 0),
    rfc TEXT NOT NULL,
    fecha_bloqueo TEXT NOT NULL,
    motivo TEXT NOT NULL
);

CREATE TABLE cuenta_bancaria (
    numero_cuenta TEXT PRIMARY KEY CHECK (length(numero_cuenta) = 16),
    rfc TEXT NOT NULL,
    fecha_apertura TEXT NOT NULL,
    saldo REAL NOT NULL
);

CREATE TABLE bien (
    id_bien INTEGER PRIMARY KEY,
    tipo_bien TEXT NOT NULL CHECK (tipo_bien IN ('Inmueble','Vehículo','Aeronave','Embarcación','Joya o metal precioso','Obra de arte','Blindaje','Activo virtual')),
    valor_comercial REAL NOT NULL CHECK (valor_comercial >= 0.0)
);

CREATE TABLE entidad_reportante (
    id_notario INTEGER PRIMARY KEY,
    nombre_institucion TEXT NOT NULL,
    sector_economico TEXT NOT NULL CHECK (sector_economico IN (
        'Bancario y Financiero','Notarial y Fe Pública','Inmobiliario y Construcción',
        'Metales Preciosos y Joyería','Juegos con Apuesta y Sorteos',
        'Vehículos y Blindaje','Activos Virtuales y Fintech'
    ))
);

CREATE TABLE operacion_vulnerable (
    id_operacion INTEGER PRIMARY KEY,
    rfc TEXT NOT NULL,
    id_bien INTEGER NOT NULL REFERENCES bien(id_bien) ON UPDATE CASCADE ON DELETE RESTRICT,
    id_notario INTEGER NOT NULL REFERENCES entidad_reportante(id_notario) ON UPDATE CASCADE ON DELETE RESTRICT,
    valor_pactado REAL NOT NULL CHECK (valor_pactado > 0.0),
    fecha_operacion TEXT NOT NULL
);

CREATE TABLE reporte_uif (
    id_notario INTEGER NOT NULL REFERENCES entidad_reportante(id_notario) ON UPDATE CASCADE ON DELETE RESTRICT,
    id_reporte INTEGER PRIMARY KEY,
    tipo_reporte TEXT NOT NULL CHECK (tipo_reporte IN (
        'Operación Relevante','Operación Inusual','Operación Preocupante','Aviso de Actividad Vulnerable'
    )),
    fecha_recepcion TEXT NOT NULL,
    monto_total REAL NOT NULL CHECK (monto_total > 0.0)
);

CREATE TABLE desglose (
    id_reporte INTEGER NOT NULL REFERENCES reporte_uif(id_reporte) ON UPDATE CASCADE ON DELETE CASCADE,
    numero_renglon INTEGER NOT NULL,
    descripcion TEXT NOT NULL,
    monto REAL NOT NULL CHECK (monto > 0.0),
    divisa TEXT DEFAULT 'MXN' CHECK (divisa IN ('MXN','USD','EUR','CAD','GBP','CHF')),
    PRIMARY KEY (id_reporte, numero_renglon)
);

CREATE TABLE transaccion (
    id_transaccion INTEGER PRIMARY KEY,
    cuenta_origen TEXT NOT NULL REFERENCES cuenta_bancaria(numero_cuenta) ON UPDATE CASCADE ON DELETE RESTRICT,
    cuenta_destino TEXT NOT NULL REFERENCES cuenta_bancaria(numero_cuenta) ON UPDATE CASCADE ON DELETE RESTRICT,
    monto REAL NOT NULL CHECK (monto > 0.0),
    fecha_hora TEXT NOT NULL,
    CHECK (cuenta_origen <> cuenta_destino)
);

CREATE TABLE alerta (
    id_alerta INTEGER PRIMARY KEY,
    id_transaccion INTEGER NOT NULL REFERENCES transaccion(id_transaccion) ON UPDATE CASCADE ON DELETE CASCADE,
    fecha_alerta TEXT NOT NULL,
    nivel_riesgo TEXT NOT NULL CHECK (nivel_riesgo IN ('Bajo','Medio','Alto','Crítico'))
);

CREATE TABLE expediente (
    num_expediente INTEGER PRIMARY KEY,
    id_alerta INTEGER NOT NULL REFERENCES alerta(id_alerta) ON UPDATE CASCADE ON DELETE RESTRICT,
    fecha_apertura TEXT NOT NULL,
    fiscal_asignado TEXT NOT NULL CHECK (trim(fiscal_asignado) <> '')
);
"""

LOAD_ORDER = [
    "contribuyente", "persona_fisica", "persona_moral", "telefono",
    "lista_bloqueados", "cuenta_bancaria", "bien", "entidad_reportante",
    "operacion_vulnerable", "reporte_uif", "desglose", "transaccion",
    "alerta", "expediente"
]

def parse_copy_blocks(sql_text: str):
    pattern = re.compile(r"COPY public\.(\w+)\s*\(([^)]+)\)\s*FROM stdin;\n(.*?)\\\.", re.DOTALL)
    blocks = {}
    for match in pattern.finditer(sql_text):
        table = match.group(1)
        cols = [c.strip() for c in match.group(2).split(",")]
        rows = []
        for line in match.group(3).splitlines():
            if not line or line == r"\.":
                continue
            vals = [None if v == r"\N" else v for v in line.split("\t")]
            if len(vals) == len(cols):
                rows.append(vals)
        blocks[table] = (cols, rows)
    return blocks

def main():
    if OUT_DB.exists():
        OUT_DB.unlink()
    OUT_DB.parent.mkdir(parents=True, exist_ok=True)
    conn = sqlite3.connect(str(OUT_DB))
    conn.executescript(SQLITE_DDL)

    blocks = parse_copy_blocks(BASE_SQL.read_text(encoding="utf-8"))
    for table in LOAD_ORDER:
        cols, rows = blocks[table]
        placeholders = ",".join(["?"] * len(cols))
        col_list = ",".join(cols)
        conn.executemany(f"INSERT INTO {table} ({col_list}) VALUES ({placeholders})", rows)
    conn.commit()

    print(f"SQLite version: {sqlite3.sqlite_version}")
    for table in LOAD_ORDER:
        cnt = conn.execute(f"SELECT COUNT(*) FROM {table}").fetchone()[0]
        print(f"  {table}: {cnt} rows")

    queries = [
        ("Q1: Top 5 sectores con mayor monto reportado a UIF (JOIN + GROUP BY)",
         """
         SELECT er.sector_economico,
                COUNT(r.id_reporte) AS num_reportes,
                ROUND(SUM(r.monto_total), 2) AS monto_acumulado
         FROM entidad_reportante er
         JOIN reporte_uif r ON er.id_notario = r.id_notario
         GROUP BY er.sector_economico
         ORDER BY monto_acumulado DESC
         LIMIT 5;
         """),
        ("Q2: Concatenacion y extraccion de anio con strftime vs EXTRACT (Alertas Criticas)",
         """
         SELECT a.id_alerta,
                cb.rfc || ' [' || a.nivel_riesgo || ']' AS etiqueta_riesgo,
                strftime('%Y', a.fecha_alerta) AS anio_alerta,
                ROUND(t.monto, 2) AS monto
         FROM alerta a
         JOIN transaccion t ON a.id_transaccion = t.id_transaccion
         JOIN cuenta_bancaria cb ON t.cuenta_origen = cb.numero_cuenta
         WHERE a.nivel_riesgo = 'Crítico'
         ORDER BY t.monto DESC, a.id_alerta ASC
         LIMIT 5;
         """),
        ("Q3: Subconsulta EXISTS - Cuentas con titular en lista_bloqueados y transferencias > 500,000",
         """
         SELECT cb.numero_cuenta, cb.rfc, ROUND(cb.saldo, 2) AS saldo
         FROM cuenta_bancaria cb
         WHERE EXISTS (
             SELECT 1 FROM lista_bloqueados lb WHERE lb.rfc = cb.rfc
         )
         AND EXISTS (
             SELECT 1 FROM transaccion t
             WHERE t.cuenta_origen = cb.numero_cuenta AND t.monto > 500000.0
         )
         ORDER BY cb.saldo DESC;
         """),
        ("Q4: Operaciones vulnerables sobrevaloradas (valor_pactado > valor_comercial)",
         """
         SELECT ov.id_operacion, ov.rfc, b.tipo_bien,
                ROUND(b.valor_comercial, 2) AS valor_comercial,
                ROUND(ov.valor_pactado, 2) AS valor_pactado,
                ROUND(ov.valor_pactado - b.valor_comercial, 2) AS sobreprecio
         FROM operacion_vulnerable ov
         JOIN bien b ON ov.id_bien = b.id_bien
         WHERE ov.valor_pactado > b.valor_comercial
         ORDER BY sobreprecio DESC
         LIMIT 5;
         """),
        ("Q5: Funcion de ventana RANK() y acumulado por sector economico",
         """
         WITH resumen_notario AS (
             SELECT er.sector_economico,
                    er.id_notario,
                    er.nombre_institucion,
                    ROUND(SUM(r.monto_total), 2) AS total_notario
             FROM entidad_reportante er
             JOIN reporte_uif r ON er.id_notario = r.id_notario
             GROUP BY er.sector_economico, er.id_notario, er.nombre_institucion
         )
         SELECT sector_economico, id_notario, nombre_institucion, total_notario,
                RANK() OVER (PARTITION BY sector_economico ORDER BY total_notario DESC) AS rk_sector
         FROM resumen_notario
         WHERE total_notario > 25000000.0
         ORDER BY sector_economico, rk_sector
         LIMIT 8;
         """)
    ]

    for title, sql in queries:
        print("\n===", title, "===")
        cur = conn.execute(sql)
        cols = [d[0] for d in cur.description]
        print(" | ".join(cols))
        for r in cur.fetchall():
            print(" | ".join(str(x) for x in r))

if __name__ == "__main__":
    main()
