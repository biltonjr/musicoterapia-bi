# Comandos de carga: OLTP y Datamart

Ejecutar en PowerShell, en el equipo con SQL Server Express local.

## Carpetas

| Carpeta | Contenido |
|---|---|
| `01_OLTP_Creacion_y_Carga` | `OLTP_01_Definicion.sql`, `OLTP_02_Poblacion.sql`, `restablecer_claves_locales.sql` y `cargar_oltp.py`, que los ejecuta. |
| `02_Datamart_Estructura` | `Datamart_01_Definicion.sql`: crea la base y las 14 tablas del datamart. |
| `03_Datamart_ETL_Dimensiones_y_Hechos` | `Datamart_02` a `Datamart_07c`: llenado de dimensiones y hechos, y limpieza de dimensiones. |
| `04_Datamart_Verificacion` | `Datamart_08_Verificacion.sql`: filas, KPI, reparto y huérfanos. |
| `05_Datamart_Ejecucion_y_Refresco` | `Datamart_Ejecutar.ps1` y `Refrescar-Datamart-Docente.ps1`, que ejecutan los scripts en orden. |
| `06_Comparacion_Azure_Produccion` | `Comparar-Azure.ps1` y sus consultas (resultado en `comparacion_azure.txt`), y `Crear-Columnstore-Azure.ps1` con `Azure_Columnstore.sql`, que crea los índices columnstore en el datamart de Azure. |

## 1. OLTP `BD_Musicoterapia_Alzheimer`

Crea la base con `OLTP_01_Definicion.sql`, la llena con `OLTP_02_Poblacion.sql` y aplica
`restablecer_claves_locales.sql`. Carga en una base temporal, verifica conteos y restricciones,
y al final la intercambia con la actual (la anterior queda como `BD_Musicoterapia_Alzheimer_respaldo_<fecha>`).
Tarda unos 7 minutos.

```powershell
cd C:\Users\USERJSSV\Downloads\musicoterapia-bi\scripts\01_OLTP_Creacion_y_Carga
py -3 cargar_oltp.py local
```

## 2. Datamart `Datamart_Musicoterapia_Alzheimer`

```powershell
cd C:\Users\USERJSSV\Downloads\musicoterapia-bi\scripts\05_Datamart_Ejecucion_y_Refresco
```

### Primera vez o reconstrucción completa

Borra y vuelve a crear las 14 tablas (01), las llena (02 a 07c) y verifica (08). Unos 12 minutos.
Mientras corre, la aplicación no tiene datos.

```powershell
.\Datamart_Ejecutar.ps1 -Redefinir -Verificar
```

### Refresco semanal

No borra tablas. Ejecuta 02 a 07c dentro de una transacción (si algo falla, el datamart queda como
estaba), luego la verificación (08) y muestra los KPI y las filas antes y después. Unos 12 minutos.
Conviene ejecutarlo el lunes de madrugada, con la semana anterior cerrada.

```powershell
.\Refrescar-Datamart-Docente.ps1
```

### Solo verificar

```powershell
sqlcmd -S localhost -E -C -f 65001 -W -s "|" -i ..\04_Datamart_Verificacion\Datamart_08_Verificacion.sql
```

## 3. Comparar con Azure (producción)

Compara los 7 KPI, las filas de cada tabla y el rango de IDs de paciente del Datamart y del OLTP
local con los de `sql-bi-musica.database.windows.net`. Pide la contraseña en pantalla y no la guarda.

```powershell
cd C:\Users\USERJSSV\Downloads\musicoterapia-bi\scripts\06_Comparacion_Azure_Produccion
.\Comparar-Azure.ps1
```

## 4. Índices columnstore en Azure (producción)

Crea en el datamart de Azure los mismos índices columnstore de los 5 hechos que `Datamart_01` crea en local.
No cambia columnas ni filas y se puede ejecutar varias veces: omite los índices que ya existen y reconstruye
los que hayan quedado desactivados. Pide la contraseña en pantalla y no la guarda; si Azure está en pausa,
reintenta. El resultado queda en `columnstore_azure.txt`. Los niveles Basic, S0, S1 y S2 no admiten
columnstore; en ese caso el script se detiene sin cambiar nada.

```powershell
cd C:\Users\USERJSSV\Downloads\musicoterapia-bi\scripts\06_Comparacion_Azure_Produccion
.\Crear-Columnstore-Azure.ps1
```

Si el datamart de Azure se recarga con los scripts 03 a 07, necesita estos índices: esos scripts los
desactivan antes de vaciar cada hecho y los reconstruyen al final.

## Qué hace cada script del datamart

| Script | Qué hace | ¿Borra datos? |
|---|---|---|
| `Datamart_01_Definicion.sql` | Crea la base si no existe y recrea las 14 tablas: 6 dimensiones, 5 hechos y 3 hechos de apoyo. También crea un índice columnstore no agrupado en cada uno de los 5 hechos (copia comprimida por columna que acelera las consultas de la aplicación; no cambia columnas ni filas). | Sí, todas las tablas. Solo con `-Redefinir`. |
| `Datamart_02_Dimensiones.sql` | Vistas sobre el OLTP y `MERGE` de las 6 dimensiones: agrega miembros nuevos y actualiza los atributos que cambiaron en el OLTP (tipo 1, conserva la clave `Key*`). | No. |
| `Datamart_03` a `Datamart_07` | Vistas y `TRUNCATE` + `INSERT` de cada hecho. Antes de vaciarlo desactiva su índice columnstore y al final lo reconstruye comprimido. | Vacía y vuelve a llenar su hecho. |
| `Datamart_07b_HechosIndicadores.sql` | Vistas y `TRUNCATE` + `INSERT` de los 3 hechos que usa la aplicación web. | Vacía y vuelve a llenar esos 3 hechos. |
| `Datamart_07c_LimpiarDimensiones.sql` | Quita de las dimensiones los miembros que ya no existen en el OLTP (va después de los hechos, cuando nadie los referencia). | Solo miembros eliminados en el OLTP. |
| `Datamart_08_Verificacion.sql` | Crea vistas `v_ver_*` y compara los KPI de los 5 hechos con los de los 3 hechos de la aplicación, el K7 por turno, el reparto y los huérfanos. | No. |

Todos los scripts del datamart (02 a 08) siguen el formato del docente: solo vistas y consultas simples,
`MERGE` para dimensiones y `TRUNCATE` + `INSERT` para hechos; sin `APPLY`, sin `WITH` y sin subconsultas.
El 04 mide la dosis en segundos: al menos 3 sesiones y 1 800 segundos en la semana.
