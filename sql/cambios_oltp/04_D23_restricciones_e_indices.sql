/* D-23 - Restricciones faltantes e indices en claves foraneas (2026-11-26)
   Se ejecuta DESPUES de D-22 para que los datos ya cumplan las reglas; todas las restricciones se validan al crearse.
   - CHECK de dominio: sexo, estado_seguimiento, tipo_actividad, tipo_instrumento.
     (estado_seguimiento y tipo_instrumento solo tienen un valor en los datos: ACTIVO y CLINICO; el resto del dominio es propuesto.)
   - UNIQUE(id_evaluacion_paciente, id_instrumento_evaluacion) en resultado_evaluacion.
   - Reglas entre columnas: estado_puntaje <-> puntuacion; estado_respuesta_positiva <-> minutos y hora de la respuesta;
     AUSENTE sin horas ni registros; INTERRUMPIDA con motivo; NO_OBSERVADO sin conteo de episodios.
   - Un indice por cada columna de clave foranea que no encabeza ningun indice.
   Ejecutar con: sqlcmd -S localhost -E -C -d BD_Musicoterapia_Alzheimer -b -i <este archivo> */
SET NOCOUNT ON; SET XACT_ABORT ON;
BEGIN TRAN;

-- Dominios
ALTER TABLE dbo.paciente ADD CONSTRAINT CHK_paciente_sexo CHECK (sexo IS NULL OR sexo IN (N'FEMENINO', N'MASCULINO', N'NO_ESPECIFICADO'));
ALTER TABLE dbo.paciente ADD CONSTRAINT CHK_paciente_estado_seguimiento CHECK (estado_seguimiento IN (N'ACTIVO', N'EGRESADO', N'ABANDONO', N'FALLECIDO'));
ALTER TABLE dbo.sesion_musical ADD CONSTRAINT CHK_sesion_tipo_actividad CHECK (tipo_actividad IN (N'ESCUCHA', N'CANTO', N'ESTIMULACION_SENSORIAL'));
ALTER TABLE dbo.instrumento_evaluacion ADD CONSTRAINT CHK_instrumento_tipo CHECK (tipo_instrumento IN (N'CLINICO', N'OBSERVACIONAL'));

-- Unicidad
ALTER TABLE dbo.resultado_evaluacion ADD CONSTRAINT UQ_reseval_evaluacion_instrumento UNIQUE (id_evaluacion_paciente, id_instrumento_evaluacion);

-- Reglas entre columnas
ALTER TABLE dbo.resultado_evaluacion ADD CONSTRAINT CHK_reseval_puntaje_estado CHECK (
  (estado_puntaje = N'VALIDO' AND puntuacion_obtenida IS NOT NULL) OR (estado_puntaje <> N'VALIDO' AND puntuacion_obtenida IS NULL));

ALTER TABLE dbo.participacion_sesion ADD CONSTRAINT CHK_part_horas CHECK (
  fecha_hora_ingreso_paciente IS NULL OR fecha_hora_salida_paciente IS NULL OR fecha_hora_salida_paciente >= fecha_hora_ingreso_paciente);
ALTER TABLE dbo.participacion_sesion ADD CONSTRAINT CHK_part_ausente CHECK (
  estado_participacion <> N'AUSENTE' OR (fecha_hora_ingreso_paciente IS NULL AND fecha_hora_salida_paciente IS NULL AND experiencia_sesion IS NULL
    AND efecto_resto_dia IS NULL AND estado_respuesta_positiva IS NULL AND fecha_hora_primera_respuesta IS NULL
    AND minutos_hasta_primera_respuesta IS NULL AND puntaje_agitacion_antes IS NULL AND puntaje_agitacion_despues IS NULL));
ALTER TABLE dbo.participacion_sesion ADD CONSTRAINT CHK_part_motivo CHECK (
  (estado_participacion = N'INTERRUMPIDA' AND motivo_interrupcion IS NOT NULL) OR (estado_participacion <> N'INTERRUMPIDA' AND motivo_interrupcion IS NULL));
ALTER TABLE dbo.participacion_sesion ADD CONSTRAINT CHK_part_respuesta_latencia CHECK (
  (estado_respuesta_positiva = N'OBSERVADA' AND minutos_hasta_primera_respuesta IS NOT NULL AND fecha_hora_primera_respuesta IS NOT NULL)
  OR (ISNULL(estado_respuesta_positiva, N'') <> N'OBSERVADA' AND minutos_hasta_primera_respuesta IS NULL AND fecha_hora_primera_respuesta IS NULL));

ALTER TABLE dbo.agitacion_turno ADD CONSTRAINT CHK_agiturno_total_cobertura CHECK (
  (cobertura_observacion = N'NO_OBSERVADO' AND total_episodios IS NULL) OR (cobertura_observacion <> N'NO_OBSERVADO' AND total_episodios IS NOT NULL));

-- Indices en claves foraneas que no encabezan ningun indice
DECLARE @ddl nvarchar(max) = N'';
SELECT @ddl = @ddl + N'CREATE NONCLUSTERED INDEX ' + QUOTENAME(N'IX_fk_' + t.name + N'_' + c.name)
              + N' ON ' + QUOTENAME(s.name) + N'.' + QUOTENAME(t.name) + N' (' + QUOTENAME(c.name) + N');' + CHAR(10)
FROM sys.foreign_key_columns fkc
JOIN sys.tables t ON t.object_id = fkc.parent_object_id
JOIN sys.schemas s ON s.schema_id = t.schema_id
JOIN sys.columns c ON c.object_id = fkc.parent_object_id AND c.column_id = fkc.parent_column_id
WHERE NOT EXISTS (SELECT 1 FROM sys.index_columns ic
                  WHERE ic.object_id = fkc.parent_object_id AND ic.column_id = fkc.parent_column_id AND ic.key_ordinal = 1)
GROUP BY s.name, t.name, c.name;
PRINT @ddl;
EXEC (@ddl);

COMMIT;
PRINT 'D-23 aplicado.';
SELECT (SELECT COUNT(*) FROM sys.check_constraints WHERE is_not_trusted = 1) AS checks_no_confiables,
       (SELECT COUNT(*) FROM sys.foreign_keys WHERE is_not_trusted = 1) AS fk_no_confiables,
       (SELECT COUNT(*) FROM sys.check_constraints) AS checks_total,
       (SELECT COUNT(*) FROM sys.indexes WHERE name LIKE N'IX_fk_%') AS indices_nuevos;
