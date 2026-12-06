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

MONTHLY_RESPONSE = f"""
SELECT t.Mes AS mes, SUM(h.Positivas) AS positivas, SUM(h.Neutras) AS neutras,
       SUM(h.Negativas) AS negativas, SUM(h.MinutosRespuesta) AS minutos_respuesta,
       SUM(h.ConRespuesta) AS con_respuesta, SUM(h.RespuestasObservadas) AS respuestas_observadas,
       SUM(h.SinRespuesta) AS sin_respuesta
FROM dbo.HechoRespuestaDiaria h
JOIN dbo.DimPaciente p ON p.KeyPaciente=h.KeyPaciente
JOIN dbo.DimTiempo t ON t.KeyTiempo=h.KeyTiempo
JOIN dbo.DimCuidador c ON c.KeyCuidador=h.KeyCuidador
WHERE p.Escenario=? AND (?=0 OR p.Inclusion=N'Incluido')
  AND t.idTiempo BETWEEN ? AND ? AND {CDR_FILTER} AND (?=0 OR c.idUsuarioSistema=?)
GROUP BY t.Mes
ORDER BY t.Mes
OPTION (MAXDOP 1, MAX_GRANT_PERCENT=1)
"""

PAIRED_SCORES = f"""
WITH seguimientos AS (
    SELECT h.KeyPaciente,h.Instrumento,h.FechaHora,h.Puntaje,
           ROW_NUMBER() OVER (PARTITION BY h.KeyPaciente,h.Instrumento
                              ORDER BY h.FechaHora DESC,h.IdEvaluacion DESC) orden
    FROM dbo.HechoPuntajeValido h
    JOIN dbo.DimPaciente p ON p.KeyPaciente=h.KeyPaciente
    JOIN dbo.DimTiempo t ON t.KeyTiempo=h.KeyTiempo
    WHERE p.Escenario=? AND (?=0 OR p.Inclusion=N'Incluido')
      AND t.idTiempo BETWEEN ? AND ? AND {CDR_FILTER}
      AND h.Instrumento IN('CMAI','CSDD') AND h.Momento='SEGUIMIENTO'
)
SELECT s.Instrumento AS instrumento, COUNT_BIG(*) AS pares, AVG(b.Puntaje-s.Puntaje) AS reduccion,
       AVG(CAST(b.Puntaje AS decimal(19,6))) AS promedio_basal,
       AVG(CAST(s.Puntaje AS decimal(19,6))) AS promedio_seguimiento,
       SUM(CAST(b.Puntaje AS decimal(19,6))) AS suma_basal,
       SUM(CAST(s.Puntaje AS decimal(19,6))) AS suma_seguimiento,
       SUM(CAST(b.Puntaje-s.Puntaje AS decimal(19,6))) AS suma_reduccion,
       SUM(CASE WHEN b.Puntaje-s.Puntaje>=6 THEN 1 ELSE 0 END) AS respondedores,
       SUM(CASE WHEN b.Puntaje>10 THEN 1 ELSE 0 END) AS basales_sobre_corte,
       SUM(CASE WHEN b.Puntaje>10 AND s.Puntaje<=10 THEN 1 ELSE 0 END) AS cruces_corte
FROM seguimientos s
CROSS APPLY (
    SELECT TOP (1) h.Puntaje
    FROM dbo.HechoPuntajeValido h
    WHERE h.KeyPaciente=s.KeyPaciente AND h.Instrumento=s.Instrumento
      AND h.Momento='INICIAL' AND h.FechaHora<s.FechaHora
    ORDER BY h.FechaHora,h.IdEvaluacion
) b
WHERE s.orden=1
GROUP BY s.Instrumento
OPTION (MAXDOP 1, MAX_GRANT_PERCENT=1)
"""

ADHERENCE = f"""
SELECT COALESCE(SUM(h.PacientesEnIntervencion),0) AS paciente_semanas,
       COALESCE(SUM(h.PacientesQueCumplenDosis),0) AS cumplen
FROM dbo.HechoAdherencia h
JOIN dbo.DimPaciente p ON p.KeyPaciente=h.KeyPaciente
JOIN dbo.DimTiempo t ON t.KeyTiempo=h.KeyTiempo
WHERE p.Escenario=? AND (?=0 OR p.Inclusion=N'Incluido')
  AND t.idTiempo BETWEEN ? AND ? AND {CDR_FILTER}
OPTION (MAXDOP 1, MAX_GRANT_PERCENT=1)
"""

MMSE = f"""
WITH puntajes AS (
    SELECT h.Puntaje,t.idTiempo,
           FIRST_VALUE(h.Puntaje) OVER (PARTITION BY h.KeyPaciente ORDER BY h.FechaHora,h.IdEvaluacion) primero,
           MIN(t.idTiempo) OVER (PARTITION BY h.KeyPaciente) fecha_primera,
           ROW_NUMBER() OVER (PARTITION BY h.KeyPaciente ORDER BY h.FechaHora DESC,h.IdEvaluacion DESC) orden
    FROM dbo.HechoPuntajeValido h
    JOIN dbo.DimPaciente p ON p.KeyPaciente=h.KeyPaciente
    JOIN dbo.DimTiempo t ON t.KeyTiempo=h.KeyTiempo
    WHERE p.Escenario=? AND (?=0 OR p.Inclusion=N'Incluido')
      AND t.idTiempo BETWEEN ? AND ? AND {CDR_FILTER} AND h.Instrumento='MMSE'
)
SELECT COUNT_BIG(*) AS pacientes, AVG(Puntaje) AS promedio,
       SUM(CAST(Puntaje AS decimal(19,6))) AS suma_puntaje,
       AVG(CASE WHEN idTiempo>fecha_primera THEN Puntaje-primero END) AS variacion,
       SUM(CASE WHEN idTiempo>fecha_primera THEN CAST(Puntaje-primero AS decimal(19,6)) END) AS suma_variacion,
       AVG(CASE WHEN idTiempo>fecha_primera THEN CAST(primero AS decimal(19,6)) END) AS promedio_inicial,
       COUNT_BIG(CASE WHEN idTiempo>fecha_primera THEN 1 END) AS pacientes_con_variacion
FROM puntajes
WHERE orden=1
OPTION (MAXDOP 1, MAX_GRANT_PERCENT=1)
"""

AGITATION = f"""
WITH trimestres AS (
    SELECT h.KeyPaciente,DATETRUNC(quarter,t.idTiempo) trimestre,
           CAST(SUM(h.Episodios) AS decimal(19,9))/SUM(h.TurnosValidos) tasa,
           SUM(h.Episodios) episodios,
           SUM(h.TurnosValidos) turnos
    FROM dbo.HechoTurnoDiario h
    JOIN dbo.DimPaciente p ON p.KeyPaciente=h.KeyPaciente
    JOIN dbo.DimTiempo t ON t.KeyTiempo=h.KeyTiempo
    JOIN dbo.DimCuidador c ON c.KeyCuidador=h.KeyCuidador
    WHERE p.Escenario=? AND (?=0 OR p.Inclusion=N'Incluido')
      AND t.idTiempo BETWEEN ? AND ? AND {CDR_FILTER} AND (?=0 OR c.idUsuarioSistema=?)
    GROUP BY h.KeyPaciente,DATETRUNC(quarter,t.idTiempo)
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
       COALESCE(SUM(turnos),0) AS turnos_comparados,
       COALESCE(SUM(ep_inicial),0) AS episodios_inicial,
       COALESCE(SUM(tur_inicial),0) AS turnos_inicial,
       COALESCE(SUM(ep_reciente),0) AS episodios_reciente,
       COALESCE(SUM(tur_reciente),0) AS turnos_reciente
FROM tasas
OPTION (MAXDOP 1, MAX_GRANT_PERCENT=1)
"""

# Consultas agrupadas por nivel de Alzheimer (DimPaciente.CdrInicial)

LEVEL_COUNTS = """
SELECT p.CdrInicial AS cdr, COUNT_BIG(*) AS pacientes
FROM dbo.DimPaciente p
WHERE p.Escenario=? AND (?=0 OR p.Inclusion=N'Incluido')
GROUP BY p.CdrInicial
"""

LEVEL_RESPONSE = """
SELECT p.CdrInicial AS cdr,
       SUM(h.Positivas) AS positivas, SUM(h.Neutras) AS neutras, SUM(h.Negativas) AS negativas,
       SUM(h.MinutosRespuesta) AS minutos_respuesta, SUM(h.ConRespuesta) AS con_respuesta,
       SUM(h.RespuestasObservadas) AS respuestas_observadas, SUM(h.SinRespuesta) AS sin_respuesta
FROM dbo.HechoRespuestaDiaria h
JOIN dbo.DimPaciente p ON p.KeyPaciente=h.KeyPaciente
JOIN dbo.DimTiempo t ON t.KeyTiempo=h.KeyTiempo
JOIN dbo.DimCuidador c ON c.KeyCuidador=h.KeyCuidador
WHERE p.Escenario=? AND (?=0 OR p.Inclusion=N'Incluido')
  AND t.idTiempo BETWEEN ? AND ? AND (?=0 OR c.idUsuarioSistema=?)
GROUP BY p.CdrInicial
OPTION (MAXDOP 1, MAX_GRANT_PERCENT=1)
"""

LEVEL_PAIRED_SCORES = """
WITH seguimientos AS (
    SELECT h.KeyPaciente, p.CdrInicial, h.Instrumento, h.FechaHora, h.Puntaje,
           ROW_NUMBER() OVER (PARTITION BY h.KeyPaciente, h.Instrumento
                              ORDER BY h.FechaHora DESC, h.IdEvaluacion DESC) orden
    FROM dbo.HechoPuntajeValido h
    JOIN dbo.DimPaciente p ON p.KeyPaciente=h.KeyPaciente
    JOIN dbo.DimTiempo t ON t.KeyTiempo=h.KeyTiempo
    WHERE p.Escenario=? AND (?=0 OR p.Inclusion=N'Incluido')
      AND t.idTiempo BETWEEN ? AND ? AND h.Instrumento IN('CMAI','CSDD') AND h.Momento='SEGUIMIENTO'
)
SELECT s.CdrInicial AS cdr, s.Instrumento AS instrumento,
       COUNT_BIG(*) AS pares, AVG(b.Puntaje-s.Puntaje) AS reduccion
FROM seguimientos s
CROSS APPLY (
    SELECT TOP (1) h.Puntaje
    FROM dbo.HechoPuntajeValido h
    WHERE h.KeyPaciente=s.KeyPaciente AND h.Instrumento=s.Instrumento
      AND h.Momento='INICIAL' AND h.FechaHora<s.FechaHora
    ORDER BY h.FechaHora, h.IdEvaluacion
) b
WHERE s.orden=1
GROUP BY s.CdrInicial, s.Instrumento
OPTION (MAXDOP 1, MAX_GRANT_PERCENT=1)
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
OPTION (MAXDOP 1, MAX_GRANT_PERCENT=1)
"""

LEVEL_MMSE = """
WITH puntajes AS (
    SELECT p.CdrInicial, h.Puntaje,
           ROW_NUMBER() OVER (PARTITION BY h.KeyPaciente ORDER BY h.FechaHora DESC, h.IdEvaluacion DESC) orden
    FROM dbo.HechoPuntajeValido h
    JOIN dbo.DimPaciente p ON p.KeyPaciente=h.KeyPaciente
    JOIN dbo.DimTiempo t ON t.KeyTiempo=h.KeyTiempo
    WHERE p.Escenario=? AND (?=0 OR p.Inclusion=N'Incluido')
      AND t.idTiempo BETWEEN ? AND ? AND h.Instrumento='MMSE'
)
SELECT CdrInicial AS cdr, COUNT_BIG(*) AS pacientes, AVG(Puntaje) AS promedio
FROM puntajes
WHERE orden=1
GROUP BY CdrInicial
OPTION (MAXDOP 1, MAX_GRANT_PERCENT=1)
"""

LEVEL_AGITATION = """
WITH trimestres AS (
    SELECT h.KeyPaciente, t.Trimestre AS trimestre,
           CAST(SUM(h.Episodios) AS decimal(19,9))/NULLIF(SUM(h.TurnosValidos), 0) tasa
    FROM dbo.HechoTurnoDiario h
    JOIN dbo.DimPaciente p ON p.KeyPaciente=h.KeyPaciente
    JOIN dbo.DimTiempo t ON t.KeyTiempo=h.KeyTiempo
    JOIN dbo.DimCuidador c ON c.KeyCuidador=h.KeyCuidador
    WHERE p.Escenario=? AND (?=0 OR p.Inclusion=N'Incluido')
      AND t.idTiempo BETWEEN ? AND ? AND (?=0 OR c.idUsuarioSistema=?)
    GROUP BY h.KeyPaciente, t.Trimestre
    HAVING SUM(h.TurnosValidos)>0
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
