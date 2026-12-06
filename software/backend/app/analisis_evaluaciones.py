"""Evaluaciones CMAI y CSDD por fecha y exposición musical del Datamart."""

from datetime import date
from typing import Annotated, Literal, get_args

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import Field, model_validator

from .analisis_sesiones import (
    LEVELS, ROWS_PER_PAGE, VALUES_PER_PAGE, SessionScope, member_catalog, query_datamart, scoped_fact,
)
from .auth import UserProfile, require_dashboard

EvaluationLevel = Literal[
    "anio", "trimestre", "mes", "fecha", "genero", "artista", "pista", "lista",
    "actividad", "modalidad", "paciente", "etapa", "edad", "sexo", "responsable", "rol",
]
EvaluationFilter = EvaluationLevel | Literal["escenario", "inclusion", "cdr", "centro"]
ALLOWED_FILTERS = {*get_args(EvaluationLevel), "escenario", "inclusion", "cdr", "centro"}
FACT = "HechoEvaluacionCmaiCsdd"
MEASURES = {
    "puntaje_cmai": "PuntajeCmai",
    "evaluaciones_cmai": "EvaluacionesConCmai",
    "pares_cmai": "ParesValidosCmai",
    "basal_cmai": "CmaiBasalPar",
    "seguimiento_cmai": "CmaiSeguimientoPar",
    "reduccion_cmai": "ReduccionCmai",
    "respondedores_cmai": "RespondedoresCmai",
    "puntaje_csdd": "PuntajeCsdd",
    "evaluaciones_csdd": "EvaluacionesConCsdd",
    "pares_csdd": "ParesValidosCsdd",
    "basal_csdd": "CsddBasalPar",
    "seguimiento_csdd": "CsddSeguimientoPar",
    "reduccion_csdd": "ReduccionCsdd",
    "basal_csdd_mayor_10": "PacientesBasalCsddMayor10",
    "cruzan_corte_csdd": "PacientesCruzanCorteCsdd",
}


class EvaluationScope(SessionScope):
    @model_validator(mode="after")
    def validate_evaluation_filters(self):
        if any(item.partition(":")[0] not in ALLOWED_FILTERS for item in self.filtro):
            raise ValueError("El filtro debe corresponder a la hoja de CMAI y CSDD")
        return self


class EvaluationAnalysis(EvaluationScope):
    filas: EvaluationLevel = "anio"
    pagina_filas: int = Field(1, ge=1, le=100_000)


class EvaluationValues(EvaluationScope):
    nivel: EvaluationFilter
    buscar: str = Field("", max_length=120)
    pagina: int = Field(1, ge=1, le=100_000)


def require_evaluation_analysis(user: Annotated[UserProfile, Depends(require_dashboard)]):
    if user.rol != "DIRECTOR" or user.alcance_datos != "GLOBAL" or not user.permisos.ver_evaluaciones:
        raise HTTPException(status_code=403, detail="Este análisis está disponible para el director")


router = APIRouter(
    prefix="/api/analisis-dimensionales/evaluaciones",
    tags=["Análisis dimensional · CMAI y CSDD"],
    dependencies=[Depends(require_evaluation_analysis)],
)


@router.get("/valores")
def evaluation_values(scope: Annotated[EvaluationValues, Query()]):
    axis = LEVELS[scope.nivel]
    fact, params = scoped_fact(scope, axis, omit=scope.nivel, table=FACT)
    offset = (scope.pagina - 1) * VALUES_PER_PAGE
    rows = query_datamart(*member_catalog(fact, params, axis, scope.buscar.strip(), offset), analysis="CMAI y CSDD")
    return {"valores": rows[:VALUES_PER_PAGE], "hay_mas": len(rows) > VALUES_PER_PAGE}


# Pares por periodo, con la misma regla que K2 y K3 del tablero: el basal es la primera
# evaluación del paciente (la INICIAL; solo entran pacientes con par en el hecho) y el
# seguimiento es su última evaluación posterior dentro del periodo elegido.
PERIOD_PAIRS = """
dias AS (
    SELECT h.KeyPaciente, h.KeyTiempo, t.idTiempo AS fecha,
           SUM(h.PuntajeCmai) pc, SUM(h.EvaluacionesConCmai) nc,
           SUM(h.PuntajeCsdd) ps, SUM(h.EvaluacionesConCsdd) ns,
           SUM(SUM(h.ParesValidosCmai)) OVER (PARTITION BY h.KeyPaciente) con_par_cmai,
           SUM(SUM(h.ParesValidosCsdd)) OVER (PARTITION BY h.KeyPaciente) con_par_csdd
    FROM dbo.HechoEvaluacionCmaiCsdd h
    JOIN dbo.DimTiempo t ON t.KeyTiempo=h.KeyTiempo
    JOIN dbo.DimPaciente p ON p.KeyPaciente=h.KeyPaciente
    WHERE {patients}
    GROUP BY h.KeyPaciente, h.KeyTiempo, t.idTiempo
), puntajes AS (
    SELECT KeyPaciente, KeyTiempo, fecha, 'CMAI' AS instrumento, ROUND(pc/nc,2) AS puntaje FROM dias WHERE nc>0.5 AND con_par_cmai>0.5
    UNION ALL
    SELECT KeyPaciente, KeyTiempo, fecha, 'CSDD', ROUND(ps/ns,2) FROM dias WHERE ns>0.5 AND con_par_csdd>0.5
), basales AS (
    SELECT *, FIRST_VALUE(puntaje) OVER (PARTITION BY KeyPaciente, instrumento ORDER BY fecha) basal,
              MIN(fecha) OVER (PARTITION BY KeyPaciente, instrumento) fecha_basal
    FROM puntajes
), pares AS (
    SELECT KeyPaciente, KeyTiempo, instrumento, basal, puntaje AS seguimiento,
           ROW_NUMBER() OVER (PARTITION BY KeyPaciente, instrumento ORDER BY fecha DESC) orden
    FROM basales
    WHERE fecha>fecha_basal AND fecha BETWEEN ? AND ?
)"""

PAIR_JOINS = """
LEFT JOIN pares pm ON pm.KeyPaciente=h.KeyPaciente AND pm.KeyTiempo=h.KeyTiempo AND pm.instrumento='CMAI' AND pm.orden=1
LEFT JOIN pares pd ON pd.KeyPaciente=h.KeyPaciente AND pd.KeyTiempo=h.KeyTiempo AND pd.instrumento='CSDD' AND pd.orden=1
"""

# El par se reparte entre las filas del día del seguimiento con el mismo peso que esa evaluación.
CMAI_WEIGHT = "CASE WHEN pm.KeyPaciente IS NULL THEN 0 ELSE h.EvaluacionesConCmai END"
CSDD_WEIGHT = "CASE WHEN pd.KeyPaciente IS NULL THEN 0 ELSE h.EvaluacionesConCsdd END"
MEASURE_SQL = {
    "puntaje_cmai": "h.PuntajeCmai",
    "evaluaciones_cmai": "h.EvaluacionesConCmai",
    "pares_cmai": CMAI_WEIGHT,
    "basal_cmai": f"{CMAI_WEIGHT}*ISNULL(pm.basal,0)",
    "seguimiento_cmai": f"{CMAI_WEIGHT}*ISNULL(pm.seguimiento,0)",
    "reduccion_cmai": f"{CMAI_WEIGHT}*ISNULL(pm.basal-pm.seguimiento,0)",
    "respondedores_cmai": f"CASE WHEN pm.basal-pm.seguimiento>=6 THEN {CMAI_WEIGHT} ELSE 0 END",
    "puntaje_csdd": "h.PuntajeCsdd",
    "evaluaciones_csdd": "h.EvaluacionesConCsdd",
    "pares_csdd": CSDD_WEIGHT,
    "basal_csdd": f"{CSDD_WEIGHT}*ISNULL(pd.basal,0)",
    "seguimiento_csdd": f"{CSDD_WEIGHT}*ISNULL(pd.seguimiento,0)",
    "reduccion_csdd": f"{CSDD_WEIGHT}*ISNULL(pd.basal-pd.seguimiento,0)",
    "basal_csdd_mayor_10": f"CASE WHEN pd.basal>10 THEN {CSDD_WEIGHT} ELSE 0 END",
    "cruzan_corte_csdd": f"CASE WHEN pd.basal>10 AND pd.seguimiento<=10 THEN {CSDD_WEIGHT} ELSE 0 END",
}


def period_pairs(scope: EvaluationScope):
    conditions, params = [], []
    if scope.escenario != "AMBOS":
        conditions.append("p.Escenario=?")
        params.append(scope.escenario)
    if scope.poblacion == "incluidos":
        conditions.append("p.Inclusion=N'Incluido'")
    desde, hasta = (date.min, date.max) if scope.todo_periodo else (scope.desde, scope.hasta)
    return PERIOD_PAIRS.format(patients=" AND ".join(conditions) or "1=1"), [*params, desde, hasta]


@router.get("")
def evaluation_analysis(scope: Annotated[EvaluationAnalysis, Query()]):
    axis, quarter = LEVELS[scope.filas], LEVELS["trimestre"]
    fact, params = scoped_fact(scope, axis, quarter, table=FACT)
    pairs, pair_params = period_pairs(scope)
    fact = fact.replace("\nWHERE ", PAIR_JOINS + "WHERE ", 1)
    columns = ", ".join(f"{sql} AS {key}" for key, sql in MEASURE_SQL.items())
    sums = ", ".join(f"SUM({key}) AS {key}" for key in MEASURES)
    start = (scope.pagina_filas - 1) * ROWS_PER_PAGE + 1
    end = start + ROWS_PER_PAGE - 1

    # Se agregan los pesos almacenados antes de calcular las tasas. El total
    # y la serie trimestral incluyen todo el corte, incluso con filas paginadas.
    rows = query_datamart(f"""
        SET NOCOUNT ON;
        WITH {pairs}, datos AS (
            SELECT {axis.value} AS grupo, {axis.label} AS etiqueta, {quarter.value} AS trimestre, {columns}
            {fact}
        ), agregados AS (
            SELECT CASE WHEN GROUPING(grupo)=0 THEN 1 WHEN GROUPING(trimestre)=0 THEN 2 ELSE 0 END tipo,
                   grupo, MIN(etiqueta) AS etiqueta, trimestre, {sums}
            FROM datos
            GROUP BY GROUPING SETS ((), (grupo), (trimestre))
        ), paginados AS (
            SELECT *, ROW_NUMBER() OVER (PARTITION BY tipo ORDER BY trimestre, etiqueta, grupo) posicion,
                   SUM(CASE WHEN tipo=1 THEN CONVERT(bigint, 1) ELSE 0 END) OVER () total_filas
            FROM agregados
        )
        SELECT * FROM paginados WHERE tipo<>1 OR posicion BETWEEN ? AND ?
        ORDER BY tipo, posicion
        OPTION (HASH GROUP, MAXDOP 2);
    """, (*pair_params, *params, start, end), analysis="CMAI y CSDD")

    def measures(row):
        return {key: row.get(key) or 0 for key in MEASURES}

    total = next((row for row in rows if row["tipo"] == 0), {})
    return {
        "total": measures(total),
        "filas": [{"valor": row["grupo"], "etiqueta": row["etiqueta"], "medidas": measures(row)}
                  for row in rows if row["tipo"] == 1],
        "paginas_filas": (total.get("total_filas", 0) + ROWS_PER_PAGE - 1) // ROWS_PER_PAGE,
        "trimestres": [{"trimestre": row["trimestre"], "medidas": measures(row)}
                       for row in rows if row["tipo"] == 2],
    }
