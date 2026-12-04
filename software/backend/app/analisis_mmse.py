"""Evaluación cognitiva con puntajes MMSE válidos del Datamart."""

from typing import Annotated, Literal, get_args

from fastapi import APIRouter, Depends, Query
from pydantic import Field, model_validator

from .analisis_evaluaciones import require_evaluation_analysis
from .analisis_sesiones import (
    LEVELS, ROWS_PER_PAGE, VALUES_PER_PAGE, SessionScope, member_catalog, query_datamart, scoped_fact,
)

MmseLevel = Literal["anio", "trimestre", "mes", "fecha", "actividad", "modalidad", "paciente", "etapa", "edad", "sexo"]
MmseFilter = MmseLevel | Literal["escenario", "inclusion", "cdr"]
ALLOWED_FILTERS = {*get_args(MmseLevel), "escenario", "inclusion", "cdr"}
FACT = "HechoEvaluacionCognitiva"
MEASURES = ("puntaje", "evaluaciones", "pacientes", "puntaje_ultimo", "pacientes_con_variacion", "variacion")


class MmseScope(SessionScope):
    @model_validator(mode="after")
    def validate_mmse_filters(self):
        if any(item.partition(":")[0] not in ALLOWED_FILTERS for item in self.filtro):
            raise ValueError("El filtro debe corresponder a la hoja de MMSE")
        return self


class MmseAnalysis(MmseScope):
    filas: MmseLevel = "anio"
    pagina_filas: int = Field(1, ge=1, le=100_000)


class MmseValues(MmseScope):
    nivel: MmseFilter
    buscar: str = Field("", max_length=120)
    pagina: int = Field(1, ge=1, le=100_000)


router = APIRouter(
    prefix="/api/analisis-dimensionales/mmse",
    tags=["Análisis dimensional · MMSE"],
    dependencies=[Depends(require_evaluation_analysis)],
)


@router.get("/valores")
def mmse_values(scope: Annotated[MmseValues, Query()]):
    axis = LEVELS[scope.nivel]
    fact, params = scoped_fact(scope, axis, omit=scope.nivel, table=FACT)
    offset = (scope.pagina - 1) * VALUES_PER_PAGE
    rows = query_datamart(*member_catalog(
        fact + " AND h.EvaluacionesConMmse>0", params, axis, scope.buscar.strip(), offset,
    ), analysis="MMSE")
    return {"valores": rows[:VALUES_PER_PAGE], "hay_mas": len(rows) > VALUES_PER_PAGE}


@router.get("")
def mmse_analysis(scope: Annotated[MmseAnalysis, Query()]):
    axis, quarter = LEVELS[scope.filas], LEVELS["trimestre"]
    fact, params = scoped_fact(scope, axis, quarter, table=FACT)
    sums = ", ".join(f"SUM({key}) AS {key}" for key in MEASURES)
    start = (scope.pagina_filas - 1) * ROWS_PER_PAGE + 1
    end = start + ROWS_PER_PAGE - 1

    # Se ordenan fechas válidas del corte y se conserva el peso de intervención
    # de la visita más reciente para las medidas por paciente.
    rows = query_datamart(f"""
        SET NOCOUNT ON;
        SELECT h.KeyPaciente, t.idTiempo AS fecha, {axis.value} AS grupo, {axis.label} AS etiqueta,
               {quarter.value} AS trimestre, h.PuntajeMmse AS puntaje, h.EvaluacionesConMmse AS evaluaciones
        INTO #mmse_corte
        {fact} AND h.EvaluacionesConMmse>0;

        WITH visitas AS (
            SELECT KeyPaciente, fecha, CAST(SUM(puntaje) / NULLIF(SUM(evaluaciones), 0) AS decimal(19,6)) AS puntaje_visita
            FROM #mmse_corte GROUP BY KeyPaciente, fecha
        ), extremos AS (
            SELECT KeyPaciente, fecha, puntaje_visita,
                   FIRST_VALUE(puntaje_visita) OVER (PARTITION BY KeyPaciente ORDER BY fecha) AS primero,
                   MIN(fecha) OVER (PARTITION BY KeyPaciente) AS primera_fecha,
                   ROW_NUMBER() OVER (PARTITION BY KeyPaciente ORDER BY fecha DESC) AS posicion
            FROM visitas
        ), datos AS (
            SELECT d.grupo, d.etiqueta, d.trimestre, d.puntaje, d.evaluaciones,
                   CASE WHEN e.posicion=1 THEN d.evaluaciones ELSE 0 END AS pacientes,
                   CASE WHEN e.posicion=1 THEN d.puntaje ELSE 0 END AS puntaje_ultimo,
                   CASE WHEN e.posicion=1 AND e.primera_fecha<d.fecha THEN d.evaluaciones ELSE 0 END AS pacientes_con_variacion,
                   CASE WHEN e.posicion=1 AND e.primera_fecha<d.fecha
                        THEN CAST((e.puntaje_visita - e.primero) * d.evaluaciones AS decimal(28,9)) ELSE 0 END AS variacion
            FROM #mmse_corte d JOIN extremos e ON e.KeyPaciente=d.KeyPaciente AND e.fecha=d.fecha
        ), agregados AS (
            SELECT CASE WHEN GROUPING(grupo)=0 THEN 1 WHEN GROUPING(trimestre)=0 THEN 2 ELSE 0 END AS tipo,
                   grupo, MIN(etiqueta) AS etiqueta, trimestre, {sums}
            FROM datos GROUP BY GROUPING SETS ((), (grupo), (trimestre))
        ), paginados AS (
            SELECT *, ROW_NUMBER() OVER (PARTITION BY tipo ORDER BY trimestre, etiqueta, grupo) AS posicion,
                   SUM(CASE WHEN tipo=1 THEN CONVERT(bigint, 1) ELSE 0 END) OVER () AS total_filas
            FROM agregados
        )
        SELECT * FROM paginados WHERE tipo<>1 OR posicion BETWEEN ? AND ?
        ORDER BY tipo, posicion OPTION (MAXDOP 2);
    """, (*params, start, end), analysis="MMSE")

    def measures(row):
        return {key: row.get(key) or 0 for key in MEASURES}

    total = next((row for row in rows if row["tipo"] == 0), {})
    return {
        "total": measures(total),
        "filas": [{"valor": row["grupo"], "etiqueta": row["etiqueta"], "medidas": measures(row)}
                  for row in rows if row["tipo"] == 1],
        "paginas_filas": (total.get("total_filas", 0) + ROWS_PER_PAGE - 1) // ROWS_PER_PAGE,
        "trimestres": [{"trimestre": row["trimestre"], "medidas": measures(row)} for row in rows if row["tipo"] == 2],
    }
