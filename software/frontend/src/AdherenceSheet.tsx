import { ArrowUp, Binary, CalendarCheck, CalendarDays, Clock, Music2, Table2, ChevronLeft, ChevronRight } from 'lucide-react'
import DimensionalAnalysisActions from './DimensionalAnalysisActions'
import DimensionalAnalysisControls, { useDimensionalQuery } from './DimensionalAnalysisControls'
import { defaultFilters, scopeParams, useDimensionalScope } from './dimensionalScope'
import AdherenceVisuals from './AdherenceVisuals'
import { DEFAULT_THRESHOLDS, FORM_METADATA } from './metadata'
import { displayValue } from './sessionAnalysis'
import {
  adherenceControlGroups, adherenceControls, adherenceDimensions, adherenceDrill, adherenceLabels, adherenceMeasures,
  adherencePath, adherenceRate, adherenceSearchLevels, weeklyAverage,
} from './adherenceAnalysis'
import type { AdherenceAnalysis, AdherenceFilter, AdherenceLevel, AdherenceMeasures } from './adherenceAnalysis'
import type { Member } from './dimensionalScope'

const measureIcons = [Music2, Clock, CalendarDays, CalendarCheck]
const measureTones = ['green', 'violet', 'blue', 'gold']
const k4Target = DEFAULT_THRESHOLDS.K4.verde
const assignmentLevels = new Set<AdherenceFilter>(['actividad', 'modalidad', 'rol', 'responsable'])

function AdherenceSummary({ total }: { total: AdherenceMeasures }) {
  const rate = adherenceRate(total)
  return <section className="da-summary da-adherence-summary" aria-label="Resumen de adherencia">
    <div className="da-summary-groups">
      <section className="da-summary-group" aria-labelledby="da-adherence-kpi">
        <h3 id="da-adherence-kpi">KPI del informe</h3>
        <dl className="da-kpi-grid">
          <div className="da-kpi da-kpi-violet">
            <dt><Binary size={17} aria-hidden="true" /><span><b className="da-kpi-code">K4 </b>Tasa de adherencia semanal</span></dt>
            <dd>{displayValue(rate)}{rate !== null && <small>%</small>}</dd>
            <dd>Meta del informe ≥ {k4Target} %</dd>
          </div>
        </dl>
      </section>
      <section className="da-summary-group" aria-labelledby="da-adherence-measures">
        <h3 id="da-adherence-measures">Medidas del corte</h3>
        <dl className="da-kpi-grid">
          {adherenceMeasures.map(({ key, label }, index) => {
            const Icon = measureIcons[index]
            return <div key={key} className={'da-kpi da-kpi-' + measureTones[index]}>
              <dt><Icon size={17} aria-hidden="true" /><span>{label}</span></dt>
              <dd>{displayValue(total[key])}</dd>
              <dd>{key === 'cumplen' ? '≥ 3 sesiones y ≥ 30 min' : 'Total del corte'}</dd>
            </div>
          })}
        </dl>
      </section>
    </div>
    <details className="da-kpi-formulas">
      <summary>Fórmula y base del K4</summary>
      <dl><div>
        <dt>K4 · Tasa de adherencia semanal</dt>
        <dd>Paciente-semanas que cumplen ÷ paciente-semanas en intervención × 100</dd>
        <dd>{rate === null ? 'Sin paciente-semanas en intervención' : `${displayValue(total.cumplen)} ÷ ${displayValue(total.en_intervencion)} × 100 = ${displayValue(rate)} %`}</dd>
      </div></dl>
    </details>
  </section>
}

function AdherenceDetail({ data, level, page, nextLevel, onDrill, onPage }: {
  data: AdherenceAnalysis; level: AdherenceLevel; page: number; nextLevel?: AdherenceLevel
  onDrill: (row: Member) => void; onPage: (page: number) => void
}) {
  function cells(measures: AdherenceMeasures) {
    const rate = adherenceRate(measures)
    return <>
      {adherenceMeasures.map(({ key }) => <td key={key}>{displayValue(measures[key])}</td>)}
      <td>{rate === null ? '—' : displayValue(rate) + ' %'}</td>
      <td>{displayValue(weeklyAverage(measures.sesiones, measures))}</td>
      <td>{displayValue(weeklyAverage(measures.minutos, measures))}</td>
    </>
  }

  return <>
    <h3 className="da-detail-heading"><Table2 size={17} aria-hidden="true" /> Detalle de adherencia</h3>
    <div className="da-table-scroll" tabIndex={0} role="region" aria-label="Tabla de las cuatro medidas de adherencia">
      <table className="da-table da-adherence-table">
        <thead>
          <tr><th scope="col" rowSpan={2}>{adherenceLabels[level]}</th><th scope="colgroup" colSpan={4}>Medidas del Datamart</th><th scope="colgroup" colSpan={3}>KPI y promedios</th></tr>
          <tr>
            {adherenceMeasures.map(({ key, label, detail }) => <th key={key} scope="col" title={detail}>{label}</th>)}
            <th scope="col">K4 · Adherencia</th><th scope="col">Sesiones/semana</th><th scope="col">Minutos/semana</th>
          </tr>
        </thead>
        <tbody>{data.filas.map(row => <tr key={row.valor}>
          <th scope="row">{nextLevel ? <button type="button" className="da-row-drill"
            aria-label={`Desglosar ${row.etiqueta} por ${adherenceLabels[nextLevel].toLowerCase()}`} onClick={() => onDrill(row)}>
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

function AdherenceSources() {
  const forms = [FORM_METADATA.FR03, FORM_METADATA.FR04]
  return <footer className="da-source">
    <p><strong>Fuente de la tabla</strong> Datamart · HechoAdherencia · Fichas FR03 y FR04.</p>
    <details>
      <summary>Grano, medidas y referencias</summary>
      <p>Cada registro representa a un paciente en intervención durante una semana ISO. Entran las semanas ISO que se superponen con el periodo, desde la semana de la fecha inicial, igual que K4 del tablero. Se incluyen las semanas intermedias sin sesiones.</p>
      <dl>{adherenceMeasures.map(({ key, label, detail }) => <div key={key}><dt>{label}</dt><dd>{detail}</dd></div>)}</dl>
      <ul>{forms.map(form => <li key={form.code}>
        <strong>{form.code} · {form.shortName}</strong>
        {form.sources.map(ref => <a key={ref.doiUrl} href={ref.doiUrl} target="_blank" rel="noreferrer" title={ref.apa}>{ref.doiLabel}</a>)}
      </li>)}</ul>
    </details>
  </footer>
}

export default function AdherenceSheet({ onExpand, active }: { onExpand: (trigger: HTMLButtonElement) => void; active: boolean }) {
  const { level, trail, page, setPage, groupBy, drill, goUp, nextLevel, ready, scope, controlState } =
    useDimensionalScope<AdherenceFilter, AdherenceLevel>('anio_iso', adherenceControls, defaultFilters, adherenceDrill)
  const dimension = adherenceDimensions.find(group => group.levels.some(([value]) => value === level))!
  const params = scopeParams(scope)
  params.set('filas', level)
  params.set('pagina_filas', String(page))
  const result = useDimensionalQuery<AdherenceAnalysis>(active && ready ? adherencePath + '?' + params : null)
  const caption = adherenceLabels[level].toLowerCase().replace(/iso$/, 'ISO')
  const usesAssignment = assignmentLevels.has(level) || scope.filters.some(filter => assignmentLevels.has(filter.nivel))
  const analysis = result.data?.total.en_intervencion ? result.data : null

  return <div className="da-workspace">
    <DimensionalAnalysisControls {...controlState} ready={active && ready} groups={adherenceControlGroups}
      searchLevels={adherenceSearchLevels} catalogPrefix={adherencePath + '/valores?'} />
    <section className="da-results" aria-busy={result.loading} aria-labelledby="da-adherence-title">
      <header className="da-result-heading">
        <div>
          <h2 id="da-adherence-title">Adherencia por {caption}</h2>
          <p>Cumple la dosis con al menos 3 sesiones y 30 minutos en una semana ISO.</p>
        </div>
        <DimensionalAnalysisActions title={'Adherencia por ' + caption} scope={scope} level={level}
          levelLabel={caption} page={page} data={analysis} onExpand={onExpand}
          indicators={analysis ? { K4_adherencia_pct: adherenceRate(analysis.total) } : null} />
      </header>
      <div className="da-levels" aria-label="Nivel de análisis">
        <label>Dimensión<select className="da-input" value={dimension.label} onChange={event => {
          const group = adherenceDimensions.find(item => item.label === event.target.value)
          if (group) groupBy(group.levels[0][0])
        }}>
          {adherenceDimensions.map(item => <option key={item.label} value={item.label}>{item.label}</option>)}
        </select></label>
        <label>Nivel<select className="da-input" value={level} onChange={event => groupBy(event.target.value as AdherenceLevel)}>
          {dimension.levels.map(([value, label]) => <option key={value} value={value}>{label}</option>)}
        </select></label>
        {!!trail.length && <div className="da-trail">
          <span>{trail.map(step => step.etiqueta).join(' › ')}</span>
          <button type="button" className="da-action" onClick={goUp}><ArrowUp size={15} /> Subir nivel</button>
        </div>}
      </div>
      {usesAssignment && <p className="da-adherence-assignment">La actividad, la modalidad y el responsable se toman de la sesión más reciente hasta esa semana. La dosis suma todas las sesiones del paciente en la semana.</p>}
      {!ready && <p className="da-status" role="alert">Selecciona dos fechas en orden para consultar el periodo.</p>}
      {result.loading && <div className="da-loading" role="status"><span>Consultando la adherencia en el Datamart…</span><div /><div /><div /></div>}
      {result.error && <div className="da-status" role="alert">{result.error}
        <button type="button" className="da-inline-action" onClick={result.refresh}>Reintentar</button>
      </div>}
      {result.data && (result.data.total.en_intervencion ? <>
        <AdherenceSummary total={result.data.total} />
        <AdherenceVisuals data={result.data} level={caption} page={page} target={k4Target} />
        <AdherenceDetail data={result.data} level={level} page={page} nextLevel={nextLevel} onDrill={drill} onPage={setPage} />
      </> : <div className="da-empty" role="status"><CalendarDays size={23} /><strong>Este corte no tiene paciente-semanas</strong>
        <p>Amplía el periodo o modifica una selección.</p></div>)}
      <AdherenceSources />
    </section>
  </div>
}
