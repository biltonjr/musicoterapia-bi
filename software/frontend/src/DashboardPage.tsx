import { useEffect, useMemo, useRef, useState } from 'react'
import * as echarts from 'echarts/core'
import { LineChart } from 'echarts/charts'
import { GridComponent, TooltipComponent } from 'echarts/components'
import { CanvasRenderer } from 'echarts/renderers'
import { BookOpen, Calculator, ExternalLink, FileSpreadsheet, Sparkles } from 'lucide-react'
import { useAppContext, usePageAIContext } from './AppContext'
import { useSession } from './Auth'
import {
  DEFAULT_THRESHOLDS,
  KPI_METADATA,
  evaluateSemaphore,
  formatThresholdRanges,
  isThresholdModified,
} from './metadata'
import type { KpiId, SemaphoreStatus, ThresholdMap } from './metadata'
import { populationLabels, scenarioLabels, useOperationQuery } from './operations'
import type { Population, Scenario } from './operations'
import './indicators.css'

echarts.use([LineChart, GridComponent, TooltipComponent, CanvasRenderer])

type Rated<T> = T & { estado: SemaphoreStatus }
type Filters = { escenario: Scenario | 'COMPARAR'; poblacion: Population; desde: string; hasta: string }
type Monthly = { mes: string; positivas: number; participaciones_validas: number; tasa_positiva: number | null }

type Dashboard = {
  filtros: { escenario: Scenario; alcance: 'global' | 'propios' }
  datos_desactualizados?: boolean
  k1?: Rated<{
    tasa_positiva: number | null
    positivas: number
    neutras: number
    negativas: number
    participaciones_validas: number
  }>
  k2?: Rated<{
    reduccion_promedio: number | null
    pacientes_con_par: number
    respondedores: number
    tasa_respondedores: number | null
    promedio_basal?: number | null
    promedio_seguimiento?: number | null
    suma_basal?: number | null
    suma_seguimiento?: number | null
    suma_reduccion?: number | null
  }>
  k3?: Rated<{
    reduccion_promedio: number | null
    pacientes_con_par: number
    basales_sobre_corte: number
    cruces_corte: number
    tasa_cruce_corte: number | null
    promedio_basal?: number | null
    promedio_seguimiento?: number | null
    suma_basal?: number | null
    suma_seguimiento?: number | null
    suma_reduccion?: number | null
  }>
  k4?: Rated<{
    tasa_adherencia: number | null
    paciente_semanas: number
    cumplen: number
    no_cumplen?: number
  }>
  k5?: Rated<{
    promedio: number | null
    pacientes: number
    suma_puntaje?: number | null
    variacion: number | null
    suma_variacion?: number | null
    promedio_inicial?: number | null
    pacientes_con_variacion: number
  }>
  k6?: Rated<{
    tiempo_promedio_minutos: number | null
    minutos_respuesta?: number | null
    con_respuesta: number
    respuestas_observadas?: number
    sin_respuesta: number
    observaciones_validas: number
    tasa_sin_respuesta: number | null
  }>
  k7?: Rated<{
    reduccion_promedio: number | null
    pacientes_comparables: number
    turnos_comparados: number
    tasa_inicial?: number | null
    tasa_reciente?: number | null
    suma_reduccion?: number | null
    episodios_inicial?: number
    turnos_inicial?: number
    episodios_reciente?: number
    turnos_reciente?: number
  }>
  respuesta_mensual?: Monthly[]
}

type Comparison = { escenarios: Record<Scenario, Dashboard> }
type ScenarioSize = { escenario: Scenario; pacientes: number | null; incluidos: number | null }

type MeasureChip = {
  label: string
  value: string
}

type Metric = {
  id: KpiId
  label: string
  value: number | null
  unit: string
  base: number
  baseLabel: string
  status: SemaphoreStatus
  detail?: string
  measures: MeasureChip[]
}

const integer = new Intl.NumberFormat('es-PE')
const decimals = new Intl.NumberFormat('es-PE', { minimumFractionDigits: 2, maximumFractionDigits: 2 })
const signedDecimals = new Intl.NumberFormat('es-PE', {
  minimumFractionDigits: 2, maximumFractionDigits: 2, signDisplay: 'exceptZero',
})
const stageLabel: Record<SemaphoreStatus, string> = { verde: 'Verde', ambar: 'Ámbar', rojo: 'Rojo', sin_datos: 'Sin datos' }
const colors: Record<Scenario, string> = { HIBRIDO: '#12887c', SINTETICO_IA: '#6659b5' }
const initialFilters: Filters = { escenario: 'COMPARAR', poblacion: 'incluidos', desde: '2022-01-01', hasta: '2024-12-31' }

function fmtDec(value: number | null | undefined, unit = '') {
  return value === null || value === undefined ? '—' : decimals.format(value) + (unit ? ' ' + unit : '')
}

function fmtInt(value: number | null | undefined) {
  return value === null || value === undefined ? '—' : integer.format(value)
}

function metricList(report: Dashboard, thresholds: ThresholdMap): Metric[] {
  const { k1, k2, k3, k4, k5, k6, k7 } = report
  const result: Metric[] = []

  if (k1) {
    result.push({
      id: 'K1',
      label: KPI_METADATA.K1.label,
      value: k1.tasa_positiva,
      unit: '%',
      base: k1.participaciones_validas,
      baseLabel: 'participaciones valoradas',
      status: evaluateSemaphore('K1', k1.tasa_positiva, thresholds),
      measures: [
        { label: 'Positivas', value: fmtInt(k1.positivas) },
        { label: 'Neutras', value: fmtInt(k1.neutras) },
        { label: 'Negativas', value: fmtInt(k1.negativas) },
        { label: 'Total valoradas', value: fmtInt(k1.participaciones_validas) },
      ],
    })
  }

  if (k2) {
    const measures: MeasureChip[] = [
      { label: 'Suma reducción', value: fmtDec(k2.suma_reduccion, 'pts') },
      { label: 'Pares válidos', value: fmtInt(k2.pacientes_con_par) },
      { label: 'Prom. basal', value: fmtDec(k2.promedio_basal, 'pts') },
      { label: 'Prom. seguimiento', value: fmtDec(k2.promedio_seguimiento, 'pts') },
      { label: 'Respondedores (≥6)', value: fmtInt(k2.respondedores) },
    ]
    result.push({
      id: 'K2',
      label: KPI_METADATA.K2.label,
      value: k2.reduccion_promedio,
      unit: 'pts',
      base: k2.pacientes_con_par,
      baseLabel: 'pares válidos',
      status: evaluateSemaphore('K2', k2.reduccion_promedio, thresholds),
      detail: k2.tasa_respondedores === null ? undefined : fmtDec(k2.tasa_respondedores, '%') + ' respondió (≥6 pts)',
      measures,
    })
  }

  if (k3) {
    const measures: MeasureChip[] = [
      { label: 'Suma reducción', value: fmtDec(k3.suma_reduccion, 'pts') },
      { label: 'Pares válidos', value: fmtInt(k3.pacientes_con_par) },
      { label: 'Prom. basal', value: fmtDec(k3.promedio_basal, 'pts') },
      { label: 'Prom. seguimiento', value: fmtDec(k3.promedio_seguimiento, 'pts') },
      { label: 'Basal >10 / Cruces ≤10', value: `${fmtInt(k3.basales_sobre_corte)} / ${fmtInt(k3.cruces_corte)}` },
    ]
    result.push({
      id: 'K3',
      label: KPI_METADATA.K3.label,
      value: k3.reduccion_promedio,
      unit: 'pts',
      base: k3.pacientes_con_par,
      baseLabel: 'pares válidos',
      status: evaluateSemaphore('K3', k3.reduccion_promedio, thresholds),
      detail: k3.tasa_cruce_corte === null ? undefined : fmtDec(k3.tasa_cruce_corte, '%') + ' pasó de >10 a ≤10',
      measures,
    })
  }

  if (k4) {
    const noCumplen = k4.no_cumplen ?? Math.max(0, k4.paciente_semanas - k4.cumplen)
    result.push({
      id: 'K4',
      label: KPI_METADATA.K4.label,
      value: k4.tasa_adherencia,
      unit: '%',
      base: k4.paciente_semanas,
      baseLabel: 'paciente-semanas en intervención',
      status: evaluateSemaphore('K4', k4.tasa_adherencia, thresholds),
      detail: fmtInt(k4.cumplen) + ' cumplieron la dosis',
      measures: [
        { label: 'Cumplen dosis', value: fmtInt(k4.cumplen) },
        { label: 'No cumplen', value: fmtInt(noCumplen) },
        { label: 'Total paciente-semanas', value: fmtInt(k4.paciente_semanas) },
      ],
    })
  }

  if (k5) {
    result.push({
      id: 'K5',
      label: KPI_METADATA.K5.label,
      value: k5.promedio,
      unit: 'pts',
      base: k5.pacientes,
      baseLabel: 'pacientes con MMSE',
      status: evaluateSemaphore('K5', k5.promedio, thresholds),
      detail: k5.variacion === null ? undefined
        : signedDecimals.format(k5.variacion) + ' pts desde el primer MMSE · ' + fmtInt(k5.pacientes_con_variacion) + ' pacientes',
      measures: [
        { label: 'Suma último MMSE', value: fmtDec(k5.suma_puntaje, 'pts') },
        { label: 'Pacientes con MMSE', value: fmtInt(k5.pacientes) },
        { label: 'Suma variación', value: fmtDec(k5.suma_variacion, 'pts') },
        { label: 'Pacientes con ≥2 visitas', value: fmtInt(k5.pacientes_con_variacion) },
      ],
    })
  }

  if (k6) {
    result.push({
      id: 'K6',
      label: KPI_METADATA.K6.label,
      value: k6.tiempo_promedio_minutos,
      unit: 'min',
      base: k6.con_respuesta,
      baseLabel: 'participaciones con latencia válida',
      status: evaluateSemaphore('K6', k6.tiempo_promedio_minutos, thresholds),
      detail: k6.tasa_sin_respuesta === null ? undefined : fmtDec(k6.tasa_sin_respuesta, '%') + ' sin respuesta confirmada',
      measures: [
        { label: 'Suma minutos', value: fmtDec(k6.minutos_respuesta, 'min') },
        { label: 'Con latencia válida', value: fmtInt(k6.con_respuesta) },
        { label: 'Observadas', value: fmtInt(k6.respuestas_observadas) },
        { label: 'Sin respuesta', value: fmtInt(k6.sin_respuesta) },
        { label: 'Base observada total', value: fmtInt(k6.observaciones_validas) },
      ],
    })
  }

  if (k7) {
    result.push({
      id: 'K7',
      label: KPI_METADATA.K7.label,
      value: k7.reduccion_promedio,
      unit: 'por turno',
      base: k7.pacientes_comparables,
      baseLabel: 'pacientes con dos trimestres',
      status: evaluateSemaphore('K7', k7.reduccion_promedio, thresholds),
      detail: fmtInt(k7.turnos_comparados) + ' turnos válidos comparados',
      measures: [
        { label: 'Suma reducción tasas', value: fmtDec(k7.suma_reduccion) },
        { label: 'Pacientes comparables', value: fmtInt(k7.pacientes_comparables) },
        { label: 'Tasa inicial prom.', value: fmtDec(k7.tasa_inicial, 'ep/turno') },
        { label: 'Tasa reciente prom.', value: fmtDec(k7.tasa_reciente, 'ep/turno') },
        { label: 'Ep./Turnos inicial', value: `${fmtInt(k7.episodios_inicial)} / ${fmtInt(k7.turnos_inicial)}` },
        { label: 'Ep./Turnos reciente', value: `${fmtInt(k7.episodios_reciente)} / ${fmtInt(k7.turnos_reciente)}` },
      ],
    })
  }

  return result
}

function MetricMeasures({ measures }: { measures: MeasureChip[] }) {
  return <div className="kpi-measures-grid">
    {measures.map(item => (
      <span className="kpi-measure-chip" key={item.label}>
        <span>{item.label}:</span>
        <strong>{item.value}</strong>
      </span>
    ))}
  </div>
}

function FormulaBlock({ id, measures }: { id: KpiId; measures?: MeasureChip[] }) {
  const meta = KPI_METADATA[id]
  return <div className="kpi-formula-box">
    <div className="kpi-formula-head"><Calculator size={12} />Fórmula utilizada</div>
    <div className="kpi-formula-expr">{meta.formula}</div>
    {measures && <MetricMeasures measures={measures} />}
  </div>
}

function DemoKpiDetails({ id, thresholds }: { id: KpiId; thresholds: ThresholdMap }) {
  const meta = KPI_METADATA[id]
  const activeRule = thresholds[id]
  const modified = isThresholdModified(id, activeRule)
  const ranges = formatThresholdRanges(id, activeRule)
  const defaultRanges = formatThresholdRanges(id, DEFAULT_THRESHOLDS[id])

  return <div className="demo-kpi-box">
    <div className="demo-box-title">
      <span><BookOpen size={12} style={{ verticalAlign: '-2px', marginRight: 5 }} />Modo demostración · Trazabilidad del indicador</span>
      {modified && <span className="demo-badge-custom">Semáforo personalizado</span>}
    </div>
    <div>
      <div className="demo-semaphore-row">
        <span className="demo-sem-pill verde">Verde: {ranges.verde}</span>
        <span className="demo-sem-pill ambar">Ámbar: {ranges.ambar}</span>
        <span className="demo-sem-pill rojo">Rojo: {ranges.rojo}</span>
      </div>
      {modified && (
        <p style={{ margin: '5px 0 0', fontSize: 10, color: '#7e5a16' }}>
          Por defecto en documento: Verde {defaultRanges.verde} · Ámbar {defaultRanges.ambar} · Rojo {defaultRanges.rojo}
        </p>
      )}
    </div>
    <div className="demo-origin-row">
      <FileSpreadsheet size={13} />
      <strong>Ficha(s) origen:</strong>
      {meta.sourceForms.map(form => (
        <span className="demo-form-tag" key={form.code}>{form.label}</span>
      ))}
    </div>
    <div>
      <strong style={{ display: 'block', marginBottom: 4 }}>Referencias académicas (APA 7):</strong>
      <ol className="demo-refs-list">
        {meta.references.map(ref => (
          <li key={ref.doiUrl}>
            <span>{ref.apa}</span>
            <a href={ref.doiUrl} target="_blank" rel="noreferrer">
              {ref.doiLabel} <ExternalLink size={11} style={{ verticalAlign: '-1px' }} />
            </a>
          </li>
        ))}
      </ol>
    </div>
  </div>
}

function MetricReading({ metric, showMeasures = false }: { metric: Metric; showMeasures?: boolean }) {
  return <div className="indicator-reading">
    <div><strong>{fmtDec(metric.value)}</strong>{metric.value !== null && <small>{metric.unit}</small>}
      <span className={'indicator-status status-' + metric.status}>{stageLabel[metric.status]}</span></div>
    <p>{fmtInt(metric.base)} {metric.baseLabel}</p>
    {metric.detail && <p>{metric.detail}</p>}
    {showMeasures && <MetricMeasures measures={metric.measures} />}
  </div>
}

function MetricComparison({
  first,
  second,
  demoMode,
  thresholds,
}: {
  first: Metric[]
  second: Metric[]
  demoMode: boolean
  thresholds: ThresholdMap
}) {
  return <div className="panel indicator-table-wrap">
    <table className="indicator-table">
      <thead><tr><th scope="col">Indicador y fórmula</th><th scope="col">Híbrido</th><th scope="col">Sintético IA</th>
        <th scope="col">Diferencia IA − híbrido</th></tr></thead>
      <tbody>{first.map(metric => {
        const other = second.find(item => item.id === metric.id)
        const delta = metric.value === null || other?.value == null ? null : other.value - metric.value
        const unit = metric.unit === '%' ? 'pp' : metric.unit
        return <tr key={metric.id}>
          <th scope="row">
            <span className="kpi-code">{metric.id}</span>
            <span>{metric.label}</span>
            <FormulaBlock id={metric.id} />
            {demoMode && <DemoKpiDetails id={metric.id} thresholds={thresholds} />}
          </th>
          <td><MetricReading metric={metric} showMeasures /></td>
          <td>{other && <MetricReading metric={other} showMeasures />}</td>
          <td className="indicator-delta">{delta === null ? '—' : signedDecimals.format(delta) + ' ' + unit}</td>
        </tr>
      })}</tbody>
    </table>
  </div>
}

function Trend({ reports }: { reports: Dashboard[] }) {
  const container = useRef<HTMLDivElement>(null)
  useEffect(() => {
    if (!container.current) return
    const chart = echarts.init(container.current)
    const observed = reports.flatMap(report => report.respuesta_mensual?.map(row => row.mes) ?? []).sort()
    const months: string[] = []
    if (observed.length) {
      const [fromYear, fromMonth] = observed[0].split('-').map(Number)
      const [toYear, toMonth] = observed[observed.length - 1].split('-').map(Number)
      for (let month = fromYear * 12 + fromMonth - 1; month <= toYear * 12 + toMonth - 1; month++) {
        months.push(String(Math.floor(month / 12)).padStart(4, '0') + '-' + String(month % 12 + 1).padStart(2, '0'))
      }
    }
    chart.setOption({
      grid: { left: 42, right: 14, top: 22, bottom: 34 },
      tooltip: { trigger: 'axis', valueFormatter: (value: unknown) => typeof value === 'number' ? fmtDec(value, '%') : '—' },
      xAxis: { type: 'category', boundaryGap: false, data: months, axisLabel: { hideOverlap: true } },
      yAxis: { type: 'value', min: 0, max: 100, axisLabel: { formatter: '{value}%' }, splitLine: { lineStyle: { color: '#edf1f4' } } },
      series: reports.map(report => {
        const scenario = report.filtros.escenario
        const data = new Map(report.respuesta_mensual?.map(row => [row.mes, row.tasa_positiva]))
        return {
          name: scenarioLabels[scenario], type: 'line', showSymbol: months.length <= 6,
          data: months.map(month => data.get(month) ?? null),
          lineStyle: { color: colors[scenario], width: 3 }, itemStyle: { color: colors[scenario] },
        }
      }),
    })
    const observer = new ResizeObserver(() => chart.resize())
    observer.observe(container.current)
    return () => { observer.disconnect(); chart.dispose() }
  }, [reports])
  return <div className="chart" ref={container} role="img" aria-label="Tendencia mensual de experiencias positivas por escenario" />
}

function ExperiencePanels({ reports }: { reports: Dashboard[] }) {
  return <div className="analysis-grid">
    <section className="panel">
      <div className="panel-heading"><h2>Experiencias positivas por mes</h2></div>
      <div className="indicator-legend">{reports.map(report => {
        const scenario = report.filtros.escenario
        return <span key={scenario}><i style={{ backgroundColor: colors[scenario] }} />{scenarioLabels[scenario]}</span>
      })}</div>
      {reports.some(report => report.respuesta_mensual?.length) ? <Trend reports={reports} />
        : <p className="empty-chart">Sin participaciones valoradas en el periodo.</p>}
    </section>
    <section className="panel">
      <div className="panel-heading"><h2>Distribución de experiencias</h2></div>
      {reports.map(({ filtros, k1 }) => {
        if (!k1) return null
        const portions = [
          { label: 'Positiva', value: k1.positivas, color: 'teal' },
          { label: 'Neutra', value: k1.neutras, color: 'gold' },
          { label: 'Negativa', value: k1.negativas, color: 'coral' },
        ]
        return <div className="indicator-composition" key={filtros.escenario}>
          <h3>{scenarioLabels[filtros.escenario]}</h3>
          <div className="stacked-bar" aria-hidden="true">{portions.map(item => <span key={item.label}
            className={item.color} style={{ width: (k1.participaciones_validas ? 100 * item.value / k1.participaciones_validas : 0) + '%' }} />)}</div>
          <div className="composition-list">{portions.map(item => <div key={item.label}><i className={'color-dot ' + item.color} />
            <span>{item.label}</span><strong>{fmtInt(item.value)}</strong></div>)}</div>
        </div>
      })}
    </section>
  </div>
}

export default function DashboardPage() {
  const { user } = useSession()
  const { demoMode, thresholds, hasCustomThresholds, setAIDrawerOpen } = useAppContext()
  const [draft, setDraft] = useState<Filters>(initialFilters)
  const [applied, setApplied] = useState<Filters>(initialFilters)
  const dashboard = useOperationQuery<Dashboard | Comparison>('/api/tablero?' + new URLSearchParams(applied))
  const scenarioSizes = useOperationQuery<ScenarioSize[]>(user.alcance_datos === 'GLOBAL' ? '/api/escenarios' : null)
  const reports = useMemo(() => dashboard.data ? ('escenarios' in dashboard.data
    ? [dashboard.data.escenarios.HIBRIDO, dashboard.data.escenarios.SINTETICO_IA] : [dashboard.data]) : [], [dashboard.data])
  const metrics = useMemo(() => reports.map(report => metricList(report, thresholds)), [reports, thresholds])
  const invalidDates = draft.desde > draft.hasta

  const aiContext = useMemo(() => {
    if (!reports.length) return null
    const scenariosSummary = reports.map((report, idx) => ({
      escenario: report.filtros.escenario,
      indicadores: metrics[idx].map(m => ({
        id: m.id,
        nombre: m.label,
        valor: m.value,
        unidad: m.unit,
        semaforo: m.status,
        formula: KPI_METADATA[m.id].formula,
        medidas: m.measures,
        base: `${m.base} ${m.baseLabel}`,
        detalle: m.detail ?? null,
        umbrales_activos: formatThresholdRanges(m.id, thresholds[m.id]),
      })),
      serie_mensual_k1: report.respuesta_mensual ?? [],
    }))

    const kpiIds = metrics[0]?.map(m => m.id) ?? []
    const items = [
      ...kpiIds.map(id => ({
        id,
        label: `${id} · ${KPI_METADATA[id].label}`,
        data: {
          indicador: id,
          formula: KPI_METADATA[id].formula,
          umbrales_activos: formatThresholdRanges(id, thresholds[id]),
          escenarios: reports.map((report, idx) => {
            const found = metrics[idx].find(m => m.id === id)
            return { escenario: report.filtros.escenario, ...found }
          }),
        },
      })),
      ...(reports.some(r => r.respuesta_mensual?.length)
        ? [{
            id: 'tendencia_mensual',
            label: 'Tendencia mensual K1',
            data: reports.map(r => ({ escenario: r.filtros.escenario, serie: r.respuesta_mensual ?? [] })),
          }]
        : []),
    ]

    return {
      pageTitle: 'Indicadores de musicoterapia (K1–K7)',
      summary: `${applied.escenario === 'COMPARAR' ? 'Comparación Híbrido vs Sintético IA' : scenarioLabels[applied.escenario]} · ${populationLabels[applied.poblacion]} · ${applied.desde} a ${applied.hasta}`,
      fullData: {
        filtros: applied,
        umbrales_personalizados: hasCustomThresholds,
        poblaciones: scenarioSizes.data ?? [],
        escenarios: scenariosSummary,
      },
      items,
      suggestedPrompts: [
        'Haz un resumen ejecutivo de todos los indicadores y su estado de semáforo',
        'Compara las diferencias entre el escenario Híbrido y Sintético IA',
        '¿Qué indicadores están en Ámbar o Rojo y qué medidas explican esos valores?',
        'Evalúa la consistencia de las bases, denominadores y limitaciones metodológicas',
      ],
    }
  }, [reports, metrics, applied, thresholds, hasCustomThresholds, scenarioSizes.data])

  usePageAIContext(aiContext)

  return <div className="indicators">
    <div className="title-row">
      <div>
        <h1>Indicadores de musicoterapia</h1>
        <p className="intro">Resultados de sesiones, evaluaciones y turnos para el periodo seleccionado, con fórmulas y medidas desglosadas.</p>
      </div>
      {!!reports.length && (
        <button type="button" className="ai-trigger-btn" onClick={() => setAIDrawerOpen(true)}>
          <Sparkles size={14} /> Analizar métricas con IA
        </button>
      )}
    </div>
    <form className="filter-card" onSubmit={event => { event.preventDefault(); if (!invalidDates) setApplied(draft) }}>
      <div className="filter-grid indicator-filters">
        <label>Escenario<select value={draft.escenario} onChange={event => setDraft({ ...draft, escenario: event.target.value as Filters['escenario'] })}>
          <option value="COMPARAR">Comparar escenarios</option>
          <option value="HIBRIDO">Híbrido</option><option value="SINTETICO_IA">Sintético IA</option>
        </select></label>
        <label>Población<select value={draft.poblacion} onChange={event => setDraft({ ...draft, poblacion: event.target.value as Population })}>
          <option value="incluidos">{populationLabels.incluidos}</option><option value="todos">{populationLabels.todos}</option>
        </select></label>
        <label>Desde<input type="date" value={draft.desde} max={draft.hasta} required
          onChange={event => setDraft({ ...draft, desde: event.target.value })} /></label>
        <label>Hasta<input type="date" value={draft.hasta} min={draft.desde} required
          onChange={event => setDraft({ ...draft, hasta: event.target.value })} /></label>
        <button className="apply-button" type="submit" disabled={invalidDates || dashboard.loading}>Aplicar filtros</button>
      </div>
      <div className="filter-note"><span className="note-dot" />
        {draft.poblacion === 'incluidos' ? 'Edad de 60 años o más en la primera visita, diagnóstico de Alzheimer y primer CDR válido entre 0,5 y 2.' : 'Incluye a todos los pacientes de los escenarios seleccionados.'}
      </div>
    </form>
    {dashboard.error && <div className="error-panel" role="alert"><span>{dashboard.error}</span>
      <button type="button" className="operation-secondary" onClick={dashboard.refresh}>Reintentar</button></div>}
    {dashboard.loading && <p className="operation-help indicator-loading" role="status">Consultando indicadores del Datamart…</p>}
    {!!reports.length && <>
      <div className="section-heading"><div><h2>{reports.length === 2 ? 'Comparación de escenarios' : scenarioLabels[reports[0].filtros.escenario]}</h2>
        <p className="intro">{populationLabels[applied.poblacion]} · {applied.desde} a {applied.hasta}
          {hasCustomThresholds ? ' · Semáforos personalizados activos' : ''}</p>
      </div>{user.alcance_datos === 'PROPIOS' && <span className="subdued">Registros a tu cargo</span>}</div>
      <div className="indicator-populations">{reports.map(report => {
        const scenario = report.filtros.escenario
        const population = scenarioSizes.data?.find(item => item.escenario === scenario)
        const count = applied.poblacion === 'incluidos' ? population?.incluidos : population?.pacientes
        return count != null && <span key={scenario}>{scenarioLabels[scenario]} · {fmtInt(count)} pacientes en la población</span>
      })}</div>
      {reports.some(report => report.datos_desactualizados) &&
        <p className="operation-help" role="status">Mostrando la última lectura disponible del Datamart.</p>}
      {metrics.length === 2
        ? <MetricComparison first={metrics[0]} second={metrics[1]} demoMode={demoMode} thresholds={thresholds} />
        : <div className="kpi-grid indicator-cards">{metrics[0].map(metric => <article className="kpi-card" key={metric.id}>
          <span className="kpi-code">{metric.id}</span>
          <h3>{metric.label}</h3>
          <MetricReading metric={metric} />
          <FormulaBlock id={metric.id} measures={metric.measures} />
          {demoMode && <DemoKpiDetails id={metric.id} thresholds={thresholds} />}
        </article>)}</div>}
      {reports.some(report => report.k1) && <ExperiencePanels reports={reports} />}
      <section className="method-panel"><div><strong>Cómo leer los indicadores</strong>
        <p>Los colores siguen {hasCustomThresholds ? 'los umbrales configurados en Configuración (con referencia a los niveles del documento).' : 'los umbrales orientativos del informe (Sección 3.3).'} Los resultados describen datos de prueba.</p>
        {reports[0].k2 && <p>K2 y K3 comparan el primer basal válido con el último seguimiento válido del periodo. K5 toma el último MMSE válido dentro de las fechas seleccionadas.</p>}
        {reports[0].k4 && <p>K4 incluye las semanas ISO que intersectan el periodo y exige al menos tres sesiones y 30 minutos acumulados por paciente.</p>}
        {reports[0].k7 && <p>K7 promedia, por paciente, la diferencia entre el primer y el último trimestre con turnos observados dentro del periodo.</p>}
      </div></section>
    </>}
  </div>
}
