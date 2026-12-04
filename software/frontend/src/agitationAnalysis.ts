import type { Member } from './dimensionalScope'
import { cutControls, drillLevels, sessionDimensions, sessionSearchLevels } from './sessionAnalysis'
import type { FilterLevel, Level } from './sessionAnalysis'

export const agitationPath = '/api/analisis-dimensionales/agitacion'
export const agitationDimensions = [
  { label: 'Turno', levels: [['turno', 'Tipo de turno']] },
  ...sessionDimensions,
] as const
export type AgitationLevel = Level | 'turno'
export type AgitationFilter = FilterLevel | 'turno'
export const agitationDrill: Partial<Record<AgitationLevel, AgitationLevel>> = drillLevels
export const agitationControlGroups = [{ label: 'Filtros del corte', levels: cutControls }, ...agitationDimensions]
export const agitationSearchLevels = new Set<AgitationFilter>(sessionSearchLevels)
export const agitationControls: readonly (AgitationFilter | 'periodo')[] = ['escenario', 'periodo', 'turno', 'cdr', 'genero', 'inclusion']

export const agitationMeasures = [
  { key: 'episodios', label: 'Episodios de agitación', detail: 'Episodios registrados en turnos con observación válida.' },
  { key: 'turnos', label: 'Turnos válidos', detail: 'Turnos observados con un conteo registrado de episodios, incluso cuando el conteo fue cero.' },
  { key: 'episodios_inicial', label: 'Episodios iniciales', detail: 'Episodios en el primer trimestre observado de cada paciente comparable.' },
  { key: 'turnos_inicial', label: 'Turnos válidos iniciales', detail: 'Turnos válidos del trimestre inicial de los pacientes comparables.' },
  { key: 'episodios_reciente', label: 'Episodios recientes', detail: 'Episodios en el último trimestre observado de cada paciente comparable.' },
  { key: 'turnos_reciente', label: 'Turnos válidos recientes', detail: 'Turnos válidos del trimestre reciente de los pacientes comparables.' },
] as const
export type AgitationMeasures = Record<typeof agitationMeasures[number]['key'], number>
export type AgitationComparison = {
  tasa_inicial: number | null
  tasa_reciente: number | null
  k7: number | null
  comparables: number
  bajaron: number
  subieron: number
}

export type AgitationAnalysis = {
  total: AgitationMeasures
  comparacion: AgitationComparison
  filas: (Member & { medidas: AgitationMeasures; comparacion: AgitationComparison })[]
  paginas_filas: number
  trimestres: ({ trimestre: string } & Pick<AgitationMeasures, 'episodios' | 'turnos'>)[]
}

export function observedRate(measures: Pick<AgitationMeasures, 'episodios' | 'turnos'>) {
  return measures.turnos > 0 ? measures.episodios / measures.turnos : null
}

const rates = new Intl.NumberFormat('es-PE', { maximumFractionDigits: 3 })
const signed = new Intl.NumberFormat('es-PE', { maximumFractionDigits: 3, signDisplay: 'exceptZero' })
export function displayRate(value: number | null) {
  return value === null ? '—' : rates.format(value)
}

export function displayReduction(value: number | null) {
  return value === null ? '—' : signed.format(value)
}
