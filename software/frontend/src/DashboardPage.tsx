import { useCallback, useEffect, useMemo, useRef, useState } from 'react'
import * as echarts from 'echarts/core'
import { BarChart, LineChart } from 'echarts/charts'
import { GridComponent, LegendComponent, MarkLineComponent, TooltipComponent } from 'echarts/components'
import { CanvasRenderer } from 'echarts/renderers'
import { BookOpen, Brain, Calculator, ChevronDown, ExternalLink, FileSpreadsheet, Filter, Sparkles } from 'lucide-react'
import { useAppContext, usePageAIContext } from './AppContext'
import { useSession } from './Auth'
import {
  ALZHEIMER_LEVELS,
  DEFAULT_THRESHOLDS,
  KPI_METADATA,
  KPI_ORDER,
  evaluateSemaphore,
  formatThresholdRanges,
  getAlzheimerLevelInfo,
  isThresholdModified,
} from './metadata'
import type { AlzheimerLevel, KpiId, SemaphoreStatus, ThresholdMap } from './metadata'
import { populationLabels, scenarioLabels, useOperationQuery } from './operations'
import type { Population, Scenario } from './operations'
import './indicators.css'

echarts.use([LineChart, BarChart, GridComponent, TooltipComponent, LegendComponent, MarkLineComponent, CanvasRenderer])

type Rated<T> = T & { estado: SemaphoreStatus }
type Filters = {
  escenario: Scenario | 'COMPARAR'
  poblacion: Population
  nivel: AlzheimerLevel
  desde: string
  hasta: string
}
type Monthly = { mes: string; positivas: number; participaciones_validas: number; tasa_positiva: number | null }

type Dashboard = {
  filtros: { escenario: Scenario; nivel?: AlzheimerLevel; alcance: 'global' | 'propios' }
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

type LevelKpiReading = { valor: number | null; base: number; estado: SemaphoreStatus }
type LevelRow = {
  nivel: AlzheimerLevel
  etiqueta: string
  pacientes: number | null
  k1?: LevelKpiReading
  k2?: LevelKpiReading
  k3?: LevelKpiReading
  k4?: LevelKpiReading
  k5?: LevelKpiReading
  k6?: LevelKpiReading
  k7?: LevelKpiReading
}
type LevelBreakdown = { escenario: Scenario; niveles: LevelRow[] }
type LevelBreakdownComparison = { escenarios: Record<Scenario, LevelBreakdown> }

type Comparison = { escenarios: Record<Scenario, Dashboard> }
type ScenarioSize = { escenario: Scenario; pacientes: number | null; incluidos: number | null }

type MeasureDetail = {
  role?: 'num' | 'den' | 'info'
  roleLabel?: string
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
  calculation: string
  measures: MeasureDetail[]
}

const integer = new Intl.NumberFormat('es-PE')
const decimals = new Intl.NumberFormat('es-PE', { minimumFractionDigits: 2, maximumFractionDigits: 2 })
const signedDecimals = new Intl.NumberFormat('es-PE', {
  minimumFractionDigits: 2, maximumFractionDigits: 2, signDisplay: 'exceptZero',
})
const stageLabel: Record<SemaphoreStatus, string> = { verde: 'Verde', ambar: 'Ámbar', rojo: 'Rojo', sin_datos: 'Sin datos' }
const colors: Record<Scenario, string> = { HIBRIDO: '#12887c', SINTETICO_IA: '#6659b5' }
const visualNotes: Record<KpiId, string> = {
  K1: 'Distribución de experiencias valoradas',
  K2: 'Puntaje CMAI basal y último seguimiento',
  K3: 'Puntaje CSDD basal y último seguimiento',
  K4: 'Semanas que cumplen la dosis frente a las que no',
  K5: 'Último puntaje MMSE promedio · escala de 0 a 30',
  K6: 'Minutos hasta la primera respuesta positiva · menos es mejor',
  K7: 'Episodios por turno: trimestre inicial y reciente',
}
const initialFilters: Filters = {
  escenario: 'COMPARAR',
  poblacion: 'incluidos',
  nivel: 'TODOS',
  desde: '2022-01-01',
  hasta: '2024-12-31',
}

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
      calculation: k1.tasa_positiva === null
        ? 'Sin participaciones valoradas en el periodo'
        : `(${fmtInt(k1.positivas)} ÷ ${fmtInt(k1.participaciones_validas)}) × 100 = ${fmtDec(k1.tasa_positiva, '%')}`,
      measures: [
        { role: 'num', roleLabel: 'Numerador', label: 'Participaciones con experiencia positiva', value: fmtInt(k1.positivas) },
        { role: 'info', roleLabel: 'Desglose', label: 'Participaciones con experiencia neutra', value: fmtInt(k1.neutras) },
        { role: 'info', roleLabel: 'Desglose', label: 'Participaciones con experiencia negativa', value: fmtInt(k1.negativas) },
        { role: 'den', roleLabel: 'Denominador', label: 'Total de participaciones valoradas (positivas + neutras + negativas)', value: fmtInt(k1.participaciones_validas) },
      ],
    })
  }

  if (k2) {
    result.push({
      id: 'K2',
      label: KPI_METADATA.K2.label,
      value: k2.reduccion_promedio,
      unit: 'pts',
      base: k2.pacientes_con_par,
      baseLabel: 'pares válidos',
      status: evaluateSemaphore('K2', k2.reduccion_promedio, thresholds),
      detail: k2.tasa_respondedores === null ? undefined : fmtDec(k2.tasa_respondedores, '%') + ' respondió (≥6 pts)',
      calculation: k2.reduccion_promedio === null
        ? 'Sin pacientes con par basal y seguimiento válido'
        : `${fmtDec(k2.suma_reduccion)} ÷ ${fmtInt(k2.pacientes_con_par)} = ${fmtDec(k2.reduccion_promedio, 'pts')} (basal ${fmtDec(k2.promedio_basal)} − seguimiento ${fmtDec(k2.promedio_seguimiento)})`,
      measures: [
        { role: 'num', roleLabel: 'Numerador', label: 'Suma de reducciones individuales (CMAI basal − seguimiento)', value: fmtDec(k2.suma_reduccion, 'pts') },
        { role: 'den', roleLabel: 'Denominador', label: 'Pacientes con evaluación basal y de seguimiento válidas', value: fmtInt(k2.pacientes_con_par) },
        { role: 'info', roleLabel: 'Media', label: 'Puntaje CMAI basal promedio', value: fmtDec(k2.promedio_basal, 'pts') },
        { role: 'info', roleLabel: 'Media', label: 'Puntaje CMAI de último seguimiento promedio', value: fmtDec(k2.promedio_seguimiento, 'pts') },
        { role: 'info', roleLabel: 'Meta', label: 'Pacientes respondedores (reducción ≥ 6 pts)', value: fmtInt(k2.respondedores) },
      ],
    })
  }

  if (k3) {
    result.push({
      id: 'K3',
      label: KPI_METADATA.K3.label,
      value: k3.reduccion_promedio,
      unit: 'pts',
      base: k3.pacientes_con_par,
      baseLabel: 'pares válidos',
      status: evaluateSemaphore('K3', k3.reduccion_promedio, thresholds),
      detail: k3.tasa_cruce_corte === null ? undefined : fmtDec(k3.tasa_cruce_corte, '%') + ' pasó de >10 a ≤10',
      calculation: k3.reduccion_promedio === null
        ? 'Sin pacientes con par basal y seguimiento válido'
        : `${fmtDec(k3.suma_reduccion)} ÷ ${fmtInt(k3.pacientes_con_par)} = ${fmtDec(k3.reduccion_promedio, 'pts')} (basal ${fmtDec(k3.promedio_basal)} − seguimiento ${fmtDec(k3.promedio_seguimiento)})`,
      measures: [
        { role: 'num', roleLabel: 'Numerador', label: 'Suma de reducciones individuales (CSDD basal − seguimiento)', value: fmtDec(k3.suma_reduccion, 'pts') },
        { role: 'den', roleLabel: 'Denominador', label: 'Pacientes con evaluación basal y de seguimiento válidas', value: fmtInt(k3.pacientes_con_par) },
        { role: 'info', roleLabel: 'Media', label: 'Puntaje CSDD basal promedio', value: fmtDec(k3.promedio_basal, 'pts') },
        { role: 'info', roleLabel: 'Media', label: 'Puntaje CSDD de último seguimiento promedio', value: fmtDec(k3.promedio_seguimiento, 'pts') },
        { role: 'info', roleLabel: 'Corte', label: 'Basal > 10 pts que bajaron a ≤ 10 pts', value: `${fmtInt(k3.cruces_corte)} de ${fmtInt(k3.basales_sobre_corte)}` },
      ],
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
      calculation: k4.tasa_adherencia === null
        ? 'Sin paciente-semanas en intervención'
        : `(${fmtInt(k4.cumplen)} ÷ ${fmtInt(k4.paciente_semanas)}) × 100 = ${fmtDec(k4.tasa_adherencia, '%')}`,
      measures: [
        { role: 'num', roleLabel: 'Numerador', label: 'Paciente-semanas que cumplieron la dosis (≥ 3 sesiones y ≥ 30 min)', value: fmtInt(k4.cumplen) },
        { role: 'info', roleLabel: 'Desglose', label: 'Paciente-semanas que no cumplieron la dosis', value: fmtInt(noCumplen) },
        { role: 'den', roleLabel: 'Denominador', label: 'Total de paciente-semanas en intervención', value: fmtInt(k4.paciente_semanas) },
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
      calculation: k5.promedio === null
        ? 'Sin pacientes con MMSE válido en el periodo'
        : `${fmtDec(k5.suma_puntaje)} ÷ ${fmtInt(k5.pacientes)} = ${fmtDec(k5.promedio, 'pts')}`,
      measures: [
        { role: 'num', roleLabel: 'Numerador', label: 'Suma del último puntaje MMSE válido por paciente', value: fmtDec(k5.suma_puntaje, 'pts') },
        { role: 'den', roleLabel: 'Denominador', label: 'Cantidad de pacientes con al menos un MMSE válido', value: fmtInt(k5.pacientes) },
        { role: 'info', roleLabel: 'Cambio', label: 'Suma de variaciones (último MMSE − primer MMSE)', value: fmtDec(k5.suma_variacion, 'pts') },
        { role: 'info', roleLabel: 'Base cambio', label: 'Pacientes con 2 o más evaluaciones MMSE en fechas distintas', value: fmtInt(k5.pacientes_con_variacion) },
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
      calculation: k6.tiempo_promedio_minutos === null
        ? 'Sin participaciones con latencia válida registrada'
        : `${fmtDec(k6.minutos_respuesta)} min ÷ ${fmtInt(k6.con_respuesta)} = ${fmtDec(k6.tiempo_promedio_minutos, 'min')}`,
      measures: [
        { role: 'num', roleLabel: 'Numerador', label: 'Suma de minutos hasta la primera respuesta positiva', value: fmtDec(k6.minutos_respuesta, 'min') },
        { role: 'den', roleLabel: 'Denominador', label: 'Participaciones con respuesta positiva y latencia medida', value: fmtInt(k6.con_respuesta) },
        { role: 'info', roleLabel: 'Observadas', label: 'Participaciones con respuesta positiva observada', value: fmtInt(k6.respuestas_observadas) },
        { role: 'info', roleLabel: 'Sin resp.', label: 'Participaciones sin respuesta positiva confirmada', value: fmtInt(k6.sin_respuesta) },
        { role: 'info', roleLabel: 'Base tasa', label: 'Total de observaciones válidas (observadas + sin respuesta)', value: fmtInt(k6.observaciones_validas) },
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
      calculation: k7.reduccion_promedio === null
        ? 'Sin pacientes con al menos dos trimestres observados'
        : `${fmtDec(k7.suma_reduccion)} ÷ ${fmtInt(k7.pacientes_comparables)} = ${fmtDec(k7.reduccion_promedio, 'ep/turno')} (inicial ${fmtDec(k7.tasa_inicial)} − reciente ${fmtDec(k7.tasa_reciente)})`,
      measures: [
        { role: 'num', roleLabel: 'Numerador', label: 'Suma de reducciones de tasa entre trimestre inicial y reciente', value: fmtDec(k7.suma_reduccion) },
        { role: 'den', roleLabel: 'Denominador', label: 'Pacientes con al menos 2 trimestres con turnos válidos', value: fmtInt(k7.pacientes_comparables) },
        { role: 'info', roleLabel: 'Trim. inicial', label: 'Tasa promedio inicial (episodios / turnos válidos)', value: `${fmtDec(k7.tasa_inicial)} (${fmtInt(k7.episodios_inicial)} / ${fmtInt(k7.turnos_inicial)})` },
        { role: 'info', roleLabel: 'Trim. reciente', label: 'Tasa promedio reciente (episodios / turnos válidos)', value: `${fmtDec(k7.tasa_reciente)} (${fmtInt(k7.episodios_reciente)} / ${fmtInt(k7.turnos_reciente)})` },
      ],
    })
  }

  return result
}

function MetricMeasuresList({ calculation, measures }: { calculation: string; measures: MeasureDetail[] }) {
  return <>
    <div className="kpi-formula-calc">{calculation}</div>
    <div className="kpi-measures-list">
      {measures.map(item => (
        <div className="kpi-measure-row" key={item.label}>
          <span>
            {item.roleLabel && <span className={'measure-role ' + (item.role ?? 'info')}>{item.roleLabel}</span>}
            {item.label}
          </span>
          <strong>{item.value}</strong>
        </div>
      ))}
    </div>
  </>
}

function FormulaBlock({ id, metric }: { id: KpiId; metric?: Metric }) {
  const meta = KPI_METADATA[id]
  return <div className="kpi-formula-box">
    <div className="kpi-formula-head"><Calculator size={12} />Fórmula utilizada y medidas</div>
    <div className="kpi-formula-expr">{meta.formula}</div>
    {metric && <MetricMeasuresList calculation={metric.calculation} measures={metric.measures} />}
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
      <span><BookOpen size={12} style={{ verticalAlign: '-2px', marginRight: 5 }} />Modo demostración · Semáforos y fuentes</span>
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

function MetricReading({ metric, showDemoMeasures = false }: { metric: Metric; showDemoMeasures?: boolean }) {
  return <div className="indicator-reading">
    <div><strong>{fmtDec(metric.value)}</strong>{metric.value !== null && <small>{metric.unit}</small>}
      <span className={'indicator-status status-' + metric.status}>{stageLabel[metric.status]}</span></div>
    <p>{fmtInt(metric.base)} {metric.baseLabel}</p>
    {metric.detail && <p>{metric.detail}</p>}
    {showDemoMeasures && (
      <div className="kpi-formula-box" style={{ marginTop: 8 }}>
        <div className="kpi-formula-head"><Calculator size={11} />Cálculo con datos del escenario</div>
        <MetricMeasuresList calculation={metric.calculation} measures={metric.measures} />
      </div>
    )}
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
      <thead><tr><th scope="col">Indicador{demoMode ? ' y fórmula' : ''}</th><th scope="col">Híbrido</th><th scope="col">Sintético IA</th>
        <th scope="col">Diferencia IA − híbrido</th></tr></thead>
      <tbody>{first.map(metric => {
        const other = second.find(item => item.id === metric.id)
        const delta = metric.value === null || other?.value == null ? null : other.value - metric.value
        const unit = metric.unit === '%' ? 'pp' : metric.unit
        return <tr key={metric.id}>
          <th scope="row">
            <span className="kpi-code">{metric.id}</span>
            <span>{metric.label}</span>
            {demoMode && <FormulaBlock id={metric.id} />}
            {demoMode && <DemoKpiDetails id={metric.id} thresholds={thresholds} />}
          </th>
          <td><MetricReading metric={metric} showDemoMeasures={demoMode} /></td>
          <td>{other && <MetricReading metric={other} showDemoMeasures={demoMode} />}</td>
          <td className="indicator-delta">{delta === null ? '—' : signedDecimals.format(delta) + ' ' + unit}</td>
        </tr>
      })}</tbody>
    </table>
  </div>
}

function IndicatorVisualChart({ id, reports, thresholds }: { id: KpiId; reports: Dashboard[]; thresholds: ThresholdMap }) {
  const container = useRef<HTMLDivElement>(null)

  useEffect(() => {
    if (!container.current) return
    const chart = echarts.init(container.current)
    const scenarios = reports.map(report => scenarioLabels[report.filtros.escenario])
    const axisLabel = { color: '#526a7d', fontSize: 11 }
    const splitLine = { lineStyle: { color: '#e9eef2' } }
    const tooltip = { trigger: 'axis' as const, axisPointer: { type: 'shadow' as const },
      valueFormatter: (value: unknown) => typeof value === 'number' ? fmtDec(value, id === 'K1' || id === 'K4' ? '%' : KPI_METADATA[id].unit) : '—' }

    if (id === 'K1' || id === 'K4') {
      const parts = id === 'K1'
        ? [
            { name: 'Positiva', color: '#159b88', values: reports.map(r => r.k1?.positivas ?? 0) },
            { name: 'Neutra', color: '#e8b859', values: reports.map(r => r.k1?.neutras ?? 0) },
            { name: 'Negativa', color: '#df8179', values: reports.map(r => r.k1?.negativas ?? 0) },
          ]
        : [
            { name: 'Cumple dosis', color: '#159b88', values: reports.map(r => r.k4?.cumplen ?? 0) },
            { name: 'No cumple', color: '#cbd8df', values: reports.map(r => r.k4?.no_cumplen ?? Math.max(0, (r.k4?.paciente_semanas ?? 0) - (r.k4?.cumplen ?? 0))) },
          ]
      const totals = reports.map(r => id === 'K1' ? r.k1?.participaciones_validas ?? 0 : r.k4?.paciente_semanas ?? 0)
      chart.setOption({
        grid: { left: 92, right: 18, top: 42, bottom: 27 },
        legend: { top: 2, textStyle: { color: '#526a7d', fontSize: 11 } },
        tooltip,
        xAxis: { type: 'value', min: 0, max: 100, axisLabel: { ...axisLabel, formatter: '{value}%' }, splitLine },
        yAxis: { type: 'category', data: scenarios, axisLabel, axisLine: { show: false }, axisTick: { show: false } },
        series: parts.map(part => ({ name: part.name, type: 'bar', stack: 'total', barMaxWidth: 28,
          itemStyle: { color: part.color },
          data: part.values.map((value, index) => totals[index] ? 100 * value / totals[index] : null) })),
      })
    } else if (id === 'K2' || id === 'K3' || id === 'K7') {
      const isK7 = id === 'K7'
      chart.setOption({
        grid: { left: 48, right: 18, top: reports.length > 1 ? 37 : 20, bottom: 33 },
        legend: reports.length > 1 ? { top: 0, textStyle: { color: '#526a7d', fontSize: 11 } } : undefined,
        tooltip: { ...tooltip, axisPointer: { type: 'line' } },
        xAxis: { type: 'category', data: isK7 ? ['Inicial', 'Reciente'] : ['Basal', 'Seguimiento'],
          axisLabel, axisLine: { lineStyle: { color: '#cfdbe1' } }, axisTick: { show: false } },
        yAxis: { type: 'value', scale: true, axisLabel, splitLine },
        series: reports.map(report => {
          const item = id === 'K2' ? report.k2 : id === 'K3' ? report.k3 : report.k7
          const start = isK7 ? report.k7?.tasa_inicial : item && 'promedio_basal' in item ? item.promedio_basal : null
          const end = isK7 ? report.k7?.tasa_reciente : item && 'promedio_seguimiento' in item ? item.promedio_seguimiento : null
          return { name: scenarioLabels[report.filtros.escenario], type: 'line', smooth: false,
            symbol: 'circle', symbolSize: 10, data: [start ?? null, end ?? null],
            lineStyle: { color: colors[report.filtros.escenario], width: 3 },
            itemStyle: { color: colors[report.filtros.escenario] } }
        }),
      })
    } else {
      const values = reports.map(report => id === 'K5' ? report.k5?.promedio ?? null : report.k6?.tiempo_promedio_minutos ?? null)
      const max = id === 'K5' ? 30 : Math.max(thresholds.K6.ambar, ...values.map(value => value ?? 0)) * 1.2
      chart.setOption({
        grid: { left: 92, right: 24, top: 14, bottom: 29 },
        tooltip,
        xAxis: { type: 'value', min: 0, max, axisLabel, splitLine },
        yAxis: { type: 'category', data: scenarios, axisLabel, axisLine: { show: false }, axisTick: { show: false } },
        series: [{ type: 'bar', barMaxWidth: 28, data: reports.map((report, index) => ({
          value: values[index], itemStyle: { color: colors[report.filtros.escenario], borderRadius: [0, 5, 5, 0] },
        })),
        markLine: id === 'K6' ? { silent: true, symbol: 'none',
          lineStyle: { color: '#d28b35', type: 'dashed' },
          label: { formatter: `Meta ${fmtDec(thresholds.K6.verde, 'min')}`, color: '#98631e', fontSize: 10 },
          data: [{ xAxis: thresholds.K6.verde }] } : undefined,
        }],
      })
    }

    const observer = new ResizeObserver(() => chart.resize())
    observer.observe(container.current)
    return () => { observer.disconnect(); chart.dispose() }
  }, [id, reports, thresholds])

  return <div className="indicator-visual-chart" ref={container} role="img" aria-label={`${id}: ${visualNotes[id]}`} />
}

function IndicatorVisuals({ reports, metrics, thresholds }: { reports: Dashboard[]; metrics: Metric[][]; thresholds: ThresholdMap }) {
  const ids = KPI_ORDER.filter(id => metrics[0]?.some(metric => metric.id === id))
  if (!ids.length) return null

  return <section className="indicator-visuals">
    <div className="section-heading"><div>
      <h2>Lectura visual de los indicadores</h2>
      <p className="intro">Cada gráfico muestra la medida principal de K1–K7 para el periodo y los filtros seleccionados.</p>
    </div></div>
    <div className="indicator-visual-grid">{ids.map(id => {
      const readings = reports.flatMap((report, index) => {
        const metric = metrics[index]?.find(item => item.id === id)
        return metric ? [{ report, metric }] : []
      })
      return <article className="indicator-visual-card" key={id}>
        <div className="indicator-visual-head"><span className="indicator-visual-code">{id}</span><div>
          <h3>{KPI_METADATA[id].label}</h3><p>{visualNotes[id]}</p>
        </div></div>
        <div className="indicator-visual-values">{readings.map(({ report, metric }) => <div key={report.filtros.escenario}
          className="indicator-visual-value" style={{ borderTopColor: colors[report.filtros.escenario] }}>
          <span>{scenarioLabels[report.filtros.escenario]}</span>
          <div><strong>{fmtDec(metric.value)}</strong>{metric.value !== null && <small>{metric.unit}</small>}
            <span className={'indicator-status status-' + metric.status}>{stageLabel[metric.status]}</span></div>
          <p>{fmtInt(metric.base)} {metric.baseLabel}</p>
        </div>)}</div>
        {readings.some(({ metric }) => metric.value !== null)
          ? <IndicatorVisualChart id={id} reports={reports} thresholds={thresholds} />
          : <p className="indicator-visual-empty">Sin datos para los filtros seleccionados.</p>}
      </article>
    })}</div>
  </section>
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

function KpiBreakdownChart({
  breakdowns,
  metric,
  activeLevel,
  onSelectLevel,
}: {
  breakdowns: LevelBreakdown[]
  metric: Metric
  activeLevel: AlzheimerLevel
  onSelectLevel: (level: AlzheimerLevel) => void
}) {
  const container = useRef<HTMLDivElement>(null)
  const key = metric.id.toLowerCase() as 'k1' | 'k2' | 'k3' | 'k4' | 'k5' | 'k6' | 'k7'

  useEffect(() => {
    if (!container.current) return
    const chart = echarts.init(container.current)
    const levelCodes = Array.from(new Set(breakdowns.flatMap(b => b.niveles.map(n => n.nivel))))
    const categories = levelCodes.map(code => getAlzheimerLevelInfo(code).shortLabel)

    chart.setOption({
      grid: { left: 88, right: 20, top: breakdowns.length > 1 ? 34 : 12, bottom: 25 },
      legend: breakdowns.length > 1 ? { top: 0, textStyle: { fontSize: 11, color: '#4d6578' } } : undefined,
      tooltip: {
        trigger: 'axis',
        axisPointer: { type: 'shadow' },
        formatter: (params: unknown) => {
          type Point = { dataIndex: number; seriesIndex: number; marker: string; data: { value: number | null; base: number } }
          const points = Array.isArray(params) ? params as Point[] : []
          const level = levelCodes[points[0]?.dataIndex]
          if (!level) return ''
          return [
            `<strong>${getAlzheimerLevelInfo(level).label}</strong>`,
            ...points.map(point => {
              const block = breakdowns[point.seriesIndex]
              const patients = block?.niveles.find(row => row.nivel === level)?.pacientes
              return `${point.marker}${scenarioLabels[block.escenario]}: <strong>${fmtDec(point.data.value, metric.unit)}</strong>`
                + `<br/>${fmtInt(point.data.base)} ${metric.baseLabel} · ${fmtInt(patients)} pacientes`
            }),
          ].join('<br/>')
        },
      },
      xAxis: {
        type: 'value',
        min: metric.unit === '%' || metric.id === 'K5' ? 0 : undefined,
        max: metric.unit === '%' ? 100 : metric.id === 'K5' ? 30 : undefined,
        axisLabel: { formatter: metric.unit === '%' ? '{value}%' : '{value}', fontSize: 10, color: '#607587' },
        splitLine: { lineStyle: { color: '#edf1f4' } },
      },
      yAxis: { type: 'category', inverse: true, data: categories, axisLabel: { fontSize: 11, color: '#465e71' }, axisLine: { show: false }, axisTick: { show: false } },
      series: breakdowns.map(b => {
        const byLevel = new Map(b.niveles.map(n => [n.nivel, n[key]]))
        return {
          name: scenarioLabels[b.escenario],
          type: 'bar',
          barMaxWidth: 18,
          itemStyle: { color: colors[b.escenario], borderRadius: [0, 4, 4, 0] },
          data: levelCodes.map(code => ({
            value: byLevel.get(code)?.valor ?? null,
            base: byLevel.get(code)?.base ?? 0,
            itemStyle: { opacity: activeLevel === 'TODOS' || activeLevel === code ? 1 : 0.4 },
          })),
        }
      }),
    })
    chart.on('click', params => {
      const level = levelCodes[params.dataIndex]
      if (level) onSelectLevel(activeLevel === level ? 'TODOS' : level)
    })
    const observer = new ResizeObserver(() => chart.resize())
    observer.observe(container.current)
    return () => { observer.disconnect(); chart.dispose() }
  }, [breakdowns, key, metric, activeLevel, onSelectLevel])

  return <div className="kpi-breakdown-chart" ref={container} role="img"
    aria-label={`${metric.id}: ${metric.label} por nivel de Alzheimer (CDR)`} />
}

function AlzheimerBreakdownSection({
  breakdowns,
  loading,
  error,
  thresholds,
  activeLevel,
  availableKpis,
  metrics,
  onSelectLevel,
}: {
  breakdowns: LevelBreakdown[]
  loading: boolean
  error: string
  thresholds: ThresholdMap
  activeLevel: AlzheimerLevel
  availableKpis: KpiId[]
  metrics: Metric[]
  onSelectLevel: (level: AlzheimerLevel) => void
}) {
  const [expanded, setExpanded] = useState(false)
  const [chartKpi, setChartKpi] = useState<KpiId>('K1')
  const metric = metrics.find(item => item.id === chartKpi) ?? metrics[0]

  return <section className="panel alzheimer-section">
    <button type="button" className="alzheimer-disclosure" aria-expanded={expanded} onClick={() => setExpanded(!expanded)}>
      <Brain size={20} />
      <span><strong>Análisis adicional por nivel de Alzheimer</strong>
        <small>Compara un indicador por CDR y consulta el detalle numérico.</small></span>
      <ChevronDown size={18} className={expanded ? 'expanded' : ''} />
    </button>
    {expanded && <>
      <div className="alzheimer-chart-controls">
        <p className="intro">Haz clic en una barra o usa «Filtrar» en la tabla para aplicar un nivel CDR a todo el tablero.</p>
        {activeLevel !== 'TODOS' && (
          <button type="button" className="operation-secondary" onClick={() => onSelectLevel('TODOS')}>
            Quitar filtro ({getAlzheimerLevelInfo(activeLevel).shortLabel})
          </button>
        )}
      </div>
      {loading && <p className="operation-help" role="status">Calculando desglose por nivel de Alzheimer (CDR)…</p>}
      {error && <p className="operation-error" role="alert">{error}</p>}
      {!!breakdowns.length && <>
        {metric && <div className="alzheimer-chart-detail">
          <label>Indicador por CDR
            <select value={metric.id} onChange={event => setChartKpi(event.target.value as KpiId)}>
              {availableKpis.map(id => <option key={id} value={id}>{id} · {KPI_METADATA[id].label}</option>)}
            </select>
          </label>
          <KpiBreakdownChart breakdowns={breakdowns} metric={metric} activeLevel={activeLevel} onSelectLevel={onSelectLevel} />
        </div>}
        <h3 className="kpi-breakdown-table-title">Detalle numérico por nivel CDR</h3>

      {breakdowns.map(block => (
        <div key={block.escenario} className="operation-stack" style={{ gap: 8 }}>
          {breakdowns.length > 1 && <h3 style={{ margin: '4px 0 0', fontSize: 13 }}>{scenarioLabels[block.escenario]}</h3>}
          <div className="form-table-wrap">
            <table className="alzheimer-table">
              <thead>
                <tr>
                  <th>Nivel de Alzheimer (CDR inicial)</th>
                  <th>Pacientes</th>
                  {availableKpis.map(id => <th key={id}>{id} ({KPI_METADATA[id].unit})</th>)}
                  <th>Filtrar</th>
                </tr>
              </thead>
              <tbody>{block.niveles.map(row => {
                const info = getAlzheimerLevelInfo(row.nivel)
                const isSelected = activeLevel === row.nivel
                return <tr key={row.nivel} className={isSelected ? 'highlighted-level' : ''}>
                  <td>
                    <span className={'alzheimer-pill ' + info.tone}>{info.label}</span>
                  </td>
                  <td><strong>{row.pacientes == null ? '—' : fmtInt(row.pacientes)}</strong></td>
                  {availableKpis.map(id => {
                    const key = id.toLowerCase() as 'k1' | 'k2' | 'k3' | 'k4' | 'k5' | 'k6' | 'k7'
                    const reading = row[key]
                    const status = evaluateSemaphore(id, reading?.valor, thresholds)
                    return <td key={id}>
                      <span className="alzheimer-cell-val">
                        <strong>{fmtDec(reading?.valor)}</strong>
                        <span className={'indicator-status status-' + status}>{stageLabel[status]}</span>
                      </span>
                    </td>
                  })}
                  <td>
                    <button
                      type="button"
                      className="operation-secondary"
                      style={{ fontSize: 11, padding: '4px 9px', display: 'inline-flex', alignItems: 'center', gap: 4 }}
                      onClick={() => onSelectLevel(isSelected ? 'TODOS' : row.nivel)}
                    >
                      <Filter size={11} /> {isSelected ? 'Activo' : 'Filtrar'}
                    </button>
                  </td>
                </tr>
              })}</tbody>
            </table>
          </div>
        </div>
      ))}
      </>}
    </>}
  </section>
}

function ExperienceTrendPanel({ reports }: { reports: Dashboard[] }) {
  return <section className="panel indicator-trend-panel">
      <div className="panel-heading"><h2>Experiencias positivas por mes</h2></div>
      <div className="indicator-legend">{reports.map(report => {
        const scenario = report.filtros.escenario
        return <span key={scenario}><i style={{ backgroundColor: colors[scenario] }} />{scenarioLabels[scenario]}</span>
      })}</div>
      {reports.some(report => report.respuesta_mensual?.length) ? <Trend reports={reports} />
        : <p className="empty-chart">Sin participaciones valoradas en el periodo.</p>}
  </section>
}

export default function DashboardPage() {
  const { user } = useSession()
  const { demoMode, thresholds, hasCustomThresholds, openAIDrawer } = useAppContext()
  const [draft, setDraft] = useState<Filters>(initialFilters)
  const [applied, setApplied] = useState<Filters>(initialFilters)

  const dashboard = useOperationQuery<Dashboard | Comparison>('/api/tablero?' + new URLSearchParams(applied))
  const scenarioSizes = useOperationQuery<ScenarioSize[]>(
    user.alcance_datos === 'GLOBAL' ? `/api/escenarios?nivel=${encodeURIComponent(applied.nivel)}` : null,
  )
  const breakdownParams = new URLSearchParams({
    escenario: applied.escenario,
    poblacion: applied.poblacion,
    desde: applied.desde,
    hasta: applied.hasta,
  })
  const levelBreakdown = useOperationQuery<LevelBreakdown | LevelBreakdownComparison>(
    `/api/tablero/niveles-alzheimer?${breakdownParams}`,
  )

  const reports = useMemo(() => dashboard.data ? ('escenarios' in dashboard.data
    ? [dashboard.data.escenarios.HIBRIDO, dashboard.data.escenarios.SINTETICO_IA] : [dashboard.data]) : [], [dashboard.data])
  const breakdowns = useMemo(() => levelBreakdown.data ? ('escenarios' in levelBreakdown.data
    ? [levelBreakdown.data.escenarios.HIBRIDO, levelBreakdown.data.escenarios.SINTETICO_IA] : [levelBreakdown.data]) : [], [levelBreakdown.data])
  const metrics = useMemo(() => reports.map(report => metricList(report, thresholds)), [reports, thresholds])
  const availableKpis = useMemo(
    () => KPI_ORDER.filter(id => metrics[0]?.some(m => m.id === id)),
    [metrics],
  )
  const invalidDates = draft.desde > draft.hasta

  const applyAlzheimerLevel = useCallback((nextLevel: AlzheimerLevel) => {
    setDraft(prev => ({ ...prev, nivel: nextLevel }))
    setApplied(prev => ({ ...prev, nivel: nextLevel }))
  }, [])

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
        calculo: m.calculation,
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
      ...(breakdowns.length ? [{
        id: 'niveles_alzheimer',
        label: 'Desglose K1–K7 por nivel de Alzheimer (CDR)',
        data: breakdowns,
      }] : []),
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
      summary: `${applied.escenario === 'COMPARAR' ? 'Comparación Híbrido vs Sintético IA' : scenarioLabels[applied.escenario]} · ${populationLabels[applied.poblacion]} · ${getAlzheimerLevelInfo(applied.nivel).shortLabel} · ${applied.desde} a ${applied.hasta}`,
      fullData: {
        filtros: applied,
        umbrales_personalizados: hasCustomThresholds,
        poblaciones: scenarioSizes.data ?? [],
        escenarios: scenariosSummary,
        desglose_por_nivel_alzheimer_cdr: breakdowns,
      },
      items,
      suggestedPrompts: [
        'Haz un resumen ejecutivo de todos los indicadores y su estado de semáforo',
        'Analiza cómo cambian los indicadores K1–K7 según el nivel de Alzheimer (CDR 0,5 vs CDR 1 vs CDR 2)',
        'Compara las diferencias entre el escenario Híbrido y Sintético IA',
        '¿Qué indicadores están en Ámbar o Rojo y qué medidas explican esos valores?',
      ],
    }
  }, [reports, metrics, breakdowns, applied, thresholds, hasCustomThresholds, scenarioSizes.data])

  usePageAIContext(aiContext)

  return <div className="indicators">
    <div className="title-row">
      <div>
        <h1>Indicadores de musicoterapia</h1>
        <p className="intro">
          Resultados de sesiones, evaluaciones y turnos para el periodo y nivel de Alzheimer seleccionados.
          {!demoMode && ' Activa «Modo demostración» en el encabezado para ver fórmulas, medidas, semáforos y referencias.'}
        </p>
      </div>
      {!!reports.length && (
        <button type="button" className="ai-trigger-btn" onClick={event => openAIDrawer(event.currentTarget)}>
          <Sparkles size={14} /> Analizar métricas con IA
        </button>
      )}
    </div>
    <form className="filter-card" onSubmit={event => { event.preventDefault(); if (!invalidDates) setApplied(draft) }}>
      <div className="filter-grid indicator-filters-extended">
        <label>Escenario<select value={draft.escenario} onChange={event => setDraft({ ...draft, escenario: event.target.value as Filters['escenario'] })}>
          <option value="COMPARAR">Comparar escenarios</option>
          <option value="HIBRIDO">Híbrido</option><option value="SINTETICO_IA">Sintético IA</option>
        </select></label>
        <label>Población<select value={draft.poblacion} onChange={event => setDraft({ ...draft, poblacion: event.target.value as Population })}>
          <option value="incluidos">{populationLabels.incluidos}</option><option value="todos">{populationLabels.todos}</option>
        </select></label>
        <label>Nivel de Alzheimer (CDR)<select value={draft.nivel} onChange={event => setDraft({ ...draft, nivel: event.target.value as AlzheimerLevel })}>
          {ALZHEIMER_LEVELS.map(lvl => (
            <option key={lvl.code} value={lvl.code}>{lvl.label}</option>
          ))}
        </select></label>
        <label>Desde<input type="date" value={draft.desde} max={draft.hasta} required
          onChange={event => setDraft({ ...draft, desde: event.target.value })} /></label>
        <label>Hasta<input type="date" value={draft.hasta} min={draft.desde} required
          onChange={event => setDraft({ ...draft, hasta: event.target.value })} /></label>
        <button className="apply-button" type="submit" disabled={invalidDates || dashboard.loading}>Aplicar filtros</button>
      </div>
      <div className="filter-note"><span className="note-dot" />
        {draft.poblacion === 'incluidos'
          ? 'Población elegible: edad ≥ 60 años en la primera visita, diagnóstico de Alzheimer y primer CDR válido entre 0,5 (muy leve) y 2 (moderada).'
          : 'Incluye a todos los pacientes de los escenarios seleccionados (incluidos CDR 0, CDR 3 y sin CDR).'}
      </div>
    </form>
    {dashboard.error && <div className="error-panel" role="alert"><span>{dashboard.error}</span>
      <button type="button" className="operation-secondary" onClick={dashboard.refresh}>Reintentar</button></div>}
    {dashboard.loading && <p className="operation-help indicator-loading" role="status">Consultando indicadores del Datamart…</p>}
    {!!reports.length && <>
      <div className="section-heading"><div><h2>{reports.length === 2 ? 'Comparación de escenarios' : scenarioLabels[reports[0].filtros.escenario]}</h2>
        <p className="intro">
          {populationLabels[applied.poblacion]} · {getAlzheimerLevelInfo(applied.nivel).label} · {applied.desde} a {applied.hasta}
          {hasCustomThresholds ? ' · Semáforos personalizados activos' : ''}
        </p>
      </div>{user.alcance_datos === 'PROPIOS' && <span className="subdued">Registros a tu cargo</span>}</div>
      <div className="indicator-populations">{reports.map(report => {
        const scenario = report.filtros.escenario
        const population = scenarioSizes.data?.find(item => item.escenario === scenario)
        const count = applied.poblacion === 'incluidos' ? population?.incluidos : population?.pacientes
        return count != null && <span key={scenario}>{scenarioLabels[scenario]} · {fmtInt(count)} pacientes en la población filtrada</span>
      })}</div>
      {reports.some(report => report.datos_desactualizados) &&
        <p className="operation-help" role="status">Mostrando la última lectura disponible del Datamart.</p>}
      <IndicatorVisuals reports={reports} metrics={metrics} thresholds={thresholds} />
      {reports.some(report => report.k1) && <ExperienceTrendPanel reports={reports} />}
      <details className="indicator-detail-disclosure" key={demoMode ? 'demo' : 'normal'} open={demoMode}>
        <summary><span>Detalle numérico y fórmulas</span><small>Valores exactos, bases y diferencia entre escenarios</small></summary>
        {metrics.length === 2
          ? <MetricComparison first={metrics[0]} second={metrics[1]} demoMode={demoMode} thresholds={thresholds} />
          : <div className="kpi-grid indicator-cards">{metrics[0].map(metric => <article className="kpi-card" key={metric.id}>
            <span className="kpi-code">{metric.id}</span>
            <h3>{metric.label}</h3>
            <MetricReading metric={metric} />
            {demoMode && <FormulaBlock id={metric.id} metric={metric} />}
            {demoMode && <DemoKpiDetails id={metric.id} thresholds={thresholds} />}
          </article>)}</div>}
      </details>
      <AlzheimerBreakdownSection
        breakdowns={breakdowns}
        loading={levelBreakdown.loading}
        error={levelBreakdown.error}
        thresholds={thresholds}
        activeLevel={applied.nivel}
        availableKpis={availableKpis}
        metrics={metrics[0]}
        onSelectLevel={applyAlzheimerLevel}
      />
      <section className="method-panel"><div><strong>Cómo leer los indicadores</strong>
        <p>Los colores siguen {hasCustomThresholds ? 'los umbrales configurados en Configuración (con referencia a los niveles del documento).' : 'los umbrales orientativos del informe (Sección 3.3).'} Los resultados describen datos de prueba.</p>
        {reports[0].k2 && <p>K2 y K3 comparan el primer basal válido con el último seguimiento válido del periodo. K5 toma el último MMSE válido dentro de las fechas seleccionadas.</p>}
        {reports[0].k4 && <p>K4 incluye las semanas ISO que intersectan el periodo y exige al menos tres sesiones y 30 minutos acumulados por paciente.</p>}
        {reports[0].k7 && <p>K7 promedia, por paciente, la diferencia entre el primer y el último trimestre con turnos observados dentro del periodo.</p>}
      </div></section>
    </>}
  </div>
}
