import { useEffect, useRef } from 'react'
import { init, use } from 'echarts/core'
import { LineChart } from 'echarts/charts'
import { GridComponent, LegendComponent, MarkLineComponent, TooltipComponent } from 'echarts/components'
import { CanvasRenderer } from 'echarts/renderers'
import { Activity, ChartNoAxesCombined, ChartNoAxesColumnIncreasing, Users } from 'lucide-react'
import { displayValue } from './sessionAnalysis'
import { evaluationStats } from './evaluationAnalysis'
import type { EvaluationAnalysis, Instrument } from './evaluationAnalysis'

use([LineChart, GridComponent, LegendComponent, MarkLineComponent, TooltipComponent, CanvasRenderer])

const purple = '#7549b9'
const green = '#287865'

function PairedScores({ data, instrument, level }: { data: EvaluationAnalysis; instrument: Instrument; level: string }) {
  const scaleMax = instrument === 'cmai' ? 203 : 38
  const summary = evaluationStats(data.total, instrument)
  const paired = data.filas.map(row => ({ ...row, stats: evaluationStats(row.medidas, instrument) }))
  return <figure className="da-plot">
    <figcaption><ChartNoAxesColumnIncreasing size={18} aria-hidden="true" />
      <h3>{instrument.toUpperCase()} basal y seguimiento por {level}</h3></figcaption>
    <p className="da-plot-note da-agitation-legend"><span>Basal</span><span>Último seguimiento</span></p>
    {paired.some(row => row.stats.pairs > 0) ? <ul className="da-bar-list da-paired-bars da-evaluation-pairs" tabIndex={0}>
      {paired.map(row => <li key={row.valor}>
        <span className="da-bar-label" title={row.etiqueta}>{row.etiqueta}</span>
        <div>
          {[['Basal', row.stats.baseline], ['Seguimiento', row.stats.followup]].map(([label, value], index) => <div className="da-bar" key={label}>
            <span className="da-bar-track" aria-hidden="true"><span className={index === 0 ? 'da-bar-secondary' : undefined}
              style={{ width: typeof value === 'number' ? Math.min(100, value / scaleMax * 100) + '%' : '0' }} /></span>
            <span aria-label={label + ': ' + (typeof value === 'number' ? displayValue(value) + ' puntos' : 'sin par')}>{typeof value === 'number' ? displayValue(value) + ' pts' : '—'}</span>
          </div>)}
        </div>
      </li>)}
    </ul> : <p className="da-plot-empty">Los grupos de esta página no tienen pares válidos.</p>}
    <p className="da-plot-note">{displayValue(summary.evaluations)} evaluaciones válidas en el corte
      {summary.average !== null && <> · {displayValue(summary.average)} pts de promedio general</>}</p>
  </figure>
}

function Trend({ data }: { data: EvaluationAnalysis }) {
  const element = useRef<HTMLDivElement>(null)
  const hasPairs = data.total.pares_cmai > 0 || data.total.pares_csdd > 0
  useEffect(() => {
    const container = element.current
    if (!container) return
    const chart = init(container)
    chart.setOption({
      animation: false,
      grid: { top: 27, bottom: 8, left: 12, right: 14, outerBoundsMode: 'same' },
      legend: { top: 0, textStyle: { color: '#625570', fontSize: 10 } },
      tooltip: { trigger: 'axis', renderMode: 'richText', valueFormatter: (value: unknown) =>
        typeof value === 'number' ? displayValue(value) + ' pts' : 'Sin pares' },
      xAxis: { type: 'category', data: data.trimestres.map(row => row.trimestre), axisLabel: { hideOverlap: true, color: '#625570', fontSize: 10 } },
      yAxis: { type: 'value', axisLabel: { color: '#625570', fontSize: 10, formatter: '{value} pts' }, splitLine: { lineStyle: { color: '#ede7f4' } } },
      series: (['cmai', 'csdd'] as const).map((instrument, index) => ({
        type: 'line', name: instrument === 'cmai' ? 'K2 · CMAI' : 'K3 · CSDD',
        data: data.trimestres.map(row => evaluationStats(row.medidas, instrument).reduction),
        connectNulls: false, symbolSize: 5, lineStyle: { width: 2 }, itemStyle: { color: index === 0 ? purple : green },
        markLine: index === 0 ? { silent: true, symbol: 'none', label: { show: false }, lineStyle: { color: '#9e91ad' }, data: [{ yAxis: 0 }] } : undefined,
      })),
    })
    const observer = new ResizeObserver(() => { if (container.clientWidth) chart.resize() })
    observer.observe(container)
    return () => { observer.disconnect(); chart.dispose() }
  }, [data])
  return <figure className="da-plot">
    <figcaption><ChartNoAxesCombined size={18} aria-hidden="true" /><h3>Reducción media por trimestre</h3></figcaption>
    {hasPairs ? <div className="da-evaluation-chart" ref={element} role="img" aria-label="K2 y K3 por trimestre del seguimiento" />
      : <p className="da-plot-empty">Este corte no tiene pares válidos.</p>}
    <p className="da-plot-note">El trimestre corresponde al seguimiento. Una reducción positiva indica un puntaje menor.</p>
  </figure>
}

function ResponseRates({ data, level }: { data: EvaluationAnalysis; level: string }) {
  const rows = data.filas.map(row => ({ ...row,
    stats: [evaluationStats(row.medidas, 'cmai'), evaluationStats(row.medidas, 'csdd')],
  }))
  return <figure className="da-plot">
    <figcaption><Users size={18} aria-hidden="true" /><h3>Respuesta y cruce de corte por {level}</h3></figcaption>
    <p className="da-plot-note da-agitation-legend"><span>CMAI · baja ≥ 6 puntos</span><span>CSDD · cruza a ≤ 10</span></p>
    {rows.some(row => row.stats.some(stats => stats.responseRate !== null)) ? <ul className="da-bar-list da-paired-bars da-evaluation-pairs" tabIndex={0}>
      {rows.map(row => <li key={row.valor}>
        <span className="da-bar-label" title={row.etiqueta}>{row.etiqueta}</span>
        <div>{row.stats.map((stats, index) => <div className="da-bar" key={index}>
          <span className="da-bar-track" aria-hidden="true"><span className={index === 0 ? 'da-bar-secondary' : undefined}
            style={{ width: (stats.responseRate ?? 0) + '%' }} /></span>
          <span title={stats.base ? `${displayValue(stats.responses)} de ${displayValue(stats.base)}` : undefined}>
            {stats.responseRate === null ? '—' : displayValue(stats.responseRate) + ' %'}</span>
        </div>)}</div>
      </li>)}
    </ul> : <p className="da-plot-empty">Los grupos de esta página no tienen base para estos porcentajes.</p>}
    <p className="da-plot-note">CSDD se calcula entre pares que empezaron por encima de 10.</p>
  </figure>
}

export default function EvaluationVisuals({ data, level, page }: { data: EvaluationAnalysis; level: string; page: number }) {
  return <section aria-label="Gráficos de CMAI y CSDD">
    {data.paginas_filas > 1 && <p className="da-plot-note da-evaluation-page-note"><Activity size={13} aria-hidden="true" />
      Los gráficos por {level} muestran los grupos de la página {page} del detalle.</p>}
    <div className="da-visuals da-evaluation-visuals">
      <PairedScores data={data} instrument="cmai" level={level} />
      <PairedScores data={data} instrument="csdd" level={level} />
      <Trend data={data} />
      <ResponseRates data={data} level={level} />
    </div>
  </section>
}
