import type { Member } from './dimensionalScope'

export const adherencePath = '/api/analisis-dimensionales/adherencia'
export const adherenceDimensions = [
  { label: 'Tiempo', levels: [['anio_iso', 'Año ISO'], ['semana_iso', 'Semana ISO']] },
  { label: 'Intervención', levels: [['actividad', 'Actividad'], ['modalidad', 'Modalidad']] },
  { label: 'Paciente', levels: [['etapa', 'Etapa cognitiva'], ['edad', 'Edad en la primera visita'], ['sexo', 'Sexo'], ['paciente', 'Código de paciente']] },
  { label: 'Cuidador', levels: [['rol', 'Rol del responsable'], ['responsable', 'Código del responsable']] },
] as const
const cutControls = [
  ['escenario', 'Escenario'], ['periodo', 'Periodo'], ['inclusion', 'Población'], ['centro', 'Centro de atención'],
] as const
export type AdherenceLevel = typeof adherenceDimensions[number]['levels'][number][0]
export type AdherenceFilter = AdherenceLevel | Exclude<typeof cutControls[number][0], 'periodo'>
export const adherenceLabels = Object.fromEntries(
  adherenceDimensions.flatMap<readonly [AdherenceLevel, string]>(dimension => dimension.levels),
) as Record<AdherenceLevel, string>

export const adherenceDrill: Partial<Record<AdherenceLevel, AdherenceLevel>> = {
  anio_iso: 'semana_iso', semana_iso: 'paciente', modalidad: 'actividad', etapa: 'paciente',
  edad: 'paciente', sexo: 'paciente', rol: 'responsable',
}
export const adherenceControlGroups = [{ label: 'Filtros del corte', levels: cutControls }, ...adherenceDimensions]
export const adherenceSearchLevels = new Set<AdherenceFilter>(['paciente', 'edad', 'semana_iso', 'responsable', 'centro'])
export const adherenceControls: readonly (AdherenceFilter | 'periodo')[] = ['escenario', 'periodo', 'centro', 'etapa', 'modalidad', 'inclusion']

export const adherenceMeasures = [
  { key: 'sesiones', label: 'Sesiones realizadas', detail: 'Participaciones completas o interrumpidas acumuladas durante las semanas del corte.' },
  { key: 'minutos', label: 'Minutos acumulados', detail: 'Minutos efectivos de participación registrados por paciente y semana.' },
  { key: 'en_intervencion', label: 'Paciente-semanas en intervención', detail: 'Semanas ISO desde la primera hasta la última sesión de cada paciente, incluidas las semanas intermedias sin sesiones.' },
  { key: 'cumplen', label: 'Paciente-semanas que cumplen', detail: 'Semanas de cada paciente con al menos 3 sesiones realizadas y 30 minutos efectivos.' },
] as const
export type AdherenceMeasures = Record<typeof adherenceMeasures[number]['key'], number>
export type Dose = { sesiones: number; minutos: number; cumple: boolean; paciente_semanas: number }
type DistributionKey = 'cumplen' | 'falta_frecuencia' | 'falta_duracion' | 'faltan_ambas'
type MeasureRow = { medidas: AdherenceMeasures }
export type AdherenceAnalysis = {
  total: AdherenceMeasures
  filas: (Member & MeasureRow)[]
  paginas_filas: number
  distribucion: Record<DistributionKey, number>
  semanas: (MeasureRow & { semana: string })[]
  etapas: (MeasureRow & { etapa: string })[]
  matriz: (MeasureRow & { semana: string; etapa: string })[]
  dosis: Dose[]
}

export function adherenceRate(measures: AdherenceMeasures) {
  return measures.en_intervencion ? 100 * measures.cumplen / measures.en_intervencion : null
}

export function weeklyAverage(value: number, measures: AdherenceMeasures) {
  return measures.en_intervencion ? value / measures.en_intervencion : null
}
