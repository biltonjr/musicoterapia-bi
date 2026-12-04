"""Agitación observada por paciente, turno y exposición trimestral."""

from typing import Annotated, Literal, get_args

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import Field

from .analisis_sesiones import (
    DIMENSIONS, LEVELS, ROWS_PER_PAGE, VALUES_PER_PAGE, SessionScope, level, member_catalog, query_datamart, scoped_fact,
)
from .auth import UserProfile, require_dashboard

AgitationLevel = Literal[
    "anio", "trimestre", "mes", "fecha", "genero", "artista", "pista", "lista",
    "actividad", "modalidad", "paciente", "etapa", "edad", "sexo", "responsable", "rol", "turno",
]
AgitationFilter = AgitationLevel | Literal["escenario", "inclusion", "cdr"]
FILTER_LEVELS = {name: LEVELS[name] for name in (*get_args(AgitationLevel), "escenario", "inclusion", "cdr") if name != "turno"}
FILTER_LEVELS["turno"] = level("u", "idTipoTurno", "u.TipoTurno")
FACT = "HechoAgitacionPorTurno"
MEASURES = ("episodios", "turnos", "episodios_inicial", "turnos_inicial", "episodios_reciente", "turnos_reciente")
PAGED_DETAIL_LEVELS = {"paciente", "artista", "pista", "lista", "responsable", "fecha"}


class AgitationScope(SessionScope):
    filter_levels = FILTER_LEVELS


class AgitationAnalysis(AgitationScope):
    filas: AgitationLevel = "turno"
    pagina_filas: int = Field(1, ge=1, le=100_000)


class AgitationValues(AgitationScope):
    nivel: AgitationFilter
    buscar: str = Field("", max_length=120)
    pagina: int = Field(1, ge=1, le=100_000)


def require_agitation_analysis(user: Annotated[UserProfile, Depends(require_dashboard)]):
    if user.rol != "DIRECTOR" or user.alcance_datos != "GLOBAL" or not user.permisos.ver_agitacion:
        raise HTTPException(status_code=403, detail="Este análisis está disponible para el director")


router = APIRouter(
    prefix="/api/analisis-dimensionales/agitacion",
    tags=["Análisis dimensional · Agitación por turno"],
    dependencies=[Depends(require_agitation_analysis)],
)


@router.get("/valores")
def agitation_values(scope: Annotated[AgitationValues, Query()]):
    axis = FILTER_LEVELS[scope.nivel]
    fact, params = scoped_fact(scope, axis, omit=scope.nivel, table=FACT)
    offset = (scope.pagina - 1) * VALUES_PER_PAGE
    rows = query_datamart(*member_catalog(
        fact + " AND h.TurnosObservadosValidos>0", params, axis, scope.buscar.strip(), offset,
    ), analysis="agitación por turno")
    return {"valores": rows[:VALUES_PER_PAGE], "hay_mas": len(rows) > VALUES_PER_PAGE}


def prepare_cohorts(scope, axis, quarter):
    start = (scope.pagina_filas - 1) * ROWS_PER_PAGE + 1
    end = start + ROWS_PER_PAGE - 1
    if scope.filas in PAGED_DETAIL_LEVELS:
        # Se agrega por paciente únicamente para el total y las filas de la
        # página. Así se evita materializar todas las combinaciones de pistas.
        group_fact, group_params = scoped_fact(scope, axis, table=FACT)
        total_fact, total_params = scoped_fact(scope, quarter, table=FACT)
        row_fact, row_params = scoped_fact(scope, axis, quarter, table=FACT)
        dimension, _ = DIMENSIONS[axis.dimension]
        page_rows = f"""
            INSERT INTO #agitacion_comparaciones (posicion, KeyPaciente, trimestre, episodios, turnos)
            SELECT p.posicion, d.KeyPaciente, d.trimestre, d.episodios, d.turnos
            FROM (
                SELECT {axis.value} AS grupo, h.KeyPaciente, {quarter.value} AS trimestre,
                       SUM(h.EpisodiosAgitacion) AS episodios, SUM(h.TurnosObservadosValidos) AS turnos
                {row_fact} AND h.TurnosObservadosValidos>0 AND {axis.value} IN (SELECT grupo FROM #agitacion_pagina)
                GROUP BY {axis.value}, h.KeyPaciente, {quarter.value}
            ) d JOIN #agitacion_pagina p ON p.grupo=d.grupo
            OPTION (HASH GROUP, MAXDOP 2);
        """ if scope.filas != "fecha" else ""
        return f"""
            WITH grupos AS (
                SELECT {axis.value} AS grupo, SUM(h.EpisodiosAgitacion) AS episodios, SUM(h.TurnosObservadosValidos) AS turnos
                {group_fact} AND h.TurnosObservadosValidos>0 GROUP BY {axis.value}
            ), etiquetas AS (
                SELECT {axis.value} AS grupo, MIN({axis.label}) AS etiqueta
                FROM dbo.{dimension} {axis.dimension} GROUP BY {axis.value}
            )
            SELECT g.*, e.etiqueta, ROW_NUMBER() OVER (ORDER BY e.etiqueta, g.grupo) AS posicion
            INTO #agitacion_ejes FROM grupos g JOIN etiquetas e ON e.grupo=g.grupo OPTION (HASH GROUP, MAXDOP 2);

            SELECT * INTO #agitacion_pagina FROM #agitacion_ejes WHERE posicion BETWEEN ? AND ?;

            SELECT CONVERT(bigint, 0) AS posicion, h.KeyPaciente, {quarter.value} AS trimestre,
                   SUM(h.EpisodiosAgitacion) AS episodios, SUM(h.TurnosObservadosValidos) AS turnos
            INTO #agitacion_comparaciones
            {total_fact} AND h.TurnosObservadosValidos>0
            GROUP BY h.KeyPaciente, {quarter.value} OPTION (HASH GROUP, MAXDOP 2);
            {page_rows}
        """, (*group_params, start, end, *total_params, *(row_params if page_rows else ()))

    fact, params = scoped_fact(scope, axis, quarter, table=FACT)
    shift_order = "CASE grupo WHEN N'MANANA' THEN 1 WHEN N'TARDE' THEN 2 WHEN N'NOCHE' THEN 3 ELSE 4 END, " if scope.filas == "turno" else ""
    # Cada paciente aporta una diferencia entre tasas, aunque sus turnos
    # estén repartidos por exposición. Los grupos de menos de un trimestre
    # solo necesitan la tasa observada y sus recuentos.
    row_comparisons = """UNION ALL
            SELECT p.posicion, d.KeyPaciente, d.trimestre, d.episodios, d.turnos
            FROM #agitacion_trimestres d JOIN #agitacion_pagina p ON p.grupo=d.grupo""" if scope.filas not in ("trimestre", "mes", "fecha") else ""

    return f"""
        SELECT h.KeyPaciente, {quarter.value} AS trimestre, {axis.value} AS grupo,
               MIN({axis.label}) AS etiqueta, SUM(h.EpisodiosAgitacion) AS episodios, SUM(h.TurnosObservadosValidos) AS turnos
        INTO #agitacion_trimestres
        {fact} AND h.TurnosObservadosValidos>0
        GROUP BY h.KeyPaciente, {quarter.value}, {axis.value}
        OPTION (HASH GROUP, MAXDOP 2);

        SELECT grupo, MIN(etiqueta) AS etiqueta, SUM(episodios) AS episodios, SUM(turnos) AS turnos,
               ROW_NUMBER() OVER (ORDER BY {shift_order}MIN(etiqueta), grupo) AS posicion
        INTO #agitacion_ejes FROM #agitacion_trimestres GROUP BY grupo;

        SELECT * INTO #agitacion_pagina FROM #agitacion_ejes WHERE posicion BETWEEN ? AND ?;

        SELECT CONVERT(bigint, 0) AS posicion, KeyPaciente, trimestre, SUM(episodios) AS episodios, SUM(turnos) AS turnos
        INTO #agitacion_comparaciones FROM #agitacion_trimestres GROUP BY KeyPaciente, trimestre
        {row_comparisons};
    """, (*params, start, end)


@router.get("")
def agitation_analysis(scope: Annotated[AgitationAnalysis, Query()]):
    setup, params = prepare_cohorts(scope, FILTER_LEVELS[scope.filas], LEVELS["trimestre"])
    rows = query_datamart(f"""
        SET NOCOUNT ON;
        {setup}
        WITH extremos AS (
            SELECT *, MIN(trimestre) OVER (PARTITION BY posicion, KeyPaciente) AS primero,
                      MAX(trimestre) OVER (PARTITION BY posicion, KeyPaciente) AS ultimo
            FROM #agitacion_comparaciones
        ), pares AS (
            SELECT posicion, KeyPaciente,
                   MAX(CASE WHEN trimestre=primero THEN episodios END) AS episodios_inicial,
                   MAX(CASE WHEN trimestre=primero THEN turnos END) AS turnos_inicial,
                   MAX(CASE WHEN trimestre=ultimo THEN episodios END) AS episodios_reciente,
                   MAX(CASE WHEN trimestre=ultimo THEN turnos END) AS turnos_reciente,
                   MAX(CASE WHEN trimestre=primero THEN episodios / NULLIF(turnos, 0) END) AS tasa_inicial,
                   MAX(CASE WHEN trimestre=ultimo THEN episodios / NULLIF(turnos, 0) END) AS tasa_reciente
            FROM extremos WHERE primero<>ultimo AND trimestre IN (primero, ultimo)
            GROUP BY posicion, KeyPaciente
        ), tasas AS (
            SELECT posicion, SUM(episodios_inicial) AS episodios_inicial, SUM(turnos_inicial) AS turnos_inicial,
                   SUM(episodios_reciente) AS episodios_reciente, SUM(turnos_reciente) AS turnos_reciente,
                   AVG(tasa_inicial) AS tasa_inicial, AVG(tasa_reciente) AS tasa_reciente,
                   AVG(tasa_inicial-tasa_reciente) AS k7, COUNT_BIG(*) AS comparables,
                   SUM(CASE WHEN tasa_inicial-tasa_reciente > 0.000001 THEN 1 ELSE 0 END) AS bajaron,
                   SUM(CASE WHEN tasa_inicial-tasa_reciente < -0.000001 THEN 1 ELSE 0 END) AS subieron
            FROM pares GROUP BY posicion
        ), resumen AS (
            SELECT 0 AS tipo, CONVERT(bigint, 0) AS posicion, NULL AS grupo, NULL AS etiqueta, SUM(episodios) AS episodios, SUM(turnos) AS turnos
            FROM #agitacion_ejes
            UNION ALL SELECT 1, posicion, grupo, etiqueta, episodios, turnos FROM #agitacion_pagina
            UNION ALL SELECT 2, -1, trimestre, trimestre, SUM(episodios), SUM(turnos)
            FROM #agitacion_comparaciones WHERE posicion=0 GROUP BY trimestre
        )
        SELECT r.*, t.episodios_inicial, t.turnos_inicial, t.episodios_reciente, t.turnos_reciente,
               t.tasa_inicial, t.tasa_reciente, t.k7, t.comparables, t.bajaron, t.subieron,
               (SELECT COUNT_BIG(*) FROM #agitacion_ejes) AS total_filas
        FROM resumen r LEFT JOIN tasas t ON t.posicion=r.posicion
        ORDER BY r.tipo, r.posicion, r.etiqueta OPTION (MAXDOP 2);
    """, params, analysis="agitación por turno")

    def measures(row):
        return {key: row.get(key) or 0 for key in MEASURES}

    def comparison(row):
        return {**{key: row.get(key) for key in ("tasa_inicial", "tasa_reciente", "k7")},
                **{key: row.get(key) or 0 for key in ("comparables", "bajaron", "subieron")}}

    total = next((row for row in rows if row["tipo"] == 0), {})
    return {
        "total": measures(total), "comparacion": comparison(total),
        "filas": [{"valor": row["grupo"], "etiqueta": row["etiqueta"], "medidas": measures(row), "comparacion": comparison(row)}
                  for row in rows if row["tipo"] == 1],
        "paginas_filas": (total.get("total_filas", 0) + ROWS_PER_PAGE - 1) // ROWS_PER_PAGE,
        "trimestres": [{"trimestre": row["grupo"], "episodios": row["episodios"], "turnos": row["turnos"]}
                       for row in rows if row["tipo"] == 2],
    }
