import { ChevronLeft, ChevronRight, Table2 } from 'lucide-react'
import { displayValue, levelInSentence, levelLabels, measureGroups, measures } from './sessionAnalysis'
import type { Analysis, Level } from './sessionAnalysis'
import type { Member } from './dimensionalScope'

export default function SessionAnalysisResults({ data, level, page, onPage, onDrill, nextLevel }: {
  data: Analysis; level: Level; page: number; nextLevel?: Level
  onPage: (page: number) => void; onDrill: (member: Member) => void
}) {
  const facts = new Map(data.celdas.map(cell => [cell.fila, cell.medidas]))
  if (!data.paginas_filas) return <div className="da-empty" role="status">
    <Table2 size={23} />
    <strong>Este corte no tiene registros</strong>
    <p>Amplía el periodo o modifica una selección.</p>
  </div>

  return <>
    <h3 className="da-detail-heading"><Table2 size={17} aria-hidden="true" /> Detalle de las nueve medidas</h3>
    <div className="da-table-scroll" tabIndex={0} role="region" aria-label="Tabla de las nueve medidas">
      <table className="da-table">
        <thead>
          <tr>
            <th scope="col" rowSpan={2}>{levelLabels[level]}</th>
            {measureGroups.map(group => <th key={group.label} scope="colgroup" colSpan={group.columns.length}>{group.label}</th>)}
          </tr>
          <tr>
            {measures.map(measure => <th key={measure.key} scope="col" title={measure.detail}>{measure.label}</th>)}
          </tr>
        </thead>
        <tbody>{data.filas.map(row => {
          const values = facts.get(row.valor)
          return <tr key={row.valor}>
            <th scope="row">
              {nextLevel ? <button type="button" className="da-row-drill"
                aria-label={'Desglosar ' + row.etiqueta + ' por ' + levelInSentence(nextLevel)}
                onClick={() => onDrill(row)}><span>{row.etiqueta}</span><ChevronRight size={15} /></button> : row.etiqueta}
            </th>
            {measures.map(measure => <td key={measure.key}>{displayValue(values?.[measure.key])}</td>)}
          </tr>
        })}</tbody>
        <tfoot><tr>
          <th scope="row">Total del corte</th>
          {measures.map(measure => <td key={measure.key}>{displayValue(data.total[measure.key])}</td>)}
        </tr></tfoot>
      </table>
    </div>
    {data.paginas_filas > 1 && <div className="da-page-control da-results-pagination">
      <span>Página {page} de {data.paginas_filas}</span>
      <button type="button" disabled={page <= 1} aria-label="Página anterior" onClick={() => onPage(page - 1)}>
        <ChevronLeft size={16} />
      </button>
      <button type="button" disabled={page >= data.paginas_filas} aria-label="Página siguiente" onClick={() => onPage(page + 1)}>
        <ChevronRight size={16} />
      </button>
    </div>}
  </>
}
