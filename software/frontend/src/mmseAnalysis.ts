import type { Member } from './dimensionalScope'
import { cutControls, sessionDimensions } from './sessionAnalysis'

export const mmsePath = '/api/analisis-dimensionales/mmse'
type MmseDimension = Extract<typeof sessionDimensions[number], { label: 'Tiempo' | 'Intervención' | 'Paciente' }>
export const mmseDimensions = sessionDimensions.filter((group): group is MmseDimension =>
  group.label === 'Tiempo' || group.label === 'Intervención' || group.label === 'Paciente')

export type MmseLevel = MmseDimension['levels'][number][0]
export type MmseFilter = MmseLevel | Exclude<typeof cutControls[number][0], 'periodo'>
export const mmseDrill: Partial<Record<MmseLevel, MmseLevel>> = {
  anio: 'trimestre', trimestre: 'mes', mes: 'fecha', modalidad: 'actividad', etapa: 'paciente', edad: 'paciente', sexo: 'paciente',
}
export const mmseControlGroups = [{ label: 'Filtros del corte', levels: cutControls }, ...mmseDimensions]
export const mmseSearchLevels = new Set<MmseFilter>(['paciente', 'edad', 'fecha', 'mes'])
export const mmseControls: readonly (MmseFilter | 'periodo')[] = ['escenario', 'periodo', 'cdr', 'etapa', 'modalidad', 'inclusion']

export const mmseMeasures = [
  { key: 'puntaje', label: 'Suma de puntajes MMSE', detail: 'Suma de todos los puntajes válidos del periodo.' },
  { key: 'evaluaciones', label: 'Evaluaciones válidas', detail: 'Evaluaciones con puntaje MMSE válido.' },
  { key: 'pacientes', label: 'Pacientes con MMSE válido', detail: 'Pacientes con al menos un MMSE válido en el corte. Se contabilizan en su última fecha válida.' },
  { key: 'puntaje_ultimo', label: 'Suma de últimos puntajes', detail: 'Suma del último puntaje MMSE válido por paciente dentro del corte.' },
  { key: 'pacientes_con_variacion', label: 'Pacientes con dos fechas válidas', detail: 'Pacientes con MMSE válido en al menos dos fechas distintas del corte.' },
  { key: 'variacion', label: 'Variación acumulada', detail: 'Suma de las diferencias entre el último y el primer puntaje válido de cada paciente con dos fechas válidas.' },
] as const

export type MmseMeasures = Record<typeof mmseMeasures[number]['key'], number>
type MeasureRow = { medidas: MmseMeasures }
export type MmseAnalysis = {
  total: MmseMeasures
  filas: (Member & MeasureRow)[]
  paginas_filas: number
  trimestres: ({ trimestre: string } & MeasureRow)[]
}

export function mmseStats(measures: MmseMeasures) {
  return {
    average: measures.evaluaciones > 0 ? measures.puntaje / measures.evaluaciones : null,
    latest: measures.pacientes > 0 ? measures.puntaje_ultimo / measures.pacientes : null,
    change: measures.pacientes_con_variacion > 0 ? measures.variacion / measures.pacientes_con_variacion : null,
  }
}

const signed = new Intl.NumberFormat('es-PE', { maximumFractionDigits: 2, signDisplay: 'exceptZero' })

export function displayChange(value: number | null) {
  return value === null ? '—' : signed.format(value)
}
