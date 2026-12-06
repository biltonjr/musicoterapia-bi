"""Exploración del hecho de sesiones por los niveles del informe."""

import logging
from datetime import date, timedelta
from typing import Annotated, ClassVar, Literal, NamedTuple

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel, Field, model_validator

from .auth import UserProfile, require_dashboard
from .db import DB_ERRORS, datamart_connection, fetch_all, sqlstate

logger = logging.getLogger(__name__)

Level = Literal[
    "paciente", "sexo", "edad", "grupo_edad", "etapa", "cdr", "diagnostico",
    "medicacion", "centro", "escenario", "inclusion",
    "fecha", "semana_iso", "anio_iso", "mes", "trimestre", "anio",
    "pista", "lista", "artista", "genero", "publicacion", "decada",
    "actividad", "modalidad", "responsable", "rol",
]

ROWS_PER_PAGE = 16
COLUMNS_PER_PAGE = 8
VALUES_PER_PAGE = 24


class LevelColumns(NamedTuple):
    value: str
    label: str
    dimension: str | None


def level(dimension: str, column: str, label: str | None = None, *, size: int = 64,
          label_size: int | None = None, expression: str | None = None) -> LevelColumns:
    source = expression or f"{dimension}.{column}"
    value = f"COALESCE(CONVERT(nvarchar({size}), {source}), N'__sin_dato__')"
    text = f"COALESCE(CONVERT(nvarchar({label_size or size}), {label or source}), N'Sin dato')"
    return LevelColumns(value, text, dimension)


LEVELS: dict[Level, LevelColumns] = {
    "paciente": level("p", "idPaciente", "p.CodigoPaciente", label_size=120),
    "sexo": level("p", "Sexo"),
    "edad": level("p", "EdadPrimeraVisita"),
    "grupo_edad": level("p", "GrupoEdad"),
    "etapa": level("p", "EtapaCognitiva", size=100),
    "cdr": level("p", "CdrInicial", "CASE WHEN p.CdrInicial IS NULL THEN N'Sin CDR' "
                 "WHEN p.CdrInicial=0.5 THEN N'CDR 0,5' "
                 "ELSE CONCAT(N'CDR ', CONVERT(int, p.CdrInicial)) END"),
    "diagnostico": level("p", "Diagnostico", size=400),
    "medicacion": level("p", "TomaMedicacion"),
    "centro": level("p", "CentroAtencion", size=400),
    "escenario": level("p", "Escenario", "CASE p.Escenario WHEN N'HIBRIDO' THEN N'Híbrido' ELSE N'Sintético IA' END"),
    "inclusion": level("p", "Inclusion"),
    "fecha": level("t", "idTiempo", expression="CONVERT(char(10), t.idTiempo, 23)"),
    "semana_iso": level("t", "SemanaIso"),
    "anio_iso": level("t", "AnioIso"),
    "mes": level("t", "Mes"),
    "trimestre": level("t", "Trimestre"),
    "anio": level("t", "Anio"),
    "pista": level("m", "idCancion", "CASE WHEN m.idCancion=0 THEN m.Pista ELSE CONCAT(m.Pista, N' · ', m.Artista) END",
                  label_size=1603),
    "lista": level("m", "idListaReproduccion", "CASE WHEN m.idListaReproduccion=0 THEN N'Sin lista documentada' ELSE m.ListaReproduccion END",
                  label_size=400),
    "artista": level("m", "Artista", size=600),
    "genero": level("m", "Genero", size=240),
    "publicacion": level("m", "AnioPublicacion"),
    "decada": level("m", "Decada", expression="NULLIF(m.Decada, N's')"),
    "actividad": level("i", "Actividad"),
    "modalidad": level("i", "Modalidad"),
    "responsable": level("c", "idUsuarioSistema", "c.CodigoResponsable", label_size=100),
    "rol": level("c", "Rol"),
}

MEASURES = {
    "valoradas": "ParticipacionesValoradas",
    "positivas": "ParticipacionesPositivas",
    "minutos": "MinutosSesion",
    "latencia": "MinutosHastaPrimeraRespuesta",
    "con_respuesta": "SesionesConRespuesta",
    "sin_respuesta": "SesionesSinRespuesta",
    "agitacion_antes": "PuntajeAgitacionAntes",
    "agitacion_despues": "PuntajeAgitacionDespues",
    "con_agitacion": "SesionesConPuntajeAgitacion",
}

TOTAL_COLUMN = LevelColumns("N'total'", "N'Total'", None)
DIMENSIONS = {
    "p": ("DimPaciente", "KeyPaciente"),
    "t": ("DimTiempo", "KeyTiempo"),
    "m": ("DimMusica", "KeyMusica"),
    "i": ("DimIntervencion", "KeyIntervencion"),
    "c": ("DimCuidador", "KeyCuidador"),
    "u": ("DimTurno", "KeyTurno"),
}


class SessionScope(BaseModel):
    filter_levels: ClassVar[dict[str, LevelColumns]] = LEVELS
    escenario: Literal["HIBRIDO", "SINTETICO_IA", "AMBOS"] = "HIBRIDO"
    poblacion: Literal["incluidos", "todos"] = "incluidos"
    desde: date = date(2022, 1, 1)
    hasta: date = date(2024, 12, 31)
    todo_periodo: bool = False
    filtro: list[Annotated[str, Field(max_length=1024)]] = Field(default_factory=list, max_length=128)

    @model_validator(mode="after")
    def validate_scope(self):
        if not self.todo_periodo and not 0 <= (self.hasta - self.desde).days <= 3660:
            raise ValueError("Selecciona un periodo válido de hasta diez años")
        for item in self.filtro:
            name, separator, value = item.partition(":")
            if not separator or not value or name not in self.filter_levels:
                raise ValueError("Cada filtro debe indicar un nivel válido y un valor")
        return self


class SessionAnalysis(SessionScope):
    filas: Level = "genero"
    columnas: Level | Literal["ninguna"] = "cdr"
    pagina_filas: int = Field(1, ge=1, le=100_000)
    pagina_columnas: int = Field(1, ge=1, le=100_000)

    @model_validator(mode="after")
    def validate_axes(self):
        if self.filas == self.columnas:
            raise ValueError("Elige niveles distintos para filas y columnas")
        return self


class SessionValues(SessionScope):
    nivel: Level
    buscar: str = Field("", max_length=120)
    pagina: int = Field(1, ge=1, le=100_000)
    catalogo: bool = False


def require_session_analysis(user: Annotated[UserProfile, Depends(require_dashboard)]):
    if user.rol != "DIRECTOR" or user.alcance_datos != "GLOBAL" or not user.permisos.ver_respuesta:
        raise HTTPException(status_code=403, detail="Este análisis está disponible para el director")


router = APIRouter(
    prefix="/api/analisis-dimensionales/sesiones",
    tags=["Análisis dimensional · Sesiones"],
    dependencies=[Depends(require_session_analysis)],
)


def week_monday(day: date) -> date:
    return day - timedelta(days=day.weekday())


def scoped_fact(scope: SessionScope, *axes: LevelColumns, omit: str | None = None,
                table: Literal["HechoSesiones", "HechoAdherencia", "HechoEvaluacionCmaiCsdd", "HechoEvaluacionCognitiva",
                               "HechoAgitacionPorTurno"] = "HechoSesiones"):
    dimensions = {axis.dimension for axis in axes}
    conditions = []
    params = []
    if not scope.todo_periodo:
        dimensions.add("t")
        conditions.append("t.idTiempo BETWEEN ? AND ?")
        if table == "HechoAdherencia":
            # Igual que K4 del tablero: entran las semanas ISO que se superponen con el periodo,
            # identificadas por su lunes.
            params.extend((week_monday(scope.desde), week_monday(scope.hasta)))
        else:
            params.extend((scope.desde, scope.hasta))
    if scope.escenario != "AMBOS":
        dimensions.add("p")
        conditions.append("p.Escenario=?")
        params.append(scope.escenario)
    if scope.poblacion == "incluidos":
        dimensions.add("p")
        conditions.append("p.Inclusion=N'Incluido'")
    filters = {}
    for item in scope.filtro:
        name, _, value = item.partition(":")
        if name != omit:
            filters.setdefault(name, []).append(value)
    for name, selected in filters.items():
        level_columns = scope.filter_levels[name]
        dimensions.add(level_columns.dimension)
        placeholders = ",".join("?" for _ in selected)
        conditions.append(f"{level_columns.value} IN ({placeholders})")
        params.extend(selected)
    joins = "\n".join(f"JOIN dbo.{dimension} {alias} ON {alias}.{key}=h.{key}"
                      for alias, (dimension, key) in DIMENSIONS.items() if alias in dimensions)
    return f"FROM dbo.{table} h\n{joins}\nWHERE " + (" AND ".join(conditions) or "1=1"), params


def query_datamart(sql: str, params, *, analysis="sesiones"):
    try:
        with datamart_connection() as conn:
            return fetch_all(conn, sql, params)
    except DB_ERRORS as exc:
        logger.warning("No se pudo consultar el análisis de %s (SQLSTATE %s)", analysis, sqlstate(exc))
        raise HTTPException(status_code=503, detail=f"No se pudo consultar el análisis de {analysis}") from exc


def member_catalog(fact, params, axis: LevelColumns, search, offset):
    table, _ = DIMENSIONS[axis.dimension]
    return f"""
        WITH catalogo AS (
            SELECT {axis.value} AS valor, MIN({axis.label}) AS etiqueta
            FROM dbo.{table} {axis.dimension}
            WHERE (?=N'' OR CHARINDEX(?, {axis.label}) > 0)
            GROUP BY {axis.value}
            ORDER BY etiqueta, valor
            OFFSET ? ROWS FETCH NEXT {VALUES_PER_PAGE + 1} ROWS ONLY
        ), disponibles AS (
            SELECT {axis.value} AS valor
            {fact} AND {axis.value} IN (SELECT valor FROM catalogo)
            GROUP BY {axis.value}
        )
        SELECT catalogo.valor, catalogo.etiqueta,
               CONVERT(bit, CASE WHEN disponibles.valor IS NULL THEN 0 ELSE 1 END) AS disponible
        FROM catalogo LEFT JOIN disponibles ON disponibles.valor=catalogo.valor
        ORDER BY catalogo.etiqueta, catalogo.valor
        OPTION (MAXDOP 1)
    """, (search, search, offset, *params)


@router.get("/valores")
def session_values(scope: Annotated[SessionValues, Query()]):
    axis = LEVELS[scope.nivel]
    value, label = axis.value, axis.label
    fact, params = scoped_fact(scope, axis, omit=scope.nivel)
    search = scope.buscar.strip()
    offset = (scope.pagina - 1) * VALUES_PER_PAGE
    if scope.catalogo:
        rows = query_datamart(*member_catalog(fact, params, axis, search, offset))
        return {"valores": rows[:VALUES_PER_PAGE], "hay_mas": len(rows) > VALUES_PER_PAGE}
    rows = query_datamart(f"""
        SELECT {value} AS valor, MIN({label}) AS etiqueta
        {fact}
          AND (?=N'' OR CHARINDEX(?, {label}) > 0)
        GROUP BY {value}
        ORDER BY etiqueta, valor
        OFFSET ? ROWS FETCH NEXT {VALUES_PER_PAGE + 1} ROWS ONLY
        OPTION (MAXDOP 1)
    """, (*params, search, search, offset))
    return {"valores": rows[:VALUES_PER_PAGE], "hay_mas": len(rows) > VALUES_PER_PAGE}


@router.get("")
def session_analysis(scope: Annotated[SessionAnalysis, Query()]):
    row_axis = LEVELS[scope.filas]
    column_axis = LEVELS.get(scope.columnas, TOTAL_COLUMN)
    fact, params = scoped_fact(scope, row_axis, column_axis)
    fact_columns = ", ".join(f"h.{column} AS {alias}" for alias, column in MEASURES.items())
    sums = ", ".join(f"SUM({alias}) AS {alias}" for alias in MEASURES)
    measures = ", ".join(MEASURES)
    empty_measures = ", ".join("NULL" for _ in MEASURES)
    row_from, row_to = (scope.pagina_filas - 1) * ROWS_PER_PAGE + 1, scope.pagina_filas * ROWS_PER_PAGE
    col_from, col_to = (scope.pagina_columnas - 1) * COLUMNS_PER_PAGE + 1, scope.pagina_columnas * COLUMNS_PER_PAGE

    # Primero agrega el hecho. Después pagina los miembros de cada eje para
    # buscar solo las celdas visibles, incluidos los cruces dispersos.
    rows = query_datamart(f"""
        SET NOCOUNT ON;
        WITH datos AS (
            SELECT {row_axis.value} AS fila, {row_axis.label} AS etiqueta_fila,
                   {column_axis.value} AS columna, {column_axis.label} AS etiqueta_columna, {fact_columns}
            {fact}
        )
        SELECT fila, columna, MIN(etiqueta_fila) AS etiqueta_fila,
               MIN(etiqueta_columna) AS etiqueta_columna, GROUPING(fila) AS es_total, {sums}
        INTO #analisis_sesiones
        FROM datos
        GROUP BY GROUPING SETS ((fila, columna), ())
        OPTION (MAXDOP 2);

        SELECT fila, MIN(etiqueta_fila) AS etiqueta,
               ROW_NUMBER() OVER (ORDER BY MIN(etiqueta_fila), fila) AS posicion
        INTO #filas_sesiones
        FROM #analisis_sesiones WHERE es_total=0 GROUP BY fila;

        SELECT columna, MIN(etiqueta_columna) AS etiqueta,
               ROW_NUMBER() OVER (ORDER BY MIN(etiqueta_columna), columna) AS posicion
        INTO #columnas_sesiones
        FROM #analisis_sesiones WHERE es_total=0 GROUP BY columna;

        WITH filas AS (SELECT * FROM #filas_sesiones WHERE posicion BETWEEN ? AND ?),
             columnas AS (SELECT * FROM #columnas_sesiones WHERE posicion BETWEEN ? AND ?)
        SELECT 0 AS tipo, fila, columna, NULL AS etiqueta, 0 AS posicion,
               (SELECT COUNT_BIG(*) FROM #filas_sesiones) AS total_filas,
               (SELECT COUNT_BIG(*) FROM #columnas_sesiones) AS total_columnas, {measures}
        FROM #analisis_sesiones WHERE es_total=1
        UNION ALL
        SELECT 1, fila, NULL, etiqueta, posicion, NULL, NULL, {empty_measures} FROM filas
        UNION ALL
        SELECT 2, NULL, columna, etiqueta, posicion, NULL, NULL, {empty_measures} FROM columnas
        UNION ALL
        SELECT 3, a.fila, a.columna, NULL, 0, NULL, NULL, {measures}
        FROM #analisis_sesiones a
        JOIN filas f ON f.fila=a.fila JOIN columnas c ON c.columna=a.columna
        WHERE a.es_total=0
        ORDER BY tipo, posicion;
    """, (*params, row_from, row_to, col_from, col_to))

    total = rows[0] if rows else {**dict.fromkeys(MEASURES), "total_filas": 0, "total_columnas": 0}
    return {
        "total": {key: total[key] for key in MEASURES},
        "filas": [{"valor": row["fila"], "etiqueta": row["etiqueta"]} for row in rows if row["tipo"] == 1],
        "columnas": [{"valor": row["columna"], "etiqueta": row["etiqueta"]} for row in rows if row["tipo"] == 2],
        "celdas": [{"fila": row["fila"], "columna": row["columna"],
                    "medidas": {key: row[key] for key in MEASURES}} for row in rows if row["tipo"] == 3],
        "paginas_filas": (total["total_filas"] + ROWS_PER_PAGE - 1) // ROWS_PER_PAGE,
        "paginas_columnas": (total["total_columnas"] + COLUMNS_PER_PAGE - 1) // COLUMNS_PER_PAGE,
    }
