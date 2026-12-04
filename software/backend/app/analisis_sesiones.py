"""Exploración del hecho de sesiones por los niveles del informe."""

import logging
from datetime import date
from typing import Annotated, Literal, NamedTuple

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


def level(column: str, label: str | None = None) -> LevelColumns:
    value = f"COALESCE(CONVERT(nvarchar(1000), {column}), N'__sin_dato__')"
    text = f"COALESCE(CONVERT(nvarchar(1000), {label or column}), N'Sin dato')"
    return LevelColumns(value, text)


LEVELS: dict[Level, LevelColumns] = {
    "paciente": level("p.idPaciente", "p.CodigoPaciente"),
    "sexo": level("p.Sexo"),
    "edad": level("p.EdadPrimeraVisita"),
    "grupo_edad": level("p.GrupoEdad"),
    "etapa": level("p.EtapaCognitiva"),
    "cdr": level("p.CdrInicial", "CASE WHEN p.CdrInicial IS NULL THEN N'Sin CDR' "
                 "WHEN p.CdrInicial=0.5 THEN N'CDR 0,5' "
                 "ELSE CONCAT(N'CDR ', CONVERT(int, p.CdrInicial)) END"),
    "diagnostico": level("p.Diagnostico"),
    "medicacion": level("p.TomaMedicacion"),
    "centro": level("p.CentroAtencion"),
    "escenario": level("p.Escenario", "CASE p.Escenario WHEN N'HIBRIDO' THEN N'Híbrido' ELSE N'Sintético IA' END"),
    "inclusion": level("p.Inclusion"),
    "fecha": level("CONVERT(char(10), t.idTiempo, 23)"),
    "semana_iso": level("t.SemanaIso"),
    "anio_iso": level("t.AnioIso"),
    "mes": level("t.Mes"),
    "trimestre": level("t.Trimestre"),
    "anio": level("t.Anio"),
    "pista": level("m.idCancion", "CASE WHEN m.idCancion=0 THEN m.Pista ELSE CONCAT(m.Pista, N' · ', m.Artista) END"),
    "lista": level("m.idListaReproduccion", "CASE WHEN m.idListaReproduccion=0 THEN N'Sin lista documentada' ELSE m.ListaReproduccion END"),
    "artista": level("m.Artista"),
    "genero": level("m.Genero"),
    "publicacion": level("m.AnioPublicacion"),
    "decada": level("NULLIF(m.Decada, N's')"),
    "actividad": level("i.Actividad"),
    "modalidad": level("i.Modalidad"),
    "responsable": level("c.idUsuarioSistema", "c.CodigoResponsable"),
    "rol": level("c.Rol"),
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

JOINS = """
FROM dbo.HechoSesiones h
JOIN dbo.DimPaciente p ON p.KeyPaciente=h.KeyPaciente
JOIN dbo.DimTiempo t ON t.KeyTiempo=h.KeyTiempo
JOIN dbo.DimMusica m ON m.KeyMusica=h.KeyMusica
JOIN dbo.DimIntervencion i ON i.KeyIntervencion=h.KeyIntervencion
JOIN dbo.DimCuidador c ON c.KeyCuidador=h.KeyCuidador
"""


class SessionScope(BaseModel):
    escenario: Literal["HIBRIDO", "SINTETICO_IA", "AMBOS"] = "HIBRIDO"
    poblacion: Literal["incluidos", "todos"] = "incluidos"
    desde: date = date(2022, 1, 1)
    hasta: date = date(2024, 12, 31)
    filtro: list[Annotated[str, Field(max_length=1024)]] = Field(default_factory=list, max_length=len(LEVELS))

    @model_validator(mode="after")
    def validate_scope(self):
        if self.desde > self.hasta or (self.hasta - self.desde).days > 3660:
            raise ValueError("Selecciona un periodo válido de hasta diez años")
        seen = set()
        for item in self.filtro:
            name, separator, value = item.partition(":")
            if not separator or not value or name not in LEVELS or name in seen:
                raise ValueError("Cada filtro debe tener un nivel válido y un valor único")
            seen.add(name)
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


def require_session_analysis(user: Annotated[UserProfile, Depends(require_dashboard)]):
    if user.rol != "DIRECTOR" or user.alcance_datos != "GLOBAL" or not user.permisos.ver_respuesta:
        raise HTTPException(status_code=403, detail="Este análisis está disponible para el director")


router = APIRouter(
    prefix="/api/analisis-dimensionales/sesiones",
    tags=["Análisis dimensional · Sesiones"],
    dependencies=[Depends(require_session_analysis)],
)


def where_clause(scope: SessionScope, omit: Level | None = None):
    conditions = ["t.idTiempo BETWEEN ? AND ?"]
    params = [scope.desde, scope.hasta]
    if scope.escenario != "AMBOS":
        conditions.append("p.Escenario=?")
        params.append(scope.escenario)
    if scope.poblacion == "incluidos":
        conditions.append("p.Inclusion=N'Incluido'")
    for item in scope.filtro:
        name, _, value = item.partition(":")
        if name != omit:
            conditions.append(f"{LEVELS[name].value}=?")
            params.append(value)
    return "WHERE " + " AND ".join(conditions), params


def query_datamart(sql: str, params):
    try:
        with datamart_connection() as conn:
            return fetch_all(conn, sql, params)
    except DB_ERRORS as exc:
        logger.warning("No se pudo consultar el análisis de sesiones (SQLSTATE %s)", sqlstate(exc))
        raise HTTPException(status_code=503, detail="No se pudo consultar el análisis de sesiones") from exc


@router.get("/valores")
def session_values(scope: Annotated[SessionValues, Query()]):
    value, label = LEVELS[scope.nivel]
    where, params = where_clause(scope, omit=scope.nivel)
    rows = query_datamart(f"""
        SELECT {value} AS valor, MIN({label}) AS etiqueta
        {JOINS} {where}
          AND (?=N'' OR CHARINDEX(?, {label}) > 0)
        GROUP BY {value}
        ORDER BY etiqueta, valor
        OFFSET ? ROWS FETCH NEXT {VALUES_PER_PAGE + 1} ROWS ONLY
        OPTION (MAXDOP 1)
    """, (*params, scope.buscar.strip(), scope.buscar.strip(), (scope.pagina - 1) * VALUES_PER_PAGE))
    return {"valores": rows[:VALUES_PER_PAGE], "hay_mas": len(rows) > VALUES_PER_PAGE}


def visible(index: int, page: int, size: int) -> bool:
    return (page - 1) * size < index <= page * size


@router.get("")
def session_analysis(scope: Annotated[SessionAnalysis, Query()]):
    row_value, row_label = LEVELS[scope.filas]
    column_value, column_label = LEVELS.get(scope.columnas, LevelColumns("N'total'", "N'Total'"))
    where, params = where_clause(scope)
    fact_columns = ", ".join(f"h.{column} AS {alias}" for alias, column in MEASURES.items())
    sums = ", ".join(f"SUM({alias}) AS {alias}" for alias in MEASURES)
    row_from, row_to = (scope.pagina_filas - 1) * ROWS_PER_PAGE + 1, scope.pagina_filas * ROWS_PER_PAGE
    col_from, col_to = (scope.pagina_columnas - 1) * COLUMNS_PER_PAGE + 1, scope.pagina_columnas * COLUMNS_PER_PAGE

    rows = query_datamart(f"""
        WITH datos AS (
            SELECT {row_value} AS fila, {row_label} AS etiqueta_fila,
                   {column_value} AS columna, {column_label} AS etiqueta_columna, {fact_columns}
            {JOINS} {where}
        ), grupos AS (
            SELECT fila, columna, MIN(etiqueta_fila) AS etiqueta_fila,
                   MIN(etiqueta_columna) AS etiqueta_columna, GROUPING(fila) AS es_total, {sums}
            FROM datos
            GROUP BY GROUPING SETS ((fila, columna), ())
        ), orden AS (
            SELECT *,
                   DENSE_RANK() OVER (PARTITION BY es_total ORDER BY etiqueta_fila, fila) AS pos_fila,
                   DENSE_RANK() OVER (PARTITION BY es_total ORDER BY etiqueta_columna, columna) AS pos_columna,
                   ROW_NUMBER() OVER (PARTITION BY fila ORDER BY columna) AS primera_columna,
                   ROW_NUMBER() OVER (PARTITION BY columna ORDER BY fila) AS primera_fila
            FROM grupos
        ), paginado AS (
            SELECT *,
                   MAX(CASE WHEN es_total=0 THEN pos_fila ELSE 0 END) OVER () AS total_filas,
                   MAX(CASE WHEN es_total=0 THEN pos_columna ELSE 0 END) OVER () AS total_columnas
            FROM orden
        )
        SELECT * FROM paginado
        WHERE es_total=1
           OR (pos_fila BETWEEN ? AND ? AND (pos_columna BETWEEN ? AND ? OR primera_columna=1))
           OR (pos_columna BETWEEN ? AND ? AND primera_fila=1)
        ORDER BY es_total DESC, pos_fila, pos_columna
        OPTION (MAXDOP 1)
    """, (*params, row_from, row_to, col_from, col_to, col_from, col_to))

    total = rows[0] if rows else {**dict.fromkeys(MEASURES), "total_filas": 0, "total_columnas": 0}
    row_headers, column_headers, cells = {}, {}, []
    for group in rows[1:]:
        row_index = group["pos_fila"]
        column_index = group["pos_columna"]
        has_row = visible(row_index, scope.pagina_filas, ROWS_PER_PAGE)
        has_column = visible(column_index, scope.pagina_columnas, COLUMNS_PER_PAGE)
        if has_row:
            row_headers[row_index] = {"valor": group["fila"], "etiqueta": group["etiqueta_fila"]}
        if has_column:
            column_headers[column_index] = {"valor": group["columna"], "etiqueta": group["etiqueta_columna"]}
        if has_row and has_column:
            cells.append({"fila": group["fila"], "columna": group["columna"],
                          "medidas": {key: group[key] for key in MEASURES}})

    return {
        "total": {key: total[key] for key in MEASURES},
        "filas": [row_headers[index] for index in sorted(row_headers)],
        "columnas": [column_headers[index] for index in sorted(column_headers)],
        "celdas": cells,
        "paginas_filas": (total["total_filas"] + ROWS_PER_PAGE - 1) // ROWS_PER_PAGE,
        "paginas_columnas": (total["total_columnas"] + COLUMNS_PER_PAGE - 1) // COLUMNS_PER_PAGE,
    }
