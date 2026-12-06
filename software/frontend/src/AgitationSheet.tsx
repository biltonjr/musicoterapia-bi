import { Activity, ArrowUp, ChevronLeft, ChevronRight, ClipboardCheck, Table2, Timer, Users } from 'lucide-react'
import DimensionalAnalysisActions from './DimensionalAnalysisActions'
import DimensionalAnalysisControls, { useDimensionalQuery } from './DimensionalAnalysisControls'
import { defaultFilters, scopeParams, useDimensionalScope } from './dimensionalScope'
import type { Member } from './dimensionalScope'
import { FORM_METADATA } from './metadata'
import { displayValue, levelInSentence, levelLabels } from './sessionAnalysis'
import {
  agitationControlGroups, agitationControls, agitationDimensions, agitationDrill, agitationMeasures, agitationPath, agitationSearchLevels,
  displayRate, displayReduction, observedRate,
} from './agitationAnalysis'
import type { AgitationAnalysis, AgitationComparison, AgitationFilter, AgitationLevel, AgitationMeasures } from './agitationAnalysis'
import AgitationVisuals from './AgitationVisuals'

function AgitationSummary({ total, comparison }: { total: AgitationMeasures; comparison: AgitationComparison }) {
  const stats = [
    { label: 'Tasa observada', value: observedRate(total), unit: 'episodios/turno', detail: 'Episodios ÷ turnos válidos del corte', tone: 'blue', Icon: Timer },
    { label: 'Turnos observados válidos', value: total.turnos, unit: '', detail: displayValue(total.episodios) + ' episodios registrados', tone: 'gold', Icon: ClipboardCheck },
    { label: 'Pacientes comparables', value: comparison.comparables, unit: '', detail: 'Con dos trimestres observados en el corte', tone: 'green', Icon: Users },
  ]
  return <section className="da-summary da-evaluation-summary da-mmse-summary" aria-label="Resumen de agitación por turno">
    <div className="da-summary-groups">
      <section className="da-summary-group" aria-labelledby="da-agitation-kpi">
        <h3 id="da-agitation-kpi">KPI del informe</h3>
        <dl className="da-kpi-grid">
          <div className="da-kpi da-kpi-violet">
            <dt><Activity size={17} aria-hidden="true" /><span><b className="da-kpi-code">K7 </b>Reducción media de episodios por turno</span></dt>
            <dd>{displayReduction(comparison.k7)}</dd>
            <dd>Episodios por turno · {displayValue(comparison.comparables)} pacientes</dd>
          </div>
        </dl>
      </section>
      <section className="da-summary-group" aria-labelledby="da-agitation-data">
        <h3 id="da-agitation-data">Datos complementarios</h3>
        <dl className="da-kpi-grid">
          {stats.map(({ label, value, unit, detail, tone, Icon }) => <div key={label} className={'da-kpi da-kpi-' + tone}>
            <dt><Icon size={17} aria-hidden="true" /><span>{label}</span></dt>
            <dd>{displayValue(value)}{unit && value !== null && <small className="da-agitation-unit">{unit}</small>}</dd>
            <dd>{detail}</dd>
          </div>)}
        </dl>
      </section>
    </div>
    <details className="da-kpi-formulas">
      <summary>Fórmulas y bases del corte</summary>
      <dl>
        <div>
          <dt>K7 · Reducción media de episodios por turno</dt>
          <dd>Para cada paciente, resta la tasa del último trimestre observado a la del primero. K7 promedia esas diferencias.</dd>
          <dd>{comparison.k7 === null ? 'Se necesitan turnos válidos en dos trimestres del corte'
            : `${displayRate(comparison.tasa_inicial)} inicial · ${displayRate(comparison.tasa_reciente)} reciente · ${displayReduction(comparison.k7)} episodios/turno de reducción media`}</dd>
        </div>
        <div>
          <dt>Tasa observada</dt>
          <dd>Episodios registrados ÷ turnos observados válidos en todo el corte.</dd>
          <dd>{displayValue(total.episodios)} ÷ {displayValue(total.turnos)} = {displayRate(observedRate(total))} episodios/turno</dd>
        </div>
      </dl>
    </details>
  </section>
}

function AgitationDetail({ data, level, page, nextLevel, onPage, onDrill }: {
  data: AgitationAnalysis; level: AgitationLevel; page: number; nextLevel?: AgitationLevel
  onPage: (page: number) => void; onDrill: (member: Member) => void
}) {
  function cells(measures: AgitationMeasures, comparison: AgitationComparison) {
    return <>
      {agitationMeasures.map(({ key }) => <td key={key}>{displayValue(measures[key])}</td>)}
      <td>{displayRate(observedRate(measures))}</td>
      <td title={displayValue(comparison.comparables) + ' pacientes comparables'}>{displayReduction(comparison.k7)}</td>
    </>
  }
  return <>
    <h3 className="da-detail-heading"><Table2 size={17} aria-hidden="true" /> Detalle de agitación por turno</h3>
    <div className="da-table-scroll" tabIndex={0} role="region" aria-label="Tabla de las seis medidas de agitación">
      <table className="da-table da-agitation-table">
        <thead>
          <tr>
            <th scope="col" rowSpan={2}>{level === 'turno' ? 'Tipo de turno' : levelLabels[level]}</th>
            <th scope="colgroup" colSpan={2}>Observación</th><th scope="colgroup" colSpan={2}>Trimestre inicial</th>
            <th scope="colgroup" colSpan={2}>Trimestre reciente</th><th scope="colgroup" colSpan={2}>Tasas por turno</th>
          </tr>
          <tr>
            {agitationMeasures.map(({ key, label, detail }) => <th key={key} scope="col" title={detail}>{label}</th>)}
            <th scope="col">Episodios/turno</th><th scope="col">K7 · Reducción media</th>
          </tr>
        </thead>
        <tbody>{data.filas.map(row => <tr key={row.valor}>
          <th scope="row">{nextLevel && nextLevel !== 'turno' ? <button type="button" className="da-row-drill"
            aria-label={`Desglosar ${row.etiqueta} por ${levelInSentence(nextLevel)}`} onClick={() => onDrill(row)}>
            <span>{row.etiqueta}</span><ChevronRight size={15} />
          </button> : row.etiqueta}</th>
          {cells(row.medidas, row.comparacion)}
        </tr>)}</tbody>
        <tfoot><tr><th scope="row">Total del corte</th>{cells(data.total, data.comparacion)}</tr></tfoot>
      </table>
    </div>
    {data.paginas_filas > 1 && <div className="da-page-control da-results-pagination">
      <span>Página {page} de {data.paginas_filas}</span>
      <button type="button" disabled={page <= 1} aria-label="Página anterior" onClick={() => onPage(page - 1)}><ChevronLeft size={16} /></button>
      <button type="button" disabled={page >= data.paginas_filas} aria-label="Página siguiente" onClick={() => onPage(page + 1)}><ChevronRight size={16} /></button>
    </div>}
  </>
}

function AgitationSources() {
  const forms = [FORM_METADATA.FR02, FORM_METADATA.FR08]
  return <footer className="da-source">
    <p><strong>Fuente de la tabla</strong> Datamart · HechoAgitacionPorTurno · FR02 y FR08.</p>
    <details>
      <summary>Grano, medidas y referencias</summary>
      <p>Cada registro corresponde a un paciente por turno asistencial. Un turno observado con cero episodios cuenta como válido. El Datamart reparte sus medidas entre las exposiciones musicales y de intervención del mismo trimestre, por lo que algunos conteos pueden ser fraccionarios.</p>
      <p>Para calcular K7 se buscan el primer y el último trimestre observado de cada paciente en el corte. Al agrupar, la comparación se hace dentro de cada grupo. El total calcula sus propios trimestres y su propio conjunto de pacientes comparables.</p>
      <dl>{agitationMeasures.map(({ key, label, detail }) => <div key={key}><dt>{label}</dt><dd>{detail}</dd></div>)}</dl>
      <ul>{forms.map(form => <li key={form.code}><strong>{form.code} · {form.shortName}</strong>
        {form.sources.map(ref => <a key={ref.doiUrl} href={ref.doiUrl} target="_blank" rel="noreferrer" title={ref.apa}>{ref.doiLabel}</a>)}
      </li>)}</ul>
    </details>
  </footer>
}

export default function AgitationSheet({ onExpand, active }: { onExpand: (trigger: HTMLButtonElement) => void; active: boolean }) {
  const { level, trail, page, setPage, groupBy, drill, goUp, nextLevel, ready, scope, controlState } =
    useDimensionalScope<AgitationFilter, AgitationLevel>('turno', agitationControls, defaultFilters, agitationDrill)
  const dimension = agitationDimensions.find(group => group.levels.some(([value]) => value === level))!
  const params = scopeParams(scope)
  params.set('filas', level)
  params.set('pagina_filas', String(page))
  const result = useDimensionalQuery<AgitationAnalysis>(active && ready ? agitationPath + '?' + params : null)
  const caption = level === 'turno' ? 'tipo de turno' : levelInSentence(level)
  const analysis = result.data && result.data.total.turnos > 0 ? result.data : null

  return <div className="da-workspace">
    <DimensionalAnalysisControls {...controlState} ready={active && ready} groups={agitationControlGroups}
      searchLevels={agitationSearchLevels} catalogPrefix={agitationPath + '/valores?'} />
    <section className="da-results" aria-busy={result.loading} aria-labelledby="da-agitation-title">
      <header className="da-result-heading">
        <div>
          <h2 id="da-agitation-title">Agitación por {caption}</h2>
          <p>Episodios observados y cambio entre el primer y el último trimestre de cada paciente.</p>
        </div>
        <DimensionalAnalysisActions title={'Agitación por ' + caption} scope={scope} level={level}
          levelLabel={caption} page={page} data={analysis} onExpand={onExpand}
          indicators={analysis ? { K7: analysis.comparacion, episodios_por_turno: observedRate(analysis.total) } : null} />
      </header>
      <div className="da-levels" aria-label="Nivel de análisis">
        <label>Dimensión<select className="da-input" value={dimension.label} onChange={event => {
          const group = agitationDimensions.find(item => item.label === event.target.value)
          if (group) groupBy(group.levels[0][0])
        }}>
          {agitationDimensions.map(item => <option key={item.label} value={item.label}>{item.label}</option>)}
        </select></label>
        <label>Nivel<select className="da-input" value={level} onChange={event => groupBy(event.target.value as AgitationLevel)}>
          {dimension.levels.map(([value, label]) => <option key={value} value={value}>{label}</option>)}
        </select></label>
        {!!trail.length && <div className="da-trail">
          <span>{trail.map(step => step.etiqueta).join(' › ')}</span>
          <button type="button" className="da-action" onClick={goUp}><ArrowUp size={15} /> Subir nivel</button>
        </div>}
      </div>
      {!ready && <p className="da-status" role="alert">Selecciona dos fechas en orden para consultar el periodo.</p>}
      {result.loading && <div className="da-loading" role="status"><span>Consultando los turnos en el Datamart…</span><div /><div /><div /></div>}
      {result.error && <div className="da-status" role="alert">{result.error}
        <button type="button" className="da-inline-action" onClick={result.refresh}>Reintentar</button>
      </div>}
      {result.data && (result.data.total.turnos > 0 ? <>
        <AgitationSummary total={result.data.total} comparison={result.data.comparacion} />
        <AgitationVisuals data={result.data} level={caption} page={page} />
        <AgitationDetail data={result.data} level={level} page={page} nextLevel={nextLevel} onPage={setPage} onDrill={drill} />
      </> : <div className="da-empty" role="status"><ClipboardCheck size={23} /><strong>Este corte no tiene turnos válidos</strong>
        <p>Amplía el periodo o modifica una selección.</p></div>)}
      <AgitationSources />
    </section>
  </div>
}
