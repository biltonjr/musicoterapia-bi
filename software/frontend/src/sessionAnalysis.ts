import type { Member } from './dimensionalScope'

export const sessionsPath = '/api/analisis-dimensionales/sesiones'

export const sessionDimensions = [
  { label: 'Tiempo', levels: [
    ['anio', 'Año'], ['trimestre', 'Trimestre'], ['mes', 'Mes'], ['fecha', 'Fecha'],
  ] },
  { label: 'Música', levels: [
    ['genero', 'Género'], ['artista', 'Artista'], ['pista', 'Pista'], ['lista', 'Lista de reproducción'],
  ] },
  { label: 'Intervención', levels: [['actividad', 'Actividad'], ['modalidad', 'Modalidad']] },
  { label: 'Paciente', levels: [
    ['etapa', 'Etapa cognitiva'], ['edad', 'Edad en la primera visita'], ['sexo', 'Sexo'], ['paciente', 'Código de paciente'],
  ] },
  { label: 'Cuidador', levels: [['rol', 'Rol del responsable'], ['responsable', 'Código del responsable']] },
] as const

export const cutControls = [
  ['escenario', 'Escenario'], ['periodo', 'Periodo'], ['cdr', 'CDR inicial'], ['inclusion', 'Población'],
] as const

export type Level = typeof sessionDimensions[number]['levels'][number][0]
export type Control = Level | typeof cutControls[number][0]
export type FilterLevel = Exclude<Control, 'periodo'>

export const levelLabels = Object.fromEntries(
  sessionDimensions.flatMap<readonly [Level, string]>(group => group.levels),
) as Record<Level, string>

export function levelInSentence(level: Level) {
  return levelLabels[level].replace(/^\p{Lu}(?=\p{Ll})/u, letter => letter.toLowerCase())
}

export const drillLevels: Partial<Record<Level, Level>> = {
  anio: 'trimestre', trimestre: 'mes', mes: 'fecha',
  genero: 'artista', artista: 'pista', lista: 'pista',
  modalidad: 'actividad', etapa: 'paciente', edad: 'paciente', sexo: 'paciente', rol: 'responsable',
}
export const sessionControlGroups = [{ label: 'Filtros del corte', levels: cutControls }, ...sessionDimensions]
export const sessionSearchLevels = new Set<FilterLevel>(['paciente', 'edad', 'fecha', 'mes', 'pista', 'lista', 'artista', 'genero', 'responsable'])
export const initialControls: Control[] = ['escenario', 'periodo', 'modalidad', 'cdr', 'genero', 'inclusion']

export const measureGroups = [
  { label: 'Experiencia', columns: [
    { key: 'valoradas', label: 'Valoradas', detail: 'Participaciones valoradas como positivas, neutras o negativas.' },
    { key: 'positivas', label: 'Positivas', detail: 'Participaciones con experiencia positiva.' },
  ] },
  { label: 'Duración', columns: [
    { key: 'minutos', label: 'Participación (min)', detail: 'Suma de minutos de participación.' },
  ] },
  { label: 'Respuesta positiva', columns: [
    { key: 'latencia', label: 'Latencia acumulada (min)', detail: 'Suma de los minutos registrados hasta la primera respuesta positiva.' },
    { key: 'con_respuesta', label: 'Con respuesta', detail: 'Participaciones con una primera respuesta positiva observada.' },
    { key: 'sin_respuesta', label: 'Sin respuesta', detail: 'Participaciones observadas en las que se registró la ausencia de respuesta positiva.' },
  ] },
  { label: 'Agitación breve', columns: [
    { key: 'agitacion_antes', label: 'Puntos antes', detail: 'Suma de los puntajes antes de la sesión para participaciones con ambos puntajes.' },
    { key: 'agitacion_despues', label: 'Puntos después', detail: 'Suma de los puntajes después de la sesión para esas mismas participaciones.' },
    { key: 'con_agitacion', label: 'Con ambos puntajes', detail: 'Participaciones con puntajes de agitación antes y después.' },
  ] },
] as const

export const measures = measureGroups.flatMap(group => [...group.columns] as (typeof measureGroups[number]['columns'][number])[])
type MeasureKey = typeof measures[number]['key']
export type Measures = Record<MeasureKey, number | null>
export type Analysis = {
  total: Measures
  filas: Member[]
  celdas: { fila: string; medidas: Measures }[]
  paginas_filas: number
}
export type MusicComparison = {
  filas: Member[]
  columnas: Member[]
  celdas: { fila: string; columna: string; medidas: Measures }[]
  paginas_filas: number
}
const decimals = new Intl.NumberFormat('es-PE', { maximumFractionDigits: 2 })

export function displayValue(value: number | null | undefined) {
  return value == null ? '—' : decimals.format(value)
}

function divide(value: number | null, base: number | null, scale = 1) {
  return value !== null && base !== null && base > 0 ? value / base * scale : null
}

export function sessionIndicators(measures: Measures) {
  const observations = measures.con_respuesta === null || measures.sin_respuesta === null
    ? null : measures.con_respuesta + measures.sin_respuesta
  const difference = measures.agitacion_antes === null || measures.agitacion_despues === null
    ? null : measures.agitacion_antes - measures.agitacion_despues

  return {
    experiencia: divide(measures.positivas, measures.valoradas, 100),
    primeraRespuesta: divide(measures.latencia, measures.con_respuesta),
    sinRespuesta: divide(measures.sin_respuesta, observations, 100),
    agitacionAntes: divide(measures.agitacion_antes, measures.con_agitacion),
    agitacionDespues: divide(measures.agitacion_despues, measures.con_agitacion),
    reduccionAgitacion: divide(difference, measures.con_agitacion),
    observaciones: observations,
  }
}
