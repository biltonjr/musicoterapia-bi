import { useEffect, useRef } from 'react'
import type { CSSProperties, ReactNode } from 'react'
import { init, use } from 'echarts/core'
import type { EChartsCoreOption } from 'echarts/core'
import { LineChart, ScatterChart } from 'echarts/charts'
import { GridComponent, MarkLineComponent, TooltipComponent } from 'echarts/components'
import { CanvasRenderer } from 'echarts/renderers'
import { Activity, ChartNoAxesCombined, ChartScatter, Disc3, Grid3X3, Timer } from 'lucide-react'
import { displayValue } from './sessionAnalysis'
import { adherenceRate, weeklyAverage } from './adherenceAnalysis'
import type { AdherenceAnalysis } from './adherenceAnalysis'

use([LineChart, ScatterChart, GridComponent, MarkLineComponent, TooltipComponent, CanvasRenderer])

const purple = '#7549b9'
const splitLine = { lineStyle: { color: '#ede7f4' } }
const axisLabel = { color: '#625570', fontSize: 10 }
const chartGrid = { top: 13, bottom: 9, left: 12, right: 10, outerBoundsMode: 'same' }

const distribution = [
  ['cumplen', 'Cumple la dosis', '#7549b9'],
  ['falta_frecuencia', 'Faltaron sesiones', '#a07ace'],
  ['falta_duracion', 'Faltaron minutos', '#d0b6ee'],
  ['faltan_ambas', 'Faltaron sesiones y minutos', '#e4acc7'],
] as const

function Plot({ title, icon, children }: { title: string; icon: ReactNode; children: ReactNode }) {
  return <figure className="da-plot">
    <figcaption>{icon}<h3>{title}</h3></figcaption>
    {children}
  </figure>
}

function AdherenceChart({ label, options }: { label: string; options: EChartsCoreOption }) {
  const element = useRef<HTMLDivElement>(null)
  useEffect(() => {
    const container = element.current
    if (!container) return
    const chart = init(container)
    chart.setOption(options)
    const observer = new ResizeObserver(() => { if (container.clientWidth) chart.resize() })
    observer.observe(container)
    return () => { observer.disconnect(); chart.dispose() }
  }, [options])
  return <div className="da-adherence-chart" ref={element} role="img" aria-label={label} />
}

function WeeklyTrend({ data, target }: { data: AdherenceAnalysis; target: number }) {
  const values = data.semanas.map(({ medidas }) => adherenceRate(medidas))
  const options: EChartsCoreOption = {
    animation: false, grid: chartGrid,
    tooltip: { trigger: 'axis', renderMode: 'richText',
      valueFormatter: (value: unknown) => typeof value === 'number' ? displayValue(value) + ' %' : '—' },
    xAxis: { type: 'category', data: data.semanas.map(row => row.semana), axisLabel: { ...axisLabel, hideOverlap: true }, axisTick: { show: false } },
    yAxis: { type: 'value', min: 0, max: 100, interval: 20, axisLabel: { ...axisLabel, formatter: '{value}%' }, splitLine },
    series: [{ type: 'line', name: 'K4', data: values, showSymbol: values.length <= 10, symbolSize: 6,
      itemStyle: { color: purple }, lineStyle: { width: 2 }, areaStyle: { color: '#dccaf3', opacity: 0.65 },
      markLine: { silent: true, symbol: 'none', label: { show: false }, lineStyle: { color: '#9b79c5', type: 'dashed' }, data: [{ yAxis: target }] } }],
  }
  return <>
    <AdherenceChart label="Serie de K4 por semana ISO con meta de adherencia" options={options} />
    <p className="da-plot-note">Línea punteada · meta del informe ≥ {target} %</p>
  </>
}

function Bar({ value, max, unit, alternate = false }: { value: number | null; max: number; unit: string; alternate?: boolean }) {
  return <div className="da-bar">
    <span className="da-bar-track" aria-hidden="true"><span className={alternate ? 'da-bar-secondary' : undefined}
      style={{ width: `${value !== null && max > 0 ? Math.min(value / max * 100, 100) : 0}%` }} /></span>
    <span>{value === null ? '—' : `${displayValue(value)} ${unit}`}</span>
  </div>
}

function Distribution({ data }: { data: AdherenceAnalysis }) {
  let start = 0
  const shares = distribution.map(([key, label, color]) => {
    const count = data.distribucion[key]
    const percent = count / data.total.en_intervencion * 100
    const end = start + percent
    const arc = `${color} ${start}% ${end}%`
    start = end
    return { key, label, color, arc, count, percent }
  })
  const gradient = `conic-gradient(${shares.map(item => item.arc).join(', ')})`
  return <div className="da-experience-mix da-adherence-mix">
    <div className="da-donut" style={{ background: gradient }}>
      <div><strong>{displayValue(data.total.en_intervencion)}</strong><span>paciente-semanas</span></div>
    </div>
    <dl className="da-dose-legend">
      {shares.map(({ key, label, color, count, percent }) => <div key={key} style={{ '--da-swatch': color } as CSSProperties}>
        <dt>{label}</dt><dd title={displayValue(count) + ' paciente-semanas'}>{displayValue(percent)} %</dd>
      </div>)}
    </dl>
  </div>
}

function DoseScatter({ data }: { data: AdherenceAnalysis }) {
  const options: EChartsCoreOption = {
    animation: false, grid: { ...chartGrid, right: 27 },
    tooltip: { trigger: 'item', renderMode: 'richText', formatter: (point: unknown) => {
      const { data: values, seriesName } = point as { data: number[]; seriesName: string }
      return `${seriesName}\n${values[0]} sesiones · ${values[1]} min\n${displayValue(values[2])} paciente-semanas`
    } },
    xAxis: { type: 'value', min: 0, minInterval: 1, max: Math.max(4, ...data.dosis.map(item => item.sesiones)),
      name: 'Ses.', nameTextStyle: axisLabel, axisLabel, splitLine },
    yAxis: { type: 'value', min: 0, max: Math.max(40, ...data.dosis.map(item => item.minutos)),
      axisLabel: { ...axisLabel, formatter: '{value} min' }, splitLine },
    series: [false, true].map(cumple => ({
      type: 'scatter', name: cumple ? 'Cumple' : 'No cumple',
      data: data.dosis.filter(item => item.cumple === cumple).map(item => [item.sesiones, item.minutos, item.paciente_semanas]),
      symbolSize: (values: number[]) => Math.min(18, 4 + Math.log1p(values[2])),
      itemStyle: { color: cumple ? purple : '#b8a0d9', opacity: 0.8 },
      markLine: cumple ? { silent: true, symbol: 'none', label: { show: false },
        lineStyle: { color: '#9778bf', type: 'dashed' }, data: [{ xAxis: 3 }, { yAxis: 30 }] } : undefined,
    })),
  }
  return <>
    <AdherenceChart label="Dosis semanal por sesiones y minutos, con umbrales en 3 sesiones y 30 minutos" options={options} />
    <p className="da-plot-note da-dose-caption"><span>Cumple</span><span>No cumple</span><span>El tamaño indica cuántas paciente-semanas hay en cada punto.</span></p>
  </>
}

function StageAverages({ data }: { data: AdherenceAnalysis }) {
  const rows = data.etapas.map(({ etapa, medidas }) => ({
    etapa, sessions: weeklyAverage(medidas.sesiones, medidas), minutes: weeklyAverage(medidas.minutos, medidas),
  }))
  const sessionsMax = Math.max(3, ...rows.map(row => row.sessions ?? 0))
  const minutesMax = Math.max(30, ...rows.map(row => row.minutes ?? 0))
  return <>
    <p className="da-plot-note da-agitation-legend"><span>Sesiones/semana</span><span>Minutos/semana</span></p>
    <ul className="da-bar-list da-paired-bars" tabIndex={0}>
      {rows.map(row => <li key={row.etapa}>
        <span className="da-bar-label" title={row.etapa}>{row.etapa}</span>
        <div>
          <Bar value={row.sessions} max={sessionsMax} unit="ses." alternate />
          <Bar value={row.minutes} max={minutesMax} unit="min" />
        </div>
      </li>)}
    </ul>
    <p className="da-plot-note">Promedios por paciente-semana en intervención.</p>
  </>
}

function WeeklyHeatmap({ data }: { data: AdherenceAnalysis }) {
  const weeks = [...new Set(data.matriz.map(row => row.semana))]
  const stages = [...new Set(data.matriz.map(row => row.etapa))]
  const cells = new Map(data.matriz.map(row => [row.etapa + '|' + row.semana, row.medidas]))
  const maxRate = Math.max(1, ...data.matriz.map(row => adherenceRate(row.medidas) ?? 0))
  return <>
    <p className="da-plot-note">K4 en las últimas {weeks.length} semanas observadas del corte.</p>
    <div className="da-cross-scroll" tabIndex={0} role="region" aria-label="Adherencia por semana y etapa">
      <table className="da-cross-table da-adherence-heatmap">
        <thead><tr><th scope="col">Etapa</th>{weeks.map(week => <th key={week} scope="col">{week}</th>)}</tr></thead>
        <tbody>{stages.map(stage => <tr key={stage}>
          <th scope="row">{stage}</th>
          {weeks.map(week => {
            const measures = cells.get(stage + '|' + week)
            const rate = measures ? adherenceRate(measures) : null
            return <td key={week} title={measures ? `${displayValue(measures.cumplen)} de ${displayValue(measures.en_intervencion)} paciente-semanas` : undefined}
              style={rate !== null ? { backgroundColor: `color-mix(in srgb, #cfb0ee ${100 * rate / maxRate}%, white)` } : undefined}>
              {rate === null ? '—' : displayValue(rate) + ' %'}
            </td>
          })}
        </tr>)}</tbody>
      </table>
    </div>
    <p className="da-plot-note">Más oscuro indica mayor adherencia en el corte.</p>
  </>
}

export default function AdherenceVisuals({ data, level, page, target }: { data: AdherenceAnalysis; level: string; page: number; target: number }) {
  return <section className="da-visuals da-adherence-visuals" aria-label="Gráficos de adherencia">
    <Plot title="Evolución semanal de la adherencia" icon={<ChartNoAxesCombined size={18} aria-hidden="true" />}>
      <WeeklyTrend data={data} target={target} />
    </Plot>
    <Plot title={'Adherencia por ' + level} icon={<Activity size={18} aria-hidden="true" />}>
      <ul className="da-bar-list" tabIndex={0}>{data.filas.map(row => <li key={row.valor}>
        <span className="da-bar-label" title={row.etiqueta}>{row.etiqueta}</span>
        <Bar value={adherenceRate(row.medidas)} max={100} unit="%" />
      </li>)}</ul>
      {data.paginas_filas > 1 && <p className="da-plot-note">Grupos de la página {page} del detalle.</p>}
    </Plot>
    <Plot title="Distribución del cumplimiento" icon={<Disc3 size={18} aria-hidden="true" />}>
      <Distribution data={data} />
    </Plot>
    <Plot title="Dosis semanal" icon={<ChartScatter size={18} aria-hidden="true" />}>
      <DoseScatter data={data} />
    </Plot>
    <Plot title="Frecuencia y duración por etapa" icon={<Timer size={18} aria-hidden="true" />}>
      <StageAverages data={data} />
    </Plot>
    <Plot title="Cumplimiento semanal por etapa" icon={<Grid3X3 size={18} aria-hidden="true" />}>
      <WeeklyHeatmap data={data} />
    </Plot>
  </section>
}
