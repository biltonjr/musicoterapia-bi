"""Consultas parametrizadas de los indicadores dimensionales."""

CDR_FILTER = "(? = N'ALL' OR (? = N'NULL' AND p.CdrInicial IS NULL) OR p.CdrInicial = ?)"

SCENARIOS = """
SELECT Escenario AS escenario, COUNT_BIG(*) AS pacientes,
       SUM(CASE WHEN Inclusion=N'Incluido' THEN 1 ELSE 0 END) AS incluidos
FROM dbo.DimPaciente
GROUP BY Escenario
ORDER BY Escenario
"""

SCENARIOS_BY_LEVEL = f"""
SELECT p.Escenario AS escenario, COUNT_BIG(*) AS pacientes,
       SUM(CASE WHEN p.Inclusion=N'Incluido' THEN 1 ELSE 0 END) AS incluidos
FROM dbo.DimPaciente p
WHERE {CDR_FILTER}
GROUP BY p.Escenario
ORDER BY p.Escenario
"""

# Los hechos reparten cada participación, evaluación o turno entre varias filas con un peso.
# Las sumas por paciente y día vuelven a ser enteras; ROUND quita el residuo decimal del reparto.
RESPONSE_SUMS = """
       CAST(ROUND(SUM(h.ParticipacionesPositivas),0) AS bigint) AS positivas,
       CAST(ROUND(SUM(h.ParticipacionesValoradas-h.ParticipacionesPositivas),0) AS bigint) AS no_positivas,
       CAST(ROUND(SUM(h.MinutosHastaPrimeraRespuesta),2) AS decimal(19,2)) AS minutos_respuesta,
       CAST(ROUND(SUM(h.SesionesConRespuesta),0) AS bigint) AS con_respuesta,
       CAST(ROUND(SUM(h.SesionesConRespuesta),0) AS bigint) AS respuestas_observadas,
       CAST(ROUND(SUM(h.SesionesSinRespuesta),0) AS bigint) AS sin_respuesta
"""

MONTHLY_RESPONSE = f"""
SELECT t.Mes AS mes,{RESPONSE_SUMS}FROM dbo.HechoSesiones h
JOIN dbo.DimPaciente p ON p.KeyPaciente=h.KeyPaciente
JOIN dbo.DimTiempo t ON t.KeyTiempo=h.KeyTiempo
JOIN dbo.DimCuidador c ON c.KeyCuidador=h.KeyCuidador
WHERE p.Escenario=? AND (?=0 OR p.Inclusion=N'Incluido')
  AND t.idTiempo BETWEEN ? AND ? AND {CDR_FILTER} AND (?=0 OR c.idUsuarioSistema=?)
GROUP BY t.Mes
ORDER BY t.Mes
OPTION (MAXDOP 1)
"""


def paired_scores(where: str, extra_select: str = "", extra_group: str = "") -> str:
    """K2/K3 por periodo. Solo entran pacientes con par basal-seguimiento en el hecho
    (ParesValidos > 0, es decir, con evaluación INICIAL); su primera evaluación es la INICIAL
    y el seguimiento es la última evaluación posterior dentro del periodo."""
    return f"""
WITH dias AS (
    SELECT h.KeyPaciente,{extra_select} t.idTiempo AS fecha,
           SUM(h.PuntajeCmai) pc, SUM(h.EvaluacionesConCmai) nc,
           SUM(h.PuntajeCsdd) ps, SUM(h.EvaluacionesConCsdd) ns,
           SUM(SUM(h.ParesValidosCmai)) OVER (PARTITION BY h.KeyPaciente) con_par_cmai,
           SUM(SUM(h.ParesValidosCsdd)) OVER (PARTITION BY h.KeyPaciente) con_par_csdd
    FROM dbo.HechoEvaluacionCmaiCsdd h
    JOIN dbo.DimPaciente p ON p.KeyPaciente=h.KeyPaciente
    JOIN dbo.DimTiempo t ON t.KeyTiempo=h.KeyTiempo
    WHERE {where}
    GROUP BY h.KeyPaciente,{extra_group} t.idTiempo
), puntajes AS (
    SELECT KeyPaciente,{extra_group} fecha, 'CMAI' AS Instrumento, ROUND(pc/nc,2) AS Puntaje FROM dias WHERE nc>0.5 AND con_par_cmai>0.5
    UNION ALL
    SELECT KeyPaciente,{extra_group} fecha, 'CSDD', ROUND(ps/ns,2) FROM dias WHERE ns>0.5 AND con_par_csdd>0.5
), basales AS (
    SELECT *, FIRST_VALUE(Puntaje) OVER (PARTITION BY KeyPaciente,Instrumento ORDER BY fecha) basal,
              MIN(fecha) OVER (PARTITION BY KeyPaciente,Instrumento) fecha_basal
    FROM puntajes
), seguimientos AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY KeyPaciente,Instrumento ORDER BY fecha DESC) orden
    FROM basales
    WHERE fecha>fecha_basal AND fecha BETWEEN ? AND ?
)"""


PAIRED_SCORES = paired_scores(f"p.Escenario=? AND (?=0 OR p.Inclusion=N'Incluido') AND {CDR_FILTER}") + """
SELECT Instrumento AS instrumento, COUNT_BIG(*) AS pares, AVG(basal-Puntaje) AS reduccion,
       AVG(CAST(basal AS decimal(19,6))) AS promedio_basal,
       AVG(CAST(Puntaje AS decimal(19,6))) AS promedio_seguimiento,
       SUM(CAST(basal AS decimal(19,6))) AS suma_basal,
       SUM(CAST(Puntaje AS decimal(19,6))) AS suma_seguimiento,
       SUM(CAST(basal-Puntaje AS decimal(19,6))) AS suma_reduccion,
       SUM(CASE WHEN basal-Puntaje>=6 THEN 1 ELSE 0 END) AS respondedores,
       SUM(CASE WHEN basal>10 THEN 1 ELSE 0 END) AS basales_sobre_corte,
       SUM(CASE WHEN basal>10 AND Puntaje<=10 THEN 1 ELSE 0 END) AS cruces_corte
FROM seguimientos
WHERE orden=1
GROUP BY Instrumento
OPTION (MAXDOP 1)
"""

ADHERENCE = f"""
SELECT COALESCE(SUM(h.PacientesEnIntervencion),0) AS paciente_semanas,
       COALESCE(SUM(h.PacientesQueCumplenDosis),0) AS cumplen
FROM dbo.HechoAdherencia h
JOIN dbo.DimPaciente p ON p.KeyPaciente=h.KeyPaciente
JOIN dbo.DimTiempo t ON t.KeyTiempo=h.KeyTiempo
WHERE p.Escenario=? AND (?=0 OR p.Inclusion=N'Incluido')
  AND t.idTiempo BETWEEN ? AND ? AND {CDR_FILTER}
OPTION (MAXDOP 1)
"""

MMSE_DAYS = """
    SELECT h.KeyPaciente,{extra} t.idTiempo,
           CAST(ROUND(SUM(h.PuntajeMmse)/SUM(h.EvaluacionesConMmse),2) AS decimal(9,2)) AS Puntaje
    FROM dbo.HechoEvaluacionCognitiva h
    JOIN dbo.DimPaciente p ON p.KeyPaciente=h.KeyPaciente
    JOIN dbo.DimTiempo t ON t.KeyTiempo=h.KeyTiempo
    WHERE p.Escenario=? AND (?=0 OR p.Inclusion=N'Incluido') AND t.idTiempo BETWEEN ? AND ?{where}
    GROUP BY h.KeyPaciente,{extra} t.idTiempo
    HAVING SUM(h.EvaluacionesConMmse)>0.5
"""

MMSE = f"""
WITH dias AS ({MMSE_DAYS.format(extra="", where=" AND " + CDR_FILTER)}), puntajes AS (
    SELECT Puntaje,idTiempo,
           FIRST_VALUE(Puntaje) OVER (PARTITION BY KeyPaciente ORDER BY idTiempo) primero,
           MIN(idTiempo) OVER (PARTITION BY KeyPaciente) fecha_primera,
           ROW_NUMBER() OVER (PARTITION BY KeyPaciente ORDER BY idTiempo DESC) orden
    FROM dias
)
SELECT COUNT_BIG(*) AS pacientes, AVG(Puntaje) AS promedio,
       SUM(CAST(Puntaje AS decimal(19,6))) AS suma_puntaje,
       AVG(CASE WHEN idTiempo>fecha_primera THEN Puntaje-primero END) AS variacion,
       SUM(CASE WHEN idTiempo>fecha_primera THEN CAST(Puntaje-primero AS decimal(19,6)) END) AS suma_variacion,
       AVG(CASE WHEN idTiempo>fecha_primera THEN CAST(primero AS decimal(19,6)) END) AS promedio_inicial,
       COUNT_BIG(CASE WHEN idTiempo>fecha_primera THEN 1 END) AS pacientes_con_variacion
FROM puntajes
WHERE orden=1
OPTION (MAXDOP 1)
"""

AGITATION_QUARTERS = """
    SELECT h.KeyPaciente,DATETRUNC(quarter,t.idTiempo) trimestre,
           ROUND(SUM(h.EpisodiosAgitacion),0) episodios,
           ROUND(SUM(h.TurnosObservadosValidos),0) turnos
    FROM dbo.HechoAgitacionPorTurno h
    JOIN dbo.DimPaciente p ON p.KeyPaciente=h.KeyPaciente
    JOIN dbo.DimTiempo t ON t.KeyTiempo=h.KeyTiempo
    JOIN dbo.DimCuidador c ON c.KeyCuidador=h.KeyCuidador
    WHERE p.Escenario=? AND (?=0 OR p.Inclusion=N'Incluido')
      AND t.idTiempo BETWEEN ? AND ?{where} AND (?=0 OR c.idUsuarioSistema=?)
    GROUP BY h.KeyPaciente,DATETRUNC(quarter,t.idTiempo)
    HAVING ROUND(SUM(h.TurnosObservadosValidos),0)>0
"""

AGITATION = f"""
WITH sumas AS ({AGITATION_QUARTERS.format(where=" AND " + CDR_FILTER)}), trimestres AS (
    SELECT *, CAST(episodios AS decimal(19,9))/turnos tasa FROM sumas
), extremos AS (
    SELECT *, MIN(trimestre) OVER (PARTITION BY KeyPaciente) primero,
              MAX(trimestre) OVER (PARTITION BY KeyPaciente) ultimo
    FROM trimestres
), tasas AS (
    SELECT KeyPaciente,
           MAX(CASE WHEN trimestre=primero THEN tasa END) inicial,
           MAX(CASE WHEN trimestre=ultimo THEN tasa END) reciente,
           MAX(CASE WHEN trimestre=primero THEN episodios END) ep_inicial,
           MAX(CASE WHEN trimestre=primero THEN turnos END) tur_inicial,
           MAX(CASE WHEN trimestre=ultimo THEN episodios END) ep_reciente,
           MAX(CASE WHEN trimestre=ultimo THEN turnos END) tur_reciente,
           SUM(turnos) turnos
    FROM extremos
    WHERE primero<>ultimo AND trimestre IN (primero,ultimo)
    GROUP BY KeyPaciente
)
SELECT COUNT_BIG(*) AS pacientes_comparables, AVG(inicial) AS tasa_inicial,
       AVG(reciente) AS tasa_reciente, SUM(inicial-reciente) AS suma_reduccion,
       AVG(inicial-reciente) AS reduccion,
       CAST(COALESCE(SUM(turnos),0) AS bigint) AS turnos_comparados,
       CAST(COALESCE(SUM(ep_inicial),0) AS bigint) AS episodios_inicial,
       CAST(COALESCE(SUM(tur_inicial),0) AS bigint) AS turnos_inicial,
       CAST(COALESCE(SUM(ep_reciente),0) AS bigint) AS episodios_reciente,
       CAST(COALESCE(SUM(tur_reciente),0) AS bigint) AS turnos_reciente
FROM tasas
OPTION (MAXDOP 1)
"""

# Consultas agrupadas por nivel de Alzheimer (DimPaciente.CdrInicial)

LEVEL_COUNTS = """
SELECT p.CdrInicial AS cdr, COUNT_BIG(*) AS pacientes
FROM dbo.DimPaciente p
WHERE p.Escenario=? AND (?=0 OR p.Inclusion=N'Incluido')
GROUP BY p.CdrInicial
"""

LEVEL_RESPONSE = f"""
SELECT p.CdrInicial AS cdr,{RESPONSE_SUMS}FROM dbo.HechoSesiones h
JOIN dbo.DimPaciente p ON p.KeyPaciente=h.KeyPaciente
JOIN dbo.DimTiempo t ON t.KeyTiempo=h.KeyTiempo
JOIN dbo.DimCuidador c ON c.KeyCuidador=h.KeyCuidador
WHERE p.Escenario=? AND (?=0 OR p.Inclusion=N'Incluido')
  AND t.idTiempo BETWEEN ? AND ? AND (?=0 OR c.idUsuarioSistema=?)
GROUP BY p.CdrInicial
OPTION (MAXDOP 1)
"""

LEVEL_PAIRED_SCORES = paired_scores("p.Escenario=? AND (?=0 OR p.Inclusion=N'Incluido')",
                                    " p.CdrInicial,", " CdrInicial,").replace("h.KeyPaciente, CdrInicial,", "h.KeyPaciente, p.CdrInicial,") + """
SELECT CdrInicial AS cdr, Instrumento AS instrumento,
       COUNT_BIG(*) AS pares, AVG(basal-Puntaje) AS reduccion
FROM seguimientos
WHERE orden=1
GROUP BY CdrInicial, Instrumento
OPTION (MAXDOP 1)
"""

LEVEL_ADHERENCE = """
SELECT p.CdrInicial AS cdr,
       COALESCE(SUM(h.PacientesEnIntervencion),0) AS paciente_semanas,
       COALESCE(SUM(h.PacientesQueCumplenDosis),0) AS cumplen
FROM dbo.HechoAdherencia h
JOIN dbo.DimPaciente p ON p.KeyPaciente=h.KeyPaciente
JOIN dbo.DimTiempo t ON t.KeyTiempo=h.KeyTiempo
WHERE p.Escenario=? AND (?=0 OR p.Inclusion=N'Incluido') AND t.idTiempo BETWEEN ? AND ?
GROUP BY p.CdrInicial
OPTION (MAXDOP 1)
"""

LEVEL_MMSE = f"""
WITH dias AS ({MMSE_DAYS.format(extra=" p.CdrInicial,", where="")}), puntajes AS (
    SELECT CdrInicial, Puntaje,
           ROW_NUMBER() OVER (PARTITION BY KeyPaciente ORDER BY idTiempo DESC) orden
    FROM dias
)
SELECT CdrInicial AS cdr, COUNT_BIG(*) AS pacientes, AVG(Puntaje) AS promedio
FROM puntajes
WHERE orden=1
GROUP BY CdrInicial
OPTION (MAXDOP 1)
"""

LEVEL_AGITATION = f"""
WITH sumas AS ({AGITATION_QUARTERS.format(where="")}), trimestres AS (
    SELECT *, CAST(episodios AS decimal(19,9))/turnos tasa FROM sumas
), extremos AS (
    SELECT *, MIN(trimestre) OVER (PARTITION BY KeyPaciente) primero,
              MAX(trimestre) OVER (PARTITION BY KeyPaciente) ultimo
    FROM trimestres
), tasas AS (
    SELECT KeyPaciente,
           MAX(CASE WHEN trimestre=primero THEN tasa END) inicial,
           MAX(CASE WHEN trimestre=ultimo THEN tasa END) reciente
    FROM extremos
    WHERE primero<>ultimo AND trimestre IN (primero, ultimo)
    GROUP BY KeyPaciente
)
SELECT p.CdrInicial AS cdr, COUNT_BIG(*) AS pacientes_comparables, AVG(r.inicial-r.reciente) AS reduccion
FROM tasas r
JOIN dbo.DimPaciente p ON p.KeyPaciente=r.KeyPaciente
GROUP BY p.CdrInicial
OPTION (MAXDOP 1)
"""
