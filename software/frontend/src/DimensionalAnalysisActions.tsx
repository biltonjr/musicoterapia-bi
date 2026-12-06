import { Maximize2, Sparkles } from 'lucide-react'
import { useAppContext } from './AppContext'
import type { AIContextItem } from './AppContext'
import type { Member, Scope } from './dimensionalScope'

type SheetResults = {
  total: object
  filas: (Member & { medidas?: object; comparacion?: object })[]
  celdas?: { fila: string; medidas: object }[]
  paginas_filas: number
}

export default function DimensionalAnalysisActions({ title, scope, level, levelLabel, page, data, indicators, onExpand }: {
  title: string
  scope: Scope<string>
  level: string
  levelLabel: string
  page: number
  data: SheetResults | null
  indicators: object | null
  onExpand: (trigger: HTMLButtonElement) => void
}) {
  const { openAIDrawer } = useAppContext()

  function analyze(trigger: HTMLButtonElement) {
    if (!data) return
    const cut = {
      periodo: scope.period ?? 'Todo el período con datos',
      nivel: levelLabel,
      filtros: scope.filters.filter(filter => filter.nivel !== 'paciente')
        .map(({ nivel, etiqueta }) => ({ nivel, etiqueta })),
      pacientes_seleccionados: scope.filters.filter(filter => filter.nivel === 'paciente').length,
    }
    const totals = { indicadores: indicators, medidas: data.total }
    const items: AIContextItem[] = [
      { id: 'totales', label: 'Indicadores y bases del corte', data: { corte: cut, ...totals } },
    ]
    const fullData: Record<string, unknown> = { corte: cut, totales_del_corte: totals }
    const includeGroups = level !== 'paciente' && data.filas.length > 0
    if (includeGroups) {
      const cells = new Map(data.celdas?.map(cell => [cell.fila, cell.medidas]))
      const detail = {
        pagina_visible: page,
        total_paginas: data.paginas_filas,
        filas_visibles: data.filas.map(row => ({
          grupo: row.etiqueta,
          medidas: row.medidas ?? cells.get(row.valor) ?? null,
          ...(row.comparacion ? { comparacion: row.comparacion } : {}),
        })),
      }
      items.push({ id: 'detalle', label: 'Grupos de la página visible', data: { corte: cut, ...detail } })
      fullData.detalle = detail
    }
    openAIDrawer(trigger, {
      pageTitle: title,
      summary: includeGroups
        ? 'El análisis usa los filtros, los totales del corte y los grupos de la página visible.'
        : 'El análisis usa los filtros y los totales del corte.',
      fullScopeLabel: 'Este análisis dimensional',
      fullData,
      items,
      suggestedPrompts: [
        'Resume los resultados y explica qué denominadores los respaldan.',
        'Señala qué conclusiones permite este corte y cuáles requieren más datos.',
      ],
    })
  }

  return <div className="da-result-actions">
    <button type="button" className="da-action da-ai-trigger" aria-haspopup="dialog" disabled={!data}
      onClick={event => analyze(event.currentTarget)}><Sparkles size={16} /> Analizar con IA</button>
    <button type="button" className="da-action da-expand-trigger" aria-label="Ampliar análisis" aria-haspopup="dialog"
      onClick={event => onExpand(event.currentTarget)}><Maximize2 size={16} /> <span>Ampliar</span></button>
  </div>
}
