SET NOCOUNT ON;

SELECT 'FILAS' AS tipo, t.name AS nombre, CAST(SUM(p.row_count) AS decimal(20,6)) AS valor
FROM sys.tables AS t
JOIN sys.dm_db_partition_stats AS p ON p.object_id = t.object_id AND p.index_id IN (0, 1)
GROUP BY t.name
UNION ALL
SELECT 'PACIENTES', 'id_paciente minimo', MIN(id_paciente) FROM dbo.paciente
UNION ALL
SELECT 'PACIENTES', 'id_paciente maximo', MAX(id_paciente) FROM dbo.paciente;
