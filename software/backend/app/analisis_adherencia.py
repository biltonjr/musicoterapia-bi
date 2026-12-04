"""Adherencia por paciente y semana ISO en el Datamart."""

from typing import Annotated, Literal, get_args

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import Field, model_validator

from .analisis_sesiones import (
    LEVELS, ROWS_PER_PAGE, VALUES_PER_PAGE, SessionScope, member_catalog, query_datamart, scoped_fact,
)
from .auth import UserProfile, require_fr04

AdherenceLevel = Literal["anio_iso", "semana_iso", "actividad", "modalidad", "paciente", "etapa", "edad", "sexo", "responsable", "rol"]
AdherenceFilter = AdherenceLevel | Literal["escenario", "inclusion", "centro"]
ALLOWED_FILTERS = {*get_args(AdherenceLevel), "escenario", "inclusion", "centro"}
MEASURES = ("sesiones", "minutos", "en_intervencion", "cumplen")


class AdherenceScope(SessionScope):
    @model_validator(mode="after")
    def validate_adherence_filters(self):
        if any(item.partition(":")[0] not in ALLOWED_FILTERS for item in self.filtro):
            raise ValueError("El filtro debe corresponder a la hoja de adherencia")
        return self


class AdherenceAnalysis(AdherenceScope):
    filas: AdherenceLevel = "anio_iso"
    pagina_filas: int = Field(1, ge=1, le=100_000)


class AdherenceValues(AdherenceScope):
    nivel: AdherenceFilter
    buscar: str = Field("", max_length=120)
    pagina: int = Field(1, ge=1, le=100_000)


def require_adherence_analysis(user: Annotated[UserProfile, Depends(require_fr04)]):
    if user.rol != "DIRECTOR" or user.alcance_datos != "GLOBAL":
        raise HTTPException(status_code=403, detail="Este análisis está disponible para el director")


router = APIRouter(
    prefix="/api/analisis-dimensionales/adherencia",
    tags=["Análisis dimensional · Adherencia"],
    dependencies=[Depends(require_adherence_analysis)],
)


@router.get("/valores")
def adherence_values(scope: Annotated[AdherenceValues, Query()]):
    axis = LEVELS[scope.nivel]
    fact, params = scoped_fact(scope, axis, omit=scope.nivel, table="HechoAdherencia")
    offset = (scope.pagina - 1) * VALUES_PER_PAGE
    rows = query_datamart(*member_catalog(fact, params, axis, scope.buscar.strip(), offset), analysis="adherencia")
    return {"valores": rows[:VALUES_PER_PAGE], "hay_mas": len(rows) > VALUES_PER_PAGE}


@router.get("")
def adherence_analysis(scope: Annotated[AdherenceAnalysis, Query()]):
    axis = LEVELS[scope.filas]
    week, stage = LEVELS["semana_iso"], LEVELS["etapa"]
    fact, params = scoped_fact(scope, axis, week, stage, table="HechoAdherencia")
    start = (scope.pagina_filas - 1) * ROWS_PER_PAGE + 1
    end = start + ROWS_PER_PAGE - 1

    # Las vistas agregan el mismo conjunto de paciente-semanas. La dosis
    # conserva cada par de sesiones/minutos y devuelve su frecuencia.
    rows = query_datamart(f"""
        SET NOCOUNT ON;
        WITH datos AS (
            SELECT {axis.value} AS grupo, {axis.label} AS etiqueta,
                   {week.value} AS semana, {stage.label} AS etapa,
                   h.SesionesPorSemana AS frecuencia, h.MinutosPorSemana AS duracion,
                   h.PacientesEnIntervencion AS intervencion, h.PacientesQueCumplenDosis AS cumple
            {fact}
        )
        SELECT CASE WHEN GROUPING(grupo)=0 THEN 'fila'
                    WHEN GROUPING(frecuencia)=0 THEN 'dosis'
                    WHEN GROUPING(etapa)=0 AND GROUPING(semana)=0 THEN 'matriz'
                    WHEN GROUPING(etapa)=0 THEN 'etapa'
                    WHEN GROUPING(semana)=0 THEN 'semana'
                    ELSE 'total' END AS tipo,
               grupo, MIN(etiqueta) AS etiqueta, semana, etapa, frecuencia, duracion, cumple,
               SUM(CAST(frecuencia AS bigint)) AS sesiones, SUM(CAST(duracion AS bigint)) AS minutos,
               SUM(CAST(intervencion AS bigint)) AS en_intervencion, SUM(CAST(cumple AS bigint)) AS cumplen,
               SUM(CAST(CASE WHEN cumple=0 AND frecuencia<3 AND duracion>=30 THEN intervencion ELSE 0 END AS bigint)) AS falta_frecuencia,
               SUM(CAST(CASE WHEN cumple=0 AND frecuencia>=3 AND duracion<30 THEN intervencion ELSE 0 END AS bigint)) AS falta_duracion,
               SUM(CAST(CASE WHEN cumple=0 AND frecuencia<3 AND duracion<30 THEN intervencion ELSE 0 END AS bigint)) AS faltan_ambas
        INTO #analisis_adherencia
        FROM datos
        GROUP BY GROUPING SETS ((), (grupo), (semana), (etapa), (semana, etapa), (frecuencia, duracion, cumple))
        OPTION (MAXDOP 2);

        WITH paginadas AS (
            SELECT *, ROW_NUMBER() OVER (PARTITION BY tipo ORDER BY etiqueta, grupo, semana, etapa, frecuencia, duracion, cumple) AS posicion
            FROM #analisis_adherencia
        ), recientes AS (
            SELECT TOP (8) semana FROM #analisis_adherencia WHERE tipo='semana' ORDER BY semana DESC
        )
        SELECT *, (SELECT COUNT_BIG(*) FROM #analisis_adherencia WHERE tipo='fila') AS total_filas
        FROM paginadas
        WHERE tipo IN ('total','semana','etapa','dosis')
           OR (tipo='fila' AND posicion BETWEEN ? AND ?)
           OR (tipo='matriz' AND semana IN (SELECT semana FROM recientes))
        ORDER BY tipo, posicion;
    """, (*params, start, end), analysis="adherencia")

    def measures(row):
        return {key: row.get(key) or 0 for key in MEASURES}

    total = next((row for row in rows if row["tipo"] == "total"), {})
    return {
        "total": measures(total),
        "distribucion": {key: total.get(key) or 0 for key in ("cumplen", "falta_frecuencia", "falta_duracion", "faltan_ambas")},
        "filas": [{"valor": row["grupo"], "etiqueta": row["etiqueta"], "medidas": measures(row)}
                  for row in rows if row["tipo"] == "fila"],
        "paginas_filas": (total.get("total_filas", 0) + ROWS_PER_PAGE - 1) // ROWS_PER_PAGE,
        "semanas": [{"semana": row["semana"], "medidas": measures(row)} for row in rows if row["tipo"] == "semana"],
        "etapas": [{"etapa": row["etapa"], "medidas": measures(row)} for row in rows if row["tipo"] == "etapa"],
        "matriz": [{"semana": row["semana"], "etapa": row["etapa"], "medidas": measures(row)}
                   for row in rows if row["tipo"] == "matriz"],
        "dosis": [{"sesiones": row["frecuencia"], "minutos": row["duracion"], "cumple": bool(row["cumple"]),
                   "paciente_semanas": row["en_intervencion"]} for row in rows if row["tipo"] == "dosis"],
    }
