"""Directorio de pacientes de solo lectura con una copia temporal en memoria."""

import logging
from collections import defaultdict
from dataclasses import dataclass
from datetime import datetime, timezone
from threading import Lock
from time import monotonic

from .db import DB_ERRORS, connection, fetch_all, sqlstate
from .indicadores import cdr_code, cdr_label


PATIENT_FIELDS = "id_paciente, codigo_paciente, escenario, sexo, fecha_ingreso_programa, fecha_salida_programa"
ENRICHED_DIRECTORY_SQL = """
WITH cdr_evals AS (
    SELECT ep.id_paciente, re.puntuacion_obtenida AS cdr,
           ROW_NUMBER() OVER (PARTITION BY ep.id_paciente ORDER BY ep.fecha_hora_evaluacion ASC, ep.id_evaluacion_paciente ASC) rn_first,
           ROW_NUMBER() OVER (PARTITION BY ep.id_paciente ORDER BY ep.fecha_hora_evaluacion DESC, ep.id_evaluacion_paciente DESC) rn_last
    FROM dbo.evaluacion_paciente ep
    JOIN dbo.resultado_evaluacion re ON re.id_evaluacion_paciente = ep.id_evaluacion_paciente
    JOIN dbo.instrumento_evaluacion ie ON ie.id_instrumento_evaluacion = re.id_instrumento_evaluacion
    WHERE ie.codigo_instrumento = N'CDR' AND re.estado_puntaje = N'VALIDO'
), cdr_summary AS (
    SELECT id_paciente,
           MAX(CASE WHEN rn_first = 1 THEN cdr END) AS cdr_inicial,
           MAX(CASE WHEN rn_last = 1 THEN cdr END) AS cdr_ultimo
    FROM cdr_evals WHERE rn_first = 1 OR rn_last = 1
    GROUP BY id_paciente
), last_diag AS (
    SELECT id_paciente, estado_cognitivo, tiene_diagnostico_alzheimer,
           ROW_NUMBER() OVER (PARTITION BY id_paciente ORDER BY fecha_diagnostico DESC, id_diagnostico_paciente DESC) rn
    FROM dbo.diagnostico_paciente
)
SELECT p.id_paciente, p.codigo_paciente, p.escenario, p.sexo,
       p.fecha_ingreso_programa, p.fecha_salida_programa,
       c.cdr_inicial, c.cdr_ultimo, d.estado_cognitivo, d.tiene_diagnostico_alzheimer
FROM dbo.paciente p
LEFT JOIN cdr_summary c ON c.id_paciente = p.id_paciente
LEFT JOIN last_diag d ON d.id_paciente = p.id_paciente AND d.rn = 1
"""
REFRESH_SECONDS = 300
RETRY_SECONDS = 30
logger = logging.getLogger(__name__)


def _normalize_row(row: dict) -> dict:
    item = dict(row)
    raw_init = item.get("cdr_inicial")
    raw_last = item.get("cdr_ultimo")
    init_code = cdr_code(raw_init) if raw_init is not None else None
    last_code = cdr_code(raw_last) if raw_last is not None else None
    stage_code = init_code or last_code or "SIN_CDR"
    item["cdr_inicial"] = init_code
    item["cdr_ultimo"] = last_code
    item["nivel_alzheimer_codigo"] = stage_code
    item["nivel_alzheimer_etiqueta"] = cdr_label(stage_code)
    return item


@dataclass(frozen=True)
class DirectorySnapshot:
    patients: dict[str, tuple[dict, ...]]
    loaded_at: datetime
    refresh_at: float

    def matching(self, scenario, prefix, nivel: str = "TODOS"):
        rows = self.patients.get(scenario, ())
        if nivel and nivel != "TODOS":
            rows = [row for row in rows if row.get("nivel_alzheimer_codigo") == nivel]
        if not prefix:
            return rows
        prefix = prefix.casefold()
        return [row for row in rows if row["codigo_paciente"].casefold().startswith(prefix)]


class PatientDirectory:
    def __init__(self):
        self.snapshot: DirectorySnapshot | None = None
        self.retry_at = 0.0
        self._refresh_lock = Lock()

    def get(self) -> DirectorySnapshot | None:
        if self.snapshot is None:
            with self._refresh_lock:
                if self.snapshot is None and monotonic() >= self.retry_at:
                    self._reload()
        return self.snapshot

    def needs_refresh(self) -> bool:
        snapshot = self.snapshot
        return bool(snapshot and monotonic() >= max(snapshot.refresh_at, self.retry_at) and not self._refresh_lock.locked())

    def refresh(self):
        if not self._refresh_lock.acquire(blocking=False):
            return
        try:
            snapshot = self.snapshot
            if snapshot and monotonic() >= max(snapshot.refresh_at, self.retry_at):
                self._reload()
        finally:
            self._refresh_lock.release()

    def _reload(self):
        try:
            with connection(query_timeout=20) as conn:
                rows = fetch_all(conn, ENRICHED_DIRECTORY_SQL)
        except DB_ERRORS as exc:
            self.retry_at = monotonic() + RETRY_SECONDS
            logger.warning("No se pudo actualizar el directorio de pacientes (SQLSTATE %s)", sqlstate(exc))
            return

        grouped = defaultdict(list)
        for row in rows:
            grouped[row["escenario"]].append(_normalize_row(row))

        self.snapshot = DirectorySnapshot(
            patients={scenario: tuple(sorted(items, key=lambda row: (row["codigo_paciente"].casefold(), row["id_paciente"])))
                      for scenario, items in grouped.items()},
            loaded_at=datetime.now(timezone.utc),
            refresh_at=monotonic() + REFRESH_SECONDS,
        )
        self.retry_at = 0.0


patient_directory = PatientDirectory()
