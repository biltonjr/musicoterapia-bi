import { useEffect, useRef } from 'react'
import { init, use } from 'echarts/core'
import { LineChart } from 'echarts/charts'
import { GridComponent, TooltipComponent } from 'echarts/components'
import { CanvasRenderer } from 'echarts/renderers'
import { Activity, ChartNoAxesColumnIncreasing, ChartNoAxesCombined, Users } from 'lucide-react'
import { displayValue } from './sessionAnalysis'
import { displayRate, observedRate } from './agitationAnalysis'
import type { AgitationAnalysis } from './agitationAnalysis'

use([LineChart, GridComponent, TooltipComponent, CanvasRenderer])

function AgitationTrend({ trimestres }: { trimestres: AgitationAnalysis['trimestres'] }) {
  const element = useRef<HTMLDivElement>(null)
  useEffect(() => {
    const container = element.current
    if (!container) return
    const chart = init(container)
    chart.setOption({
      animation: false,
      grid: { top: 14, bottom: 7, left: 12, right: 12, outerBoundsMode: 'same' },
      tooltip: { trigger: 'axis', renderMode: 'richText', valueFormatter: (value: unknown) =>
        typeof value === 'number' ? displayRate(value) + ' episodios/turno' : '—' },
      xAxis: { type: 'category', data: trimestres.map(row => row.trimestre), axisLabel: { color: '#625570', hideOverlap: true, fontSize: 10 } },
      yAxis: { type: 'value', min: 0, axisLabel: { color: '#625570', fontSize: 10 }, splitLine: { lineStyle: { color: '#ede7f4' } } },
      series: [{ type: 'line', name: 'Episodios por turno', data: trimestres.map(observedRate),
        symbolSize: 6, itemStyle: { color: '#7549b9' }, lineStyle: { width: 2.5 }, areaStyle: { color: '#dccaf3', opacity: 0.55 } }],
    })
    const observer = new ResizeObserver(() => { if (container.clientWidth) chart.resize() })
    observer.observe(container)
    return () => { observer.disconnect(); chart.dispose() }
  }, [trimestres])
  return <div className="da-evaluation-chart" ref={element} role="img" aria-label="Tasa de episodios de agitación por turno válido en cada trimestre" />
}

function Bar({ value, max, alternate = false }: { value: number | null; max: number; alternate?: boolean }) {
  return <div className="da-bar">
    <span className="da-bar-track" aria-hidden="true"><span className={alternate ? 'da-bar-secondary' : undefined}
      style={{ width: `${100 * (value ?? 0) / max}%` }} /></span>
    <span>{displayRate(value)}</span>
  </div>
}

function ComparisonDistribution({ comparacion }: { comparacion: AgitationAnalysis['comparacion'] }) {
  const { comparables, bajaron, subieron } = comparacion
  const same = comparables - bajaron - subieron
  const lowerEnd = comparables ? 100 * bajaron / comparables : 0
  const sameEnd = comparables ? 100 * (bajaron + same) / comparables : 0
  const gradient = `conic-gradient(#287865 0 ${lowerEnd}%, #cbb4e6 ${lowerEnd}% ${sameEnd}%, #aa4e75 ${sameEnd}% 100%)`
  return <figure className="da-plot">
    <figcaption><Users size={18} aria-hidden="true" /><h3>Cambio entre los trimestres comparados</h3></figcaption>
    {comparables > 0 ? <div className="da-experience-mix da-agitation-distribution">
      <div className="da-donut" style={{ background: gradient }}>
        <div><strong>{displayValue(comparables)}</strong><span>pacientes</span></div>
      </div>
      <dl className="da-mix-legend">
        <div><dt>Menos episodios por turno</dt><dd>{displayValue(bajaron)} · {displayValue(lowerEnd)} %</dd></div>
        <div><dt>Misma tasa</dt><dd>{displayValue(same)} · {displayValue(sameEnd - lowerEnd)} %</dd></div>
        <div><dt>Más episodios por turno</dt><dd>{displayValue(subieron)} · {displayValue(100 - sameEnd)} %</dd></div>
      </dl>
    </div> : <p className="da-plot-empty">Se necesitan dos trimestres observados por paciente.</p>}
  </figure>
}

export default function AgitationVisuals({ data, level, page }: { data: AgitationAnalysis; level: string; page: number }) {
  const bounds = Math.max(1, ...data.filas.map(row => observedRate(row.medidas) ?? 0))
  const pairs = data.filas.map(row => ({ ...row, inicial: row.comparacion.tasa_inicial, reciente: row.comparacion.tasa_reciente }))
  const pairedBounds = Math.max(1, ...pairs.flatMap(row => [row.inicial ?? 0, row.reciente ?? 0]))
  return <section aria-label="Gráficos de agitación por turno">
    {data.paginas_filas > 1 && <p className="da-plot-note">Los gráficos por {level} muestran los grupos de la página {page} del detalle.</p>}
    <div className="da-visuals da-evaluation-visuals">
      <figure className="da-plot">
        <figcaption><ChartNoAxesCombined size={18} aria-hidden="true" /><h3>Tasa observada por trimestre</h3></figcaption>
        <AgitationTrend trimestres={data.trimestres} />
        <p className="da-plot-note">Episodios registrados ÷ turnos observados válidos.</p>
      </figure>
      <figure className="da-plot">
        <figcaption><ChartNoAxesColumnIncreasing size={18} aria-hidden="true" /><h3>Episodios por turno según {level}</h3></figcaption>
        <ul className="da-bar-list" tabIndex={0}>{data.filas.map(row => <li key={row.valor}>
          <span className="da-bar-label" title={row.etiqueta}>{row.etiqueta}</span>
          <Bar value={observedRate(row.medidas)} max={bounds} />
        </li>)}</ul>
        <p className="da-plot-note">Tasa observada en todos los turnos válidos de cada grupo.</p>
      </figure>
      <figure className="da-plot">
        <figcaption><Activity size={18} aria-hidden="true" /><h3>Tasa inicial y reciente por {level}</h3></figcaption>
        <p className="da-plot-note da-agitation-legend"><span>Trimestre inicial</span><span>Trimestre reciente</span></p>
        {pairs.some(row => row.comparacion.comparables > 0) ? <ul className="da-bar-list da-paired-bars" tabIndex={0}>
          {pairs.map(row => <li key={row.valor}>
            <span className="da-bar-label" title={row.etiqueta}>{row.etiqueta}</span>
            <div><Bar value={row.inicial} max={pairedBounds} alternate /><Bar value={row.reciente} max={pairedBounds} /></div>
          </li>)}
        </ul> : <p className="da-plot-empty">Los grupos de esta página no tienen dos trimestres comparables.</p>}
        <p className="da-plot-note">Promedio de tasas por paciente, con ambos trimestres válidos.</p>
      </figure>
      <ComparisonDistribution comparacion={data.comparacion} />
    </div>
  </section>
}
