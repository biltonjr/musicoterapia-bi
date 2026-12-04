import type { Population, Scenario } from './operations'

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
export type ColumnLevel = Level | 'ninguna'
export const levelLabels = Object.fromEntries(
  dimensions.flatMap<readonly [Level, string]>(group => group.levels),
) as Record<Level, string>
export const drillLevels: Partial<Record<Level, Level>> = {
  cdr: 'paciente', etapa: 'paciente', sexo: 'paciente', grupo_edad: 'edad', edad: 'paciente',
  diagnostico: 'paciente', medicacion: 'paciente', centro: 'paciente', escenario: 'paciente', inclusion: 'paciente',
  anio: 'trimestre', trimestre: 'mes', mes: 'fecha', anio_iso: 'semana_iso', semana_iso: 'fecha',
  genero: 'pista', artista: 'pista', lista: 'pista', decada: 'publicacion', publicacion: 'pista', rol: 'responsable',
}
export const timeLevels = new Set<Level>(['anio', 'trimestre', 'mes', 'fecha', 'anio_iso', 'semana_iso'])

export type Member = { valor: string; etiqueta: string }
export type AnalysisFilter = Member & { nivel: Level }
export type Scope = {
  escenario: Scenario | 'AMBOS'
  poblacion: Population
  desde: string
  hasta: string
  filters: AnalysisFilter[]
}

export const initialScope: Scope = {
  escenario: 'HIBRIDO', poblacion: 'incluidos', desde: '2022-01-01', hasta: '2024-12-31', filters: [],
}

export function scopeParams(scope: Scope) {
  const { filters, ...datesAndPopulation } = scope
  const params = new URLSearchParams(datesAndPopulation)
  filters.forEach(filter => params.append('filtro', filter.nivel + ':' + filter.valor))
  return params
}

type MeasureKey = 'valoradas' | 'positivas' | 'minutos' | 'latencia' | 'con_respuesta' | 'sin_respuesta'
  | 'agitacion_antes' | 'agitacion_despues' | 'con_agitacion'
export type Measures = Record<MeasureKey, number | null>
export type Cell = { fila: string; columna: string; medidas: Measures }
export type Analysis = {
  total: Measures
  filas: Member[]
  columnas: Member[]
  celdas: Cell[]
  paginas_filas: number
  paginas_columnas: number
}

export type Metric = {
  id: string
  label: string
  unit: string
  formula: string
  numerator: MeasureKey
  denominator?: MeasureKey
  scale?: number
  base: string
}

export const metrics: Metric[] = [
  { id: 'K1', label: 'Experiencia positiva', unit: '%', numerator: 'positivas', denominator: 'valoradas',
    scale: 100, base: 'Participaciones valoradas', formula: '100 × participaciones positivas ÷ participaciones valoradas.' },
  { id: 'K6', label: 'Tiempo hasta la primera respuesta positiva', unit: 'min', numerator: 'latencia',
    denominator: 'con_respuesta', base: 'Participaciones con respuesta',
    formula: 'Minutos hasta la primera respuesta positiva ÷ participaciones con respuesta registrada.' },
  { id: 'M01', label: 'Participaciones con experiencia valorada', unit: '', numerator: 'valoradas',
    base: 'Participaciones valoradas', formula: 'Suma de participaciones con experiencia positiva, neutra o negativa.' },
  { id: 'M02', label: 'Participaciones con experiencia positiva', unit: '', numerator: 'positivas',
    base: 'Participaciones positivas', formula: 'Suma de participaciones con experiencia positiva.' },
  { id: 'M03', label: 'Minutos de participación', unit: 'min', numerator: 'minutos',
    base: 'Minutos de participación', formula: 'Suma de los minutos entre ingreso y salida del paciente en cada sesión.' },
  { id: 'M04', label: 'Minutos acumulados hasta la primera respuesta', unit: 'min', numerator: 'latencia',
    base: 'Minutos hasta la primera respuesta', formula: 'Suma de los minutos registrados hasta la primera respuesta positiva.' },
  { id: 'M05_con', label: 'Participaciones con respuesta', unit: '', numerator: 'con_respuesta',
    base: 'Participaciones con respuesta', formula: 'Suma de participaciones con una primera respuesta positiva observada.' },
  { id: 'M05_sin', label: 'Participaciones sin respuesta', unit: '', numerator: 'sin_respuesta',
    base: 'Participaciones sin respuesta', formula: 'Suma de participaciones observadas en las que se registró la ausencia de respuesta.' },
  { id: 'M06_antes', label: 'Agitación antes de la sesión', unit: 'pts', numerator: 'agitacion_antes',
    denominator: 'con_agitacion', base: 'Participaciones con ambos puntajes',
    formula: 'Suma de puntajes breves de agitación antes de la sesión ÷ participaciones con puntaje antes y después.' },
  { id: 'M06_despues', label: 'Agitación después de la sesión', unit: 'pts', numerator: 'agitacion_despues',
    denominator: 'con_agitacion', base: 'Participaciones con ambos puntajes',
    formula: 'Suma de puntajes breves de agitación después de la sesión ÷ participaciones con puntaje antes y después.' },
]

const decimals = new Intl.NumberFormat('es-PE', { maximumFractionDigits: 2 })

export function displayValue(value: number | null, unit = '') {
  if (value === null) return '—'
  return decimals.format(value) + (unit ? ' ' + unit : '')
}

export function readMetric(measures: Measures, metric: Metric) {
  const numerator = measures[metric.numerator]
  const base = measures[metric.denominator ?? metric.numerator]
  const value = metric.denominator && numerator !== null
    ? base ? (metric.scale ?? 1) * numerator / base : null
    : numerator
  return { value, base }
}
