# Esquema real del OLTP `BD_Musicoterapia_Alzheimer`

Extraído por consultas de solo lectura a `sys.*` el 2026-11-26 (SQL Server 2025 RTM 17.0.1000.7, `localhost`, autenticación de Windows). 30 tablas de negocio + `sysdiagrams`; sin vistas, procedimientos de negocio ni triggers.

> **Cambios posteriores (2026-11-26).** Las tablas y los conteos de abajo son los de la **extracción original**. Después se aplicaron D-22 a D-25 (scripts en `sql/cambios_oltp/`; detalle en `docs/Cambios_OLTP_D18_D25.md`), con estas diferencias:
>
> - **Columnas nuevas** (D-25) en `paciente`, `visita_clinica`, `sesion_musical`, `participacion_sesion`, `observacion_paciente`, `exposicion_musical`, `resultado_evaluacion` y `agitacion_turno`: `fecha_registro` (datetime2, no nula, `DEFAULT SYSDATETIME()`), `fecha_modificacion` (datetime2, nula) y `ficha_origen` (nvarchar(10), no nula, con valor por defecto según la tabla y `CHECK`).
> - **Restricciones nuevas** (D-23): 10 CHECK de dominio y de reglas entre columnas, 8 CHECK de `ficha_origen` y `UQ_reseval_evaluacion_instrumento`; en total 40 CHECK y 21 UNIQUE, todos confiables.
> - **Índices nuevos** (D-23): 25 `IX_fk_<tabla>_<columna>` en claves foráneas que no encabezaban ningún índice; con ellos el esquema tiene 33 índices `IX_*` (los otros 8 ya existían).
> - **Conteos que cambiaron:** `etiqueta_musical` 51 → 46, `cancion_etiqueta` 465 → 469, `lista_reproduccion_cancion` 489 → 485 (D-24); `exposicion_musical` 1 100 544 → 1 021 149, `observacion_paciente` y `clasificacion_observacion` 159 908 → 138 569 (D-22). El resto de las tablas conserva su número de filas.
> - Se regeneraron valores (no estructura) en `participacion_sesion`, `resultado_evaluacion` y `agitacion_turno`.
> - `paciente.estado_seguimiento`: los 22 651 pacientes pasaron de `ACTIVO` a `EGRESADO` (script 05).


## agitacion_turno  
_453020 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_agitacion_turno` | bigint | no | IDENTITY |
| 2 | `id_paciente` | bigint | no |  |
| 3 | `id_responsable` | bigint | no |  |
| 4 | `fecha_turno` | date | no |  |
| 5 | `tipo_turno` | nvarchar(20) | no |  |
| 6 | `hora_inicio_turno` | time | sí |  |
| 7 | `hora_fin_turno` | time | sí |  |
| 8 | `cobertura_observacion` | nvarchar(30) | no |  |
| 9 | `total_episodios` | int | sí |  |
| 10 | `observaciones` | nvarchar(500) | sí |  |

## artista_musical  
_293 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_artista_musical` | bigint | no | IDENTITY |
| 2 | `nombre_artista` | nvarchar(300) | no |  |

## cancion  
_378 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_cancion` | bigint | no | IDENTITY |
| 2 | `titulo_cancion` | nvarchar(500) | no |  |
| 3 | `nombre_album` | nvarchar(500) | sí |  |
| 4 | `tiene_letra` | bit | sí |  |
| 5 | `anio_publicacion` | smallint | no |  |
| 6 | `escenario` | nvarchar(30) | no | DEFAULT ('HIBRIDO') |

## cancion_artista  
_550 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_cancion_artista` | bigint | no | IDENTITY |
| 2 | `id_cancion` | bigint | no |  |
| 3 | `id_artista_musical` | bigint | no |  |
| 4 | `funcion_artista` | nvarchar(30) | sí |  |
| 5 | `orden_presentacion_artista` | smallint | sí |  |

## cancion_etiqueta  
_465 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_cancion_etiqueta` | bigint | no | IDENTITY |
| 2 | `id_cancion` | bigint | no |  |
| 3 | `id_etiqueta_musical` | bigint | no |  |

## caracteristica_musical  
_2 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_caracteristica_musical` | bigint | no | IDENTITY |
| 2 | `nombre_caracteristica` | nvarchar(200) | no |  |
| 3 | `unidad_caracteristica` | nvarchar(50) | sí |  |
| 4 | `tipo_dato_caracteristica` | nvarchar(15) | no |  |

## centro_atencion  
_36 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_centro_atencion` | bigint | no | IDENTITY |
| 2 | `codigo_centro_atencion` | nvarchar(20) | no |  |
| 3 | `nombre_centro_atencion` | nvarchar(200) | no |  |

## clasificacion_observacion  
_159908 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_clasificacion_observacion` | bigint | no | IDENTITY |
| 2 | `id_observacion_paciente` | bigint | no |  |
| 3 | `nombre_respuesta_observada` | nvarchar(40) | no |  |
| 4 | `descripcion_conducta_clasificada` | nvarchar(500) | sí |  |

## diagnostico_paciente  
_108738 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_diagnostico_paciente` | bigint | no | IDENTITY |
| 2 | `id_paciente` | bigint | no |  |
| 3 | `id_visita_clinica` | bigint | sí |  |
| 4 | `nombre_diagnostico` | nvarchar(200) | sí |  |
| 5 | `estado_cognitivo` | nvarchar(50) | sí |  |
| 6 | `tiene_diagnostico_alzheimer` | bit | sí |  |
| 7 | `papel_alzheimer_en_diagnostico` | nvarchar(20) | sí |  |
| 8 | `fecha_diagnostico` | date | no |  |

## etiqueta_musical  
_51 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_etiqueta_musical` | bigint | no | IDENTITY |
| 2 | `tipo_etiqueta` | nvarchar(20) | no |  |
| 3 | `nombre_etiqueta` | nvarchar(120) | no |  |

## evaluacion_paciente  
_199342 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_evaluacion_paciente` | bigint | no | IDENTITY |
| 2 | `id_paciente` | bigint | no |  |
| 3 | `id_visita_clinica` | bigint | sí |  |
| 4 | `id_participacion_sesion` | bigint | sí |  |
| 5 | `id_exposicion_musical` | bigint | sí |  |
| 6 | `id_evaluador` | bigint | sí |  |
| 7 | `momento_evaluacion` | nvarchar(30) | no |  |
| 8 | `condicion_evaluada` | nvarchar(40) | no |  |
| 9 | `nivel_evaluacion` | nvarchar(30) | no |  |
| 10 | `fecha_hora_evaluacion` | datetime2 | no |  |
| 11 | `ventana_inicio_fecha` | date | sí |  |
| 12 | `ventana_fin_fecha` | date | sí |  |

## exposicion_musical  
_1100544 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_exposicion_musical` | bigint | no | IDENTITY |
| 2 | `id_participacion_sesion` | bigint | no |  |
| 3 | `id_cancion` | bigint | no |  |
| 4 | `orden_reproduccion` | smallint | no |  |
| 5 | `fecha_hora_inicio_cancion` | datetime2 | no |  |
| 6 | `fecha_hora_fin_cancion` | datetime2 | no |  |

## instrumento_evaluacion  
_6 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_instrumento_evaluacion` | bigint | no | IDENTITY |
| 2 | `codigo_instrumento` | nvarchar(50) | no |  |
| 3 | `nombre_instrumento` | nvarchar(200) | no |  |
| 4 | `tipo_instrumento` | nvarchar(30) | no |  |
| 5 | `unidad_puntuacion` | nvarchar(40) | sí |  |
| 6 | `puntuacion_minima_valida` | decimal(18,6) | sí |  |
| 7 | `puntuacion_maxima_valida` | decimal(18,6) | sí |  |
| 8 | `descripcion_escala` | nvarchar(1000) | sí |  |

## lista_reproduccion  
_42 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_lista_reproduccion` | bigint | no | IDENTITY |
| 2 | `nombre_lista_reproduccion` | nvarchar(200) | no |  |
| 3 | `objetivo_intervencion` | nvarchar(300) | sí |  |
| 4 | `indicaciones_uso` | nvarchar(300) | sí |  |

## lista_reproduccion_cancion  
_489 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_lista_reproduccion_cancion` | bigint | no | IDENTITY |
| 2 | `id_lista_reproduccion` | bigint | no |  |
| 3 | `orden_cancion_en_lista` | smallint | no |  |
| 4 | `id_cancion` | bigint | no |  |

## medicamento  
_1107 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_medicamento` | bigint | no | IDENTITY |
| 2 | `nombre_medicamento` | nvarchar(250) | no |  |

## medicamento_paciente_visita  
_264004 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_medicamento_paciente_visita` | bigint | no | IDENTITY |
| 2 | `id_visita_clinica` | bigint | no |  |
| 3 | `id_medicamento` | bigint | no |  |

## observacion_paciente  
_159908 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_observacion_paciente` | bigint | no | IDENTITY |
| 2 | `id_participacion_sesion` | bigint | no |  |
| 3 | `id_exposicion_musical` | bigint | sí |  |
| 4 | `id_observador` | bigint | sí |  |
| 5 | `fecha_hora_observacion` | datetime2 | no |  |
| 6 | `descripcion_observacion` | nvarchar(1000) | no |  |
| 7 | `tipo_observacion` | nvarchar(30) | no |  |

## paciente  
_22651 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_paciente` | bigint | no | IDENTITY |
| 2 | `codigo_paciente` | nvarchar(60) | no |  |
| 3 | `sexo` | nvarchar(20) | sí |  |
| 4 | `estado_seguimiento` | nvarchar(30) | no | DEFAULT ('ACTIVO') |
| 5 | `fecha_ingreso_programa` | date | no |  |
| 6 | `fecha_salida_programa` | date | sí |  |
| 7 | `escenario` | nvarchar(30) | no | DEFAULT ('HIBRIDO') |
| 8 | `id_usuario_registro` | bigint | sí |  |

## participacion_sesion  
_275012 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_participacion_sesion` | bigint | no | IDENTITY |
| 2 | `id_sesion_musical` | bigint | no |  |
| 3 | `id_paciente` | bigint | no |  |
| 4 | `fecha_hora_ingreso_paciente` | datetime2 | sí |  |
| 5 | `fecha_hora_salida_paciente` | datetime2 | sí |  |
| 6 | `estado_participacion` | nvarchar(30) | no | DEFAULT ('COMPLETA') |
| 7 | `motivo_interrupcion` | nvarchar(500) | sí |  |
| 8 | `experiencia_sesion` | nvarchar(20) | sí |  |
| 9 | `efecto_resto_dia` | nvarchar(20) | sí |  |
| 10 | `estado_respuesta_positiva` | nvarchar(30) | sí |  |
| 11 | `fecha_hora_primera_respuesta` | datetime2 | sí |  |
| 12 | `minutos_hasta_primera_respuesta` | decimal(6,2) | sí |  |
| 13 | `puntaje_agitacion_antes` | tinyint | sí |  |
| 14 | `puntaje_agitacion_despues` | tinyint | sí |  |
| 15 | `comentarios` | nvarchar(500) | sí |  |

## perfil_genetico_paciente  
_20040 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_perfil_genetico_paciente` | bigint | no | IDENTITY |
| 2 | `id_paciente` | bigint | no |  |
| 3 | `genotipo_apoe` | nvarchar(20) | sí |  |
| 4 | `cantidad_alelos_apoe_e4` | tinyint | sí |  |

## permiso  
_16 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_permiso` | bigint | no | IDENTITY |
| 2 | `codigo_permiso` | nvarchar(60) | no |  |
| 3 | `tipo_recurso` | nvarchar(20) | no |  |
| 4 | `codigo_recurso` | nvarchar(30) | no |  |
| 5 | `accion` | nvarchar(20) | no |  |
| 6 | `descripcion` | nvarchar(300) | sí |  |

## resultado_evaluacion  
_530141 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_resultado_evaluacion` | bigint | no | IDENTITY |
| 2 | `id_evaluacion_paciente` | bigint | no |  |
| 3 | `id_instrumento_evaluacion` | bigint | no |  |
| 4 | `puntuacion_obtenida` | decimal(18,6) | sí |  |
| 5 | `estado_puntaje` | nvarchar(20) | no | DEFAULT ('VALIDO') |
| 6 | `motivo_sin_puntuacion` | nvarchar(100) | sí |  |
| 7 | `forma_calculo_puntuacion` | nvarchar(100) | sí |  |

## rol_permiso  
_25 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_rol_sistema` | bigint | no |  |
| 2 | `id_permiso` | bigint | no |  |

## rol_sistema  
_4 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_rol_sistema` | bigint | no | IDENTITY |
| 2 | `codigo_rol` | nvarchar(40) | no |  |
| 3 | `nombre_rol` | nvarchar(100) | no |  |
| 4 | `alcance_datos` | nvarchar(20) | no |  |
| 5 | `descripcion` | nvarchar(400) | sí |  |

## sesion_musical  
_186802 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_sesion_musical` | bigint | no | IDENTITY |
| 2 | `codigo_sesion` | nvarchar(100) | no |  |
| 3 | `modalidad_sesion` | nvarchar(30) | no |  |
| 4 | `tipo_actividad` | nvarchar(40) | no | DEFAULT ('ESCUCHA') |
| 5 | `fecha_hora_inicio_sesion` | datetime2 | no |  |
| 6 | `fecha_hora_inicio_musica` | datetime2 | sí |  |
| 7 | `fecha_hora_fin_sesion` | datetime2 | no |  |
| 8 | `id_lista_reproduccion` | bigint | sí |  |
| 9 | `id_responsable` | bigint | no |  |

## sintoma_visita  
_425684 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_sintoma_visita` | bigint | no | IDENTITY |
| 2 | `id_visita_clinica` | bigint | no |  |
| 3 | `nombre_sintoma` | nvarchar(60) | no |  |
| 4 | `presenta_sintoma` | bit | sí |  |
| 5 | `severidad_sintoma` | nvarchar(20) | sí |  |

## usuario_sistema  
_9 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_usuario_sistema` | bigint | no | IDENTITY |
| 2 | `codigo_personal` | nvarchar(50) | no |  |
| 3 | `nombre_completo` | nvarchar(150) | no |  |
| 4 | `cargo_operativo` | nvarchar(60) | no |  |
| 5 | `username` | nvarchar(60) | no |  |
| 6 | `email` | nvarchar(150) | no |  |
| 7 | `password_hash` | nvarchar(255) | no |  |
| 8 | `id_rol_sistema` | bigint | no |  |
| 9 | `activo` | bit | no | DEFAULT ((1)) |
| 10 | `fecha_creacion` | datetime2 | no | DEFAULT (sysutcdatetime()) |
| 11 | `ultimo_acceso` | datetime2 | sí |  |

## valor_caracteristica_cancion  
_754 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_valor_caracteristica_cancion` | bigint | no | IDENTITY |
| 2 | `id_cancion` | bigint | no |  |
| 3 | `id_caracteristica_musical` | bigint | no |  |
| 4 | `valor_numerico` | float | sí |  |
| 5 | `valor_texto` | nvarchar(max) | sí |  |

## visita_clinica  
_108738 filas_

| # | Columna | Tipo | Nulo | Extra |
|---|---|---|---|---|
| 1 | `id_visita_clinica` | bigint | no | IDENTITY |
| 2 | `id_paciente` | bigint | no |  |
| 3 | `id_centro_atencion` | bigint | sí |  |
| 4 | `numero_visita` | int | no |  |
| 5 | `fecha_visita` | date | no |  |
| 6 | `edad_paciente_en_visita` | decimal(5,2) | sí |  |
| 7 | `anios_educacion_completados` | smallint | sí |  |
| 8 | `estado_civil` | nvarchar(20) | sí |  |
| 9 | `tipo_residencia` | nvarchar(30) | sí |  |
| 10 | `id_usuario_registro` | bigint | sí |  |

## Restricciones e índices

### Claves primarias, únicas e índices

| Tabla | Nombre | Tipo | Columnas |
|---|---|---|---|
| agitacion_turno | PK__agitacio__306B6A1F8383096E | PK | id_agitacion_turno |
| agitacion_turno | IX_agiturno_paciente_fecha | IDX | id_paciente,fecha_turno |
| agitacion_turno | UQ_agiturno_paciente_fecha_turno | UQ | id_paciente,fecha_turno,tipo_turno |
| artista_musical | PK__artista___461D3AD1CF6C80C2 | PK | id_artista_musical |
| cancion | PK__cancion__A033DA76DCFEB119 | PK | id_cancion |
| cancion_artista | PK__cancion___0DF399B53F72D6F7 | PK | id_cancion_artista |
| cancion_etiqueta | PK__cancion___DA35DF25412AD8F5 | PK | id_cancion_etiqueta |
| cancion_etiqueta | UQ_cancion_etiqueta | UQ | id_cancion,id_etiqueta_musical |
| caracteristica_musical | PK__caracter__4CFA997CA469C82A | PK | id_caracteristica_musical |
| centro_atencion | PK__centro_a__68153CB4083D73E4 | PK | id_centro_atencion |
| centro_atencion | UQ__centro_a__298894E01CE59983 | UQ | codigo_centro_atencion |
| clasificacion_observacion | PK__clasific__838A3CAFBD8BEF42 | PK | id_clasificacion_observacion |
| diagnostico_paciente | PK__diagnost__C9469703D6652AD7 | PK | id_diagnostico_paciente |
| etiqueta_musical | PK__etiqueta__2CA6046D9B49489A | PK | id_etiqueta_musical |
| etiqueta_musical | UQ_etiqueta_tipo_nombre | UQ | tipo_etiqueta,nombre_etiqueta |
| evaluacion_paciente | PK__evaluaci__FAE8B808DFE1B220 | PK | id_evaluacion_paciente |
| evaluacion_paciente | IX_eval_paciente_fecha | IDX | id_paciente,fecha_hora_evaluacion |
| exposicion_musical | PK__exposici__30DB09D7210772FC | PK | id_exposicion_musical |
| exposicion_musical | IX_expo_participacion | IDX | id_participacion_sesion |
| instrumento_evaluacion | PK__instrume__6851545654A07AE1 | PK | id_instrumento_evaluacion |
| instrumento_evaluacion | UQ__instrume__76D6B7012ADAC6AA | UQ | codigo_instrumento |
| lista_reproduccion | PK__lista_re__112A184D94E6DD26 | PK | id_lista_reproduccion |
| lista_reproduccion_cancion | PK__lista_re__ECA5B87EA588E555 | PK | id_lista_reproduccion_cancion |
| lista_reproduccion_cancion | UQ_lista_orden | UQ | id_lista_reproduccion,orden_cancion_en_lista |
| medicamento | PK__medicame__2588C0323900BEDB | PK | id_medicamento |
| medicamento_paciente_visita | PK__medicame__10B06AF0DBD0D27F | PK | id_medicamento_paciente_visita |
| medicamento_paciente_visita | UQ_visita_medicamento | UQ | id_visita_clinica,id_medicamento |
| observacion_paciente | PK__observac__6C9E8CA17A734A57 | PK | id_observacion_paciente |
| paciente | PK__paciente__2C2C72BBAE27F4BB | PK | id_paciente |
| paciente | IX_paciente_escenario | IDX | escenario |
| paciente | UQ__paciente__94DC8C4D17363B18 | UQ | codigo_paciente |
| participacion_sesion | PK__particip__06615421CB0345DC | PK | id_participacion_sesion |
| participacion_sesion | IX_part_paciente_sesion | IDX | id_paciente,id_sesion_musical |
| participacion_sesion | UQ_sesion_paciente | UQ | id_sesion_musical,id_paciente |
| perfil_genetico_paciente | PK__perfil_g__C24565DB6AD5D927 | PK | id_perfil_genetico_paciente |
| perfil_genetico_paciente | UQ__perfil_g__2C2C72BA15545CDF | UQ | id_paciente |
| permiso | PK__permiso__228F224F14D2E3D1 | PK | id_permiso |
| permiso | UQ__permiso__EAB729F032EADA91 | UQ | codigo_permiso |
| resultado_evaluacion | PK__resultad__9F6FB45635AAFE84 | PK | id_resultado_evaluacion |
| resultado_evaluacion | IX_reseval_inst_eval | IDX | id_instrumento_evaluacion,id_evaluacion_paciente |
| rol_permiso | PK_rol_permiso | PK | id_rol_sistema,id_permiso |
| rol_sistema | PK__rol_sist__E33B98D7E2B168BC | PK | id_rol_sistema |
| rol_sistema | UQ__rol_sist__1F78389F85F96831 | UQ | codigo_rol |
| sesion_musical | PK__sesion_m__62F2083C65CFE7DB | PK | id_sesion_musical |
| sesion_musical | IX_sesion_fecha_resp | IDX | fecha_hora_inicio_sesion,id_responsable |
| sesion_musical | UQ__sesion_m__470E4E929D86D275 | UQ | codigo_sesion |
| sintoma_visita | PK__sintoma___0DCFA8BAF7F45389 | PK | id_sintoma_visita |
| sintoma_visita | UQ_visita_sintoma | UQ | id_visita_clinica,nombre_sintoma |
| usuario_sistema | PK__usuario___5300FBD8AD7100CF | PK | id_usuario_sistema |
| usuario_sistema | UQ__usuario___AB6E6164794CB73C | UQ | email |
| usuario_sistema | UQ__usuario___D1B1F475BD637366 | UQ | codigo_personal |
| usuario_sistema | UQ__usuario___F3DBC572B960F5DE | UQ | username |
| valor_caracteristica_cancion | PK__valor_ca__08690553D8895FF2 | PK | id_valor_caracteristica_cancion |
| valor_caracteristica_cancion | UQ_cancion_caracteristica | UQ | id_cancion,id_caracteristica_musical |
| visita_clinica | PK__visita_c__4264A8D5815EEC7D | PK | id_visita_clinica |
| visita_clinica | IX_visita_paciente_fecha | IDX | id_paciente,fecha_visita |
| visita_clinica | UQ_visita_paciente_numero | UQ | id_paciente,numero_visita |

### Claves foráneas (todas habilitadas y confiables, `NO ACTION`)

| Tabla | Columna(s) | Referencia |
|---|---|---|
| agitacion_turno | id_paciente | paciente(id_paciente) |
| agitacion_turno | id_responsable | usuario_sistema(id_usuario_sistema) |
| cancion_artista | id_artista_musical | artista_musical(id_artista_musical) |
| cancion_artista | id_cancion | cancion(id_cancion) |
| cancion_etiqueta | id_cancion | cancion(id_cancion) |
| cancion_etiqueta | id_etiqueta_musical | etiqueta_musical(id_etiqueta_musical) |
| clasificacion_observacion | id_observacion_paciente | observacion_paciente(id_observacion_paciente) |
| diagnostico_paciente | id_paciente | paciente(id_paciente) |
| diagnostico_paciente | id_visita_clinica | visita_clinica(id_visita_clinica) |
| evaluacion_paciente | id_evaluador | usuario_sistema(id_usuario_sistema) |
| evaluacion_paciente | id_exposicion_musical | exposicion_musical(id_exposicion_musical) |
| evaluacion_paciente | id_paciente | paciente(id_paciente) |
| evaluacion_paciente | id_participacion_sesion | participacion_sesion(id_participacion_sesion) |
| evaluacion_paciente | id_visita_clinica | visita_clinica(id_visita_clinica) |
| exposicion_musical | id_cancion | cancion(id_cancion) |
| exposicion_musical | id_participacion_sesion | participacion_sesion(id_participacion_sesion) |
| lista_reproduccion_cancion | id_cancion | cancion(id_cancion) |
| lista_reproduccion_cancion | id_lista_reproduccion | lista_reproduccion(id_lista_reproduccion) |
| medicamento_paciente_visita | id_medicamento | medicamento(id_medicamento) |
| medicamento_paciente_visita | id_visita_clinica | visita_clinica(id_visita_clinica) |
| observacion_paciente | id_exposicion_musical | exposicion_musical(id_exposicion_musical) |
| observacion_paciente | id_observador | usuario_sistema(id_usuario_sistema) |
| observacion_paciente | id_participacion_sesion | participacion_sesion(id_participacion_sesion) |
| paciente | id_usuario_registro | usuario_sistema(id_usuario_sistema) |
| participacion_sesion | id_paciente | paciente(id_paciente) |
| participacion_sesion | id_sesion_musical | sesion_musical(id_sesion_musical) |
| perfil_genetico_paciente | id_paciente | paciente(id_paciente) |
| resultado_evaluacion | id_evaluacion_paciente | evaluacion_paciente(id_evaluacion_paciente) |
| resultado_evaluacion | id_instrumento_evaluacion | instrumento_evaluacion(id_instrumento_evaluacion) |
| rol_permiso | id_permiso | permiso(id_permiso) |
| rol_permiso | id_rol_sistema | rol_sistema(id_rol_sistema) |
| sesion_musical | id_lista_reproduccion | lista_reproduccion(id_lista_reproduccion) |
| sesion_musical | id_responsable | usuario_sistema(id_usuario_sistema) |
| sintoma_visita | id_visita_clinica | visita_clinica(id_visita_clinica) |
| usuario_sistema | id_rol_sistema | rol_sistema(id_rol_sistema) |
| valor_caracteristica_cancion | id_cancion | cancion(id_cancion) |
| valor_caracteristica_cancion | id_caracteristica_musical | caracteristica_musical(id_caracteristica_musical) |
| visita_clinica | id_centro_atencion | centro_atencion(id_centro_atencion) |
| visita_clinica | id_paciente | paciente(id_paciente) |
| visita_clinica | id_usuario_registro | usuario_sistema(id_usuario_sistema) |

### Restricciones CHECK (todas habilitadas y confiables)

| Tabla | Nombre | Definición |
|---|---|---|
| agitacion_turno | CHK_agiturno_cobertura | `([cobertura_observacion]='NO_OBSERVADO' OR [cobertura_observacion]='OBSERVACION_PARCIAL' OR [cobertura_observacion]='OBSERVADO')` |
| agitacion_turno | CHK_agiturno_episodios | `([total_episodios] IS NULL OR [total_episodios]>=(0))` |
| agitacion_turno | CHK_agiturno_tipo | `([tipo_turno]='NOCHE' OR [tipo_turno]='TARDE' OR [tipo_turno]='MANANA')` |
| evaluacion_paciente | CHK_eval_momento | `([momento_evaluacion]='SEGUIMIENTO' OR [momento_evaluacion]='INICIAL')` |
| exposicion_musical | CHK_expo_horas | `([fecha_hora_fin_cancion]>=[fecha_hora_inicio_cancion])` |
| paciente | CHK_paciente_escenario | `([escenario]='SINTETICO_IA' OR [escenario]='HIBRIDO')` |
| paciente | CHK_paciente_fechas | `([fecha_salida_programa] IS NULL OR [fecha_salida_programa]>=[fecha_ingreso_programa])` |
| participacion_sesion | CHK_part_agit_antes | `([puntaje_agitacion_antes] IS NULL OR [puntaje_agitacion_antes]>=(0) AND [puntaje_agitacion_antes]<=(16))` |
| participacion_sesion | CHK_part_agit_desp | `([puntaje_agitacion_despues] IS NULL OR [puntaje_agitacion_despues]>=(0) AND [puntaje_agitacion_despues]<=(16))` |
| participacion_sesion | CHK_part_efecto | `([efecto_resto_dia] IS NULL OR ([efecto_resto_dia]='NO_SABE' OR [efecto_resto_dia]='NEGATIVO' OR [efecto_resto_dia]='NEUTRO' OR [efecto_resto_dia]='POSITIVO'))` |
| participacion_sesion | CHK_part_estado | `([estado_participacion]='AUSENTE' OR [estado_participacion]='INTERRUMPIDA' OR [estado_participacion]='COMPLETA')` |
| participacion_sesion | CHK_part_exp | `([experiencia_sesion] IS NULL OR ([experiencia_sesion]='NO_SABE' OR [experiencia_sesion]='NEGATIVA' OR [experiencia_sesion]='NEUTRA' OR [experiencia_sesion]='POSITIVA'))` |
| participacion_sesion | CHK_part_latencia | `([minutos_hasta_primera_respuesta] IS NULL OR [minutos_hasta_primera_respuesta]>=(0))` |
| participacion_sesion | CHK_part_resp | `([estado_respuesta_positiva] IS NULL OR ([estado_respuesta_positiva]='NO_OBSERVADA' OR [estado_respuesta_positiva]='SIN_RESPUESTA' OR [estado_respuesta_positiva]='OBSERVADA'))` |
| permiso | CHK_permiso_accion | `([accion]='GESTIONAR' OR [accion]='ESCRIBIR' OR [accion]='LEER')` |
| permiso | CHK_permiso_tipo | `([tipo_recurso]='ADMIN' OR [tipo_recurso]='REPORTE' OR [tipo_recurso]='FICHA')` |
| resultado_evaluacion | CHK_reseval_estado | `([estado_puntaje]='NO_CONSTA' OR [estado_puntaje]='NO_EVALUABLE' OR [estado_puntaje]='VALIDO')` |
| rol_sistema | CHK_rol_alcance | `([alcance_datos]='PROPIOS' OR [alcance_datos]='GLOBAL')` |
| sesion_musical | CHK_sesion_horas | `([fecha_hora_fin_sesion]>=[fecha_hora_inicio_sesion])` |
| sesion_musical | CHK_sesion_inicio_musica | `([fecha_hora_inicio_musica] IS NULL OR [fecha_hora_inicio_musica]>=[fecha_hora_inicio_sesion] AND [fecha_hora_inicio_musica]<=[fecha_hora_fin_sesion])` |
| sesion_musical | CHK_sesion_modalidad | `([modalidad_sesion]='GRUPAL' OR [modalidad_sesion]='INDIVIDUAL')` |
| usuario_sistema | CHK_usuario_cargo | `([cargo_operativo]='CUIDADOR_ASISTENCIAL' OR [cargo_operativo]='ENFERMERO' OR [cargo_operativo]='TERAPEUTA' OR [cargo_operativo]='EVALUADOR_CLINICO' OR [cargo_operativo]='DIRECTOR')` |
