import { useEffect, useRef } from 'react'
import { init, use } from 'echarts/core'
import { LineChart } from 'echarts/charts'
import { GridComponent, TooltipComponent } from 'echarts/components'
import { CanvasRenderer } from 'echarts/renderers'
import { ChartNoAxesCombined, ChartNoAxesColumnIncreasing, MoveHorizontal, Users } from 'lucide-react'
import { displayValue } from './sessionAnalysis'
import { displayChange, mmseStats } from './mmseAnalysis'
import type { MmseAnalysis } from './mmseAnalysis'

use([LineChart, GridComponent, TooltipComponent, CanvasRenderer])

function ScoreTrend({ trimestres }: { trimestres: MmseAnalysis['trimestres'] }) {
  const element = useRef<HTMLDivElement>(null)
  useEffect(() => {
    const container = element.current
    if (!container) return
    const chart = init(container)
    chart.setOption({
      animation: false,
      grid: { top: 14, bottom: 7, left: 12, right: 12, outerBoundsMode: 'same' },
      tooltip: { trigger: 'axis', renderMode: 'richText', valueFormatter: (value: unknown) =>
        typeof value === 'number' ? displayValue(value) + ' pts' : '—' },
      xAxis: { type: 'category', data: trimestres.map(row => row.trimestre), axisLabel: { color: '#625570', hideOverlap: true, fontSize: 10 } },
      yAxis: { type: 'value', min: 0, max: 30, interval: 5, axisLabel: { color: '#625570', fontSize: 10, formatter: '{value} pts' },
        splitLine: { lineStyle: { color: '#ede7f4' } } },
      series: [{ type: 'line', name: 'Puntaje medio', data: trimestres.map(row => mmseStats(row.medidas).average),
        symbolSize: 6, itemStyle: { color: '#7549b9' }, lineStyle: { width: 2.5 }, areaStyle: { color: '#dccaf3', opacity: 0.55 } }],
    })
    const observer = new ResizeObserver(() => { if (container.clientWidth) chart.resize() })
    observer.observe(container)
    return () => { observer.disconnect(); chart.dispose() }
  }, [trimestres])
  return <div className="da-evaluation-chart" ref={element} role="img" aria-label="Promedio de evaluaciones MMSE válidas por trimestre, en escala de 0 a 30" />
}

function LatestGroups({ rows, level }: { rows: MmseAnalysis['filas']; level: string }) {
  return <figure className="da-plot">
    <figcaption><ChartNoAxesColumnIncreasing size={18} aria-hidden="true" /><h3>Último MMSE por {level}</h3></figcaption>
    {rows.some(row => row.medidas.pacientes > 0) ? <ul className="da-bar-list da-mmse-groups" tabIndex={0}>
      {rows.map(row => {
        const value = mmseStats(row.medidas).latest
        return <li key={row.valor}>
          <span className="da-bar-label" title={row.etiqueta}>{row.etiqueta}</span>
          <div className="da-bar">
            <span className="da-bar-track" aria-hidden="true"><span style={{ width: Math.min(100, (value ?? 0) / 30 * 100) + '%' }} /></span>
            <span title={displayValue(row.medidas.pacientes) + ' pacientes con MMSE válido'}>{value === null ? '—' : displayValue(value) + ' pts'}</span>
          </div>
        </li>
      })}
    </ul> : <p className="da-plot-empty">Los grupos de esta página no incluyen la última fecha válida de sus pacientes.</p>}
    <p className="da-plot-note">Cada paciente cuenta en el grupo de su último MMSE válido del corte.</p>
  </figure>
}

function ChangeGroups({ rows, level }: { rows: MmseAnalysis['filas']; level: string }) {
  const groupChanges = rows.map(row => ({ ...row, change: mmseStats(row.medidas).change }))
  const limit = Math.ceil(Math.max(1, ...groupChanges.map(row => Math.abs(row.change ?? 0))))
  return <figure className="da-plot">
    <figcaption><MoveHorizontal size={18} aria-hidden="true" /><h3>Variación media por {level}</h3></figcaption>
    {groupChanges.some(row => row.change !== null) ? <>
      <div className="da-mmse-change-axis" aria-hidden="true"><span>−{limit}</span><span>0</span><span>+{limit} pts</span></div>
      <ul className="da-bar-list da-mmse-groups" tabIndex={0}>
        {groupChanges.map(row => {
          const width = Math.abs(row.change ?? 0) / limit * 50
          const negative = (row.change ?? 0) < 0
          return <li key={row.valor}>
            <span className="da-bar-label" title={row.etiqueta}>{row.etiqueta}</span>
            <div className="da-bar">
              <span className="da-mmse-change-track" aria-hidden="true">
                <span className={negative ? 'da-mmse-negative' : 'da-mmse-positive'}
                  style={{ left: (negative ? 50 - width : 50) + '%', width: width + '%' }} />
              </span>
              <span title={displayValue(row.medidas.pacientes_con_variacion) + ' pacientes con dos fechas válidas'}>
                {row.change === null ? '—' : displayChange(row.change) + ' pts'}
              </span>
            </div>
          </li>
        })}
      </ul>
    </> : <p className="da-plot-empty">Los grupos de esta página no tienen pacientes comparables.</p>}
    <p className="da-plot-note">Último menos primer puntaje válido de cada paciente en el corte.</p>
  </figure>
}

function Coverage({ total }: { total: MmseAnalysis['total'] }) {
  const share = 100 * total.pacientes_con_variacion / total.pacientes
  const remaining = Math.max(0, total.pacientes - total.pacientes_con_variacion)
  const gradient = `conic-gradient(var(--da-bar-fill) ${Math.min(100, share)}%, var(--da-bar-contrast) 0)`
  return <figure className="da-plot">
    <figcaption><Users size={18} aria-hidden="true" /><h3>Cobertura del seguimiento</h3></figcaption>
    <div className="da-experience-mix da-mmse-coverage">
      <div className="da-donut" style={{ background: gradient }}>
        <div><strong>{displayValue(total.pacientes)}</strong><span>pacientes</span></div>
      </div>
      <dl className="da-mix-legend">
        <div><dt>Dos o más fechas válidas</dt><dd>{displayValue(total.pacientes_con_variacion)} ({displayValue(share)} %)</dd></div>
        <div><dt>Una fecha válida</dt><dd>{displayValue(remaining)} ({displayValue(100 - share)} %)</dd></div>
      </dl>
    </div>
    <p className="da-plot-note">La variación media usa el grupo con dos o más fechas.</p>
  </figure>
}

export default function MmseVisuals({ data, level, page }: { data: MmseAnalysis; level: string; page: number }) {
  return <section aria-label="Gráficos de evaluación cognitiva">
    {data.paginas_filas > 1 && <p className="da-plot-note">Los gráficos por {level} muestran los grupos de la página {page} del detalle.</p>}
    <div className="da-visuals da-evaluation-visuals">
      <figure className="da-plot">
        <figcaption><ChartNoAxesCombined size={18} aria-hidden="true" /><h3>Promedio MMSE por trimestre</h3></figcaption>
        <ScoreTrend trimestres={data.trimestres} />
        <p className="da-plot-note">Promedio de todas las evaluaciones válidas de cada trimestre.</p>
      </figure>
      <LatestGroups rows={data.filas} level={level} />
      <ChangeGroups rows={data.filas} level={level} />
      <Coverage total={data.total} />
    </div>
  </section>
}
