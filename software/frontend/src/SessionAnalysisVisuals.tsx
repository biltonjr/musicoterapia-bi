import { useEffect, useRef, useState } from 'react'
import { init, use } from 'echarts/core'
import { LineChart } from 'echarts/charts'
import { GridComponent, TooltipComponent } from 'echarts/components'
import { CanvasRenderer } from 'echarts/renderers'
import { Activity, ChartNoAxesCombined, ChevronLeft, ChevronRight, Clock, Disc3, Music2, Timer } from 'lucide-react'
import type { CSSProperties, ReactNode } from 'react'
import { displayValue, levelInSentence, sessionIndicators } from './sessionAnalysis'
import type { Analysis, Level, Measures, MusicComparison } from './sessionAnalysis'
import { sessionsPath } from './sessionAnalysis'
import { useDimensionalQuery } from './DimensionalAnalysisControls'

use([LineChart, GridComponent, TooltipComponent, CanvasRenderer])

const timeLevels = new Set<Level>(['fecha', 'mes', 'trimestre', 'anio'])
const noBase = 'Sin observaciones válidas para este corte.'
const purple = '#7549b9'

export function useMusicComparison(scope: string | null) {
  const [selection, setSelection] = useState({ scope, page: 1 })
  const page = scope === selection.scope ? selection.page : 1
  const result = useDimensionalQuery<MusicComparison>(scope === null ? null
    : `${sessionsPath}?${scope}&filas=genero&columnas=cdr&pagina_filas=${page}`)
  return { ...result, page, onPage: (next: number) => setSelection({ scope, page: next }) }
}

type Point = { key: string; label: string; value: number | null }

function Plot({ title, icon, children }: { title: string; icon: ReactNode; children: ReactNode }) {
  return <figure className="da-plot">
    <figcaption>{icon}<h3>{title}</h3></figcaption>
    {children}
  </figure>
}

function Trend({ points }: { points: Point[] }) {
  const element = useRef<HTMLDivElement>(null)
  useEffect(() => {
    const container = element.current
    if (!container) return
    const chart = init(container)
    chart.setOption({
      animation: false,
      grid: { left: 8, right: 12, top: 14, bottom: 10, outerBoundsMode: 'same' },
      tooltip: { trigger: 'axis', renderMode: 'richText', valueFormatter: (value: unknown) =>
        typeof value === 'number' ? displayValue(value) + ' %' : '—' },
      xAxis: { type: 'category', data: points.map(point => point.label), boundaryGap: true,
        axisLabel: { color: '#625570', hideOverlap: true }, axisTick: { show: false } },
      yAxis: { type: 'value', min: 0, max: 100, interval: 25, axisLabel: { formatter: '{value}%', color: '#625570' },
        splitLine: { lineStyle: { color: '#ede7f4' } } },
      series: [{ name: 'Experiencia positiva', type: 'line', data: points.map(point => point.value), symbolSize: 7,
        itemStyle: { color: purple }, lineStyle: { width: 3 }, areaStyle: { color: '#dfd0f5', opacity: 0.55 } }],
    })
    const observer = new ResizeObserver(() => { if (container.clientWidth) chart.resize() })
    observer.observe(container)
    return () => { observer.disconnect(); chart.dispose() }
  }, [points])

  return <div className="da-trend" ref={element} role="img" aria-label={points.map(point =>
    `${point.label}: ${point.value === null ? 'sin base' : displayValue(point.value) + ' %'}`).join('. ')} />
}

function Bar({ value, max, unit, secondary = false }: { value: number | null; max: number; unit: string; secondary?: boolean }) {
  return <div className="da-bar">
    <span className="da-bar-track" aria-hidden="true"><span className={secondary ? 'da-bar-secondary' : undefined}
      style={{ width: `${value === null ? 0 : Math.min(100, value / max * 100)}%` }} /></span>
    <span>{value === null ? '—' : `${displayValue(value)} ${unit}`}</span>
  </div>
}

function Bars({ points, limit, unit }: { points: Point[]; limit: number; unit: string }) {
  if (!points.some(point => point.value !== null)) return <p className="da-plot-empty">{noBase}</p>
  return <ul className="da-bar-list" tabIndex={0}>
    {points.map(point => <li key={point.key}>
      <span className="da-bar-label" title={point.label}>{point.label}</span>
      <Bar value={point.value} max={limit} unit={unit} />
    </li>)}
  </ul>
}

function ExperienceMix({ total, positive }: { total: Measures; positive: number | null }) {
  if (positive === null || total.valoradas === null || total.positivas === null) return <p className="da-plot-empty">{noBase}</p>
  const other = Math.max(0, total.valoradas - total.positivas)
  return <div className="da-experience-mix">
    <div className="da-donut" style={{ '--da-share': `${Math.max(0, Math.min(100, positive))}%` } as CSSProperties}>
      <div><strong>{displayValue(total.valoradas)}</strong><span>valoradas</span></div>
    </div>
    <dl className="da-mix-legend">
      <div><dt>Positivas</dt><dd>{displayValue(positive)} %</dd></div>
      <div><dt>Otras valoradas</dt><dd>{displayValue(100 - positive)} %</dd></div>
    </dl>
    <p className="da-plot-note">{displayValue(total.positivas)} positivas · {displayValue(other)} otras valoradas</p>
  </div>
}

function GenreByCdr({ comparison }: { comparison: ReturnType<typeof useMusicComparison> }) {
  const { data, page, onPage, loading, error, refresh } = comparison
  const cells = new Map<string, Map<string, Measures>>()
  for (const { fila, columna, medidas } of data?.celdas ?? []) {
    if (!cells.has(fila)) cells.set(fila, new Map())
    cells.get(fila)?.set(columna, medidas)
  }
  const pages = data?.paginas_filas ?? 0

  return <>
    <p className="da-plot-note">Experiencia positiva por género y nivel inicial de demencia.</p>
    {loading && <p className="da-plot-empty" role="status">Cargando comparación…</p>}
    {error && <p className="da-plot-empty" role="alert">{error}{' '}
      <button type="button" className="da-inline-action" onClick={refresh}>Reintentar</button>
    </p>}
    {data && (pages > 0 ? <div className="da-cross-scroll" tabIndex={0} role="region" aria-label="Experiencia positiva por género y CDR inicial">
      <table className="da-cross-table">
        <thead><tr><th scope="col">Género</th>{data.columnas.map(column => <th key={column.valor} scope="col">{column.etiqueta}</th>)}</tr></thead>
        <tbody>{data.filas.map(row => <tr key={row.valor}>
          <th scope="row">{row.etiqueta}</th>
          {data.columnas.map(column => {
            const measures = cells.get(row.valor)?.get(column.valor)
            const positive = measures ? sessionIndicators(measures).experiencia : null
            return <td key={column.valor} style={positive === null ? undefined : {
              backgroundColor: `color-mix(in srgb, #dcc8f5 ${Math.min(100, positive)}%, white)`,
            }} title={measures ? `${displayValue(measures.positivas)} positivas de ${displayValue(measures.valoradas)} valoradas` : undefined}>
              {positive === null ? '—' : displayValue(positive) + ' %'}
            </td>
          })}
        </tr>)}</tbody>
      </table>
    </div> : <p className="da-plot-empty">No hay géneros para este corte.</p>)}
    {(page > 1 || pages > 1) && <div className="da-page-control da-cross-pagination">
      <span>Página {page}{pages > 0 && ` de ${pages}`}</span>
      <button type="button" aria-label="Géneros anteriores" disabled={loading || page <= 1} onClick={() => onPage(page - 1)}><ChevronLeft size={15} /></button>
      <button type="button" aria-label="Géneros siguientes" disabled={loading || page >= pages} onClick={() => onPage(page + 1)}><ChevronRight size={15} /></button>
    </div>}
  </>
}

export default function SessionAnalysisVisuals({ data, level, page, comparison }: {
  data: Analysis; level: Level; page: number; comparison: ReturnType<typeof useMusicComparison>
}) {
  const byMember = new Map(data.celdas.map(cell => [cell.fila, sessionIndicators(cell.medidas)]))
  const label = levelInSentence(level)
  const rows = data.filas.map(member => ({ key: member.valor, label: member.etiqueta, readings: byMember.get(member.valor) }))
  const positive = rows.map(row => ({ ...row, value: row.readings?.experiencia ?? null }))
  const response = rows.map(row => ({ ...row, value: row.readings?.primeraRespuesta ?? null }))
  const maxResponse = Math.max(1, ...response.map(point => point.value ?? 0))
  const paired = rows.some(row => row.readings?.agitacionAntes != null && row.readings?.agitacionDespues != null)

  return <section className="da-visuals" aria-label="Gráficos del corte">
    <Plot title={'Experiencia positiva por ' + label} icon={<ChartNoAxesCombined size={18} aria-hidden="true" />}>
      {timeLevels.has(level) && positive.some(point => point.value !== null)
        ? <Trend points={positive} /> : <Bars points={positive} limit={100} unit="%" />}
      {data.paginas_filas > 1 && <p className="da-plot-note">Grupos de la página {page} del detalle.</p>}
    </Plot>
    <Plot title="Género musical por CDR inicial" icon={<Music2 size={18} aria-hidden="true" />}>
      <GenreByCdr comparison={comparison} />
    </Plot>
    <Plot title="Distribución de la experiencia" icon={<Disc3 size={18} aria-hidden="true" />}>
      <ExperienceMix total={data.total} positive={sessionIndicators(data.total).experiencia} />
    </Plot>
    <Plot title={'Agitación antes y después · ' + label} icon={<Activity size={18} aria-hidden="true" />}>
      {paired ? <>
        <p className="da-plot-note da-agitation-legend"><span>Antes</span><span>Después</span><span>Puntaje medio de 0 a 16</span></p>
        <ul className="da-bar-list da-paired-bars" tabIndex={0}>
          {rows.map(row => <li key={row.key}>
            <span className="da-bar-label" title={row.label}>{row.label}</span>
            <div aria-label={'Antes y después en ' + row.label}>
              <Bar value={row.readings?.agitacionAntes ?? null} max={16} unit="pts" secondary />
              <Bar value={row.readings?.agitacionDespues ?? null} max={16} unit="pts" />
            </div>
          </li>)}
        </ul>
      </> : <p className="da-plot-empty">{noBase}</p>}
    </Plot>
    <Plot title={'Tiempo medio de respuesta por ' + label} icon={<Timer size={18} aria-hidden="true" />}>
      <Bars points={response} limit={maxResponse} unit="min" />
      <p className="da-plot-note">Entre participaciones con respuesta positiva.</p>
    </Plot>
    <Plot title="Duración de la participación" icon={<Clock size={18} aria-hidden="true" />}>
      <div className="da-duration">
        <strong>{displayValue(data.total.minutos)}{data.total.minutos !== null && <small> min</small>}</strong>
        <span>Minutos acumulados del corte</span>
      </div>
    </Plot>
  </section>
}
