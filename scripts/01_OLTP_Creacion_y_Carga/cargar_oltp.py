"""Importa los tres archivos de entrega del OLTP en SQL Server."""

import argparse
from collections import Counter
from contextlib import ExitStack
from datetime import datetime, timezone
from getpass import getpass
import os
from pathlib import Path
import re
import shutil
import subprocess
from tempfile import TemporaryDirectory


DATABASE = "BD_Musicoterapia_Alzheimer"
LOCAL = r"lpc:localhost\SQLEXPRESS"
INSERT = re.compile(
    r"(INSERT (?:INTO )?\[dbo\]\.\[(\w+)\]\s*\([^)]*\)\s*VALUES\s*)"
    r"(\(.*\));?",
    re.IGNORECASE,
)
IDENTITY = re.compile(r"SET IDENTITY_INSERT \[dbo\]\.\[\w+\] (?:ON|OFF);?", re.I)
UPDATE_PASSWORD = re.compile(r"UPDATE dbo\.usuario_sistema\s+SET\s+.+\s+WHERE username\s*=\s*.+", re.I)
PASSWORD_PREVIEW = re.compile(
    r"SELECT username, LEFT\(password_hash,\s*10\) AS inicio_hash FROM dbo\.usuario_sistema ORDER BY id_usuario_sistema;?",
    re.I,
)
LITERAL = r"(?:N?'(?:[^']|'')*'|NULL|[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:E[+-]?\d+)?)"
FIELD = re.compile(
    rf"\s*(?:CAST\(({LITERAL})\s+AS\s+(?:DATETIME2|DATE|TIME|DECIMAL|NUMERIC|FLOAT)"
    rf"(?:\(\s*\d+\s*(?:,\s*\d+\s*)?\))?\)|({LITERAL}))(?:\s*,|\s*$)",
    re.I,
)
FIELD_SEPARATOR = "\x1f"
RECORD_SEPARATOR = "\x1e"


def prepare_population(source, output):
    """Combina los INSERT de una fila del volcado SSMS en bloques de hasta 500."""
    counts = Counter()
    prefix = None
    rows = []
    with source.open(encoding="utf-16") as incoming, output.open("w", encoding="utf-16") as outgoing:
        def flush():
            if rows:
                outgoing.write(prefix + ",\n".join(rows) + ";\nGO\n")
                rows.clear()

        if incoming.readline().strip().rstrip(";").casefold() != f"use [{DATABASE}]".casefold():
            raise ValueError("El archivo de población no comienza con la base OLTP esperada.")
        outgoing.write("SET NOCOUNT ON;\nSET XACT_ABORT ON;\nGO\n")
        for line_number, line in enumerate(incoming, start=2):
            statement = line.strip()
            if not statement or statement.upper() == "GO":
                continue
            match = INSERT.fullmatch(statement)
            if match:
                new_prefix, table, values = match.groups()
                if new_prefix != prefix or len(rows) == 500:
                    flush()
                    prefix = new_prefix
                if not counts[table]:
                    outgoing.write(f"PRINT N'Cargando {table}';\nGO\n")
                counts[table] += 1
                rows.append(values)
            elif IDENTITY.fullmatch(statement):
                flush()
                outgoing.write(statement.rstrip(";") + ";\nGO\n")
            else:
                raise ValueError(f"Instrucción inesperada en población, línea {line_number}.")
        flush()
    if not counts:
        raise ValueError("El archivo de población no trae filas.")
    return counts


def decode_row(values):
    fields = []
    index = 1
    while index < len(values) - 1:
        match = FIELD.match(values, index, len(values) - 1)
        if not match:
            raise ValueError("Literal no reconocido en el volcado SSMS.")
        literal = match.group(1) or match.group(2)
        if literal.upper() == "NULL":
            fields.append("N")
        else:
            if literal.startswith(("'", "N'", "n'")):
                literal = literal[literal.index("'") + 1:-1].replace("''", "'")
            if any(separator in literal for separator in (FIELD_SEPARATOR, RECORD_SEPARATOR, "\0")):
                raise ValueError("Hay datos que coinciden con un separador de la carga masiva.")
            fields.append("V" + literal)
        index = match.end()
    return fields


def prepare_bulk(source, folder):
    layouts = {}
    counts = Counter()
    streams = {}
    last_prefix = None
    with source.open(encoding="utf-16") as incoming, ExitStack() as stack:
        if incoming.readline().strip().rstrip(";").casefold() != f"use [{DATABASE}]".casefold():
            raise ValueError("El archivo de población no comienza con la base OLTP esperada.")
        for line_number, line in enumerate(incoming, start=2):
            statement = line.strip()
            if not statement or statement.upper() == "GO" or IDENTITY.fullmatch(statement):
                continue
            match = INSERT.fullmatch(statement)
            if not match:
                raise ValueError(f"Instrucción inesperada en población, línea {line_number}.")
            prefix, table, values = match.groups()
            if prefix != last_prefix:
                columns = re.findall(r"\[(\w+)\]", prefix)[2:]
                if table in layouts and layouts[table] != columns:
                    raise ValueError(f"Cambiaron las columnas de {table}, línea {line_number}.")
                if table not in layouts:
                    layouts[table] = columns
                    streams[table] = stack.enter_context((folder / (table + ".bcp")).open("w", encoding="utf-8", newline=""))
                last_prefix = prefix
            try:
                fields = decode_row(values)
            except ValueError as error:
                raise ValueError(f"{table}, línea {line_number}: {error}") from error
            if len(fields) != len(layouts[table]):
                raise ValueError(f"{table}, línea {line_number}: número de columnas distinto del esperado.")
            streams[table].write(FIELD_SEPARATOR.join(fields) + RECORD_SEPARATOR)
            counts[table] += 1
    if not counts:
        raise ValueError("El archivo de población no trae filas.")
    return layouts, counts


def prepare_definition(source, output, local_database):
    definition = source.read_text(encoding="utf-8-sig")
    if re.search(r"(?m)^\s*(?::|!!)", definition):
        raise ValueError("El archivo de definición contiene órdenes externas a T-SQL.")
    if local_database:
        definition = definition.replace(DATABASE, local_database)
    else:
        marker = "/* =============================== TABLAS"
        if marker not in definition:
            raise ValueError("No se encontró la sección de tablas en el archivo de definición.")
        definition = definition[definition.index(marker):]
        definition = re.sub(r"\s+(?:TEXTIMAGE_ON|ON)\s+\[PRIMARY\]", "", definition, flags=re.I)
    output.write_text(definition, encoding="utf-16")


def prepare_passwords(source, output, target):
    statements = []
    for line_number, line in enumerate(source.read_text(encoding="utf-8-sig").splitlines(), start=1):
        statement = line.strip()
        if (
            not statement
            or statement.startswith("--")
            or re.fullmatch(r"(?:GO|USE\s+\[?\w+\]?)\s*;?", statement, re.I)
            or PASSWORD_PREVIEW.fullmatch(statement)
        ):
            continue
        if not UPDATE_PASSWORD.fullmatch(statement):
            raise ValueError(f"Instrucción inesperada en el archivo de claves, línea {line_number}.")
        statements.append(statement.rstrip(";"))
    if not statements:
        raise ValueError("El archivo de claves no trae cuentas.")
    sql = [
        "SET NOCOUNT ON; SET XACT_ABORT ON;",
        f"IF DB_NAME() <> N'{target}' THROW 50000, N'Base incorrecta.', 1;",
        "BEGIN TRANSACTION;",
    ]
    for number, statement in enumerate(statements, start=1):
        sql.append(statement + ";")
        sql.append(f"IF @@ROWCOUNT <> 1 THROW 50001, N'Cuenta {number}: se esperaba una fila.', 1;")
    sql.extend(["COMMIT;", f"PRINT N'Cuentas actualizadas: {len(statements)}';"])
    output.write_text("\n".join(sql), encoding="utf-16")


class SqlCmd:
    def __init__(self, server, user):
        self.command = ["sqlcmd", "-S", server, "-b", "-x", "-l", "15", "-t", "0"]
        self.environment = os.environ.copy()
        self.environment.pop("SQLCMDINI", None)
        if user:
            self.command += ["-N", "-U", user]
            self.environment["SQLCMDPASSWORD"] = getpass("Contraseña SQL de Azure: ")
        else:
            self.command += ["-X1", "-E", "-C"]

    def run(self, database, *, sql=None, path=None, capture=False):
        command = self.command + ["-d", database]
        if path is not None:
            command += ["-i", str(path)]
        else:
            command += ["-Q", sql]
        if capture:
            command += ["-h", "-1", "-W"]
        result = subprocess.run(
            command, env=self.environment, check=True, capture_output=capture, text=True, errors="replace"
        )
        return result.stdout.strip() if capture else None

    def scalar(self, database, expression):
        return int(self.run(database, sql=f"SET NOCOUNT ON; SELECT {expression};", capture=True))


def verify_inventory(client, database, counts):
    created = client.run(
        database, sql="SET NOCOUNT ON; SELECT name FROM sys.tables WHERE schema_id=SCHEMA_ID(N'dbo');", capture=True
    ).splitlines()
    if set(created) != counts.keys():
        missing = sorted(set(created) ^ counts.keys())
        raise ValueError(f"Esquema y archivo de población difieren en estas tablas: {', '.join(missing)}.")
    existing = [
        f"SELECT {index} AS indice, COUNT_BIG(*) AS filas FROM dbo.[{table}]"
        for index, table in enumerate(counts)
    ]
    union = " UNION ALL ".join(existing)
    raw = client.run(
        database, sql="SET NOCOUNT ON; SELECT filas FROM (" + union + ") r ORDER BY indice;", capture=True
    )
    actual = list(map(int, raw.splitlines()))
    if actual != list(counts.values()):
        differences = [
            f"{table}: SQL Server {loaded}, archivo {expected}"
            for (table, expected), loaded in zip(counts.items(), actual)
            if loaded != expected
        ]
        raise ValueError("Conteos distintos: " + "; ".join(differences))
    untrusted = client.scalar(
        database,
        "(SELECT COUNT(*) FROM sys.foreign_keys WHERE is_disabled=1 OR is_not_trusted=1)"
        " + (SELECT COUNT(*) FROM sys.check_constraints WHERE is_disabled=1 OR is_not_trusted=1)",
    )
    if untrusted:
        raise ValueError(f"Hay {untrusted} restricciones desactivadas o sin validar.")
    print(f"Verificado: {len(counts)} tablas y {sum(counts.values()):,} filas.", flush=True)


def load_local_data(client, database, folder, layouts, counts):
    for table, names in layouts.items():
        temp = "dbo.oltp_importacion_temporal"
        numbered = [f"v{i}" for i in range(len(names))]
        columns = ", ".join(f"{name} nvarchar(max) NOT NULL" for name in numbered)
        client.run(database, sql=f"CREATE TABLE {temp} ({columns});")
        subprocess.run(
            ["bcp", temp, "in", str(folder / (table + ".bcp")), "-S", LOCAL, "-d", database,
             "-T", "-c", "-C", "65001", "-t", "0x1f", "-r", "0x1e", "-a", "32767",
             "-h", "TABLOCK", "-b", "50000", "-m", "1"],
            check=True, stdout=subprocess.DEVNULL,
        )
        ident = client.scalar(
            database, f"(SELECT COUNT(*) FROM sys.identity_columns WHERE object_id=OBJECT_ID(N'dbo.{table}'))"
        )
        fields = ", ".join(f"[{name}]" for name in names)
        expressions = ", ".join(f"CASE WHEN {name}=N'N' THEN NULL ELSE SUBSTRING({name},2,2147483647) END" for name in numbered)
        client.run(database, sql=f"""
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRANSACTION;
IF (SELECT COUNT_BIG(*) FROM {temp}) <> {counts[table]}
    THROW 50008, N'La carga masiva de {table} tiene un conteo incorrecto.', 1;
{"SET IDENTITY_INSERT dbo.[" + table + "] ON;" if ident else ""}
INSERT dbo.[{table}] ({fields})
SELECT {expressions} FROM {temp};
{"SET IDENTITY_INSERT dbo.[" + table + "] OFF;" if ident else ""}
DROP TABLE {temp};
COMMIT;
""")
        print(f"Cargada {table}: {counts[table]:,} filas.", flush=True)


def load_azure(client, database, folder, files, counts):
    """Deja la base vacía si falla cualquier parte de la carga inicial."""
    driver = folder / "cargar_azure.sql"
    commands = [
        ":ON ERROR EXIT",
        "SET NOCOUNT ON; SET XACT_ABORT ON;",
        f"IF DB_NAME() <> N'{database}' THROW 50000, N'Base incorrecta.', 1;",
        "IF EXISTS (SELECT 1 FROM sys.tables WHERE schema_id=SCHEMA_ID(N'dbo'))",
        "    THROW 50004, N'El destino Azure no está vacío.', 1;",
        "BEGIN TRANSACTION;",
        "GO",
    ]
    for path in files:
        commands.extend([f':r "{path}"', "GO"])
    commands.extend([
        f"IF (SELECT COUNT(*) FROM sys.tables WHERE schema_id=SCHEMA_ID(N'dbo')) <> {len(counts)}",
        "    THROW 50005, N'Número inesperado de tablas.', 1;",
        "IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE is_disabled=1 OR is_not_trusted=1)",
        "OR EXISTS (SELECT 1 FROM sys.check_constraints WHERE is_disabled=1 OR is_not_trusted=1)",
        "    THROW 50006, N'Hay restricciones sin validar.', 1;",
    ])
    for table, expected in counts.items():
        commands.extend([
            f"IF (SELECT COUNT_BIG(*) FROM dbo.[{table}]) <> {expected}",
            f"    THROW 50007, N'Conteo distinto en {table}.', 1;",
        ])
    commands.extend(["COMMIT TRANSACTION;", "GO"])
    driver.write_text("\n".join(commands) + "\n", encoding="utf-16")
    client.run(database, path=driver)
    verify_inventory(client, database, counts)


def publish_local(client, staging, backup):
    """Conserva la base anterior con otro nombre y revierte el intercambio si falla."""
    sql = f"""
SET NOCOUNT ON;
IF DB_ID(N'{staging}') IS NULL OR DB_ID(N'{backup}') IS NOT NULL
    THROW 50002, N'No se pudo comprobar el intercambio local.', 1;
IF DB_ID(N'{DATABASE}') IS NOT NULL
    ALTER DATABASE [{DATABASE}] MODIFY NAME = [{backup}];
BEGIN TRY
    ALTER DATABASE [{staging}] MODIFY NAME = [{DATABASE}];
END TRY
BEGIN CATCH
    IF DB_ID(N'{DATABASE}') IS NULL AND DB_ID(N'{backup}') IS NOT NULL
        ALTER DATABASE [{backup}] MODIFY NAME = [{DATABASE}];
    THROW;
END CATCH;
"""
    client.run("master", sql=sql)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=("local", "azure"))
    parser.add_argument("--carpeta", type=Path, default=Path(__file__).resolve().parent)
    parser.add_argument("--servidor", help="En Azure, el servidor .database.windows.net.")
    parser.add_argument("--usuario", help="Usuario SQL de Azure.")
    parser.add_argument("--claves", help="Nombre del archivo de claves.")
    args = parser.parse_args()
    if args.mode == "local" and (args.servidor or args.usuario):
        parser.error("El modo local usa la instancia local SQLEXPRESS.")
    if args.mode == "azure" and (
        not args.usuario or not re.fullmatch(r"[a-zA-Z0-9-]+\.database\.windows\.net", args.servidor or "")
    ):
        parser.error("Indica un servidor Azure SQL y un usuario.")

    definition = args.carpeta / "OLTP_01_Definicion.sql"
    population = args.carpeta / "OLTP_02_Poblacion.sql"
    passwords = args.carpeta / (args.claves or "restablecer_claves_locales.sql")
    if args.claves is None and not passwords.is_file():
        passwords = args.carpeta / "restablecer_claves_locales (1).sql"
    for source in (definition, population, passwords):
        if not source.is_file():
            parser.error(f"Falta el archivo {source}")

    local = args.mode == "local"
    client = SqlCmd(LOCAL if local else args.servidor, args.usuario)
    suffix = datetime.now(timezone.utc).strftime("%Y%m%d_%H%M%S")
    target = f"{DATABASE}_carga_{suffix}" if local else DATABASE
    backup = f"{DATABASE}_respaldo_{suffix}"
    if not local and client.scalar(target, "(SELECT COUNT(*) FROM sys.tables WHERE schema_id=SCHEMA_ID(N'dbo'))"):
        raise ValueError("Azure: el destino ya tiene tablas dbo. La carga inicial requiere una base vacía.")

    with TemporaryDirectory(prefix="musicoterapia-oltp-") as tmp:
        folder = Path(tmp)
        schema_file = folder / "definicion.sql"
        load_file = folder / "poblacion.sql"
        reset_file = folder / "claves.sql"
        prepare_definition(definition, schema_file, target if local else None)
        prepare_passwords(passwords, reset_file, target)
        print("Revisando y agrupando las filas del archivo de población.", flush=True)
        bulk = local and shutil.which("bcp")
        if bulk:
            layouts, counts = prepare_bulk(population, folder)
        else:
            counts = prepare_population(population, load_file)
        print(f"Archivo validado: {len(counts)} tablas; {sum(counts.values()):,} filas.", flush=True)
        print(f"Destino de la carga: {target}", flush=True)
        if local:
            client.run("master", path=schema_file)
            if bulk:
                load_local_data(client, target, folder, layouts, counts)
            else:
                client.run(target, path=load_file)
            verify_inventory(client, target, counts)
            client.run(target, path=reset_file)
            publish_local(client, target, backup)
            verify_inventory(client, DATABASE, counts)
            if client.scalar("master", f"CASE WHEN DB_ID(N'{backup}') IS NULL THEN 0 ELSE 1 END"):
                print(f"Base anterior conservada: {backup}", flush=True)
        else:
            load_azure(client, target, folder, (schema_file, load_file, reset_file), counts)
        print(f"OLTP listo: {DATABASE}", flush=True)


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, subprocess.CalledProcessError) as error:
        raise SystemExit(str(error)) from None
