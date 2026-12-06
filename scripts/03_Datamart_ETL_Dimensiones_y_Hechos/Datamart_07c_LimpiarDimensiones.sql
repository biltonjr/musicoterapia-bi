USE [Datamart_Musicoterapia_Alzheimer];
GO
-- Quita de las dimensiones los miembros que ya no existen en el OLTP.
-- Se ejecuta después de recargar los hechos (03 a 07b), cuando ya nadie los referencia.

DELETE d
FROM dbo.DimPaciente AS d
LEFT JOIN dbo.v_datosPaciente AS o ON o.idPaciente = d.idPaciente
WHERE o.idPaciente IS NULL;

DELETE d
FROM dbo.DimMusica AS d
LEFT JOIN dbo.v_datosMusica AS o ON o.idCancion = d.idCancion AND o.idListaReproduccion = d.idListaReproduccion
WHERE o.idCancion IS NULL AND d.idCancion <> 0;

DELETE d
FROM dbo.DimIntervencion AS d
LEFT JOIN dbo.v_datosIntervencion AS o ON o.idActividad = d.idActividad AND o.idModalidad = d.idModalidad
WHERE o.idActividad IS NULL AND d.idActividad NOT IN ('SIN_EXPOSICION_DOCUMENTADA', 'SIN_EXPOSICION_PREVIA');

DELETE d
FROM dbo.DimCuidador AS d
LEFT JOIN dbo.v_datosCuidador AS o ON o.idUsuarioSistema = d.idUsuarioSistema
WHERE o.idUsuarioSistema IS NULL AND d.idUsuarioSistema <> 0;

DELETE d
FROM dbo.DimTurno AS d
LEFT JOIN dbo.v_datosTurno AS o ON o.idTipoTurno = d.idTipoTurno
WHERE o.idTipoTurno IS NULL;

DELETE d
FROM dbo.DimTiempo AS d
LEFT JOIN dbo.v_datosTiempo AS o ON o.idTiempo = d.idTiempo
WHERE o.idTiempo IS NULL;
GO
