import { useEffect, useMemo, useRef, useState } from 'react'
import * as echarts from 'echarts/core'
import { BarChart, LineChart } from 'echarts/charts'
import { GridComponent, MarkLineComponent, TooltipComponent } from 'echarts/components'
import { CanvasRenderer } from 'echarts/renderers'
import { useSession } from './Auth'
import { useTheme } from './theme'
import { populationLabels, scenarioLabels, useOperationQuery } from './operations'
import type { Population, Scenario } from './operations'
import './indicators.css'

echarts.use([BarChart, LineChart, GridComponent, TooltipComponent, MarkLineComponent, CanvasRenderer])

type Status = 'verde' | 'ambar' | 'rojo' | 'sin_datos'
type Rated<T> = T & { estado: Status }
type Filters = { escenario: Scenario | 'COMPARAR'; poblacion: Population; desde: string; hasta: string }
type Monthly = { mes: string; tasa_positiva: number | null; positivas?: number; participaciones_validas?: number }
type Dashboard = {
  filtros: { escenario: Scenario; alcance: 'global' | 'propios' }
  datos_desactualizados?: boolean
  k1?: Rated<{ tasa_positiva: number | null; positivas: number; neutras: number; negativas: number; participaciones_validas: number }>
  k2?: Rated<{ reduccion_promedio: number | null; pacientes_con_par: number; respondedores?: number; tasa_respondedores: number | null }>
  k3?: Rated<{ reduccion_promedio: number | null; pacientes_con_par: number; basales_sobre_corte?: number; cruces_corte?: number; tasa_cruce_corte: number | null }>
  k4?: Rated<{ tasa_adherencia: number | null; paciente_semanas: number; cumplen: number }>
  k5?: Rated<{ promedio: number | null; pacientes: number; variacion: number | null; pacientes_con_variacion: number }>
  k6?: Rated<{ tiempo_promedio_minutos: number | null; con_respuesta: number; sin_respuesta?: number; observaciones_validas?: number; tasa_sin_respuesta: number | null }>
  k7?: Rated<{ reduccion_promedio: number | null; pacientes_comparables: number; turnos_comparados: number }>
  respuesta_mensual?: Monthly[]
}
type Comparison = { escenarios: Record<Scenario, Dashboard> }
type ScenarioSize = { escenario: Scenario; pacientes: number | null; incluidos: number | null }
type KpiId = 'K1' | 'K2' | 'K3' | 'K4' | 'K5' | 'K6' | 'K7'
type Reading = { scenario: Scenario; value: number | null; status: Status; base: number; details: string[] }
type Kpi = {
  id: KpiId
  title: string
  unit: string          // unidad del resultado en la lectura
  labelUnit: string     // unidad corta en las etiquetas del gráfico
  axisName: string      // unidad del eje
  deltaUnit: string
  baseLabel: string
  goal: string          // objetivo visible junto al semáforo
  threshold: string     // umbrales completos (tooltip)
  formula: string
  chart: 'column' | 'bar'
  scale: 'rate' | 'mmse' | 'change' | 'latency'
  target: number
  targetLabel: string
  note?: string
  readings: Reading[]
}

const integer = new Intl.NumberFormat('es-PE')
const decimals = new Intl.NumberFormat('es-PE', { minimumFractionDigits: 2, maximumFractionDigits: 2 })
const compact = new Intl.NumberFormat('es-PE', { maximumFractionDigits: 2 })
const signedDecimals = new Intl.NumberFormat('es-PE', { minimumFractionDigits: 2, maximumFractionDigits: 2, signDisplay: 'exceptZero' })
const statusLabel: Record<Status, string> = {
  verde: 'En objetivo', ambar: 'Rango intermedio', rojo: 'Fuera del objetivo', sin_datos: 'Sin datos',
}
const colorVars: Record<Scenario, string> = { HIBRIDO: '--chart-hibrido', SINTETICO_IA: '--chart-sintetico' }
const colors: Record<Scenario, string> = { HIBRIDO: 'var(--chart-hibrido)', SINTETICO_IA: 'var(--chart-sintetico)' }
const cssVar = (name: string) => getComputedStyle(document.documentElement).getPropertyValue(name).trim()
const initialFilters: Filters = { escenario: 'COMPARAR', poblacion: 'incluidos', desde: '2022-01-01', hasta: '2024-12-31' }
const layoutRows: KpiId[][] = [['K1', 'K4'], ['K2', 'K3', 'K5'], ['K6', 'K7']]

function number(value: number | null, unit = '') {
  return value === null ? 'Sin datos' : decimals.format(value) + (unit ? ' ' + unit : '')
}
function share(part: number, total: number) {
  return total ? decimals.format(100 * part / total) + ' %' : 'Sin datos'
}

/** Construye la definición visual de cada KPI a partir de las lecturas de uno o dos escenarios. */
function buildKpis(reports: Dashboard[]): Kpi[] {
  const own = reports.some(report => report.filtros.alcance === 'propios')
  const read = <T,>(pick: (report: Dashboard) => (T & { estado: Status }) | undefined,
    value: (item: T) => number | null, base: (item: T) => number, details: (item: T) => string[]): Reading[] =>
    reports.flatMap(report => {
      const item = pick(report)
      if (!item) return []
      const result = base(item) ? value(item) : null
      return [{ scenario: report.filtros.escenario, value: result, status: result === null ? 'sin_datos' : item.estado,
        base: base(item), details: details(item) }]
    })
  const kpis: Kpi[] = []
  const first = reports[0]
  if (first.k1) kpis.push({ id: 'K1', title: 'Experiencia positiva', unit: '%', labelUnit: '%', axisName: '% de participaciones', deltaUnit: 'pp',
    baseLabel: 'participaciones valoradas', goal: 'Objetivo ≥ 70 %', threshold: 'En objetivo ≥ 70 % · intermedio 50–70 % · fuera < 50 %',
    formula: 'Positivas ÷ (positivas + neutras + negativas) × 100', chart: 'column', scale: 'rate', target: 70, targetLabel: 'Objetivo 70 %',
    readings: read(r => r.k1, k => k.tasa_positiva, k => k.participaciones_validas,
      k => [`${integer.format(k.positivas)} positivas · ${integer.format(k.neutras)} neutras · ${integer.format(k.negativas)} negativas`]) })
  if (first.k4) kpis.push({ id: 'K4', title: 'Adherencia semanal', unit: '%', labelUnit: '%', axisName: '% de paciente-semanas', deltaUnit: 'pp',
    baseLabel: 'paciente-semanas evaluadas', goal: 'Objetivo ≥ 80 %', threshold: 'En objetivo ≥ 80 % · intermedio 60–80 % · fuera < 60 %',
    formula: 'Paciente-semanas que cumplen ÷ paciente-semanas en intervención × 100. Cumple: ≥ 3 sesiones y ≥ 30 min acumulados en la semana',
    chart: 'bar', scale: 'rate', target: 80, targetLabel: 'Objetivo 80 %',
    readings: read(r => r.k4, k => k.tasa_adherencia, k => k.paciente_semanas,
      k => [`${integer.format(k.cumplen)} de ${integer.format(k.paciente_semanas)} paciente-semanas cumplen`]) })
  if (first.k2) kpis.push({ id: 'K2', title: 'Reducción de agitación (CMAI)', unit: 'pts', labelUnit: 'pts', axisName: 'puntos de reducción', deltaUnit: 'pts',
    baseLabel: 'pacientes con par válido', goal: 'Objetivo: reducción ≥ 6 pts', threshold: 'En objetivo ≥ 6 pts · intermedio 3–6 pts · fuera < 3 pts',
    formula: 'Promedio por paciente de (CMAI basal − CMAI del último seguimiento válido)', chart: 'bar', scale: 'change', target: 6, targetLabel: 'Objetivo 6',
    readings: read(r => r.k2, k => k.reduccion_promedio, k => k.pacientes_con_par,
      k => k.tasa_respondedores === null ? [] : [`Respondedores (reducción ≥ 6 pts): ${number(k.tasa_respondedores, '%')}` +
        (k.respondedores != null ? ` (${integer.format(k.respondedores)} de ${integer.format(k.pacientes_con_par)})` : '')]) })
  if (first.k3) kpis.push({ id: 'K3', title: 'Reducción de síntomas depresivos (CSDD)', unit: 'pts', labelUnit: 'pts', axisName: 'puntos de reducción', deltaUnit: 'pts',
    baseLabel: 'pacientes con par válido', goal: 'Objetivo: reducción ≥ 4 pts', threshold: 'En objetivo ≥ 4 pts · intermedio 2–4 pts · fuera < 2 pts',
    formula: 'Promedio por paciente de (CSDD basal − CSDD del último seguimiento válido)', chart: 'bar', scale: 'change', target: 4, targetLabel: 'Objetivo 4',
    readings: read(r => r.k3, k => k.reduccion_promedio, k => k.pacientes_con_par,
      k => k.tasa_cruce_corte === null ? [] : [`Pasaron de > 10 a ≤ 10: ${number(k.tasa_cruce_corte, '%')}` +
        (k.basales_sobre_corte != null ? ` (${integer.format(k.cruces_corte ?? 0)} de ${integer.format(k.basales_sobre_corte)} con basal > 10)` : '')]) })
  if (first.k5) kpis.push({ id: 'K5', title: 'Último MMSE válido', unit: 'pts', labelUnit: 'pts', axisName: 'puntos MMSE (0–30)', deltaUnit: 'pts',
    baseLabel: 'pacientes con MMSE', goal: 'Referencia ≥ 24 pts', threshold: 'En objetivo ≥ 24 pts · intermedio 18–24 pts · fuera < 18 pts',
    formula: 'Promedio del último MMSE válido de cada paciente en el periodo (escala 0–30)', chart: 'column', scale: 'mmse', target: 24, targetLabel: 'Referencia 24',
    readings: read(r => r.k5, k => k.promedio, k => k.pacientes,
      k => k.variacion === null ? [] : [`Variación desde el primer MMSE: ${signedDecimals.format(k.variacion)} pts (${integer.format(k.pacientes_con_variacion)} pacientes con dos mediciones válidas)`]) })
  if (first.k6) kpis.push({ id: 'K6', title: 'Latencia de respuesta', unit: 'min', labelUnit: 'min', axisName: 'minutos', deltaUnit: 'min',
    baseLabel: 'participaciones con latencia válida', goal: 'Objetivo ≤ 3 min', threshold: 'En objetivo ≤ 3 min · intermedio 3–5 min · fuera > 5 min',
    formula: 'Promedio de minutos desde el inicio de la música hasta la primera respuesta positiva observada', chart: 'bar', scale: 'latency',
    target: 3, targetLabel: 'Objetivo 3 min', note: 'Menor tiempo indica una respuesta más rápida.',
    readings: read(r => r.k6, k => k.tiempo_promedio_minutos, k => k.con_respuesta,
      k => k.tasa_sin_respuesta === null ? [] : [`Sin respuesta: ${number(k.tasa_sin_respuesta, '%')}` +
        (k.observaciones_validas != null ? ` de ${integer.format(k.observaciones_validas)} observaciones válidas` : '')]) })
  if (first.k7) kpis.push({ id: 'K7', title: 'Agitación por turno', unit: 'episodios por turno', labelUnit: '', axisName: 'episodios por turno', deltaUnit: 'episodios por turno',
    baseLabel: 'pacientes con dos trimestres', goal: 'Objetivo: reducción ≥ 1 episodio por turno', threshold: 'En objetivo ≥ 1 · intermedio 0,5–1 · fuera < 0,5 episodios por turno',
    formula: 'Promedio por paciente de (episodios por turno del primer trimestre − del último trimestre)', chart: 'bar', scale: 'change',
    target: 1, targetLabel: 'Objetivo 1', note: own ? 'Turnos a mi cargo.' : undefined,
    readings: read(r => r.k7, k => k.reduccion_promedio, k => k.pacientes_comparables,
      k => [`${integer.format(k.turnos_comparados)} turnos comparados`]) })
  return kpis
}

function niceStep(raw: number) {
  const magnitude = 10 ** Math.floor(Math.log10(raw))
  const step = [1, 2, 2.5, 5, 10].find(candidate => candidate * magnitude >= raw) ?? 10
  return step * magnitude
}

/** Escala propia de cada panel, compartida por los escenarios dentro del panel: [mínimo, máximo, intervalo]. */
function domain(kpi: Kpi): [number, number, number] {
  if (kpi.scale === 'rate') return [0, 100, 25]
  if (kpi.scale === 'mmse') return [0, 30, 10]
  const values = kpi.readings.map(item => item.value).filter((value): value is number => value !== null)
  const high = Math.max(kpi.target * (kpi.scale === 'latency' ? 1.6 : 1.25), ...values) * 1.12
  const rawLow = kpi.scale === 'latency' ? 0 : Math.min(0, ...values) * 1.2
  // Si hay negativos, el tramo bajo cero ocupa al menos un intervalo para que se lea.
  const step = niceStep((high - rawLow) / 4)
  const low = rawLow < 0 ? -Math.max(step, Math.ceil(-rawLow / step) * step) : 0
  return [low, Math.ceil(high / step) * step, step]
}

function chartBase() {
  const text = cssVar('--chart-text')
  return {
    text, grid: cssVar('--chart-grid'), ink: cssVar('--c-172b3f'), muted: cssVar('--c-607f91'), target: cssVar('--c-8a9aa7'),
    tooltip: {
      backgroundColor: cssVar('--chart-tooltip-bg'), borderColor: cssVar('--chart-tooltip-border'), confine: true,
      textStyle: { color: cssVar('--c-203449'), fontSize: 12 },
      extraCssText: 'max-width:300px;white-space:normal;line-height:1.45;box-shadow:0 6px 18px rgba(0,0,0,.12);',
    },
  }
}
const dot = (scenario: Scenario) =>
  `<span style="display:inline-block;width:8px;height:8px;border-radius:50%;margin-right:6px;background:${cssVar(colorVars[scenario])}"></span>`
const small = (text: string) => `<div style="font-size:11px;opacity:.8;margin-top:4px">${text}</div>`

function kpiTooltip(kpi: Kpi, reading: Reading) {
  return `<div style="font-weight:700">${dot(reading.scenario)}${scenarioLabels[reading.scenario]} · ${kpi.id}</div>` +
    `<div style="margin-top:2px"><b>${number(reading.value, kpi.unit)}</b> · ${statusLabel[reading.status]}</div>` +
    `<div>${integer.format(reading.base)} ${kpi.baseLabel}</div>` +
    reading.details.map(detail => `<div>${detail}</div>`).join('') +
    small('Fórmula: ' + kpi.formula) + small('Umbral: ' + kpi.threshold)
}

/** Lienzo ECharts: se inicializa una vez y se actualiza al cambiar los datos o el tema. */
function Chart({ build, deps, height, label }: { build: () => object; deps: unknown[]; height: number; label: string }) {
  const container = useRef<HTMLDivElement>(null)
  const chart = useRef<echarts.ECharts | null>(null)
  const theme = useTheme()
  useEffect(() => {
    if (!container.current) return
    const instance = echarts.init(container.current)
    chart.current = instance
    const observer = new ResizeObserver(() => instance.resize())
    observer.observe(container.current)
    return () => { observer.disconnect(); instance.dispose(); chart.current = null }
  }, [])
  useEffect(() => {
    chart.current?.setOption(build() as Parameters<echarts.ECharts["setOption"]>[0], true)
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [theme, ...deps])
  return <div className="tile-chart" ref={container} style={{ minHeight: height }} role="img" aria-label={label} />
}

function kpiOption(kpi: Kpi) {
  const base = chartBase()
  const [min, max, interval] = domain(kpi)
  const horizontal = kpi.chart === 'bar'
  const label = (value: number | null) => value === null ? 'Sin datos' : decimals.format(value) + (kpi.labelUnit ? ' ' + kpi.labelUnit : '')
  const data = kpi.readings.map(reading => {
    const negative = (reading.value ?? 0) < 0
    return {
      value: reading.value ?? 0,
      itemStyle: {
        color: cssVar(colorVars[reading.scenario]), opacity: reading.value === null ? 0 : 1,
        borderRadius: horizontal ? (negative ? [4, 0, 0, 4] : [0, 4, 4, 0]) : [4, 4, 0, 0],
      },
      label: {
        show: true, formatter: () => label(reading.value),
        position: horizontal ? (negative ? 'left' : 'right') : 'top',
        color: reading.value === null ? base.muted : base.ink, fontWeight: 700, fontSize: 12, textBorderColor: cssVar('--c-surface'), textBorderWidth: 3,
      },
    }
  })
  const valueAxis = {
    type: 'value', min, max, interval,
    name: kpi.axisName, nameLocation: 'middle', nameGap: horizontal ? 26 : 40,
    nameTextStyle: { color: base.text, fontSize: 11 },
    axisLabel: { color: base.text, fontSize: 11, formatter: (value: number) => compact.format(value) },
    splitLine: { lineStyle: { color: base.grid } },
  }
  const categoryAxis = {
    type: 'category', inverse: horizontal, data: kpi.readings.map(reading => scenarioLabels[reading.scenario]),
    axisLabel: { color: base.text, fontSize: 12, fontWeight: 600 },
    axisLine: { show: !horizontal, lineStyle: { color: base.grid } }, axisTick: { show: false },
  }
  const marks: object[] = [{
    [horizontal ? 'xAxis' : 'yAxis']: kpi.target,
    lineStyle: { type: 'dashed', color: base.target, width: 1.5 },
    label: { formatter: kpi.targetLabel, color: base.text, fontSize: 11, position: horizontal ? 'start' : 'insideStartTop' },
  }]
  if (min < 0) marks.push({ xAxis: 0, lineStyle: { type: 'solid', color: base.text, width: 1 }, label: { show: false } })
  return {
    textStyle: { fontFamily: 'DM Sans, sans-serif' },
    animationDuration: 400,
    grid: horizontal ? { left: 92, right: 64, top: 26, bottom: 40 } : { left: 54, right: 16, top: 26, bottom: 30 },
    tooltip: { ...base.tooltip, trigger: 'item', formatter: (item: { dataIndex: number }) => kpiTooltip(kpi, kpi.readings[item.dataIndex]) },
    xAxis: horizontal ? valueAxis : categoryAxis,
    yAxis: horizontal ? categoryAxis : valueAxis,
    series: [{
      type: 'bar', data, barMaxWidth: horizontal ? 24 : 64, barCategoryGap: horizontal ? '38%' : '45%',
      emphasis: { focus: 'none' },
      markLine: { symbol: 'none', silent: true, data: marks },
    }],
  }
}

function monthLabel(month: string) {
  const [year, index] = month.split('-').map(Number)
  return new Date(year, index - 1, 1).toLocaleDateString('es-PE', { month: 'short', year: 'numeric' })
}

function trendOption(reports: Dashboard[], target?: number) {
  const base = chartBase()
  const observed = reports.flatMap(report => report.respuesta_mensual?.map(row => row.mes) ?? []).sort()
  const months: string[] = []
  if (observed.length) {
    const [fromYear, fromMonth] = observed[0].split('-').map(Number)
    const [toYear, toMonth] = observed[observed.length - 1].split('-').map(Number)
    for (let month = fromYear * 12 + fromMonth - 1; month <= toYear * 12 + toMonth - 1; month++) {
      months.push(String(Math.floor(month / 12)).padStart(4, '0') + '-' + String(month % 12 + 1).padStart(2, '0'))
    }
  }
  const byScenario = reports.map(report => ({
    scenario: report.filtros.escenario,
    rows: new Map(report.respuesta_mensual?.map(row => [row.mes, row]) ?? []),
  }))
  return {
    textStyle: { color: base.text, fontFamily: 'DM Sans, sans-serif' },
    grid: { left: 54, right: 14, top: 22, bottom: 30 },
    tooltip: {
      ...base.tooltip, trigger: 'axis',
      formatter: (items: { dataIndex: number }[]) => {
        const month = months[items[0]?.dataIndex ?? 0]
        const lines = byScenario.map(({ scenario, rows }) => {
          const row = rows.get(month)
          return row && row.tasa_positiva !== null
            ? `${dot(scenario)}${scenarioLabels[scenario]}: <b>${number(row.tasa_positiva, '%')}</b>` +
              (row.participaciones_validas != null ? ` · ${integer.format(row.participaciones_validas)} participaciones valoradas` : '')
            : `${dot(scenario)}${scenarioLabels[scenario]}: sin datos`
        })
        return `<div style="font-weight:700;margin-bottom:4px">${monthLabel(month)}</div>${lines.join('<br>')}`
      },
    },
    xAxis: { type: 'category', boundaryGap: false, data: months,
      axisLabel: { hideOverlap: true, color: base.text, formatter: (value: string) => monthLabel(value) },
      axisLine: { lineStyle: { color: base.grid } }, axisTick: { show: false } },
    yAxis: { type: 'value', min: 0, max: 100, interval: 25, name: '% positivas', nameTextStyle: { color: base.text, fontSize: 11, align: 'left' },
      axisLabel: { formatter: '{value} %', color: base.text }, splitLine: { lineStyle: { color: base.grid } } },
    series: byScenario.map(({ scenario, rows }, index) => ({
      name: scenarioLabels[scenario], type: 'line', connectNulls: false, showSymbol: months.length <= 12, symbolSize: 8,
      data: months.map(month => rows.get(month)?.tasa_positiva ?? null),
      lineStyle: { color: cssVar(colorVars[scenario]), width: 2 }, itemStyle: { color: cssVar(colorVars[scenario]) },
      emphasis: { focus: 'series', lineStyle: { width: 2 } },
      markLine: target !== undefined && index === 0 ? { symbol: 'none', silent: true, data: [{ yAxis: target,
        lineStyle: { type: 'dashed', color: base.target, width: 1.5 },
        label: { formatter: `Objetivo ${target} %`, color: base.text, fontSize: 11, position: 'insideEndBottom' } }] } : undefined,
    })),
  }
}

function Semaforo({ status }: { status: Status }) {
  return <span className={'semaforo sem-' + status}><i aria-hidden="true" />{statusLabel[status]}</span>
}

function KpiTile({ kpi, span, reports, monthly }: { kpi: Kpi; span: string; reports: Dashboard[]; monthly: boolean }) {
  const comparing = kpi.readings.length === 2
  const [first, second] = kpi.readings
  const delta = comparing && first.value !== null && second.value !== null
    ? signedDecimals.format(second.value - first.value) + ' ' + kpi.deltaUnit : null
  const hasData = kpi.readings.some(reading => reading.value !== null)
  // En modo individual, K1 prioriza la evolución mensual si hay datos.
  const showTrend = kpi.id === 'K1' && !comparing && monthly
  const horizontal = kpi.chart === 'bar'
  const summary = `${kpi.title}: ` + kpi.readings.map(reading =>
    `${scenarioLabels[reading.scenario]} ${number(reading.value, kpi.unit)}, ${statusLabel[reading.status]}`).join('; ') + `. ${kpi.goal}.`
  return <article className={'panel kpi-tile ' + span} aria-labelledby={`tile-${kpi.id}`}>
    <header className="tile-head">
      <span className="tile-id">{kpi.id}</span>
      <h2 id={`tile-${kpi.id}`}>{kpi.title}</h2>
    </header>
    <div className={'tile-readouts' + (comparing ? ' is-comparing' : '')}>
      {kpi.readings.map(reading => <div className="readout" key={reading.scenario}>
        <span className="readout-scenario"><i style={{ backgroundColor: colors[reading.scenario] }} />{scenarioLabels[reading.scenario]}</span>
        {reading.value === null ? <span className="readout-value is-empty">Sin datos</span>
          : <span className="readout-value"><strong>{decimals.format(reading.value)}</strong> <small>{kpi.unit}</small></span>}
        <Semaforo status={reading.status} />
        <span className="readout-base">{integer.format(reading.base)} {kpi.baseLabel}</span>
      </div>)}
    </div>
    <p className="tile-goal">{kpi.goal}</p>
    {!hasData ? <p className="tile-empty">Sin datos para el periodo seleccionado</p>
      : showTrend ? <Chart build={() => trendOption(reports, kpi.target)} deps={[reports]} height={210}
        label={`Evolución mensual de ${kpi.title}, 0 a 100 %. ${summary}`} />
        : <Chart build={() => kpiOption(kpi)} deps={[kpi]} height={horizontal ? 64 + 38 * kpi.readings.length : 210} label={summary} />}
    {(delta || kpi.note || showTrend) && <footer className="tile-foot">
      {delta && <span className="tile-delta">Sintético IA − Híbrido: <strong>{delta}</strong></span>}
      {showTrend && <span>Línea mensual; los meses sin participaciones valoradas quedan como hueco.</span>}
      {kpi.note && <span>{kpi.note}</span>}
    </footer>}
  </article>
}

const experienceKinds = [
  { key: 'positivas', label: 'Positiva', color: '--exp-positive', ink: '--exp-positive-ink', className: 'exp-positive' },
  { key: 'neutras', label: 'Neutra', color: '--exp-neutral', ink: '--exp-neutral-ink', className: 'exp-neutral' },
  { key: 'negativas', label: 'Negativa', color: '--exp-negative', ink: '--exp-negative-ink', className: 'exp-negative' },
] as const

function distributionOption(reports: Dashboard[]) {
  const base = chartBase()
  const rows = reports.filter(report => report.k1 && report.k1.participaciones_validas)
  return {
    textStyle: { fontFamily: 'DM Sans, sans-serif' },
    grid: { left: 92, right: 14, top: 6, bottom: 34 },
    tooltip: {
      ...base.tooltip, trigger: 'item',
      formatter: (item: { dataIndex: number; seriesIndex: number }) => {
        const report = rows[item.dataIndex]
        const kind = experienceKinds[item.seriesIndex]
        const k1 = report.k1!
        return `<div style="font-weight:700">${dot(report.filtros.escenario)}${scenarioLabels[report.filtros.escenario]}</div>` +
          `${kind.label}: <b>${share(k1[kind.key], k1.participaciones_validas)}</b> · ${integer.format(k1[kind.key])} de ${integer.format(k1.participaciones_validas)} participaciones valoradas`
      },
    },
    xAxis: { type: 'value', min: 0, max: 100, interval: 25, name: '% de participaciones valoradas', nameLocation: 'middle', nameGap: 22,
      nameTextStyle: { color: base.text, fontSize: 11 }, axisLabel: { color: base.text, fontSize: 11, formatter: '{value} %' },
      splitLine: { lineStyle: { color: base.grid } } },
    yAxis: { type: 'category', inverse: true, data: rows.map(report => scenarioLabels[report.filtros.escenario]),
      axisLabel: { color: base.text, fontSize: 12, fontWeight: 600 }, axisLine: { show: false }, axisTick: { show: false } },
    series: experienceKinds.map((kind, index) => ({
      name: kind.label, type: 'bar', stack: 'total', barMaxWidth: 26, barCategoryGap: '40%',
      itemStyle: { color: cssVar(kind.color), borderColor: cssVar('--c-surface'), borderWidth: 1,
        borderRadius: index === 0 ? [4, 0, 0, 4] : index === 2 ? [0, 4, 4, 0] : 0 },
      label: { show: true, color: cssVar(kind.ink), fontSize: 11, fontWeight: 700,
        formatter: (item: { value: number }) => item.value >= 8 ? decimals.format(item.value) + ' %' : '' },
      data: rows.map(report => 100 * report.k1![kind.key] / report.k1!.participaciones_validas),
    })),
  }
}

function ExperiencePanels({ reports }: { reports: Dashboard[] }) {
  const comparing = reports.length === 2
  const hasTrend = reports.some(report => report.respuesta_mensual?.length)
  const withData = reports.filter(report => report.k1?.participaciones_validas)
  const distLabel = 'Distribución de experiencias: ' + withData.map(report => `${scenarioLabels[report.filtros.escenario]} ` +
    experienceKinds.map(kind => `${kind.label} ${share(report.k1![kind.key], report.k1!.participaciones_validas)}`).join(', ')).join('; ')
  return <div className={'kpi-charts' + (comparing ? '' : ' is-single')}>
    {comparing && <section className="panel kpi-chart-panel" aria-labelledby="trend-title">
      <div className="kpi-chart-head">
        <div><h2 id="trend-title">Evolución mensual de experiencias positivas</h2>
          <p>Porcentaje de participaciones valoradas como positivas en cada mes.</p></div>
        <div className="kpi-legend">{reports.map(report => <span key={report.filtros.escenario}>
          <i style={{ backgroundColor: colors[report.filtros.escenario] }} />{scenarioLabels[report.filtros.escenario]}</span>)}</div>
      </div>
      {hasTrend ? <Chart build={() => trendOption(reports)} deps={[reports]} height={240}
        label="Evolución mensual del porcentaje de experiencias positivas por escenario, de 0 a 100 %" />
        : <p className="tile-empty">Sin datos para el periodo seleccionado</p>}
      {hasTrend && <p className="kpi-chart-note">Los meses sin participaciones valoradas aparecen como un hueco en la línea.</p>}
    </section>}
    <section className="panel kpi-chart-panel" aria-labelledby="dist-title">
      <div className="kpi-chart-head">
        <div><h2 id="dist-title">Distribución de experiencias</h2>
          <p>Reparto de las participaciones valoradas, 100 % por escenario.</p></div>
        <div className="kpi-legend">{experienceKinds.map(kind => <span key={kind.key}><i className={kind.className} />{kind.label}</span>)}</div>
      </div>
      {withData.length ? <Chart build={() => distributionOption(reports)} deps={[reports]} height={60 + 40 * withData.length} label={distLabel} />
        : <p className="tile-empty">Sin datos para el periodo seleccionado</p>}
      {!!withData.length && <p className="kpi-chart-note">{withData.map(report =>
        `${scenarioLabels[report.filtros.escenario]}: ${integer.format(report.k1!.participaciones_validas)} participaciones valoradas`).join(' · ')}</p>}
    </section>
  </div>
}

export default function DashboardPage() {
  const { user } = useSession()
  const [draft, setDraft] = useState<Filters>(initialFilters)
  const [applied, setApplied] = useState<Filters>(initialFilters)
  const [showDefinition, setShowDefinition] = useState(false)
  const dashboard = useOperationQuery<Dashboard | Comparison>('/api/tablero?' + new URLSearchParams(applied))
  const scenarioSizes = useOperationQuery<ScenarioSize[]>(user.alcance_datos === 'GLOBAL' ? '/api/escenarios' : null)
  const reports = useMemo(() => dashboard.data ? ('escenarios' in dashboard.data
    ? [dashboard.data.escenarios.HIBRIDO, dashboard.data.escenarios.SINTETICO_IA] : [dashboard.data]) : [], [dashboard.data])
  const kpis = useMemo(() => reports.length ? buildKpis(reports) : [], [reports])
  const monthly = reports.some(report => report.respuesta_mensual?.length)
  const invalidDates = draft.desde > draft.hasta
  const definition = applied.poblacion === 'incluidos'
    ? 'Pacientes elegibles: edad de 60 años o más en la primera visita, diagnóstico de Alzheimer y primer CDR válido entre 0,5 y 2.'
    : 'Todos los pacientes: incluye a todos los pacientes de los escenarios seleccionados, sin criterios de elegibilidad.'
  const counts = reports.flatMap(report => {
    const scenario = report.filtros.escenario
    const population = scenarioSizes.data?.find(item => item.escenario === scenario)
    const count = applied.poblacion === 'incluidos' ? population?.incluidos : population?.pacientes
    return count == null ? [] : [`${scenarioLabels[scenario]}: ${integer.format(count)} pacientes`]
  })
  const rows = layoutRows
    .map(row => row.map(id => kpis.find(kpi => kpi.id === id)).filter((kpi): kpi is Kpi => !!kpi))
    .filter(row => row.length)

  return <div className="indicators">
    <h1 className="indicators-title">Indicadores de musicoterapia</h1>
    <form className="filter-card indicator-filter-card" onSubmit={event => {
      event.preventDefault()
      if (!invalidDates) { setApplied(draft); setShowDefinition(false) }
    }}>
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
        <button className="apply-button" type="submit" disabled={invalidDates || dashboard.loading}>
          {dashboard.loading ? 'Consultando…' : 'Aplicar filtros'}</button>
      </div>
      {invalidDates && <p className="operation-error indicator-date-error" role="alert">La fecha «Desde» debe ser anterior o igual a «Hasta».</p>}
    </form>

    <div className="indicator-context">
      <span>Periodo: {applied.desde} a {applied.hasta}</span>
      <span className="indicator-population">{populationLabels[applied.poblacion]}
        <button type="button" className="info-button" aria-expanded={showDefinition} aria-controls="population-definition"
          onClick={() => setShowDefinition(value => !value)}>
          <span aria-hidden="true">i</span><span className="sr-only">Definición de {populationLabels[applied.poblacion]}</span>
        </button></span>
      <span>Escenario: {applied.escenario === 'COMPARAR' ? 'Híbrido y Sintético IA' : scenarioLabels[applied.escenario]}</span>
      {counts.map(count => <span key={count}>{count}</span>)}
      {user.alcance_datos === 'PROPIOS' && <span>Registros a tu cargo</span>}
      <span className="indicator-test-data">Escenarios con datos de prueba</span>
    </div>
    {showDefinition && <p className="indicator-definition" id="population-definition" role="note">{definition}</p>}

    {dashboard.error && <div className="error-panel" role="alert"><span>{dashboard.error}</span>
      <button type="button" className="operation-secondary" onClick={dashboard.refresh}>Reintentar</button></div>}
    {dashboard.loading && <div className="kpi-canvas" role="status">
      <span className="sr-only">Consultando indicadores del Datamart…</span>
      {['span-3', 'span-3', 'span-2', 'span-2', 'span-2'].map((span, index) =>
        <span key={index} className={'panel kpi-skeleton ' + span} aria-hidden="true" />)}
    </div>}
    {!dashboard.loading && !!reports.length && <>
      {reports.some(report => report.datos_desactualizados) &&
        <p className="operation-help" role="status">Mostrando la última lectura disponible del Datamart.</p>}
      {kpis.length ? <div className="kpi-canvas">
        {rows.flatMap(row => row.map((kpi, index) => <KpiTile key={kpi.id} kpi={kpi} reports={reports} monthly={monthly}
          span={'span-' + 6 / row.length + (row.length === 3 && index === 2 ? ' is-row-last' : '')} />))}
      </div> : <div className="panel"><p className="operation-help">Tu rol no tiene indicadores disponibles.</p></div>}
      {reports.some(report => report.k1) && <ExperiencePanels reports={reports} />}
      <section className="method-panel"><div><strong>Cómo leer los indicadores</strong>
        <p>Cada panel muestra el resultado con su unidad, la base válida y un semáforo frente al objetivo. Pasa el cursor o toca una barra para ver la fórmula, el umbral y los datos complementarios. Híbrido y Sintético IA son escenarios con datos de prueba: sus diferencias describen los datos y no prueban un efecto.</p>
        {reports[0].k2 && <p>K2 y K3 comparan el primer basal válido con el último seguimiento válido del periodo. K5 toma el último MMSE válido dentro de las fechas seleccionadas.</p>}
        {reports[0].k4 && <p>K4 incluye las semanas ISO que intersectan el periodo y exige al menos tres sesiones y 30 minutos acumulados por paciente.</p>}
        {reports[0].k7 && <p>K7 promedia, por paciente, la diferencia entre el primer y el último trimestre con turnos observados dentro del periodo.</p>}
      </div></section>
    </>}
  </div>
}
