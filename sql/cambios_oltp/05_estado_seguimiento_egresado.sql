/* Estado de seguimiento coherente con la fecha de salida (2026-11-26)
   Todos los pacientes estaban en ACTIVO aunque todos tienen fecha_salida_programa (15 a 31 de diciembre de 2024).
   Se pasan a EGRESADO los pacientes ACTIVO cuya fecha de salida ya ocurrio. No se asigna ABANDONO ni FALLECIDO:
   el OLTP no tiene datos que lo respalden. Se marca fecha_modificacion en cada fila cambiada.
   Ejecutar con: sqlcmd -S localhost -E -C -d BD_Musicoterapia_Alzheimer -b -i <este archivo> */
SET NOCOUNT ON; SET XACT_ABORT ON;
BEGIN TRAN;

DECLARE @antes int = (SELECT COUNT(*) FROM dbo.paciente WHERE estado_seguimiento = N'ACTIVO');
DECLARE @candidatos int = (SELECT COUNT(*) FROM dbo.paciente
                           WHERE estado_seguimiento = N'ACTIVO' AND fecha_salida_programa <= CAST(SYSDATETIME() AS date));
DECLARE @total int = (SELECT COUNT(*) FROM dbo.paciente);

UPDATE dbo.paciente
SET estado_seguimiento = N'EGRESADO', fecha_modificacion = SYSDATETIME()
WHERE estado_seguimiento = N'ACTIVO' AND fecha_salida_programa <= CAST(SYSDATETIME() AS date);

DECLARE @cambiados int = @@ROWCOUNT;
DECLARE @egresados int = (SELECT COUNT(*) FROM dbo.paciente WHERE estado_seguimiento = N'EGRESADO');
DECLARE @activos_con_salida_pasada int = (SELECT COUNT(*) FROM dbo.paciente
                                          WHERE estado_seguimiento = N'ACTIVO' AND fecha_salida_programa <= CAST(SYSDATETIME() AS date));
DECLARE @total_despues int = (SELECT COUNT(*) FROM dbo.paciente);

IF @cambiados <> @candidatos OR @activos_con_salida_pasada <> 0 OR @total_despues <> @total OR @egresados <> @cambiados
  THROW 50001, 'D-26: las comprobaciones no cuadran; se revierte.', 1;

COMMIT;
PRINT CONCAT('D-26 aplicado. ACTIVO antes: ', @antes, '; cambiados a EGRESADO: ', @cambiados, '; total pacientes: ', @total_despues);
SELECT estado_seguimiento, COUNT(*) pacientes FROM dbo.paciente GROUP BY estado_seguimiento;
