import { ArrowUp, Brain, ChartNoAxesColumnIncreasing, ChevronLeft, ChevronRight, ClipboardCheck, Table2, Users } from 'lucide-react'
import DimensionalAnalysisActions from './DimensionalAnalysisActions'
import DimensionalAnalysisControls, { useDimensionalQuery } from './DimensionalAnalysisControls'
import { defaultFilters, scopeParams, useDimensionalScope } from './dimensionalScope'
import type { Member } from './dimensionalScope'
import { FORM_METADATA } from './metadata'
import { displayValue, levelInSentence, levelLabels } from './sessionAnalysis'
import { displayChange, mmseControls, mmseControlGroups, mmseDimensions, mmseDrill, mmseMeasures, mmsePath, mmseSearchLevels, mmseStats } from './mmseAnalysis'
import type { MmseAnalysis, MmseFilter, MmseLevel, MmseMeasures } from './mmseAnalysis'
import MmseVisuals from './MmseVisuals'

function MmseSummary({ total }: { total: MmseMeasures }) {
  const stats = mmseStats(total)
  return <section className="da-summary da-evaluation-summary da-mmse-summary" aria-label="Resumen de evaluación cognitiva">
    <div className="da-summary-groups">
      <section className="da-summary-group" aria-labelledby="da-mmse-kpi">
        <h3 id="da-mmse-kpi">KPI del informe</h3>
        <dl className="da-kpi-grid">
          <div className="da-kpi da-kpi-violet">
            <dt><Brain size={17} aria-hidden="true" /><span><b className="da-kpi-code">K5 </b>Promedio del último MMSE válido</span></dt>
            <dd>{displayValue(stats.latest)}{stats.latest !== null && <small>pts</small>}</dd>
            <dd>{displayValue(total.pacientes)} pacientes · escala 0–30</dd>
          </div>
        </dl>
      </section>
      <section className="da-summary-group" aria-labelledby="da-mmse-complements">
        <h3 id="da-mmse-complements">Datos complementarios</h3>
        <dl className="da-kpi-grid">
          <div className={'da-kpi ' + ((stats.change ?? 0) < 0 ? 'da-kpi-rose' : 'da-kpi-green')}>
            <dt><ChartNoAxesColumnIncreasing size={17} aria-hidden="true" /><span>Variación media MMSE</span></dt>
            <dd>{displayChange(stats.change)}{stats.change !== null && <small>pts</small>}</dd>
            <dd>Último menos primer puntaje</dd>
          </div>
          <div className="da-kpi da-kpi-blue">
            <dt><ClipboardCheck size={17} aria-hidden="true" /><span>Evaluaciones válidas</span></dt>
            <dd>{displayValue(total.evaluaciones)}</dd>
            <dd>{displayValue(stats.average)} pts de promedio</dd>
          </div>
          <div className="da-kpi da-kpi-gold">
            <dt><Users size={17} aria-hidden="true" /><span>Pacientes con dos fechas válidas</span></dt>
            <dd>{displayValue(total.pacientes_con_variacion)}</dd>
            <dd>Base de la variación media</dd>
          </div>
        </dl>
      </section>
    </div>
    <details className="da-kpi-formulas">
      <summary>Fórmulas y bases del corte</summary>
      <dl>
        <div>
          <dt>K5 · Promedio del último MMSE válido</dt>
          <dd>Suma de últimos puntajes válidos ÷ pacientes con MMSE válido.</dd>
          <dd>{stats.latest === null ? 'Sin pacientes con evaluaciones válidas'
            : `${displayValue(total.puntaje_ultimo)} ÷ ${displayValue(total.pacientes)} = ${displayValue(stats.latest)} pts`}</dd>
        </div>
        <div>
          <dt>Variación media del MMSE</dt>
          <dd>Suma de diferencias (último − primero) ÷ pacientes con dos fechas válidas.</dd>
          <dd>{stats.change === null ? 'Sin pacientes con dos fechas válidas'
            : `${displayChange(total.variacion)} ÷ ${displayValue(total.pacientes_con_variacion)} = ${displayChange(stats.change)} pts`}</dd>
        </div>
      </dl>
    </details>
  </section>
}

function MmseDetail({ data, level, page, nextLevel, onPage, onDrill }: {
  data: MmseAnalysis; level: MmseLevel; page: number; nextLevel?: MmseLevel
  onPage: (page: number) => void; onDrill: (member: Member) => void
}) {
  function cells(measures: MmseMeasures) {
    const { latest, change } = mmseStats(measures)
    return <>
      {mmseMeasures.map(({ key }) => <td key={key}>{key === 'variacion' ? displayChange(measures[key]) : displayValue(measures[key])}</td>)}
      <td>{displayValue(latest)}</td>
      <td>{displayChange(change)}</td>
    </>
  }
  return <>
    <h3 className="da-detail-heading"><Table2 size={17} aria-hidden="true" /> Detalle de evaluación cognitiva</h3>
    <div className="da-table-scroll" tabIndex={0} role="region" aria-label="Tabla de las seis medidas MMSE">
      <table className="da-table da-mmse-table">
        <thead>
          <tr><th scope="col" rowSpan={2}>{levelLabels[level]}</th><th scope="colgroup" colSpan={6}>Medidas MMSE</th><th scope="colgroup" colSpan={2}>KPI y variación</th></tr>
          <tr>
            {mmseMeasures.map(({ key, label, detail }) => <th key={key} scope="col" title={detail}>{label}</th>)}
            <th scope="col">K5 (pts)</th><th scope="col">Variación media (pts)</th>
          </tr>
        </thead>
        <tbody>{data.filas.map(row => <tr key={row.valor}>
          <th scope="row">{nextLevel ? <button type="button" className="da-row-drill"
            aria-label={`Desglosar ${row.etiqueta} por ${levelInSentence(nextLevel)}`} onClick={() => onDrill(row)}>
            <span>{row.etiqueta}</span><ChevronRight size={15} />
          </button> : row.etiqueta}</th>
          {cells(row.medidas)}
        </tr>)}</tbody>
        <tfoot><tr><th scope="row">Total del corte</th>{cells(data.total)}</tr></tfoot>
      </table>
    </div>
    {data.paginas_filas > 1 && <div className="da-page-control da-results-pagination">
      <span>Página {page} de {data.paginas_filas}</span>
      <button type="button" disabled={page <= 1} aria-label="Página anterior" onClick={() => onPage(page - 1)}><ChevronLeft size={16} /></button>
      <button type="button" disabled={page >= data.paginas_filas} aria-label="Página siguiente" onClick={() => onPage(page + 1)}><ChevronRight size={16} /></button>
    </div>}
  </>
}

function MmseSources() {
  const form = FORM_METADATA.FR07
  return <footer className="da-source">
    <p><strong>Fuente de la tabla</strong> Datamart · HechoEvaluacionCognitiva · FR07.</p>
    <details>
      <summary>Grano, medidas y referencias</summary>
      <p>El grano es un MMSE por paciente y visita clínica. El Datamart reparte cada visita entre las actividades y modalidades de las sesiones acumuladas hasta esa fecha. Los cortes de intervención pueden mostrar conteos fraccionarios.</p>
      <p>K5 toma el último MMSE válido de cada paciente en el corte activo. Cada paciente se contabiliza en esa fecha. La variación compara sus puntajes de la primera y la última fecha válidas dentro del mismo corte.</p>
      <dl>{mmseMeasures.map(({ key, label, detail }) => <div key={key}><dt>{label}</dt><dd>{detail}</dd></div>)}</dl>
      <ul><li><strong>{form.code} · {form.shortName}</strong>
        {form.sources.map(ref => <a key={ref.doiUrl} href={ref.doiUrl} target="_blank" rel="noreferrer" title={ref.apa}>{ref.doiLabel}</a>)}
      </li></ul>
    </details>
  </footer>
}

export default function MmseSheet({ onExpand, active }: { onExpand: (trigger: HTMLButtonElement) => void; active: boolean }) {
  const { level, trail, page, setPage, groupBy, drill, goUp, nextLevel, ready, scope, controlState } =
    useDimensionalScope<MmseFilter, MmseLevel>('anio', mmseControls, defaultFilters, mmseDrill)
  const dimension = mmseDimensions.find(group => group.levels.some(([value]) => value === level))!
  const params = scopeParams(scope)
  params.set('filas', level)
  params.set('pagina_filas', String(page))
  const result = useDimensionalQuery<MmseAnalysis>(active && ready ? mmsePath + '?' + params : null)
  const caption = levelInSentence(level)
  const analysis = result.data && result.data.total.evaluaciones > 0 ? result.data : null
  const stats = analysis ? mmseStats(analysis.total) : null

  return <div className="da-workspace">
    <DimensionalAnalysisControls {...controlState} ready={active && ready} groups={mmseControlGroups}
      searchLevels={mmseSearchLevels} catalogPrefix={mmsePath + '/valores?'} />
    <section className="da-results" aria-busy={result.loading} aria-labelledby="da-mmse-title">
      <header className="da-result-heading">
        <div>
          <h2 id="da-mmse-title">Evaluación cognitiva por {caption}</h2>
          <p>Puntaje MMSE de 0 a 30 y cambio entre las evaluaciones válidas del periodo.</p>
        </div>
        <DimensionalAnalysisActions title={'Evaluación cognitiva (MMSE) por ' + caption} scope={scope} level={level}
          levelLabel={caption} page={page} data={analysis} onExpand={onExpand}
          indicators={stats ? { K5_ultimo_MMSE: stats.latest, promedio_evaluaciones: stats.average,
            variacion_promedio: stats.change } : null} />
      </header>
      <div className="da-levels" aria-label="Nivel de análisis">
        <label>Dimensión<select className="da-input" value={dimension.label} onChange={event => {
          const group = mmseDimensions.find(item => item.label === event.target.value)
          if (group) groupBy(group.levels[0][0])
        }}>
          {mmseDimensions.map(item => <option key={item.label} value={item.label}>{item.label}</option>)}
        </select></label>
        <label>Nivel<select className="da-input" value={level} onChange={event => groupBy(event.target.value as MmseLevel)}>
          {dimension.levels.map(([value, label]) => <option key={value} value={value}>{label}</option>)}
        </select></label>
        {!!trail.length && <div className="da-trail">
          <span>{trail.map(step => step.etiqueta).join(' › ')}</span>
          <button type="button" className="da-action" onClick={goUp}><ArrowUp size={15} /> Subir nivel</button>
        </div>}
      </div>
      {!ready && <p className="da-status" role="alert">Selecciona dos fechas en orden para consultar el periodo.</p>}
      {result.loading && <div className="da-loading" role="status"><span>Consultando las evaluaciones MMSE en el Datamart…</span><div /><div /><div /></div>}
      {result.error && <div className="da-status" role="alert">{result.error}
        <button type="button" className="da-inline-action" onClick={result.refresh}>Reintentar</button>
      </div>}
      {result.data && (result.data.total.evaluaciones > 0 ? <>
        <MmseSummary total={result.data.total} />
        <MmseVisuals data={result.data} level={caption} page={page} />
        <MmseDetail data={result.data} level={level} page={page} nextLevel={nextLevel} onPage={setPage} onDrill={drill} />
      </> : <div className="da-empty" role="status"><ClipboardCheck size={23} /><strong>Este corte no tiene MMSE válidos</strong>
        <p>Amplía el periodo o modifica una selección.</p></div>)}
      <MmseSources />
    </section>
  </div>
}
