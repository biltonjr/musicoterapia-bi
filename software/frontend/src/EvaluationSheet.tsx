import { useState } from 'react'
import { Activity, ArrowUp, ChevronLeft, ChevronRight, ClipboardCheck, Table2 } from 'lucide-react'
import DimensionalAnalysisActions from './DimensionalAnalysisActions'
import DimensionalAnalysisControls, { useDimensionalQuery } from './DimensionalAnalysisControls'
import { defaultFilters, scopeParams, useDimensionalScope } from './dimensionalScope'
import type { Member } from './dimensionalScope'
import EvaluationVisuals from './EvaluationVisuals'
import { FORM_METADATA } from './metadata'
import { displayValue, drillLevels, levelInSentence, levelLabels, sessionDimensions } from './sessionAnalysis'
import type { Level } from './sessionAnalysis'
import {
  evaluationControls, evaluationControlGroups, evaluationMeasures, evaluationPath, evaluationSearchLevels, evaluationStats, instruments,
} from './evaluationAnalysis'
import type { EvaluationAnalysis, EvaluationFilter, EvaluationMeasures, Instrument } from './evaluationAnalysis'

const kpis = {
  cmai: { code: 'K2', title: 'Reducción media de agitación', response: 'Respondedores CMAI', condition: 'bajaron ≥ 6 puntos', tone: 'violet' },
  csdd: { code: 'K3', title: 'Reducción media de síntomas depresivos', response: 'Cruce del corte CSDD', condition: 'pasaron de > 10 a ≤ 10', tone: 'green' },
} as const

function EvaluationSummary({ measures }: { measures: EvaluationMeasures }) {
  const summaries = instruments.map(instrument => ({ instrument, ...kpis[instrument], ...evaluationStats(measures, instrument) }))
  return <section className="da-summary da-evaluation-summary" aria-label="Resumen de CMAI y CSDD">
    <div className="da-summary-groups">
      <section className="da-summary-group" aria-labelledby="da-eval-kpi">
        <h3 id="da-eval-kpi">KPI del informe</h3>
        <dl className="da-kpi-grid">{summaries.map(summary => <div key={summary.code} className={'da-kpi da-kpi-' + summary.tone}>
          <dt><Activity size={17} aria-hidden="true" /><span><b className="da-kpi-code">{summary.code} </b>{summary.title} ({summary.instrument.toUpperCase()})</span></dt>
          <dd>{displayValue(summary.reduction)}{summary.reduction !== null && <small>pts</small>}</dd>
          <dd>{displayValue(summary.pairs)} pares válidos</dd>
        </div>)}</dl>
      </section>
      <section className="da-summary-group" aria-labelledby="da-eval-complements">
        <h3 id="da-eval-complements">Datos complementarios</h3>
        <dl className="da-kpi-grid">{summaries.map(summary => <div key={summary.code} className={'da-kpi da-kpi-' + (summary.instrument === 'cmai' ? 'blue' : 'gold')}>
          <dt><ClipboardCheck size={17} aria-hidden="true" /><span>{summary.response}</span></dt>
          <dd>{displayValue(summary.responseRate)}{summary.responseRate !== null && <small>%</small>}</dd>
          <dd>{displayValue(summary.responses)} de {displayValue(summary.base)} {summary.condition}</dd>
        </div>)}</dl>
      </section>
    </div>
    <details className="da-kpi-formulas">
      <summary>Fórmulas y bases del corte</summary>
      <dl>{summaries.map(summary => <div key={summary.code}>
        <dt>{summary.code} · {summary.instrument.toUpperCase()}</dt>
        <dd>Reducción acumulada (basal − seguimiento) ÷ pares válidos.</dd>
        <dd>{summary.reduction === null ? 'Sin pares válidos' : `${displayValue(measures[`reduccion_${summary.instrument}`])} ÷ ${displayValue(summary.pairs)} = ${displayValue(summary.reduction)} pts`}</dd>
        <dt>{summary.response}</dt>
        <dd>{summary.instrument === 'cmai' ? 'Pares que bajaron ≥ 6 puntos ÷ pares válidos × 100.' : 'Pares que cruzaron a ≤ 10 ÷ pares con basal > 10 × 100.'}</dd>
      </div>)}</dl>
    </details>
  </section>
}

type TableView = Instrument | 'todas'
const tableViews = [
  ['todas', 'Todas (15)'], ['cmai', 'CMAI (7)'], ['csdd', 'CSDD (8)'],
] as const

function EvaluationDetail({ data, level, page, nextLevel, onPage, onDrill, view, onView }: {
  data: EvaluationAnalysis; level: Level; page: number; nextLevel?: Level
  onPage: (page: number) => void; onDrill: (member: Member) => void
  view: TableView; onView: (view: TableView) => void
}) {
  const visible = view === 'todas' ? instruments : [view]
  const columns = view === 'todas' ? [...evaluationMeasures.cmai, ...evaluationMeasures.csdd] : evaluationMeasures[view]
  return <>
    <div className="da-detail-toolbar">
      <h3 className="da-detail-heading"><Table2 size={17} aria-hidden="true" /> Detalle de las medidas</h3>
      <div className="da-segments" role="group" aria-label="Medidas visibles">
        {tableViews.map(([key, label]) => <button key={key} type="button" aria-pressed={view === key} onClick={() => onView(key)}>{label}</button>)}
      </div>
    </div>
    <div className="da-table-scroll" tabIndex={0} role="region" aria-label="Tabla de medidas de CMAI y CSDD">
      <table className={'da-table ' + (view === 'todas' ? 'da-evaluation-table-wide' : 'da-evaluation-table')}>
        <thead>
          <tr><th scope="col" rowSpan={2}>{levelLabels[level]}</th>{visible.map(instrument =>
            <th key={instrument} scope="colgroup" colSpan={evaluationMeasures[instrument].length}>{instrument.toUpperCase()}</th>)}</tr>
          <tr>{columns.map(({ key, label, detail }) => <th key={key} scope="col" title={detail}>{label}</th>)}</tr>
        </thead>
        <tbody>{data.filas.map(row => <tr key={row.valor}>
          <th scope="row">{nextLevel ? <button type="button" className="da-row-drill"
            aria-label={`Desglosar ${row.etiqueta} por ${levelInSentence(nextLevel)}`} onClick={() => onDrill(row)}>
            <span>{row.etiqueta}</span><ChevronRight size={15} />
          </button> : row.etiqueta}</th>
          {columns.map(({ key }) => <td key={key}>{displayValue(row.medidas[key])}</td>)}
        </tr>)}</tbody>
        <tfoot><tr><th scope="row">Total del corte</th>{columns.map(({ key }) => <td key={key}>{displayValue(data.total[key])}</td>)}</tr></tfoot>
      </table>
    </div>
    {data.paginas_filas > 1 && <div className="da-page-control da-results-pagination">
      <span>Página {page} de {data.paginas_filas}</span>
      <button type="button" disabled={page <= 1} aria-label="Página anterior" onClick={() => onPage(page - 1)}><ChevronLeft size={16} /></button>
      <button type="button" disabled={page >= data.paginas_filas} aria-label="Página siguiente" onClick={() => onPage(page + 1)}><ChevronRight size={16} /></button>
    </div>}
  </>
}

function EvaluationSources() {
  const forms = [FORM_METADATA.FR02, FORM_METADATA.FR05, FORM_METADATA.FR06]
  return <footer className="da-source">
    <p><strong>Fuente de la tabla</strong> Datamart · HechoEvaluacionCmaiCsdd · Fichas FR02, FR05 y FR06.</p>
    <details>
      <summary>Grano, medidas y referencias</summary>
      <p>Cada evaluación se reparte entre las unidades de exposición desde la evaluación basal. Cada pista reproducida aporta una unidad. Una sesión sin pista registrada aporta una unidad sin detalle. El desglose por cuidador suma las unidades de sus sesiones y puede mostrar conteos fraccionarios.</p>
      <p>El periodo selecciona la fecha de evaluación. Cada par une la evaluación basal (inicial) del paciente con su último seguimiento válido dentro del periodo, y se contabiliza en la fecha de ese seguimiento. La evaluación basal puede estar fuera del periodo elegido. Es la misma regla de K2 y K3 del tablero.</p>
      {instruments.map(instrument => <div key={instrument}>
        <strong>{instrument.toUpperCase()}</strong>
        <dl>{evaluationMeasures[instrument].map(({ key, label, detail }) => <div key={key}><dt>{label}</dt><dd>{detail}</dd></div>)}</dl>
      </div>)}
      <ul>{forms.map(form => <li key={form.code}>
        <strong>{form.code} · {form.shortName}</strong>
        {form.sources.map(ref => <a key={ref.doiUrl} href={ref.doiUrl} target="_blank" rel="noreferrer" title={ref.apa}>{ref.doiLabel}</a>)}
      </li>)}</ul>
    </details>
  </footer>
}

export default function EvaluationSheet({ onExpand, active }: { onExpand: (trigger: HTMLButtonElement) => void; active: boolean }) {
  const [view, setView] = useState<TableView>('todas')
  const { level, trail, page, setPage, groupBy, drill, goUp, nextLevel, ready, scope, controlState } =
    useDimensionalScope<EvaluationFilter, Level>('anio', evaluationControls, defaultFilters, drillLevels)
  const dimension = sessionDimensions.find(group => group.levels.some(([value]) => value === level))!
  const params = scopeParams(scope)
  params.set('filas', level)
  params.set('pagina_filas', String(page))
  const result = useDimensionalQuery<EvaluationAnalysis>(active && ready ? evaluationPath + '?' + params : null)
  const caption = levelInSentence(level)
  const analysis = result.data && (result.data.total.evaluaciones_cmai > 0 || result.data.total.evaluaciones_csdd > 0)
    ? result.data : null

  return <div className="da-workspace">
    <DimensionalAnalysisControls {...controlState} ready={active && ready} groups={evaluationControlGroups}
      searchLevels={evaluationSearchLevels} catalogPrefix={evaluationPath + '/valores?'} />
    <section className="da-results" aria-busy={result.loading} aria-labelledby="da-evaluation-title">
      <header className="da-result-heading">
        <div>
          <h2 id="da-evaluation-title">CMAI y CSDD por {caption}</h2>
          <p>Agitación y síntomas depresivos entre la evaluación basal y el último seguimiento válido.</p>
        </div>
        <DimensionalAnalysisActions title={'CMAI y CSDD por ' + caption} scope={scope} level={level}
          levelLabel={caption} page={page} data={analysis} onExpand={onExpand}
          indicators={analysis ? {
            K2_CMAI: evaluationStats(analysis.total, 'cmai'),
            K3_CSDD: evaluationStats(analysis.total, 'csdd'),
          } : null} />
      </header>
      <div className="da-levels" aria-label="Nivel de análisis">
        <label>Dimensión<select className="da-input" value={dimension.label} onChange={event => {
          const group = sessionDimensions.find(item => item.label === event.target.value)
          if (group) groupBy(group.levels[0][0])
        }}>
          {sessionDimensions.map(item => <option key={item.label} value={item.label}>{item.label}</option>)}
        </select></label>
        <label>Nivel<select className="da-input" value={level} onChange={event => groupBy(event.target.value as Level)}>
          {dimension.levels.map(([value, label]) => <option key={value} value={value}>{label}</option>)}
        </select></label>
        {!!trail.length && <div className="da-trail">
          <span>{trail.map(step => step.etiqueta).join(' › ')}</span>
          <button type="button" className="da-action" onClick={goUp}><ArrowUp size={15} /> Subir nivel</button>
        </div>}
      </div>
      {!ready && <p className="da-status" role="alert">Selecciona dos fechas en orden para consultar el periodo.</p>}
      {result.loading && <div className="da-loading" role="status"><span>Consultando las evaluaciones en el Datamart…</span><div /><div /><div /></div>}
      {result.error && <div className="da-status" role="alert">{result.error}
        <button type="button" className="da-inline-action" onClick={result.refresh}>Reintentar</button>
      </div>}
      {result.data && (result.data.total.evaluaciones_cmai > 0 || result.data.total.evaluaciones_csdd > 0 ? <>
        <EvaluationSummary measures={result.data.total} />
        <EvaluationVisuals data={result.data} level={caption} page={page} />
        <EvaluationDetail data={result.data} level={level} page={page} nextLevel={nextLevel} onPage={setPage} onDrill={drill} view={view} onView={setView} />
      </> : <div className="da-empty" role="status"><ClipboardCheck size={23} /><strong>Este corte no tiene evaluaciones válidas</strong>
        <p>Amplía el periodo o modifica una selección.</p></div>)}
      <EvaluationSources />
    </section>
  </div>
}
