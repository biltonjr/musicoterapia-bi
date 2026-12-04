export const dimensions = [
  { label: 'Paciente', levels: [
    ['cdr', 'CDR inicial'], ['etapa', 'Etapa cognitiva'], ['sexo', 'Sexo'],
    ['grupo_edad', 'Grupo de edad'], ['edad', 'Edad en la primera visita'], ['diagnostico', 'Diagnóstico'],
    ['medicacion', 'Medicación'], ['centro', 'Centro de atención'], ['paciente', 'Código de paciente'],
    ['escenario', 'Escenario'], ['inclusion', 'Inclusión'],
  ] },
  { label: 'Tiempo', levels: [
    ['anio', 'Año'], ['trimestre', 'Trimestre'], ['mes', 'Mes'], ['fecha', 'Fecha'],
    ['anio_iso', 'Año ISO'], ['semana_iso', 'Semana ISO'],
  ] },
  { label: 'Música', levels: [
    ['genero', 'Género'], ['artista', 'Artista'], ['lista', 'Lista de reproducción'],
    ['decada', 'Década'], ['publicacion', 'Año de publicación'], ['pista', 'Pista'],
  ] },
  { label: 'Intervención', levels: [['actividad', 'Actividad'], ['modalidad', 'Modalidad']] },
  { label: 'Cuidador', levels: [['rol', 'Rol del responsable'], ['responsable', 'Código del responsable']] },
] as const

export type Level = typeof dimensions[number]['levels'][number][0]
export const levelLabels = Object.fromEntries(
  dimensions.flatMap<readonly [Level, string]>(group => group.levels),
) as Record<Level, string>
export function levelInSentence(level: Level) {
  return levelLabels[level].replace(/^\p{Lu}(?=\p{Ll})/u, letter => letter.toLowerCase())
}

export const drillLevels: Partial<Record<Level, Level>> = {
  cdr: 'paciente', etapa: 'paciente', sexo: 'paciente', grupo_edad: 'edad', edad: 'paciente',
  diagnostico: 'paciente', medicacion: 'paciente', centro: 'paciente', escenario: 'paciente', inclusion: 'paciente',
  anio: 'trimestre', trimestre: 'mes', mes: 'fecha', anio_iso: 'semana_iso', semana_iso: 'fecha',
  genero: 'pista', artista: 'pista', lista: 'pista', decada: 'publicacion', publicacion: 'pista', rol: 'responsable',
}
export type Control = Level | 'periodo'
export type Member = { valor: string; etiqueta: string }
export type Choice = Member & { disponible: boolean }
export type AnalysisFilter = Member & { nivel: Level }
export type Period = { desde: string; hasta: string }
export type Scope = { period: Period | null; filters: AnalysisFilter[] }

export const initialPeriod = { desde: '2022-01-01', hasta: '2024-12-31' }
export const initialControls: Control[] = ['escenario', 'periodo', 'modalidad', 'cdr', 'genero', 'inclusion']
export const initialFilters: AnalysisFilter[] = [
  { nivel: 'escenario', valor: 'HIBRIDO', etiqueta: 'Híbrido' },
  { nivel: 'inclusion', valor: 'Incluido', etiqueta: 'Pacientes elegibles' },
]

export const controlLabels: Record<Control, string> = { ...levelLabels, periodo: 'Periodo', inclusion: 'Población' }

export function scopeParams({ period, filters }: Scope, omit?: Level) {
  const params = new URLSearchParams({ escenario: 'AMBOS', poblacion: 'todos' })
  if (period) {
    params.set('desde', period.desde)
    params.set('hasta', period.hasta)
  } else {
    params.set('todo_periodo', 'true')
  }
  const selections = filters.filter(filter => filter.nivel !== omit).map(filter => filter.nivel + ':' + filter.valor).sort()
  selections.forEach(selection => params.append('filtro', selection))
  return params
}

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
export type Catalog = { valores: Choice[]; hay_mas: boolean }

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
