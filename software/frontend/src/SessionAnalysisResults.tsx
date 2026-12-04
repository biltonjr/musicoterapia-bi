import { useEffect, useMemo, useRef } from 'react'
import { ChevronLeft, ChevronRight, Table2 } from 'lucide-react'
import * as echarts from 'echarts/core'
import { BarChart, HeatmapChart, LineChart } from 'echarts/charts'
import { GridComponent, TooltipComponent, VisualMapComponent } from 'echarts/components'
import { CanvasRenderer } from 'echarts/renderers'
import type { EChartsOption, TooltipComponentOption } from 'echarts'
import { displayValue, levelLabels, readMetric, timeLevels } from './sessionAnalysis'
import type { Analysis, ColumnLevel, Level, Member, Metric } from './sessionAnalysis'

echarts.use([BarChart, HeatmapChart, LineChart, GridComponent, TooltipComponent, VisualMapComponent, CanvasRenderer])

type Point = { fila: Member; columna: Member; value: number | null; base: number | null }
type Pick = (row: Member, column: Member) => void

function AnalysisChart({ rows, columns, points, metric, rowLevel, columnLevel, onPick }: {
  rows: Member[]; columns: Member[]; points: Point[]; metric: Metric
  rowLevel: Level; columnLevel: ColumnLevel; onPick: Pick
}) {
  const container = useRef<HTMLDivElement>(null)
  const matrix = columnLevel !== 'ninguna'
  const trend = !matrix && timeLevels.has(rowLevel)

  useEffect(() => {
    if (!container.current) return
    const chart = echarts.init(container.current)
    const rowIndices = new Map(rows.map((row, index) => [row.valor, index]))
    const columnIndices = new Map(columns.map((column, index) => [column.valor, index]))
    const axisLabel = { color: '#41596a', fontSize: 11 }
    const numberAxis = { type: 'value' as const, min: 0, max: metric.unit === '%' ? 100 : undefined,
      axisLabel, splitLine: { lineStyle: { color: '#e7eef1' } } }
    const rowAxis = { type: 'category' as const, data: rows.map(row => row.etiqueta),
      axisLabel: { ...axisLabel, overflow: 'truncate' as const, width: 116, hideOverlap: true },
      axisTick: { show: false }, axisLine: { lineStyle: { color: '#c8d5dd' } } }
    const values = points.flatMap(point => point.value === null ? [] : [point.value])
    const upper = metric.unit === '%' ? 100 : Math.max(1, ...values)
    const rowPoints = new Map(points.map(point => [point.fila.valor, point]))
    const heatmapPoints = points.filter(point => point.value !== null)
    const lineOrBarPoints = rows.map(row => rowPoints.get(row.valor))
    const shown = matrix ? heatmapPoints : lineOrBarPoints
    const tooltip: TooltipComponentOption = {
      renderMode: 'richText', trigger: 'item', confine: true,
      formatter: event => {
        if (Array.isArray(event)) return ''
        const point = shown[event.dataIndex]
        if (!point) return ''
        const context = matrix ? point.fila.etiqueta + ' / ' + point.columna.etiqueta : point.fila.etiqueta
        const base = metric.denominator ? '\n' + metric.base + '  ' + displayValue(point.base) : ''
        return context + '\n' + metric.label + '  ' + displayValue(point.value, metric.unit) + base
      },
    }
    const option: EChartsOption = matrix ? {
      animation: false, tooltip,
      grid: { left: 126, right: 16, top: 18, bottom: 62 },
      xAxis: { type: 'category', data: columns.map(column => column.etiqueta), axisTick: { show: false },
        axisLabel: { ...axisLabel, width: 84, overflow: 'truncate', hideOverlap: true } },
      yAxis: { ...rowAxis, inverse: true },
      visualMap: { min: 0, max: upper, orient: 'horizontal', left: 'center', bottom: 3,
        calculable: false, precision: 2, itemWidth: 12, itemHeight: 120,
        text: [displayValue(upper, metric.unit), displayValue(0, metric.unit)],
        textStyle: { color: '#41596a' }, inRange: { color: ['#eaf5f4', '#50ab99'] } },
      series: [{ type: 'heatmap', cursor: 'pointer',
        data: heatmapPoints.map(point => [columnIndices.get(point.columna.valor), rowIndices.get(point.fila.valor), point.value]),
        itemStyle: { borderColor: '#ffffff', borderWidth: 2 },
        label: { show: columns.length <= 3, color: '#173b3b', fontSize: 11,
          formatter: event => displayValue((event.value as number[])[2], metric.unit) } }],
    } : {
      animation: false, tooltip,
      grid: trend ? { left: 54, right: 20, top: 16, bottom: 48 } : { left: 126, right: 20, top: 16, bottom: 42 },
      xAxis: trend ? rowAxis : numberAxis,
      yAxis: trend ? numberAxis : { ...rowAxis, inverse: true },
      series: [{ type: trend ? 'line' : 'bar', cursor: 'pointer', symbol: 'circle', symbolSize: 7, barMaxWidth: 22,
        itemStyle: { color: '#178575' }, lineStyle: { color: '#178575', width: 2 },
        data: lineOrBarPoints.map(point => point?.value ?? '-') }],
    }
    chart.setOption(option)
    chart.on('click', 'series', event => {
      const point = shown[event.dataIndex]
      if (point) onPick(point.fila, point.columna)
    })
    const observer = new ResizeObserver(() => chart.resize())
    observer.observe(container.current)
    return () => { observer.disconnect(); chart.dispose() }
  }, [rows, columns, points, metric, matrix, trend, onPick])

  return <div ref={container} className="da-chart" role="img"
    aria-label={metric.label + ' por ' + levelLabels[rowLevel]} style={{
      height: trend ? 260 : Math.max(235, rows.length * (matrix ? 24 : 21) + 72),
    }} />
}

function PageControl({ label, page, pages, onChange }: {
  label: string; page: number; pages: number; onChange: (page: number) => void
}) {
  if (pages <= 1) return null
  return <div className="da-page-control">
    <span>{label} {page} de {pages}</span>
    <button type="button" disabled={page <= 1} aria-label={label + ' anteriores'} onClick={() => onChange(page - 1)}>
      <ChevronLeft size={16} />
    </button>
    <button type="button" disabled={page >= pages} aria-label={label + ' siguientes'} onClick={() => onChange(page + 1)}>
      <ChevronRight size={16} />
    </button>
  </div>
}

export default function SessionAnalysisResults({ data, metric, rowLevel, columnLevel, onPick,
  rowPage, columnPage, onRowPage, onColumnPage }: {
  data: Analysis; metric: Metric; rowLevel: Level; columnLevel: ColumnLevel; onPick: Pick
  rowPage: number; columnPage: number; onRowPage: (page: number) => void; onColumnPage: (page: number) => void
}) {
  const matrix = columnLevel !== 'ninguna'
  const [points, grid] = useMemo(() => {
    const cells = new Map(data.celdas.map(cell => [JSON.stringify([cell.fila, cell.columna]), readMetric(cell.medidas, metric)]))
    const pivot = data.filas.map(fila => data.columnas.map(columna => ({
      fila, columna, ...(cells.get(JSON.stringify([fila.valor, columna.valor])) ?? { value: null, base: null }),
    })))
    return [pivot.flat(), pivot]
  }, [data, metric])
  const summary = readMetric(data.total, metric)
  if (!data.paginas_filas) return <div className="da-empty" role="status">
    <Table2 size={24} />
    <strong>El corte no tiene registros</strong>
    <p>Amplía el periodo o quita un filtro para ver resultados.</p>
  </div>

  return <>
    <div className="da-reading">
      <div><span>Total del corte</span><strong>{displayValue(summary.value, metric.unit)}</strong></div>
      {metric.denominator && <div><span>{metric.base}</span><strong>{displayValue(summary.base)}</strong></div>}
    </div>
    <div className="da-pagination">
      <PageControl label="Filas" page={rowPage} pages={data.paginas_filas} onChange={onRowPage} />
      <PageControl label="Columnas" page={columnPage} pages={data.paginas_columnas} onChange={onColumnPage} />
    </div>

    {points.some(point => point.value !== null)
      ? <AnalysisChart rows={data.filas} columns={data.columnas} points={points} metric={metric}
          rowLevel={rowLevel} columnLevel={columnLevel} onPick={onPick} />
      : <p className="da-note">Esta página del cruce no tiene una base válida para la medida seleccionada.</p>}

    <div className="da-data-heading">
      <h3>Detalle del cruce</h3>
      <span>Selecciona un valor para filtrar</span>
    </div>
    <div className="da-table-scroll" tabIndex={0} role="region" aria-label="Tabla de resultados">
      <table className="da-table">
        <thead><tr>
          <th scope="col">{levelLabels[rowLevel]}</th>
          {data.columnas.map(column => <th key={column.valor} scope="col" title={column.etiqueta}>
            {matrix ? column.etiqueta : metric.label}
          </th>)}
        </tr></thead>
        <tbody>{grid.map((row, index) => <tr key={data.filas[index].valor}>
          <th scope="row" title={data.filas[index].etiqueta}>{data.filas[index].etiqueta}</th>
          {row.map(point => <td key={point.columna.valor}>
            {point.value === null ? <span className="da-missing">—</span> :
              <button type="button" onClick={() => onPick(point.fila, point.columna)}
                aria-label={'Filtrar por ' + point.fila.etiqueta + (matrix ? ' y ' + point.columna.etiqueta : '')}>
                <strong>{displayValue(point.value, metric.unit)}</strong>
                {metric.denominator && <small>Base {displayValue(point.base)}</small>}
              </button>}
          </td>)}
        </tr>)}</tbody>
      </table>
    </div>
  </>
}
