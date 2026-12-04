import type { Member } from './dimensionalScope'
import { cutControls, sessionDimensions, sessionSearchLevels } from './sessionAnalysis'
import type { Control, FilterLevel } from './sessionAnalysis'

export const evaluationPath = '/api/analisis-dimensionales/evaluaciones'
export type EvaluationFilter = FilterLevel | 'centro'
export const evaluationControlGroups = [
  { label: 'Filtros del corte', levels: [...cutControls, ['centro', 'Centro de atención']] as const },
  ...sessionDimensions,
]
export const evaluationSearchLevels = new Set<EvaluationFilter>([...sessionSearchLevels, 'centro'])
export const evaluationControls: readonly Control[] = ['escenario', 'periodo', 'cdr', 'etapa', 'genero', 'inclusion']

export const evaluationMeasures = {
  cmai: [
    { key: 'puntaje_cmai', label: 'Suma de puntajes', detail: 'Suma de los puntajes CMAI de todas las evaluaciones válidas del corte.' },
    { key: 'evaluaciones_cmai', label: 'Evaluaciones válidas', detail: 'Evaluaciones con puntaje CMAI válido, sean o no parte de un par.' },
    { key: 'pares_cmai', label: 'Pares válidos', detail: 'Pares con CMAI inicial y último seguimiento válido.' },
    { key: 'basal_cmai', label: 'Suma basal del par', detail: 'Suma de los puntajes CMAI iniciales de los pares válidos.' },
    { key: 'seguimiento_cmai', label: 'Suma en seguimiento', detail: 'Suma de los puntajes CMAI del último seguimiento de los mismos pares.' },
    { key: 'reduccion_cmai', label: 'Reducción acumulada', detail: 'Suma de las diferencias entre el puntaje inicial y el de seguimiento de cada par CMAI.' },
    { key: 'respondedores_cmai', label: 'Respondedores ≥ 6 pts', detail: 'Pares CMAI en los que el puntaje bajó al menos 6 puntos.' },
  ],
  csdd: [
    { key: 'puntaje_csdd', label: 'Suma de puntajes', detail: 'Suma de los puntajes CSDD de todas las evaluaciones válidas del corte.' },
    { key: 'evaluaciones_csdd', label: 'Evaluaciones válidas', detail: 'Evaluaciones con puntaje CSDD válido, sean o no parte de un par.' },
    { key: 'pares_csdd', label: 'Pares válidos', detail: 'Pares con CSDD inicial y último seguimiento válido.' },
    { key: 'basal_csdd', label: 'Suma basal del par', detail: 'Suma de los puntajes CSDD iniciales de los pares válidos.' },
    { key: 'seguimiento_csdd', label: 'Suma en seguimiento', detail: 'Suma de los puntajes CSDD del último seguimiento de los mismos pares.' },
    { key: 'reduccion_csdd', label: 'Reducción acumulada', detail: 'Suma de las diferencias entre el puntaje inicial y el de seguimiento de cada par CSDD.' },
    { key: 'basal_csdd_mayor_10', label: 'Pares con basal > 10', detail: 'Pares CSDD con un puntaje inicial mayor que 10.' },
    { key: 'cruzan_corte_csdd', label: 'Cruzan de > 10 a ≤ 10', detail: 'Pares con un puntaje inicial mayor que 10 y un seguimiento de 10 o menos.' },
  ],
} as const

export type Instrument = keyof typeof evaluationMeasures
export const instruments = ['cmai', 'csdd'] as const
export type EvaluationMeasures = Record<typeof evaluationMeasures[Instrument][number]['key'], number>
type MeasureRow = { medidas: EvaluationMeasures }
export type EvaluationAnalysis = {
  total: EvaluationMeasures
  filas: (Member & MeasureRow)[]
  paginas_filas: number
  trimestres: (MeasureRow & { trimestre: string })[]
}

export function evaluationStats(measures: EvaluationMeasures, instrument: Instrument) {
  const pairs = measures[`pares_${instrument}`]
  const evaluations = measures[`evaluaciones_${instrument}`]
  const base = instrument === 'cmai' ? pairs : measures.basal_csdd_mayor_10
  const responses = instrument === 'cmai' ? measures.respondedores_cmai : measures.cruzan_corte_csdd
  return {
    pairs,
    evaluations,
    average: evaluations > 0 ? measures[`puntaje_${instrument}`] / evaluations : null,
    baseline: pairs > 0 ? measures[`basal_${instrument}`] / pairs : null,
    followup: pairs > 0 ? measures[`seguimiento_${instrument}`] / pairs : null,
    reduction: pairs > 0 ? measures[`reduccion_${instrument}`] / pairs : null,
    base,
    responses,
    responseRate: base > 0 ? 100 * responses / base : null,
  }
}
