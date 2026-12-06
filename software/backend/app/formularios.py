"""Consulta de solo lectura de los formularios FR01 a FR08 desde el OLTP."""

from collections import defaultdict
from datetime import date, datetime, time, timedelta
from decimal import Decimal
import logging
from time import monotonic
from typing import Literal

from fastapi import APIRouter, BackgroundTasks, HTTPException, Query

from .auth import AuthenticatedUser
from .db import (
    DB_ERRORS, READ_ONLY, TRANSIENT_SQL_STATES, DatabaseConnectionError,
    connection, fetch_all, fetch_one, sqlstate,
)
from .indicadores import AlzheimerLevel, Scenario, cdr_code, cdr_label, monday
from .pacientes import PATIENT_PAGE_SIZE, code_prefix_pattern, page_result, read_preferences
from .patient_directory import PATIENT_FIELDS, patient_directory


router = APIRouter(prefix="/api/formularios", tags=["Formularios de Pacientes · OLTP"])
logger = logging.getLogger(__name__)

FormCode = Literal["FR01", "FR02", "FR03", "FR04", "FR05", "FR06", "FR07", "FR08"]

FORM_CATALOG: dict[str, dict[str, str]] = {
    "FR01": {"codigo": "FR01", "nombre": "Perfil clínico y de visita", "origen": "OLTP"},
    "FR02": {"codigo": "FR02", "nombre": "Música utilizada en la sesión", "origen": "OLTP"},
    "FR03": {"codigo": "FR03", "nombre": "Diario de sesión", "origen": "OLTP"},
    "FR04": {"codigo": "FR04", "nombre": "Control semanal de adherencia", "origen": "OLTP (calculado desde FR03)"},
    "FR05": {"codigo": "FR05", "nombre": "Resultado de agitación CMAI", "origen": "OLTP"},
    "FR06": {"codigo": "FR06", "nombre": "Resultado de síntomas depresivos CSDD", "origen": "OLTP"},
    "FR07": {"codigo": "FR07", "nombre": "Resultado cognitivo MMSE", "origen": "OLTP"},
    "FR08": {"codigo": "FR08", "nombre": "Registro de episodios de agitación por turno", "origen": "OLTP"},
}

FORM_ORDER: tuple[FormCode, ...] = ("FR01", "FR02", "FR03", "FR04", "FR05", "FR06", "FR07", "FR08")
FR01_PREFERENCES = {**FORM_CATALOG["FR01"], "nombre": "Preferencias musicales", "solo_preferencias": True}


def _num(value):
    if isinstance(value, Decimal):
        return float(round(value, 4))
    return value


def _iso_time(value):
    if isinstance(value, time):
        return value.strftime("%H:%M")
    return str(value)[:5] if value is not None else None


def _iso_dt(value):
    if isinstance(value, datetime):
        return value.isoformat(timespec="seconds")
    if isinstance(value, date):
        return value.isoformat()
    return value


def _serialize_row(row: dict) -> dict:
    out = {}
    for key, value in row.items():
        if isinstance(value, Decimal):
            out[key] = float(round(value, 4))
        elif isinstance(value, time):
            out[key] = _iso_time(value)
        elif isinstance(value, datetime):
            out[key] = value.isoformat(timespec="seconds")
        elif isinstance(value, date):
            out[key] = value.isoformat()
        else:
            out[key] = value
    return out


def _paginate_meta(total: int, page: int, page_size: int) -> dict:
    total_pages = (total + page_size - 1) // page_size if total else 0
    return {
        "total": total,
        "pagina": page,
        "tamano_pagina": page_size,
        "total_paginas": total_pages,
        "hay_mas": page * page_size < total,
    }


def _check_patient_access(conn, patient_id: int, user: AuthenticatedUser) -> dict:
    patient = fetch_one(
        conn,
        f"""SELECT {PATIENT_FIELDS}, estado_seguimiento, id_usuario_registro
            FROM dbo.paciente WHERE id_paciente = ?""",
        (patient_id,),
    )
    if patient is None:
        raise HTTPException(status_code=404, detail="Paciente no encontrado")
    if user.alcance_datos != "GLOBAL":
        has_access = fetch_one(
            conn,
            """SELECT TOP (1) 1 AS ok
               WHERE EXISTS (
                   SELECT 1 FROM dbo.participacion_sesion ps
                   JOIN dbo.sesion_musical s ON s.id_sesion_musical = ps.id_sesion_musical
                   WHERE ps.id_paciente = ? AND s.id_responsable = ?
               ) OR EXISTS (
                   SELECT 1 FROM dbo.agitacion_turno a
                   WHERE a.id_paciente = ? AND a.id_responsable = ?
               )""",
            (patient_id, user.id_usuario_sistema, patient_id, user.id_usuario_sistema),
        )
        if has_access is None:
            raise HTTPException(status_code=403, detail="Tu rol solo puede consultar pacientes a tu cargo")
    return _serialize_row(patient)


def _in_placeholders(values: list[int]) -> str:
    return ", ".join("?" for _ in values)


def _mmse_category(score: float | None) -> str | None:
    if score is None:
        return None
    if score >= 24:
        return "Normal / deterioro mínimo (≥ 24)"
    if score >= 18:
        return "Deterioro leve a moderado (18–23)"
    return "Deterioro moderado a grave (< 18)"


def read_alzheimer_profile(conn, patient_id: int) -> dict:
    cdr_rows = fetch_all(
        conn,
        """SELECT ep.fecha_hora_evaluacion, re.puntuacion_obtenida
           FROM dbo.evaluacion_paciente ep
           JOIN dbo.resultado_evaluacion re ON re.id_evaluacion_paciente = ep.id_evaluacion_paciente
           JOIN dbo.instrumento_evaluacion ie ON ie.id_instrumento_evaluacion = re.id_instrumento_evaluacion
           WHERE ep.id_paciente = ? AND ie.codigo_instrumento = N'CDR' AND re.estado_puntaje = N'VALIDO'
           ORDER BY ep.fecha_hora_evaluacion ASC, ep.id_evaluacion_paciente ASC""",
        (patient_id,),
    )
    mmse_row = fetch_one(
        conn,
        """SELECT TOP (1) ep.fecha_hora_evaluacion, re.puntuacion_obtenida
           FROM dbo.evaluacion_paciente ep
           JOIN dbo.resultado_evaluacion re ON re.id_evaluacion_paciente = ep.id_evaluacion_paciente
           JOIN dbo.instrumento_evaluacion ie ON ie.id_instrumento_evaluacion = re.id_instrumento_evaluacion
           WHERE ep.id_paciente = ? AND ie.codigo_instrumento = N'MMSE' AND re.estado_puntaje = N'VALIDO'
           ORDER BY ep.fecha_hora_evaluacion DESC, ep.id_evaluacion_paciente DESC""",
        (patient_id,),
    )
    diag_row = fetch_one(
        conn,
        """SELECT TOP (1) nombre_diagnostico, estado_cognitivo, tiene_diagnostico_alzheimer,
                          papel_alzheimer_en_diagnostico, fecha_diagnostico
           FROM dbo.diagnostico_paciente
           WHERE id_paciente = ?
           ORDER BY fecha_diagnostico DESC, id_diagnostico_paciente DESC""",
        (patient_id,),
    )

    first_cdr = cdr_rows[0] if cdr_rows else None
    last_cdr = cdr_rows[-1] if cdr_rows else None
    init_val = _num(first_cdr["puntuacion_obtenida"]) if first_cdr else None
    last_val = _num(last_cdr["puntuacion_obtenida"]) if last_cdr else None
    init_code = cdr_code(init_val) if init_val is not None else None
    last_code = cdr_code(last_val) if last_val is not None else None

    if len(cdr_rows) == 0:
        evolution = "SIN_DATOS"
    elif len(cdr_rows) == 1:
        evolution = "UNICA_MEDICION"
    elif last_val > init_val:
        evolution = "PROGRESION"
    elif last_val < init_val:
        evolution = "MEJORA"
    else:
        evolution = "ESTABLE"

    mmse_val = _num(mmse_row["puntuacion_obtenida"]) if mmse_row else None
    stage_code = init_code or last_code or "SIN_CDR"
    return {
        "nivel_codigo": stage_code,
        "nivel_etiqueta": cdr_label(stage_code),
        "cdr_inicial": init_code,
        "cdr_inicial_etiqueta": cdr_label(init_code) if init_code else "Sin CDR registrado",
        "cdr_inicial_fecha": _iso_dt(first_cdr["fecha_hora_evaluacion"]) if first_cdr else None,
        "cdr_ultimo": last_code,
        "cdr_ultimo_etiqueta": cdr_label(last_code) if last_code else "Sin CDR registrado",
        "cdr_ultimo_fecha": _iso_dt(last_cdr["fecha_hora_evaluacion"]) if last_cdr else None,
        "total_mediciones_cdr": len(cdr_rows),
        "evolucion_cdr": evolution,
        "criterio_inclusion_cdr": init_val is not None and 0.5 <= init_val <= 2.0,
        "estado_cognitivo": diag_row["estado_cognitivo"] if diag_row else None,
        "nombre_diagnostico": diag_row["nombre_diagnostico"] if diag_row else None,
        "tiene_diagnostico_alzheimer": diag_row["tiene_diagnostico_alzheimer"] if diag_row else None,
        "papel_alzheimer_en_diagnostico": diag_row["papel_alzheimer_en_diagnostico"] if diag_row else None,
        "mmse_ultimo": mmse_val,
        "mmse_ultimo_fecha": _iso_dt(mmse_row["fecha_hora_evaluacion"]) if mmse_row else None,
        "mmse_categoria": _mmse_category(mmse_val),
    }


@router.get("/pacientes")
def list_form_patients(
    user: AuthenticatedUser,
    background_tasks: BackgroundTasks,
    escenario: Scenario = "HIBRIDO",
    buscar: str = Query(default="", max_length=60),
    nivel: AlzheimerLevel = Query(default="TODOS"),
    pagina: int = Query(default=1, ge=1, le=10_000),
):
    prefix = buscar.strip()
    offset = (pagina - 1) * PATIENT_PAGE_SIZE
    if READ_ONLY and user.alcance_datos == "GLOBAL":
        snapshot = patient_directory.get()
        if snapshot is None:
            raise HTTPException(status_code=503, detail="El directorio aún no pudo cargar los pacientes desde SQL Server")
        if patient_directory.needs_refresh():
            background_tasks.add_task(patient_directory.refresh)
        matches = snapshot.matching(escenario, prefix, nivel)
        return page_result(
            matches[offset:offset + PATIENT_PAGE_SIZE], pagina, len(matches),
            snapshot.loaded_at, monotonic() >= snapshot.refresh_at,
        )

    filters = ["p.escenario = ?"]
    params: list = [escenario]
    if prefix:
        filters.append("p.codigo_paciente LIKE ? ESCAPE N'~'")
        params.append(code_prefix_pattern(prefix))
    if nivel != "TODOS":
        if nivel == "SIN_CDR":
            filters.append("""NOT EXISTS (
                SELECT 1 FROM dbo.evaluacion_paciente ep
                JOIN dbo.resultado_evaluacion re ON re.id_evaluacion_paciente = ep.id_evaluacion_paciente
                JOIN dbo.instrumento_evaluacion ie ON ie.id_instrumento_evaluacion = re.id_instrumento_evaluacion
                WHERE ep.id_paciente = p.id_paciente AND ie.codigo_instrumento = N'CDR' AND re.estado_puntaje = N'VALIDO'
            )""")
        else:
            filters.append("""(
                SELECT TOP (1) re.puntuacion_obtenida
                FROM dbo.evaluacion_paciente ep
                JOIN dbo.resultado_evaluacion re ON re.id_evaluacion_paciente = ep.id_evaluacion_paciente
                JOIN dbo.instrumento_evaluacion ie ON ie.id_instrumento_evaluacion = re.id_instrumento_evaluacion
                WHERE ep.id_paciente = p.id_paciente AND ie.codigo_instrumento = N'CDR' AND re.estado_puntaje = N'VALIDO'
                ORDER BY ep.fecha_hora_evaluacion ASC, ep.id_evaluacion_paciente ASC
            ) = ?""")
            params.append(Decimal(nivel))
    if user.alcance_datos != "GLOBAL":
        filters.append(
            """(EXISTS (
                    SELECT 1 FROM dbo.participacion_sesion ps
                    JOIN dbo.sesion_musical s ON s.id_sesion_musical = ps.id_sesion_musical
                    WHERE ps.id_paciente = p.id_paciente AND s.id_responsable = ?
                ) OR EXISTS (
                    SELECT 1 FROM dbo.agitacion_turno a
                    WHERE a.id_paciente = p.id_paciente AND a.id_responsable = ?
                ))"""
        )
        params.extend([user.id_usuario_sistema, user.id_usuario_sistema])
    where_sql = " AND ".join(filters)

    for attempt in range(2):
        try:
            with connection(query_timeout=10) as conn:
                total = fetch_one(conn, f"SELECT COUNT_BIG(*) AS total FROM dbo.paciente p WHERE {where_sql}", tuple(params))["total"]
                rows = []
                if offset < total:
                    rows = fetch_all(
                        conn,
                        f"""SELECT {PATIENT_FIELDS},
                                   (SELECT TOP (1) re.puntuacion_obtenida
                                    FROM dbo.evaluacion_paciente ep
                                    JOIN dbo.resultado_evaluacion re ON re.id_evaluacion_paciente = ep.id_evaluacion_paciente
                                    JOIN dbo.instrumento_evaluacion ie ON ie.id_instrumento_evaluacion = re.id_instrumento_evaluacion
                                    WHERE ep.id_paciente = p.id_paciente AND ie.codigo_instrumento = N'CDR' AND re.estado_puntaje = N'VALIDO'
                                    ORDER BY ep.fecha_hora_evaluacion ASC, ep.id_evaluacion_paciente ASC) AS cdr_inicial
                            FROM dbo.paciente p WHERE {where_sql}
                            ORDER BY p.codigo_paciente OFFSET ? ROWS FETCH NEXT ? ROWS ONLY""",
                        (*params, offset, PATIENT_PAGE_SIZE),
                    )
                    for row in rows:
                        code = cdr_code(row.get("cdr_inicial")) if row.get("cdr_inicial") is not None else "SIN_CDR"
                        row["cdr_inicial"] = None if code == "SIN_CDR" else code
                        row["nivel_alzheimer_codigo"] = code
                        row["nivel_alzheimer_etiqueta"] = cdr_label(code)
            break
        except DatabaseConnectionError as exc:
            raise HTTPException(status_code=503, detail="La base de datos no está disponible. Inténtalo de nuevo.") from exc
        except DB_ERRORS as exc:
            state = sqlstate(exc)
            if attempt == 0 and state in TRANSIENT_SQL_STATES:
                continue
            logger.warning("No se pudo consultar pacientes para formularios (SQLSTATE %s)", state)
            raise HTTPException(status_code=503, detail="No se pudo consultar pacientes desde el OLTP") from exc
    return page_result(rows, pagina, total)


@router.get("/pacientes/{patient_id}/resumen")
def patient_forms_summary(patient_id: int, user: AuthenticatedUser):
    owner_only = user.alcance_datos != "GLOBAL"
    owner_id = user.id_usuario_sistema
    allowed = set(user.permisos.fichas_lectura)
    only_preferences = user.rol == "TERAPEUTA"
    if only_preferences and not user.permisos.registrar_preferencias:
        allowed.discard("FR01")
    try:
        with connection(query_timeout=15) as conn:
            patient = _check_patient_access(conn, patient_id, user)
            alzheimer_profile = None
            fr01_count = 0
            if "FR01" in allowed:
                if only_preferences:
                    fr01_count = int(_fr01_preferences(conn, patient_id) is not None)
                else:
                    alzheimer_profile = read_alzheimer_profile(conn, patient_id)
                    fr01_count = fetch_one(conn, "SELECT COUNT_BIG(*) AS n FROM dbo.visita_clinica WHERE id_paciente = ?", (patient_id,))["n"]
            counts = {
                "FR01": fr01_count,
                "FR02": fetch_one(
                    conn,
                    """SELECT COUNT_BIG(*) AS n
                       FROM dbo.exposicion_musical em
                       JOIN dbo.participacion_sesion ps ON ps.id_participacion_sesion = em.id_participacion_sesion
                       JOIN dbo.sesion_musical s ON s.id_sesion_musical = ps.id_sesion_musical
                       WHERE ps.id_paciente = ? AND (? = 0 OR s.id_responsable = ?)""",
                    (patient_id, owner_only, owner_id),
                )["n"],
                "FR03": fetch_one(
                    conn,
                    """SELECT COUNT_BIG(*) AS n
                       FROM dbo.participacion_sesion ps
                       JOIN dbo.sesion_musical s ON s.id_sesion_musical = ps.id_sesion_musical
                       WHERE ps.id_paciente = ? AND (? = 0 OR s.id_responsable = ?)""",
                    (patient_id, owner_only, owner_id),
                )["n"],
                "FR08": fetch_one(
                    conn,
                    """SELECT COUNT_BIG(*) AS n
                       FROM dbo.agitacion_turno
                       WHERE id_paciente = ? AND (? = 0 OR id_responsable = ?)""",
                    (patient_id, owner_only, owner_id),
                )["n"],
            }

            span = fetch_one(
                conn,
                """SELECT MIN(CAST(s.fecha_hora_inicio_sesion AS date)) AS primera,
                          MAX(CAST(s.fecha_hora_inicio_sesion AS date)) AS ultima
                   FROM dbo.participacion_sesion ps
                   JOIN dbo.sesion_musical s ON s.id_sesion_musical = ps.id_sesion_musical
                   WHERE ps.id_paciente = ?
                     AND ps.estado_participacion IN (N'COMPLETA', N'INTERRUMPIDA')
                     AND (? = 0 OR s.id_responsable = ?)""",
                (patient_id, owner_only, owner_id),
            )
            if span and span["primera"] and span["ultima"]:
                counts["FR04"] = (monday(span["ultima"]) - monday(span["primera"])).days // 7 + 1
            else:
                counts["FR04"] = 0

            if not allowed.intersection(("FR05", "FR06", "FR07")):
                counts["FR05"] = 0
                counts["FR06"] = 0
                counts["FR07"] = 0
            else:
                eval_counts = {
                    row["codigo_instrumento"]: row["n"]
                    for row in fetch_all(
                        conn,
                        """SELECT ie.codigo_instrumento, COUNT_BIG(*) AS n
                           FROM dbo.evaluacion_paciente ep
                           JOIN dbo.resultado_evaluacion re ON re.id_evaluacion_paciente = ep.id_evaluacion_paciente
                           JOIN dbo.instrumento_evaluacion ie ON ie.id_instrumento_evaluacion = re.id_instrumento_evaluacion
                           WHERE ep.id_paciente = ? AND ie.codigo_instrumento IN (N'CMAI', N'CSDD')
                           GROUP BY ie.codigo_instrumento""",
                        (patient_id,),
                    )
                }
                counts["FR05"] = eval_counts.get("CMAI", 0)
                counts["FR06"] = eval_counts.get("CSDD", 0)
                counts["FR07"] = fetch_one(
                    conn,
                    """SELECT COUNT_BIG(DISTINCT ep.id_evaluacion_paciente) AS n
                       FROM dbo.evaluacion_paciente ep
                       JOIN dbo.resultado_evaluacion re ON re.id_evaluacion_paciente = ep.id_evaluacion_paciente
                       JOIN dbo.instrumento_evaluacion ie ON ie.id_instrumento_evaluacion = re.id_instrumento_evaluacion
                       WHERE ep.id_paciente = ? AND ie.codigo_instrumento IN (N'MMSE', N'MOCA', N'CDR', N'GDS')""",
                    (patient_id,),
                )["n"]
    except HTTPException:
        raise
    except DB_ERRORS as exc:
        logger.warning("No se pudo consultar resumen de formularios (SQLSTATE %s)", sqlstate(exc))
        raise HTTPException(status_code=503, detail="No se pudo consultar el resumen de formularios desde el OLTP") from exc

    formularios = [
        {
            **(FR01_PREFERENCES if code == "FR01" and only_preferences else FORM_CATALOG[code]),
            "registros": counts[code] if code in allowed else 0,
            "restringido": code not in allowed,
        }
        for code in FORM_ORDER
    ]
    return {"fuente": "OLTP", "paciente": patient, "perfil_alzheimer": alzheimer_profile, "formularios": formularios}


def _fr01_preferences(conn, patient_id: int) -> dict | None:
    row = read_preferences(conn, patient_id)
    if row and (row["preferencias"] or row["musica_a_evitar"]):
        return {field: row[field] for field in ("preferencias", "musica_a_evitar")}
    return None


def _load_fr01(conn, patient_id: int, page: int, page_size: int) -> dict:
    offset = (page - 1) * page_size
    registrar = fetch_one(
        conn,
        """SELECT u.codigo_personal, u.nombre_completo
           FROM dbo.paciente p
           LEFT JOIN dbo.usuario_sistema u ON u.id_usuario_sistema = p.id_usuario_registro
           WHERE p.id_paciente = ?""",
        (patient_id,),
    )
    genetics = fetch_one(
        conn,
        """SELECT TOP (1) genotipo_apoe, cantidad_alelos_apoe_e4
           FROM dbo.perfil_genetico_paciente
           WHERE id_paciente = ?
           ORDER BY id_perfil_genetico_paciente DESC""",
        (patient_id,),
    )
    total = fetch_one(conn, "SELECT COUNT_BIG(*) AS total FROM dbo.visita_clinica WHERE id_paciente = ?", (patient_id,))["total"]
    visits = []
    if offset < total:
        visits = fetch_all(
            conn,
            """SELECT v.id_visita_clinica, v.numero_visita, v.fecha_visita,
                      v.edad_paciente_en_visita, v.anios_educacion_completados,
                      v.estado_civil, v.tipo_residencia,
                      c.codigo_centro_atencion, c.nombre_centro_atencion,
                      u.codigo_personal AS registrador_codigo
               FROM dbo.visita_clinica v
               LEFT JOIN dbo.centro_atencion c ON c.id_centro_atencion = v.id_centro_atencion
               LEFT JOIN dbo.usuario_sistema u ON u.id_usuario_sistema = v.id_usuario_registro
               WHERE v.id_paciente = ?
               ORDER BY v.fecha_visita DESC, v.numero_visita DESC
               OFFSET ? ROWS FETCH NEXT ? ROWS ONLY""",
            (patient_id, offset, page_size),
        )
    visit_ids = [row["id_visita_clinica"] for row in visits]
    diag_by_visit = defaultdict(list)
    symp_by_visit = defaultdict(list)
    meds_by_visit = defaultdict(list)
    if visit_ids:
        ph = _in_placeholders(visit_ids)
        for row in fetch_all(
            conn,
            f"""SELECT id_visita_clinica, nombre_diagnostico, estado_cognitivo,
                       tiene_diagnostico_alzheimer, papel_alzheimer_en_diagnostico, fecha_diagnostico
                FROM dbo.diagnostico_paciente
                WHERE id_paciente = ? AND id_visita_clinica IN ({ph})
                ORDER BY fecha_diagnostico DESC, id_diagnostico_paciente DESC""",
            (patient_id, *visit_ids),
        ):
            diag_by_visit[row["id_visita_clinica"]].append(_serialize_row(row))
        for row in fetch_all(
            conn,
            f"""SELECT id_visita_clinica, nombre_sintoma, presenta_sintoma, severidad_sintoma
                FROM dbo.sintoma_visita
                WHERE id_visita_clinica IN ({ph})
                ORDER BY nombre_sintoma""",
            tuple(visit_ids),
        ):
            symp_by_visit[row["id_visita_clinica"]].append(_serialize_row(row))
        for row in fetch_all(
            conn,
            f"""SELECT mv.id_visita_clinica, m.nombre_medicamento
                FROM dbo.medicamento_paciente_visita mv
                JOIN dbo.medicamento m ON m.id_medicamento = mv.id_medicamento
                WHERE mv.id_visita_clinica IN ({ph})
                ORDER BY m.nombre_medicamento""",
            tuple(visit_ids),
        ):
            meds_by_visit[row["id_visita_clinica"]].append(row["nombre_medicamento"])

    visit_items = []
    for visit in visits:
        vid = visit["id_visita_clinica"]
        item = _serialize_row(visit)
        item["diagnosticos"] = diag_by_visit.get(vid, [])
        item["sintomas"] = symp_by_visit.get(vid, [])
        item["medicamentos"] = meds_by_visit.get(vid, [])
        visit_items.append(item)

    return {
        **_paginate_meta(total, page, page_size),
        "registrador": registrar["codigo_personal"] if registrar else None,
        "perfil_genetico": _serialize_row(genetics) if genetics else None,
        "registros": visit_items,
    }


def _load_fr02(conn, patient_id: int, owner_only: bool, owner_id: int, page: int, page_size: int) -> dict:
    offset = (page - 1) * page_size
    total = fetch_one(
        conn,
        """SELECT COUNT_BIG(*) AS total
           FROM dbo.exposicion_musical em
           JOIN dbo.participacion_sesion ps ON ps.id_participacion_sesion = em.id_participacion_sesion
           JOIN dbo.sesion_musical s ON s.id_sesion_musical = ps.id_sesion_musical
           WHERE ps.id_paciente = ? AND (? = 0 OR s.id_responsable = ?)""",
        (patient_id, owner_only, owner_id),
    )["total"]
    rows = []
    if offset < total:
        rows = fetch_all(
            conn,
            """SELECT em.id_exposicion_musical, s.codigo_sesion, s.fecha_hora_inicio_sesion,
                      s.modalidad_sesion, s.tipo_actividad,
                      lr.nombre_lista_reproduccion,
                      em.orden_reproduccion, em.fecha_hora_inicio_cancion, em.fecha_hora_fin_cancion,
                      DATEDIFF(second, em.fecha_hora_inicio_cancion, em.fecha_hora_fin_cancion) AS duracion_segundos,
                      c.titulo_cancion, c.nombre_album, c.anio_publicacion, c.tiene_letra,
                      u.codigo_personal AS responsable_codigo,
                      (SELECT STRING_AGG(a.nombre_artista, N', ')
                              WITHIN GROUP (ORDER BY COALESCE(ca.orden_presentacion_artista, 999), a.nombre_artista)
                       FROM dbo.cancion_artista ca
                       JOIN dbo.artista_musical a ON a.id_artista_musical = ca.id_artista_musical
                       WHERE ca.id_cancion = c.id_cancion) AS artistas,
                      (SELECT STRING_AGG(e.nombre_etiqueta, N', ') WITHIN GROUP (ORDER BY e.nombre_etiqueta)
                       FROM dbo.cancion_etiqueta ce
                       JOIN dbo.etiqueta_musical e ON e.id_etiqueta_musical = ce.id_etiqueta_musical
                       WHERE ce.id_cancion = c.id_cancion AND e.tipo_etiqueta = N'GENERO') AS generos
               FROM dbo.exposicion_musical em
               JOIN dbo.participacion_sesion ps ON ps.id_participacion_sesion = em.id_participacion_sesion
               JOIN dbo.sesion_musical s ON s.id_sesion_musical = ps.id_sesion_musical
               JOIN dbo.cancion c ON c.id_cancion = em.id_cancion
               JOIN dbo.usuario_sistema u ON u.id_usuario_sistema = s.id_responsable
               LEFT JOIN dbo.lista_reproduccion lr ON lr.id_lista_reproduccion = s.id_lista_reproduccion
               WHERE ps.id_paciente = ? AND (? = 0 OR s.id_responsable = ?)
               ORDER BY s.fecha_hora_inicio_sesion DESC, em.orden_reproduccion ASC
               OFFSET ? ROWS FETCH NEXT ? ROWS ONLY""",
            (patient_id, owner_only, owner_id, offset, page_size),
        )
    return {**_paginate_meta(total, page, page_size), "registros": [_serialize_row(r) for r in rows]}


def _load_fr03(conn, patient_id: int, owner_only: bool, owner_id: int, page: int, page_size: int) -> dict:
    offset = (page - 1) * page_size
    total = fetch_one(
        conn,
        """SELECT COUNT_BIG(*) AS total
           FROM dbo.participacion_sesion ps
           JOIN dbo.sesion_musical s ON s.id_sesion_musical = ps.id_sesion_musical
           WHERE ps.id_paciente = ? AND (? = 0 OR s.id_responsable = ?)""",
        (patient_id, owner_only, owner_id),
    )["total"]
    rows = []
    if offset < total:
        rows = fetch_all(
            conn,
            """SELECT ps.id_participacion_sesion, s.codigo_sesion, s.modalidad_sesion, s.tipo_actividad,
                      s.fecha_hora_inicio_sesion, s.fecha_hora_inicio_musica, s.fecha_hora_fin_sesion,
                      u.codigo_personal AS responsable_codigo,
                      ps.estado_participacion, ps.motivo_interrupcion,
                      ps.fecha_hora_ingreso_paciente, ps.fecha_hora_salida_paciente,
                      DATEDIFF(second, COALESCE(ps.fecha_hora_ingreso_paciente, s.fecha_hora_inicio_sesion),
                               COALESCE(ps.fecha_hora_salida_paciente, s.fecha_hora_fin_sesion)) AS duracion_segundos,
                      ps.experiencia_sesion, ps.efecto_resto_dia,
                      ps.estado_respuesta_positiva, ps.fecha_hora_primera_respuesta,
                      ps.minutos_hasta_primera_respuesta,
                      ps.puntaje_agitacion_antes, ps.puntaje_agitacion_despues,
                      ps.comentarios
               FROM dbo.participacion_sesion ps
               JOIN dbo.sesion_musical s ON s.id_sesion_musical = ps.id_sesion_musical
               JOIN dbo.usuario_sistema u ON u.id_usuario_sistema = s.id_responsable
               WHERE ps.id_paciente = ? AND (? = 0 OR s.id_responsable = ?)
               ORDER BY s.fecha_hora_inicio_sesion DESC, ps.id_participacion_sesion DESC
               OFFSET ? ROWS FETCH NEXT ? ROWS ONLY""",
            (patient_id, owner_only, owner_id, offset, page_size),
        )
    part_ids = [row["id_participacion_sesion"] for row in rows]
    obs_by_part = defaultdict(list)
    if part_ids:
        ph = _in_placeholders(part_ids)
        for obs in fetch_all(
            conn,
            f"""SELECT op.id_participacion_sesion, op.id_observacion_paciente,
                       op.fecha_hora_observacion, op.tipo_observacion, op.descripcion_observacion,
                       uo.codigo_personal AS observador_codigo,
                       co.nombre_respuesta_observada, co.descripcion_conducta_clasificada
                FROM dbo.observacion_paciente op
                LEFT JOIN dbo.usuario_sistema uo ON uo.id_usuario_sistema = op.id_observador
                LEFT JOIN dbo.clasificacion_observacion co ON co.id_observacion_paciente = op.id_observacion_paciente
                WHERE op.id_participacion_sesion IN ({ph})
                ORDER BY op.fecha_hora_observacion ASC, op.id_observacion_paciente ASC""",
            tuple(part_ids),
        ):
            obs_by_part[obs["id_participacion_sesion"]].append(_serialize_row(obs))

    records = []
    for row in rows:
        item = _serialize_row(row)
        item["observaciones"] = obs_by_part.get(row["id_participacion_sesion"], [])
        records.append(item)
    return {**_paginate_meta(total, page, page_size), "registros": records}


def _load_fr04(conn, patient_id: int, owner_only: bool, owner_id: int, page: int, page_size: int) -> dict:
    sessions = fetch_all(
        conn,
        """SELECT s.codigo_sesion, s.fecha_hora_inicio_sesion, s.fecha_hora_fin_sesion,
                  ps.estado_participacion, ps.fecha_hora_ingreso_paciente, ps.fecha_hora_salida_paciente,
                  DATEDIFF(second, COALESCE(ps.fecha_hora_ingreso_paciente, s.fecha_hora_inicio_sesion),
                           COALESCE(ps.fecha_hora_salida_paciente, s.fecha_hora_fin_sesion)) AS segundos
           FROM dbo.participacion_sesion ps
           JOIN dbo.sesion_musical s ON s.id_sesion_musical = ps.id_sesion_musical
           WHERE ps.id_paciente = ?
             AND ps.estado_participacion IN (N'COMPLETA', N'INTERRUMPIDA')
             AND (? = 0 OR s.id_responsable = ?)
           ORDER BY s.fecha_hora_inicio_sesion ASC, s.id_sesion_musical ASC""",
        (patient_id, owner_only, owner_id),
    )
    if not sessions:
        return {
            **_paginate_meta(0, page, page_size),
            "resumen_paciente": {
                "semanas_intervencion": 0,
                "semanas_cumplen": 0,
                "semanas_no_cumplen": 0,
                "tasa_adherencia": None,
            },
            "registros": [],
        }

    by_week: dict[date, list[dict]] = defaultdict(list)
    for row in sessions:
        session_day = row["fecha_hora_inicio_sesion"].date()
        week_start = monday(session_day)
        secs = max(int(row["segundos"] or 0), 0)
        by_week[week_start].append({
            "codigo_sesion": row["codigo_sesion"],
            "fecha_hora_inicio_sesion": _iso_dt(row["fecha_hora_inicio_sesion"]),
            "estado_participacion": row["estado_participacion"],
            "segundos": secs,
            "minutos": round(secs / 60, 2),
        })

    first_week = min(by_week.keys())
    last_week = max(by_week.keys())
    weeks = []
    cursor = first_week
    while cursor <= last_week:
        week_sessions = by_week.get(cursor, [])
        session_count = len(week_sessions)
        total_seconds = sum(item["segundos"] for item in week_sessions)
        complies = session_count >= 3 and total_seconds >= 1800
        iso = cursor.isocalendar()
        weeks.append({
            "semana_iso": f"{iso.year}-W{iso.week:02d}",
            "semana_inicio": cursor.isoformat(),
            "semana_fin": (cursor + timedelta(days=6)).isoformat(),
            "sesiones_realizadas": session_count,
            "segundos_realizados": total_seconds,
            "minutos_realizados": round(total_seconds / 60, 2),
            "clasificacion": "CUMPLE" if complies else "NO_CUMPLE",
            "sesiones": week_sessions,
        })
        cursor += timedelta(days=7)

    weeks.reverse()
    total = len(weeks)
    complies_count = sum(1 for w in weeks if w["clasificacion"] == "CUMPLE")
    offset = (page - 1) * page_size
    return {
        **_paginate_meta(total, page, page_size),
        "resumen_paciente": {
            "semanas_intervencion": total,
            "semanas_cumplen": complies_count,
            "semanas_no_cumplen": total - complies_count,
            "tasa_adherencia": round(100 * complies_count / total, 2) if total else None,
        },
        "registros": weeks[offset:offset + page_size],
    }


def _load_scale(conn, patient_id: int, instrument_code: str, page: int, page_size: int) -> dict:
    offset = (page - 1) * page_size
    total = fetch_one(
        conn,
        """SELECT COUNT_BIG(*) AS total
           FROM dbo.evaluacion_paciente ep
           JOIN dbo.resultado_evaluacion re ON re.id_evaluacion_paciente = ep.id_evaluacion_paciente
           JOIN dbo.instrumento_evaluacion ie ON ie.id_instrumento_evaluacion = re.id_instrumento_evaluacion
           WHERE ep.id_paciente = ? AND ie.codigo_instrumento = ?""",
        (patient_id, instrument_code),
    )["total"]
    rows = []
    if offset < total:
        rows = fetch_all(
            conn,
            """SELECT ep.id_evaluacion_paciente, ep.fecha_hora_evaluacion,
                      ep.momento_evaluacion, ep.condicion_evaluada, ep.nivel_evaluacion,
                      ep.ventana_inicio_fecha, ep.ventana_fin_fecha,
                      u.codigo_personal AS evaluador_codigo,
                      ie.codigo_instrumento, ie.nombre_instrumento,
                      ie.puntuacion_minima_valida, ie.puntuacion_maxima_valida,
                      re.puntuacion_obtenida, re.estado_puntaje,
                      re.motivo_sin_puntuacion, re.forma_calculo_puntuacion
               FROM dbo.evaluacion_paciente ep
               JOIN dbo.resultado_evaluacion re ON re.id_evaluacion_paciente = ep.id_evaluacion_paciente
               JOIN dbo.instrumento_evaluacion ie ON ie.id_instrumento_evaluacion = re.id_instrumento_evaluacion
               LEFT JOIN dbo.usuario_sistema u ON u.id_usuario_sistema = ep.id_evaluador
               WHERE ep.id_paciente = ? AND ie.codigo_instrumento = ?
               ORDER BY ep.fecha_hora_evaluacion DESC, ep.id_evaluacion_paciente DESC
               OFFSET ? ROWS FETCH NEXT ? ROWS ONLY""",
            (patient_id, instrument_code, offset, page_size),
        )
    return {**_paginate_meta(total, page, page_size), "registros": [_serialize_row(r) for r in rows]}


def _load_fr07(conn, patient_id: int, page: int, page_size: int) -> dict:
    offset = (page - 1) * page_size
    total = fetch_one(
        conn,
        """SELECT COUNT_BIG(DISTINCT ep.id_evaluacion_paciente) AS total
           FROM dbo.evaluacion_paciente ep
           JOIN dbo.resultado_evaluacion re ON re.id_evaluacion_paciente = ep.id_evaluacion_paciente
           JOIN dbo.instrumento_evaluacion ie ON ie.id_instrumento_evaluacion = re.id_instrumento_evaluacion
           WHERE ep.id_paciente = ? AND ie.codigo_instrumento IN (N'MMSE', N'MOCA', N'CDR', N'GDS')""",
        (patient_id,),
    )["total"]
    evals = []
    if offset < total:
        evals = fetch_all(
            conn,
            """SELECT ep.id_evaluacion_paciente, ep.fecha_hora_evaluacion,
                      ep.momento_evaluacion, ep.condicion_evaluada, ep.nivel_evaluacion,
                      v.numero_visita, v.fecha_visita,
                      u.codigo_personal AS evaluador_codigo
               FROM dbo.evaluacion_paciente ep
               LEFT JOIN dbo.visita_clinica v ON v.id_visita_clinica = ep.id_visita_clinica
               LEFT JOIN dbo.usuario_sistema u ON u.id_usuario_sistema = ep.id_evaluador
               WHERE ep.id_paciente = ?
                 AND EXISTS (
                     SELECT 1 FROM dbo.resultado_evaluacion re
                     JOIN dbo.instrumento_evaluacion ie ON ie.id_instrumento_evaluacion = re.id_instrumento_evaluacion
                     WHERE re.id_evaluacion_paciente = ep.id_evaluacion_paciente
                       AND ie.codigo_instrumento IN (N'MMSE', N'MOCA', N'CDR', N'GDS')
                 )
               ORDER BY ep.fecha_hora_evaluacion DESC, ep.id_evaluacion_paciente DESC
               OFFSET ? ROWS FETCH NEXT ? ROWS ONLY""",
            (patient_id, offset, page_size),
        )
    eval_ids = [row["id_evaluacion_paciente"] for row in evals]
    scores_by_eval = defaultdict(dict)
    if eval_ids:
        ph = _in_placeholders(eval_ids)
        for row in fetch_all(
            conn,
            f"""SELECT re.id_evaluacion_paciente, ie.codigo_instrumento, ie.nombre_instrumento,
                       re.puntuacion_obtenida, re.estado_puntaje,
                       re.motivo_sin_puntuacion, re.forma_calculo_puntuacion
                FROM dbo.resultado_evaluacion re
                JOIN dbo.instrumento_evaluacion ie ON ie.id_instrumento_evaluacion = re.id_instrumento_evaluacion
                WHERE re.id_evaluacion_paciente IN ({ph})
                  AND ie.codigo_instrumento IN (N'MMSE', N'MOCA', N'CDR', N'GDS')""",
            tuple(eval_ids),
        ):
            scores_by_eval[row["id_evaluacion_paciente"]][row["codigo_instrumento"]] = {
                "puntuacion_obtenida": _num(row["puntuacion_obtenida"]),
                "estado_puntaje": row["estado_puntaje"],
                "motivo_sin_puntuacion": row["motivo_sin_puntuacion"],
                "forma_calculo_puntuacion": row["forma_calculo_puntuacion"],
            }

    records = []
    for ev in evals:
        item = _serialize_row(ev)
        item["instrumentos"] = scores_by_eval.get(ev["id_evaluacion_paciente"], {})
        records.append(item)
    return {**_paginate_meta(total, page, page_size), "registros": records}


def _load_fr08(conn, patient_id: int, owner_only: bool, owner_id: int, page: int, page_size: int) -> dict:
    offset = (page - 1) * page_size
    total = fetch_one(
        conn,
        """SELECT COUNT_BIG(*) AS total
           FROM dbo.agitacion_turno
           WHERE id_paciente = ? AND (? = 0 OR id_responsable = ?)""",
        (patient_id, owner_only, owner_id),
    )["total"]
    rows = []
    if offset < total:
        rows = fetch_all(
            conn,
            """SELECT a.id_agitacion_turno, a.fecha_turno, a.tipo_turno,
                      a.hora_inicio_turno, a.hora_fin_turno,
                      a.cobertura_observacion, a.total_episodios, a.observaciones,
                      u.codigo_personal AS responsable_codigo
               FROM dbo.agitacion_turno a
               JOIN dbo.usuario_sistema u ON u.id_usuario_sistema = a.id_responsable
               WHERE a.id_paciente = ? AND (? = 0 OR a.id_responsable = ?)
               ORDER BY a.fecha_turno DESC, a.tipo_turno ASC, a.id_agitacion_turno DESC
               OFFSET ? ROWS FETCH NEXT ? ROWS ONLY""",
            (patient_id, owner_only, owner_id, offset, page_size),
        )
    return {**_paginate_meta(total, page, page_size), "registros": [_serialize_row(r) for r in rows]}


@router.get("/pacientes/{patient_id}/{codigo}")
def patient_form_detail(
    patient_id: int,
    codigo: FormCode,
    user: AuthenticatedUser,
    pagina: int = Query(default=1, ge=1, le=10_000),
    tamano_pagina: int = Query(default=25, ge=1, le=100),
):
    owner_only = user.alcance_datos != "GLOBAL"
    only_preferences = codigo == "FR01" and user.rol == "TERAPEUTA"
    if codigo not in user.permisos.fichas_lectura or (only_preferences and not user.permisos.registrar_preferencias):
        raise HTTPException(status_code=403, detail=f"Tu rol no tiene acceso a la ficha {codigo}")

    try:
        with connection(query_timeout=20) as conn:
            patient = _check_patient_access(conn, patient_id, user)
            if only_preferences:
                preferences = _fr01_preferences(conn, patient_id)
                return {
                    **FR01_PREFERENCES,
                    "paciente": {field: patient[field] for field in ("id_paciente", "codigo_paciente", "escenario")},
                    **_paginate_meta(int(preferences is not None), pagina, tamano_pagina),
                    "preferencias_musicales": preferences,
                    "registros": [],
                }
            if codigo == "FR01":
                payload = _load_fr01(conn, patient_id, pagina, tamano_pagina)
            elif codigo == "FR02":
                payload = _load_fr02(conn, patient_id, owner_only, user.id_usuario_sistema, pagina, tamano_pagina)
            elif codigo == "FR03":
                payload = _load_fr03(conn, patient_id, owner_only, user.id_usuario_sistema, pagina, tamano_pagina)
            elif codigo == "FR04":
                payload = _load_fr04(conn, patient_id, owner_only, user.id_usuario_sistema, pagina, tamano_pagina)
            elif codigo == "FR05":
                payload = _load_scale(conn, patient_id, "CMAI", pagina, tamano_pagina)
            elif codigo == "FR06":
                payload = _load_scale(conn, patient_id, "CSDD", pagina, tamano_pagina)
            elif codigo == "FR07":
                payload = _load_fr07(conn, patient_id, pagina, tamano_pagina)
            else:
                payload = _load_fr08(conn, patient_id, owner_only, user.id_usuario_sistema, pagina, tamano_pagina)
    except HTTPException:
        raise
    except DB_ERRORS as exc:
        logger.warning("No se pudo consultar %s en el OLTP (SQLSTATE %s)", codigo, sqlstate(exc))
        raise HTTPException(status_code=503, detail=f"No se pudo consultar {codigo} desde el OLTP") from exc

    return {
        **FORM_CATALOG[codigo],
        "paciente": patient,
        **payload,
    }
