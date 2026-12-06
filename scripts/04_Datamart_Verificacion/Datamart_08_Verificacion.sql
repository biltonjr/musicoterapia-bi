USE [Datamart_Musicoterapia_Alzheimer];
GO
-- Verificación: filas, KPI de los hechos frente a los hechos de la aplicación (07b), K7 por turno y reparto.

-- KPI desde los 5 hechos del datamart
CREATE OR ALTER VIEW dbo.v_ver_kpiSesiones AS
SELECT K1 = 100.0 * SUM(ParticipacionesPositivas) / NULLIF(SUM(ParticipacionesValoradas), 0),
       K6 = SUM(MinutosHastaPrimeraRespuesta) / NULLIF(SUM(SesionesConRespuesta), 0)
FROM dbo.HechoSesiones;
GO
CREATE OR ALTER VIEW dbo.v_ver_kpiCmaiCsdd AS
SELECT K2 = SUM(ReduccionCmai) / NULLIF(SUM(ParesValidosCmai), 0),
       K3 = SUM(ReduccionCsdd) / NULLIF(SUM(ParesValidosCsdd), 0)
FROM dbo.HechoEvaluacionCmaiCsdd;
GO
CREATE OR ALTER VIEW dbo.v_ver_kpiAdherencia AS
SELECT K4 = 100.0 * SUM(PacientesQueCumplenDosis) / NULLIF(SUM(PacientesEnIntervencion), 0)
FROM dbo.HechoAdherencia;
GO
CREATE OR ALTER VIEW dbo.v_ver_kpiCognitiva AS
SELECT K5 = SUM(PuntajeUltimoMmse) / NULLIF(SUM(PacientesUltimoMmse), 0)
FROM dbo.HechoEvaluacionCognitiva;
GO
CREATE OR ALTER VIEW dbo.v_ver_tasasAgitacion AS
SELECT KeyPaciente,
       inicial = SUM(EpisodiosTrimestreInicial) / SUM(TurnosTrimestreInicial),
       reciente = SUM(EpisodiosTrimestreReciente) / SUM(TurnosTrimestreReciente)
FROM dbo.HechoAgitacionPorTurno
GROUP BY KeyPaciente
HAVING SUM(TurnosTrimestreInicial) > 0.5 AND SUM(TurnosTrimestreReciente) > 0.5;
GO
CREATE OR ALTER VIEW dbo.v_ver_kpiAgitacion AS
SELECT K7 = AVG(inicial - reciente) FROM dbo.v_ver_tasasAgitacion;
GO
CREATE OR ALTER VIEW dbo.v_ver_kpiDatamart AS
SELECT K1 = CAST(s.K1 AS decimal(19,6)), K2 = CAST(c.K2 AS decimal(19,6)), K3 = CAST(c.K3 AS decimal(19,6)),
       K4 = CAST(a.K4 AS decimal(19,6)), K5 = CAST(m.K5 AS decimal(19,6)), K6 = CAST(s.K6 AS decimal(19,6)),
       K7 = CAST(g.K7 AS decimal(19,6))
FROM dbo.v_ver_kpiSesiones AS s
CROSS JOIN dbo.v_ver_kpiCmaiCsdd AS c
CROSS JOIN dbo.v_ver_kpiAdherencia AS a
CROSS JOIN dbo.v_ver_kpiCognitiva AS m
CROSS JOIN dbo.v_ver_kpiAgitacion AS g;
GO

-- KPI de referencia desde los hechos auxiliares (07b)
CREATE OR ALTER VIEW dbo.v_ver_appRespuesta AS
SELECT K1 = 100.0 * SUM(Positivas) / NULLIF(SUM(Positivas + Neutras + Negativas), 0),
       K6 = SUM(MinutosRespuesta) / NULLIF(SUM(ConRespuesta), 0)
FROM dbo.HechoRespuestaDiaria;
GO
CREATE OR ALTER VIEW dbo.v_ver_appSeguimientos AS
SELECT KeyPaciente, Instrumento, FechaHora, Puntaje,
       orden = ROW_NUMBER() OVER (PARTITION BY KeyPaciente, Instrumento ORDER BY FechaHora DESC, IdEvaluacion DESC)
FROM dbo.HechoPuntajeValido
WHERE Instrumento IN ('CMAI', 'CSDD') AND Momento = 'SEGUIMIENTO';
GO
CREATE OR ALTER VIEW dbo.v_ver_appPares AS
SELECT s.KeyPaciente, s.Instrumento, reduccion = i.Puntaje - s.Puntaje,
       orden = ROW_NUMBER() OVER (PARTITION BY s.KeyPaciente, s.Instrumento ORDER BY i.FechaHora, i.IdEvaluacion)
FROM dbo.v_ver_appSeguimientos AS s
JOIN dbo.HechoPuntajeValido AS i
    ON i.KeyPaciente = s.KeyPaciente AND i.Instrumento = s.Instrumento AND i.Momento = 'INICIAL' AND i.FechaHora < s.FechaHora
WHERE s.orden = 1;
GO
CREATE OR ALTER VIEW dbo.v_ver_appCmaiCsdd AS
SELECT K2 = AVG(CASE WHEN Instrumento = 'CMAI' THEN reduccion END),
       K3 = AVG(CASE WHEN Instrumento = 'CSDD' THEN reduccion END)
FROM dbo.v_ver_appPares
WHERE orden = 1;
GO
CREATE OR ALTER VIEW dbo.v_ver_appMmse AS
SELECT Puntaje, orden = ROW_NUMBER() OVER (PARTITION BY KeyPaciente ORDER BY FechaHora DESC, IdEvaluacion DESC)
FROM dbo.HechoPuntajeValido
WHERE Instrumento = 'MMSE';
GO
CREATE OR ALTER VIEW dbo.v_ver_appCognitiva AS
SELECT K5 = AVG(Puntaje) FROM dbo.v_ver_appMmse WHERE orden = 1;
GO
CREATE OR ALTER VIEW dbo.v_ver_appTasaTrimestre AS
SELECT h.KeyPaciente, trimestre = DATETRUNC(quarter, t.idTiempo),
       tasa = CAST(SUM(h.Episodios) AS decimal(19,9)) / SUM(h.TurnosValidos),
       primero = MIN(DATETRUNC(quarter, t.idTiempo)) OVER (PARTITION BY h.KeyPaciente),
       ultimo = MAX(DATETRUNC(quarter, t.idTiempo)) OVER (PARTITION BY h.KeyPaciente)
FROM dbo.HechoTurnoDiario AS h
JOIN dbo.DimTiempo AS t ON t.KeyTiempo = h.KeyTiempo
GROUP BY h.KeyPaciente, DATETRUNC(quarter, t.idTiempo);
GO
CREATE OR ALTER VIEW dbo.v_ver_appTasasPaciente AS
SELECT KeyPaciente,
       inicial = MAX(CASE WHEN trimestre = primero THEN tasa END),
       reciente = MAX(CASE WHEN trimestre = ultimo THEN tasa END)
FROM dbo.v_ver_appTasaTrimestre
WHERE primero <> ultimo
GROUP BY KeyPaciente;
GO
CREATE OR ALTER VIEW dbo.v_ver_appAgitacion AS
SELECT K7 = AVG(inicial - reciente) FROM dbo.v_ver_appTasasPaciente;
GO
DROP VIEW IF EXISTS dbo.v_ver_appTrimestresExtremos;
GO
CREATE OR ALTER VIEW dbo.v_ver_kpiApp AS
SELECT K1 = CAST(r.K1 AS decimal(19,6)), K2 = CAST(c.K2 AS decimal(19,6)), K3 = CAST(c.K3 AS decimal(19,6)),
       K4 = CAST(NULL AS decimal(19,6)), K5 = CAST(m.K5 AS decimal(19,6)), K6 = CAST(r.K6 AS decimal(19,6)),
       K7 = CAST(g.K7 AS decimal(19,6))
FROM dbo.v_ver_appRespuesta AS r
CROSS JOIN dbo.v_ver_appCmaiCsdd AS c
CROSS JOIN dbo.v_ver_appCognitiva AS m
CROSS JOIN dbo.v_ver_appAgitacion AS g;
GO

-- KPI en filas para compararlos
CREATE OR ALTER VIEW dbo.v_ver_kpiDatamartFilas AS
SELECT kpi, valor FROM dbo.v_ver_kpiDatamart UNPIVOT (valor FOR kpi IN (K1, K2, K3, K4, K5, K6, K7)) AS u;
GO
CREATE OR ALTER VIEW dbo.v_ver_kpiAppFilas AS
SELECT kpi, valor FROM dbo.v_ver_kpiApp UNPIVOT (valor FOR kpi IN (K1, K2, K3, K4, K5, K6, K7)) AS u;
GO

-- Reparto: cada evaluación o turno repartido entre varias filas debe seguir sumando un entero
CREATE OR ALTER VIEW dbo.v_ver_repartoCmaiCsdd AS
SELECT KeyPaciente, KeyTiempo, filas = COUNT(*),
       desviacion = GREATEST(ABS(SUM(EvaluacionesConCmai) - ROUND(SUM(EvaluacionesConCmai), 0)),
                             ABS(SUM(EvaluacionesConCsdd) - ROUND(SUM(EvaluacionesConCsdd), 0)),
                             ABS(SUM(ParesValidosCmai) - ROUND(SUM(ParesValidosCmai), 0)),
                             ABS(SUM(ParesValidosCsdd) - ROUND(SUM(ParesValidosCsdd), 0)))
FROM dbo.HechoEvaluacionCmaiCsdd
GROUP BY KeyPaciente, KeyTiempo;
GO
CREATE OR ALTER VIEW dbo.v_ver_repartoCognitiva AS
SELECT KeyPaciente, KeyTiempo, filas = COUNT(*),
       desviacion = GREATEST(ABS(SUM(EvaluacionesConMmse) - ROUND(SUM(EvaluacionesConMmse), 0)),
                             ABS(SUM(PacientesUltimoMmse) - ROUND(SUM(PacientesUltimoMmse), 0)))
FROM dbo.HechoEvaluacionCognitiva
GROUP BY KeyPaciente, KeyTiempo;
GO
CREATE OR ALTER VIEW dbo.v_ver_repartoAgitacion AS
SELECT KeyPaciente, KeyTiempo, KeyTurno, KeyCuidador, filas = COUNT(*),
       desviacion = GREATEST(ABS(SUM(TurnosObservadosValidos) - ROUND(SUM(TurnosObservadosValidos), 0)),
                             ABS(SUM(EpisodiosAgitacion) - ROUND(SUM(EpisodiosAgitacion), 0)))
FROM dbo.HechoAgitacionPorTurno
GROUP BY KeyPaciente, KeyTiempo, KeyTurno, KeyCuidador;
GO

SET NOCOUNT ON;

PRINT '--- 1. Filas por tabla';
SELECT tabla = t.name, filas = SUM(p.rows)
FROM sys.tables AS t
JOIN sys.partitions AS p ON p.object_id = t.object_id AND p.index_id IN (0, 1)
GROUP BY t.name
ORDER BY t.name;

PRINT '--- 2. Control global de carga frente a los hechos auxiliares (K4 sin referencia auxiliar)';
SELECT kpi, valor INTO #kpiDatamart FROM dbo.v_ver_kpiDatamartFilas;
SELECT kpi, valor INTO #kpiApp FROM dbo.v_ver_kpiAppFilas;
SELECT d.kpi, datamart = d.valor, auxiliares = a.valor,
       coincide = CASE WHEN a.valor IS NULL THEN '-' WHEN ABS(d.valor - a.valor) < 0.0005 THEN 'Sí' ELSE 'NO' END
FROM #kpiDatamart AS d
LEFT JOIN #kpiApp AS a ON a.kpi = d.kpi
ORDER BY d.kpi;

PRINT '--- 3. K7 por tipo de turno';
SELECT t.TipoTurno,
       tasa_inicial = CAST(SUM(h.EpisodiosTrimestreInicial) / SUM(h.TurnosTrimestreInicial) AS decimal(8,4)),
       tasa_reciente = CAST(SUM(h.EpisodiosTrimestreReciente) / SUM(h.TurnosTrimestreReciente) AS decimal(8,4))
FROM dbo.HechoAgitacionPorTurno AS h
JOIN dbo.DimTurno AS t ON t.KeyTurno = h.KeyTurno
GROUP BY t.TipoTurno
ORDER BY t.TipoTurno;

PRINT '--- 4. Reparto (con_desviacion debe ser 0)';
SELECT hecho = 'HechoEvaluacionCmaiCsdd', grupos = COUNT(*), max_filas = MAX(filas),
       desviacion_maxima = CAST(MAX(desviacion) AS decimal(12,10)), con_desviacion = SUM(CASE WHEN desviacion > 0.000001 THEN 1 ELSE 0 END)
FROM dbo.v_ver_repartoCmaiCsdd;
SELECT hecho = 'HechoEvaluacionCognitiva', grupos = COUNT(*), max_filas = MAX(filas),
       desviacion_maxima = CAST(MAX(desviacion) AS decimal(12,10)), con_desviacion = SUM(CASE WHEN desviacion > 0.000001 THEN 1 ELSE 0 END)
FROM dbo.v_ver_repartoCognitiva;
SELECT hecho = 'HechoAgitacionPorTurno', grupos = COUNT(*), max_filas = MAX(filas),
       desviacion_maxima = CAST(MAX(desviacion) AS decimal(12,10)), con_desviacion = SUM(CASE WHEN desviacion > 0.000001 THEN 1 ELSE 0 END)
FROM dbo.v_ver_repartoAgitacion;

PRINT '--- 5. Miembros de dimensión sin correspondencia en el OLTP (deben ser 0)';
SELECT pacientes = COUNT(*) FROM dbo.DimPaciente AS d LEFT JOIN dbo.v_datosPaciente AS o ON o.idPaciente = d.idPaciente WHERE o.idPaciente IS NULL;
GO

-- 6. Verificación por corte. Ajuste los cuatro parámetros.
PRINT '--- 6. KPI por escenario, población y fechas';
DECLARE @Escenario nvarchar(30) = N'HIBRIDO',
        @Poblacion nvarchar(10) = N'incluidos',
        @Desde date = '20230101',
        @Hasta date = '20231231';

SET NOCOUNT ON;

IF @Escenario IS NULL OR @Escenario NOT IN (N'HIBRIDO', N'SINTETICO_IA')
    OR @Poblacion IS NULL OR @Poblacion NOT IN (N'incluidos', N'todos')
    OR @Desde IS NULL OR @Hasta IS NULL OR @Desde > @Hasta
    OR @Hasta = '99991231' OR DATEDIFF(day, @Desde, @Hasta) > 3660
    THROW 50010, N'Compruebe el escenario, la población y el intervalo.', 1;

CREATE TABLE #Resultado (Kpi char(2) PRIMARY KEY, Valor decimal(19,4) NULL, Base bigint NOT NULL);

SELECT KeyPaciente INTO #Pacientes
FROM dbo.DimPaciente
WHERE Escenario = @Escenario AND (@Poblacion = N'todos' OR Inclusion = N'Incluido');
CREATE UNIQUE CLUSTERED INDEX IX_Pacientes ON #Pacientes (KeyPaciente);

SELECT t.Mes,
       positivas = ROUND(SUM(h.ParticipacionesPositivas), 0),
       no_positivas = ROUND(SUM(h.ParticipacionesValoradas - h.ParticipacionesPositivas), 0),
       minutos = ROUND(SUM(h.MinutosHastaPrimeraRespuesta), 2),
       respuestas = ROUND(SUM(h.SesionesConRespuesta), 0)
INTO #Respuesta
FROM dbo.HechoSesiones AS h
JOIN #Pacientes AS p ON p.KeyPaciente = h.KeyPaciente
JOIN dbo.DimTiempo AS t ON t.KeyTiempo = h.KeyTiempo
WHERE t.idTiempo BETWEEN @Desde AND @Hasta
GROUP BY t.Mes;

INSERT #Resultado
SELECT 'K1', 100.0 * SUM(positivas) / NULLIF(SUM(positivas + no_positivas), 0),
       COALESCE(SUM(positivas + no_positivas), 0) FROM #Respuesta
UNION ALL
SELECT 'K6', SUM(minutos) / NULLIF(SUM(respuestas), 0), COALESCE(SUM(respuestas), 0) FROM #Respuesta;

SELECT h.KeyPaciente, t.idTiempo AS Fecha,
       pc = SUM(h.PuntajeCmai), nc = SUM(h.EvaluacionesConCmai),
       ps = SUM(h.PuntajeCsdd), ns = SUM(h.EvaluacionesConCsdd),
       par_cmai = SUM(SUM(h.ParesValidosCmai)) OVER (PARTITION BY h.KeyPaciente),
       par_csdd = SUM(SUM(h.ParesValidosCsdd)) OVER (PARTITION BY h.KeyPaciente)
INTO #Dias
FROM dbo.HechoEvaluacionCmaiCsdd AS h
JOIN #Pacientes AS p ON p.KeyPaciente = h.KeyPaciente
JOIN dbo.DimTiempo AS t ON t.KeyTiempo = h.KeyTiempo
GROUP BY h.KeyPaciente, t.idTiempo;

SELECT KeyPaciente, Fecha, 'K2' AS Kpi, ROUND(pc / nc, 2) AS Puntaje
INTO #Puntajes
FROM #Dias WHERE nc > 0.5 AND par_cmai > 0.5
UNION ALL
SELECT KeyPaciente, Fecha, 'K3', ROUND(ps / ns, 2)
FROM #Dias WHERE ns > 0.5 AND par_csdd > 0.5;

SELECT *,
       FechaBasal = MIN(Fecha) OVER (PARTITION BY KeyPaciente, Kpi),
       Basal = FIRST_VALUE(Puntaje) OVER (PARTITION BY KeyPaciente, Kpi ORDER BY Fecha)
INTO #Basales
FROM #Puntajes;

SELECT Kpi, Basal - Puntaje AS Reduccion,
       ROW_NUMBER() OVER (PARTITION BY KeyPaciente, Kpi ORDER BY Fecha DESC) AS Orden
INTO #Seguimientos
FROM #Basales
WHERE Fecha > FechaBasal AND Fecha BETWEEN @Desde AND @Hasta;

INSERT #Resultado
SELECT k.Kpi, AVG(s.Reduccion), COUNT_BIG(s.Orden)
FROM (VALUES ('K2'), ('K3')) AS k(Kpi)
LEFT JOIN #Seguimientos AS s ON s.Kpi = k.Kpi AND s.Orden = 1
GROUP BY k.Kpi;

INSERT #Resultado
SELECT 'K4', 100.0 * SUM(CONVERT(bigint, h.PacientesQueCumplenDosis)) /
                 NULLIF(SUM(CONVERT(bigint, h.PacientesEnIntervencion)), 0),
       COALESCE(SUM(CONVERT(bigint, h.PacientesEnIntervencion)), 0)
FROM dbo.HechoAdherencia AS h
JOIN #Pacientes AS p ON p.KeyPaciente = h.KeyPaciente
JOIN dbo.DimTiempo AS t ON t.KeyTiempo = h.KeyTiempo
WHERE t.idTiempo BETWEEN DATETRUNC(iso_week, @Desde) AND DATETRUNC(iso_week, @Hasta);

SELECT Puntaje = CAST(ROUND(SUM(h.PuntajeMmse) / SUM(h.EvaluacionesConMmse), 2) AS decimal(9,2)),
       ROW_NUMBER() OVER (PARTITION BY h.KeyPaciente ORDER BY t.idTiempo DESC) AS Orden
INTO #Mmse
FROM dbo.HechoEvaluacionCognitiva AS h
JOIN #Pacientes AS p ON p.KeyPaciente = h.KeyPaciente
JOIN dbo.DimTiempo AS t ON t.KeyTiempo = h.KeyTiempo
WHERE t.idTiempo BETWEEN @Desde AND @Hasta
GROUP BY h.KeyPaciente, t.idTiempo
HAVING SUM(h.EvaluacionesConMmse) > 0.5;

INSERT #Resultado
SELECT 'K5', AVG(Puntaje), COUNT_BIG(*) FROM #Mmse WHERE Orden = 1;

SELECT h.KeyPaciente, DATETRUNC(quarter, t.idTiempo) AS Trimestre,
       Tasa = CAST(ROUND(SUM(h.EpisodiosAgitacion), 0) AS decimal(19,9))
              / ROUND(SUM(h.TurnosObservadosValidos), 0)
INTO #Tasas
FROM dbo.HechoAgitacionPorTurno AS h
JOIN #Pacientes AS p ON p.KeyPaciente = h.KeyPaciente
JOIN dbo.DimTiempo AS t ON t.KeyTiempo = h.KeyTiempo
WHERE t.idTiempo BETWEEN @Desde AND @Hasta
GROUP BY h.KeyPaciente, DATETRUNC(quarter, t.idTiempo)
HAVING ROUND(SUM(h.TurnosObservadosValidos), 0) > 0;

SELECT KeyPaciente, Trimestre, Tasa,
       Inicial = MIN(Trimestre) OVER (PARTITION BY KeyPaciente),
       Reciente = MAX(Trimestre) OVER (PARTITION BY KeyPaciente)
INTO #Extremos
FROM #Tasas;

SELECT Reduccion = MAX(CASE WHEN Trimestre = Inicial THEN Tasa END)
                   - MAX(CASE WHEN Trimestre = Reciente THEN Tasa END)
INTO #Diferencias
FROM #Extremos
WHERE Inicial <> Reciente
GROUP BY KeyPaciente;

INSERT #Resultado
SELECT 'K7', AVG(Reduccion), COUNT_BIG(*) FROM #Diferencias;

SELECT Kpi, Valor, Base FROM #Resultado ORDER BY Kpi;
DROP TABLE #Resultado, #Pacientes, #Respuesta, #Dias, #Puntajes, #Basales,
           #Seguimientos, #Mmse, #Tasas, #Extremos, #Diferencias;
GO
