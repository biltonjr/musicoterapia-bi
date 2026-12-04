import { useState } from 'react'

export type Member = { valor: string; etiqueta: string }
export type Catalog = { valores: (Member & { disponible: boolean })[]; hay_mas: boolean }
export type Period = { desde: string; hasta: string }
export type AnalysisFilter<L extends string> = Member & { nivel: L }
export type Scope<L extends string> = { period: Period | null; filters: AnalysisFilter<L>[] }
export type ControlGroup<L extends string> = { label: string; levels: readonly (readonly [L | 'periodo', string])[] }

const initialPeriod = { desde: '2022-01-01', hasta: '2024-12-31' }
export const defaultFilters = [
  { nivel: 'escenario', valor: 'HIBRIDO', etiqueta: 'Híbrido' },
  { nivel: 'inclusion', valor: 'Incluido', etiqueta: 'Pacientes elegibles' },
] as const

export function scopeParams<L extends string>({ period, filters }: Scope<L>, omit?: L) {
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

export function useDimensionalScope<Filter extends string, Level extends Filter>(
  initialLevel: Level, initialControls: readonly (Filter | 'periodo')[],
  initialFilters: readonly AnalysisFilter<Filter>[], drillLevels: Partial<Record<Level, Level>>,
) {
  type Control = Filter | 'periodo'
  const [controls, setControls] = useState(initialControls)
  const [period, setPeriod] = useState(initialPeriod)
  const [filters, setFilters] = useState(initialFilters)
  const [level, setLevel] = useState(initialLevel)
  const [trail, setTrail] = useState<AnalysisFilter<Level>[]>([])
  const [page, setPage] = useState(1)
  const pinned = new Map<Filter, Member>(trail.map(step => [step.nivel, step]))
  const scopedPeriod = controls.includes('periodo') ? period : null
  const ready = !scopedPeriod || Boolean(scopedPeriod.desde && scopedPeriod.hasta && scopedPeriod.desde <= scopedPeriod.hasta)
  const scope: Scope<Filter> = { period: scopedPeriod, filters: [...filters.filter(filter => !pinned.has(filter.nivel)), ...trail] }
  const nextLevel = drillLevels[level]

  function groupBy(value: Level) {
    setLevel(value)
    setTrail([])
    setPage(1)
  }

  function drill(member: Member) {
    if (!nextLevel) return
    setTrail(steps => [...steps, { ...member, nivel: level }])
    setLevel(nextLevel)
    setPage(1)
  }

  function goUp() {
    const parent = trail.at(-1)
    if (!parent) return
    setLevel(parent.nivel)
    setTrail(steps => steps.slice(0, -1))
    setPage(1)
  }

  return {
    level, trail, page, setPage, groupBy, drill, goUp, nextLevel, ready, scope,
    controlState: {
      controls, period, scope, ready, pinned,
      onPeriod: (value: Period) => { setPeriod(value); setPage(1) },
      onSelection: (name: Filter, members: Member[]) => {
        setFilters(items => [...items.filter(item => item.nivel !== name), ...members.map(member => ({ ...member, nivel: name }))])
        setPage(1)
      },
      onAdd: (control: Control) => { setControls(items => [...items, control]); setPage(1) },
      onRemove: (control: Control) => {
        setControls(items => items.filter(item => item !== control))
        setFilters(items => items.filter(item => item.nivel !== control))
        setPage(1)
      },
      onMove: (position: number, direction: -1 | 1) => {
        setControls(items => {
          const reordered = [...items]
          const target = position + direction
          if (target < 0 || target >= reordered.length) return items
          const [item] = reordered.splice(position, 1)
          reordered.splice(target, 0, item)
          return reordered
        })
      },
      onReset: () => {
        setControls(initialControls)
        setFilters(initialFilters)
        setPeriod(initialPeriod)
        groupBy(initialLevel)
      },
    },
  }
}
