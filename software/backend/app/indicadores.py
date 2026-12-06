"""Cálculo y presentación de K1 a K7 sobre el Datamart."""

import logging
from datetime import timedelta
from decimal import Decimal
from typing import Literal

from fastapi import HTTPException

from . import queries
from .db import DB_ERRORS, datamart_connection, fetch_all, fetch_one, sqlstate


Scenario = Literal["HIBRIDO", "SINTETICO_IA"]
Population = Literal["incluidos", "todos"]
AlzheimerLevel = Literal["TODOS", "0.0", "0.5", "1.0", "2.0", "3.0", "SIN_CDR"]
SCENARIOS = ("HIBRIDO", "SINTETICO_IA")
CDR_ORDER: tuple[str, ...] = ("0.5", "1.0", "2.0", "3.0", "0.0", "SIN_CDR")
CDR_LABELS: dict[str, str] = {
    "0.0": "CDR 0 · Sin demencia",
    "0.5": "CDR 0,5 · Muy leve (DCL)",
    "1.0": "CDR 1 · Demencia leve",
    "2.0": "CDR 2 · Demencia moderada",
    "3.0": "CDR 3 · Demencia grave",
    "SIN_CDR": "Sin CDR registrado",
}
logger = logging.getLogger(__name__)


def cdr_code(value) -> str:
    if value is None:
        return "SIN_CDR"
    numeric = float(value)
    if numeric == 0.0:
        return "0.0"
    if numeric == 0.5:
        return "0.5"
    if numeric == 1.0:
        return "1.0"
    if numeric == 2.0:
        return "2.0"
    if numeric == 3.0:
        return "3.0"
    return f"{numeric:.1f}"


def cdr_label(value) -> str:
    code = value if isinstance(value, str) and value in CDR_LABELS else cdr_code(value)
    return CDR_LABELS.get(code, f"CDR {code}")


def cdr_filter_params(level: AlzheimerLevel) -> tuple[str, str, Decimal | None]:
    if level == "TODOS":
        return ("ALL", "ALL", None)
    if level == "SIN_CDR":
        return ("NULL", "NULL", None)
    return ("VAL", "VAL", Decimal(level))


def monday(day):
    return day - timedelta(days=day.weekday())


def percent(numerator, denominator):
    return 100 * Decimal(numerator) / denominator if denominator else None


def number(value):
    return float(round(value, 4)) if value is not None else None


def status(indicator, value):
    if value is None:
        return "sin_datos"
    if indicator == "k6":
        return "verde" if value <= 3 else "ambar" if value <= 5 else "rojo"
    green, amber = {
        "k1": (70, 50), "k2": (6, 3), "k3": (4, 2), "k4": (80, 60), "k5": (24, 18),
        "k7": (1, Decimal("0.5")),
    }[indicator]
    return "verde" if value >= green else "ambar" if value >= amber else "rojo"


def response_metrics(months):
    fields = ("positivas", "no_positivas", "minutos_respuesta", "con_respuesta",
              "respuestas_observadas", "sin_respuesta")
    sums = {field: sum(month[field] for month in months) for field in fields}
    valid = sums["positivas"] + sums["no_positivas"]
    positive_rate = percent(sums["positivas"], valid)
    observed = sums["respuestas_observadas"] + sums["sin_respuesta"]
    response_minutes = sums["minutos_respuesta"] / sums["con_respuesta"] if sums["con_respuesta"] else None
    return {
        "k1": {
            "tasa_positiva": number(positive_rate), "estado": status("k1", positive_rate),
            "positivas": sums["positivas"], "no_positivas": sums["no_positivas"],
            "participaciones_validas": valid,
        },
        "k6": {
            "tiempo_promedio_minutos": number(response_minutes), "estado": status("k6", response_minutes),
            "minutos_respuesta": number(sums["minutos_respuesta"]),
            "con_respuesta": sums["con_respuesta"],
            "respuestas_observadas": sums["respuestas_observadas"],
            "sin_respuesta": sums["sin_respuesta"],
            "observaciones_validas": observed,
            "tasa_sin_respuesta": number(percent(sums["sin_respuesta"], observed)),
        },
        "respuesta_mensual": [
            {"mes": row["mes"], "positivas": row["positivas"], "participaciones_validas": bases,
             "tasa_positiva": number(percent(row["positivas"], bases))}
            for row in months if (bases := row["positivas"] + row["no_positivas"])
        ],
    }


def clinical_metrics(pairs, mmse):
    values = {row["instrumento"]: row for row in pairs}
    cmai, csdd = values.get("CMAI", {}), values.get("CSDD", {})
    cmai_pairs, csdd_pairs = cmai.get("pares", 0), csdd.get("pares", 0)
    cmai_reduction, csdd_reduction = cmai.get("reduccion"), csdd.get("reduccion")
    responders = cmai.get("respondedores", 0)
    above_cut, crossings = csdd.get("basales_sobre_corte", 0), csdd.get("cruces_corte", 0)
    return {
        "k2": {
            "reduccion_promedio": number(cmai_reduction), "estado": status("k2", cmai_reduction),
            "pacientes_con_par": cmai_pairs, "respondedores": responders,
            "tasa_respondedores": number(percent(responders, cmai_pairs)),
            "promedio_basal": number(cmai.get("promedio_basal")),
            "promedio_seguimiento": number(cmai.get("promedio_seguimiento")),
            "suma_basal": number(cmai.get("suma_basal")),
            "suma_seguimiento": number(cmai.get("suma_seguimiento")),
            "suma_reduccion": number(cmai.get("suma_reduccion")),
        },
        "k3": {
            "reduccion_promedio": number(csdd_reduction), "estado": status("k3", csdd_reduction),
            "pacientes_con_par": csdd_pairs, "basales_sobre_corte": above_cut, "cruces_corte": crossings,
            "tasa_cruce_corte": number(percent(crossings, above_cut)),
            "promedio_basal": number(csdd.get("promedio_basal")),
            "promedio_seguimiento": number(csdd.get("promedio_seguimiento")),
            "suma_basal": number(csdd.get("suma_basal")),
            "suma_seguimiento": number(csdd.get("suma_seguimiento")),
            "suma_reduccion": number(csdd.get("suma_reduccion")),
        },
        "k5": {
            **mmse, "promedio": number(mmse["promedio"]), "variacion": number(mmse["variacion"]),
            "suma_puntaje": number(mmse.get("suma_puntaje")),
            "suma_variacion": number(mmse.get("suma_variacion")),
            "promedio_inicial": number(mmse.get("promedio_inicial")),
            "estado": status("k5", mmse["promedio"]),
        },
    }


def read_adherence(conn, scenario, population, start, end, nivel: AlzheimerLevel = "TODOS"):
    cdr_params = cdr_filter_params(nivel)
    record = fetch_one(
        conn, queries.ADHERENCE,
        (scenario, population == "incluidos", monday(start), monday(end), *cdr_params),
    )
    rate = percent(record["cumplen"], record["paciente_semanas"])
    return {
        **record,
        "no_cumplen": record["paciente_semanas"] - record["cumplen"],
        "tasa_adherencia": number(rate),
        "estado": status("k4", rate),
    }


def read_dashboard(scenario, start, end, population, reports, owner, nivel: AlzheimerLevel = "TODOS"):
    result = {
        "fuente": "Datamart",
        "filtros": {
            "escenario": scenario, "desde": start, "hasta": end,
            "poblacion": population, "nivel": nivel, "alcance": "propios" if owner else "global",
        },
    }
    cdr_params = cdr_filter_params(nivel)
    params = (scenario, population == "incluidos", start, end, *cdr_params)
    try:
        with datamart_connection() as conn:
            if "RP01" in reports:
                result.update(response_metrics(fetch_all(conn, queries.MONTHLY_RESPONSE, (*params, owner, owner))))
            if "RP02" in reports:
                result.update(clinical_metrics(fetch_all(conn, queries.PAIRED_SCORES,
                                                         (scenario, population == "incluidos", *cdr_params, start, end)),
                                               fetch_one(conn, queries.MMSE, params)))
            if "RP03" in reports:
                result["k4"] = read_adherence(conn, scenario, population, start, end, nivel)
            if "RP04" in reports:
                row = fetch_one(conn, queries.AGITATION, (*params, owner, owner))
                reduction = row.pop("reduccion")
                result["k7"] = {
                    **row,
                    "tasa_inicial": number(row.get("tasa_inicial")),
                    "tasa_reciente": number(row.get("tasa_reciente")),
                    "suma_reduccion": number(row.get("suma_reduccion")),
                    "reduccion_promedio": number(reduction),
                    "estado": status("k7", reduction),
                }
    except DB_ERRORS as exc:
        state = sqlstate(exc)
        logger.warning("No se pudieron consultar los indicadores (SQLSTATE %s)", state)
        detail = "El Datamart superó el tiempo de espera" if state in {"HYT00", "HYT01"} else "No se pudo consultar el Datamart"
        raise HTTPException(status_code=503, detail=detail) from exc
    return result


def read_alzheimer_breakdown(scenario, start, end, population, reports, owner):
    params = (scenario, population == "incluidos", start, end)
    counts_by_level: dict[str, int] = {}
    resp_by_level: dict[str, dict] = {}
    pairs_by_level: dict[tuple[str, str], dict] = {}
    adh_by_level: dict[str, dict] = {}
    mmse_by_level: dict[str, dict] = {}
    agit_by_level: dict[str, dict] = {}

    try:
        with datamart_connection() as conn:
            if not owner:
                for row in fetch_all(conn, queries.LEVEL_COUNTS, (scenario, population == "incluidos")):
                    counts_by_level[cdr_code(row["cdr"])] = int(row["pacientes"])
            if "RP01" in reports:
                for row in fetch_all(conn, queries.LEVEL_RESPONSE, (*params, owner, owner)):
                    resp_by_level[cdr_code(row["cdr"])] = row
            if "RP02" in reports:
                for row in fetch_all(conn, queries.LEVEL_PAIRED_SCORES, params):
                    pairs_by_level[(cdr_code(row["cdr"]), row["instrumento"])] = row
                for row in fetch_all(conn, queries.LEVEL_MMSE, params):
                    mmse_by_level[cdr_code(row["cdr"])] = row
            if "RP03" in reports:
                for row in fetch_all(conn, queries.LEVEL_ADHERENCE, (scenario, population == "incluidos", monday(start), monday(end))):
                    adh_by_level[cdr_code(row["cdr"])] = row
            if "RP04" in reports:
                for row in fetch_all(conn, queries.LEVEL_AGITATION, (*params, owner, owner)):
                    agit_by_level[cdr_code(row["cdr"])] = row
    except DB_ERRORS as exc:
        state = sqlstate(exc)
        logger.warning("No se pudo consultar desglose por nivel de Alzheimer (SQLSTATE %s)", state)
        detail = "El Datamart superó el tiempo de espera" if state in {"HYT00", "HYT01"} else "No se pudo consultar el Datamart"
        raise HTTPException(status_code=503, detail=detail) from exc

    present = (
        set(counts_by_level)
        | set(resp_by_level)
        | {lvl for lvl, _ in pairs_by_level}
        | set(adh_by_level)
        | set(mmse_by_level)
        | set(agit_by_level)
    )
    ordered = [lvl for lvl in CDR_ORDER if lvl in present] + sorted(present - set(CDR_ORDER))

    levels = []
    for lvl in ordered:
        entry: dict = {
            "nivel": lvl,
            "etiqueta": CDR_LABELS.get(lvl, f"CDR {lvl}"),
            "pacientes": counts_by_level.get(lvl),
        }
        if "RP01" in reports:
            r = resp_by_level.get(lvl)
            if r:
                valid = r["positivas"] + r["no_positivas"]
                k1_val = percent(r["positivas"], valid)
                k6_val = r["minutos_respuesta"] / r["con_respuesta"] if r["con_respuesta"] else None
                entry["k1"] = {"valor": number(k1_val), "base": valid, "estado": status("k1", k1_val)}
                entry["k6"] = {"valor": number(k6_val), "base": r["con_respuesta"], "estado": status("k6", k6_val)}
            else:
                entry["k1"] = {"valor": None, "base": 0, "estado": "sin_datos"}
                entry["k6"] = {"valor": None, "base": 0, "estado": "sin_datos"}
        if "RP02" in reports:
            cmai = pairs_by_level.get((lvl, "CMAI"))
            csdd = pairs_by_level.get((lvl, "CSDD"))
            mmse = mmse_by_level.get(lvl)
            entry["k2"] = {
                "valor": number(cmai["reduccion"]) if cmai else None,
                "base": cmai["pares"] if cmai else 0,
                "estado": status("k2", cmai["reduccion"] if cmai else None),
            }
            entry["k3"] = {
                "valor": number(csdd["reduccion"]) if csdd else None,
                "base": csdd["pares"] if csdd else 0,
                "estado": status("k3", csdd["reduccion"] if csdd else None),
            }
            entry["k5"] = {
                "valor": number(mmse["promedio"]) if mmse else None,
                "base": mmse["pacientes"] if mmse else 0,
                "estado": status("k5", mmse["promedio"] if mmse else None),
            }
        if "RP03" in reports:
            a = adh_by_level.get(lvl)
            if a:
                rate = percent(a["cumplen"], a["paciente_semanas"])
                entry["k4"] = {"valor": number(rate), "base": a["paciente_semanas"], "estado": status("k4", rate)}
            else:
                entry["k4"] = {"valor": None, "base": 0, "estado": "sin_datos"}
        if "RP04" in reports:
            ag = agit_by_level.get(lvl)
            entry["k7"] = {
                "valor": number(ag["reduccion"]) if ag else None,
                "base": ag["pacientes_comparables"] if ag else 0,
                "estado": status("k7", ag["reduccion"] if ag else None),
            }
        levels.append(entry)

    return {"fuente": "Datamart", "escenario": scenario, "niveles": levels}
