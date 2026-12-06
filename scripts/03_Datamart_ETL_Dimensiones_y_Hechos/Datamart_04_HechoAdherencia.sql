USE [Datamart_Musicoterapia_Alzheimer];
GO

-- HechoAdherencia
CREATE OR ALTER VIEW dbo.v_sesionesSemana AS
SELECT p.id_paciente,
       lunes = DATETRUNC(iso_week, CAST(s.fecha_hora_inicio_sesion AS date)),
       sesiones = COUNT(*),
       segundos = SUM(COALESCE(DATEDIFF(second, ISNULL(p.fecha_hora_ingreso_paciente, s.fecha_hora_inicio_sesion),
                                                ISNULL(p.fecha_hora_salida_paciente, s.fecha_hora_fin_sesion)), 0)),
       clave_ult = MAX(CAST(DATEDIFF(day, '19000101', CAST(s.fecha_hora_inicio_sesion AS date)) AS bigint) * 10000000000
                       + s.id_sesion_musical)
FROM [BD_Musicoterapia_Alzheimer].dbo.participacion_sesion AS p
JOIN [BD_Musicoterapia_Alzheimer].dbo.sesion_musical AS s
    ON s.id_sesion_musical = p.id_sesion_musical
WHERE p.estado_participacion IN ('COMPLETA', 'INTERRUMPIDA')
GROUP BY p.id_paciente, DATETRUNC(iso_week, CAST(s.fecha_hora_inicio_sesion AS date));
GO

CREATE OR ALTER VIEW dbo.v_rangoSemanasPaciente AS
SELECT id_paciente,
       primera = MIN(lunes),
       ultima = MAX(lunes)
FROM dbo.v_sesionesSemana
GROUP BY id_paciente;
GO

CREATE OR ALTER VIEW dbo.v_adherenciaSemanal AS
SELECT r.id_paciente,
       lunes = t.idTiempo,
       sesiones = ISNULL(s.sesiones, 0),
       segundos = ISNULL(s.segundos, 0),
       clave = MAX(s.clave_ult) OVER (PARTITION BY r.id_paciente ORDER BY t.idTiempo
                                      ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
FROM dbo.v_rangoSemanasPaciente AS r
JOIN dbo.DimTiempo AS t
    ON t.idTiempo BETWEEN r.primera AND r.ultima AND t.DiaSemana = 'Lunes'
LEFT JOIN dbo.v_sesionesSemana AS s
    ON s.id_paciente = r.id_paciente AND s.lunes = t.idTiempo;
GO

CREATE OR ALTER VIEW dbo.v_HechoAdherencia AS
SELECT dp.KeyPaciente, dt.KeyTiempo, di.KeyIntervencion, dc.KeyCuidador,
       SesionesPorSemana = a.sesiones,
       MinutosPorSemana = a.segundos / 60,
       PacientesEnIntervencion = 1,
       PacientesQueCumplenDosis = CASE WHEN a.sesiones >= 3 AND a.segundos >= 1800 THEN 1 ELSE 0 END
FROM dbo.v_adherenciaSemanal AS a
JOIN [BD_Musicoterapia_Alzheimer].dbo.sesion_musical AS s
    ON s.id_sesion_musical = a.clave % 10000000000
JOIN dbo.DimPaciente AS dp ON dp.idPaciente = a.id_paciente
JOIN dbo.DimTiempo AS dt ON dt.idTiempo = a.lunes
JOIN dbo.DimIntervencion AS di ON di.idActividad = s.tipo_actividad AND di.idModalidad = s.modalidad_sesion
JOIN dbo.DimCuidador AS dc ON dc.idUsuarioSistema = s.id_responsable;
GO

-- El índice columnstore se desactiva durante la carga y se reconstruye comprimido al final.
ALTER INDEX NCCI_HechoAdherencia ON dbo.HechoAdherencia DISABLE;
TRUNCATE TABLE dbo.HechoAdherencia;
INSERT dbo.HechoAdherencia (KeyPaciente, KeyTiempo, KeyIntervencion, KeyCuidador,
       SesionesPorSemana, MinutosPorSemana, PacientesEnIntervencion, PacientesQueCumplenDosis)
SELECT KeyPaciente, KeyTiempo, KeyIntervencion, KeyCuidador,
       SesionesPorSemana, MinutosPorSemana, PacientesEnIntervencion, PacientesQueCumplenDosis
FROM dbo.v_HechoAdherencia;
ALTER INDEX NCCI_HechoAdherencia ON dbo.HechoAdherencia REBUILD;
GO
