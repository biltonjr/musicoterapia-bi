"""Evaluaciones CMAI y CSDD por fecha y exposición musical del Datamart."""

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


@router.get("")
def evaluation_analysis(scope: Annotated[EvaluationAnalysis, Query()]):
    axis, quarter = LEVELS[scope.filas], LEVELS["trimestre"]
    fact, params = scoped_fact(scope, axis, quarter, table=FACT)
    columns = ", ".join(f"h.{column} AS {key}" for key, column in MEASURES.items())
    sums = ", ".join(f"SUM({key}) AS {key}" for key in MEASURES)
    start = (scope.pagina_filas - 1) * ROWS_PER_PAGE + 1
    end = start + ROWS_PER_PAGE - 1

    # Se agregan los pesos almacenados antes de calcular las tasas. El total
    # y la serie trimestral incluyen todo el corte, incluso con filas paginadas.
    rows = query_datamart(f"""
        SET NOCOUNT ON;
        WITH datos AS (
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
    """, (*params, start, end), analysis="CMAI y CSDD")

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
