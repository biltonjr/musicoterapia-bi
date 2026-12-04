import { lazy, Suspense, useLayoutEffect, useRef, useState } from 'react'
import type { KeyboardEvent } from 'react'
import { createPortal } from 'react-dom'
import { ArrowUp, Maximize2, Minimize2 } from 'lucide-react'
import { FORM_METADATA } from './metadata'
import DimensionalAnalysisControls, { useDimensionalQuery } from './DimensionalAnalysisControls'
import { defaultFilters, scopeParams, useDimensionalScope } from './dimensionalScope'
import SessionAnalysisResults from './SessionAnalysisResults'
import SessionAnalysisVisuals, { useMusicComparison } from './SessionAnalysisVisuals'
import SessionKpiSummary from './SessionKpiSummary'
import { drillLevels, initialControls, levelInSentence, measures, sessionControlGroups, sessionDimensions, sessionSearchLevels, sessionsPath } from './sessionAnalysis'
import type { Analysis, FilterLevel, Level } from './sessionAnalysis'
import './dimensional-analysis.css'

const AdherenceSheet = lazy(() => import('./AdherenceSheet'))
const EvaluationSheet = lazy(() => import('./EvaluationSheet'))
const MmseSheet = lazy(() => import('./MmseSheet'))
const additionalSheets = [AdherenceSheet, EvaluationSheet, MmseSheet]

const sheets = [
  { label: 'Sesiones', detail: 'Participación y respuesta a la música por sesión.' },
  { label: 'Adherencia', detail: 'Cumplimiento de la dosis de intervención por paciente y semana.' },
  { label: 'CMAI y CSDD', detail: 'Cambios en agitación y síntomas depresivos entre evaluaciones.' },
  { label: 'MMSE', detail: 'Puntaje de la evaluación cognitiva por paciente y visita.' },
  { label: 'Agitación por turno', detail: 'Episodios de agitación por paciente y turno asistencial.' },
]

function Sources() {
  const sources = [FORM_METADATA.FR02, FORM_METADATA.FR03, FORM_METADATA.FR07]
  return <footer className="da-source">
    <p><strong>Fuente de la tabla</strong> Datamart · HechoSesiones · Fichas FR02, FR03 y FR07. Los conteos pueden tener decimales por el reparto de cada participación entre las pistas reproducidas.</p>
    <details>
      <summary>Definición de las nueve medidas y referencias</summary>
      <dl>{measures.map(measure => <div key={measure.key}><dt>{measure.label}</dt><dd>{measure.detail}</dd></div>)}</dl>
      <ul>{sources.map(form => <li key={form.code}>
        <strong>{form.code} · {form.shortName}</strong>
        {form.sources.map(ref => <a key={ref.doiUrl} href={ref.doiUrl} target="_blank" rel="noreferrer"
          title={ref.apa}>{ref.doiLabel}</a>)}
      </li>)}</ul>
    </details>
  </footer>
}

function SessionsSheet({ onExpand }: { onExpand: (trigger: HTMLButtonElement) => void }) {
  const { level, trail, page, setPage, groupBy, drill, goUp, nextLevel, ready, scope, controlState } =
    useDimensionalScope<FilterLevel, Level>('anio', initialControls, defaultFilters, drillLevels)
  const dimension = sessionDimensions.find(group => group.levels.some(([value]) => value === level))!
  const params = scopeParams(scope)
  const comparison = useMusicComparison(ready ? params.toString() : null)
  params.set('filas', level)
  params.set('columnas', 'ninguna')
  params.set('pagina_filas', String(page))
  const result = useDimensionalQuery<Analysis>(ready ? sessionsPath + '?' + params : null)

  return <div className="da-workspace">
    <DimensionalAnalysisControls {...controlState} groups={sessionControlGroups} searchLevels={sessionSearchLevels}
      catalogPrefix={sessionsPath + '/valores?catalogo=true&'} />

    <section className="da-results" aria-busy={result.loading} aria-labelledby="da-result-title">
      <header className="da-result-heading">
        <div>
          <h2 id="da-result-title">Sesiones por {levelInSentence(level)}</h2>
          <p>Una fila por {levelInSentence(level)} con las nueve medidas del corte.</p>
        </div>
        <button type="button" className="da-action da-expand-trigger" aria-label="Ampliar análisis" aria-haspopup="dialog"
          onClick={event => onExpand(event.currentTarget)}><Maximize2 size={16} /> <span>Ampliar</span></button>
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
      {result.loading && <div className="da-loading" role="status">
        <span>Consultando sesiones en el Datamart…</span><div /><div /><div />
      </div>}
      {result.error && <div className="da-status" role="alert">{result.error}
        <button type="button" className="da-inline-action" onClick={result.refresh}>Reintentar</button>
      </div>}
      {result.data && <>
        {result.data.paginas_filas > 0 && <>
          <SessionKpiSummary total={result.data.total} />
          <SessionAnalysisVisuals data={result.data} level={level} page={page} comparison={comparison} />
        </>}
        <SessionAnalysisResults data={result.data} level={level} page={page} onPage={setPage}
          nextLevel={nextLevel} onDrill={drill} />
      </>}
      <Sources />
    </section>
  </div>
}

export default function DimensionalAnalysisPage() {
  const [sheet, setSheet] = useState(0)
  const [opened, setOpened] = useState<number[]>([])
  const [workspace] = useState(() => document.createElement('div'))
  const inlineSlot = useRef<HTMLDivElement>(null)
  const expandedSlot = useRef<HTMLDivElement>(null)
  const dialog = useRef<HTMLDialogElement>(null)
  const expandTrigger = useRef<HTMLButtonElement>(null)

  useLayoutEffect(() => {
    inlineSlot.current?.append(workspace)
  }, [workspace])

  function expand(trigger: HTMLButtonElement) {
    if (!inlineSlot.current || !expandedSlot.current || !dialog.current) return
    expandTrigger.current = trigger
    inlineSlot.current.style.minHeight = inlineSlot.current.offsetHeight + 'px'
    dialog.current.showModal()
    expandedSlot.current.append(workspace)
  }

  function restore() {
    const slot = inlineSlot.current
    if (!slot) return
    slot.append(workspace)
    slot.style.minHeight = ''
    const trigger = expandTrigger.current
    const focusTarget = trigger?.closest('[hidden]') ? slot.querySelector<HTMLButtonElement>('[role="tab"][aria-selected="true"]') : trigger
    focusTarget?.focus({ preventScroll: true })
  }

  function selectSheet(index: number) {
    if (index > 0 && index <= additionalSheets.length && !opened.includes(index)) setOpened([...opened, index])
    setSheet(index)
  }

  function moveTab(event: KeyboardEvent<HTMLDivElement>) {
    const target = { ArrowLeft: (sheet + sheets.length - 1) % sheets.length,
      ArrowRight: (sheet + 1) % sheets.length, Home: 0, End: sheets.length - 1 }[event.key]
    if (target === undefined) return
    event.preventDefault()
    selectSheet(target)
    event.currentTarget.querySelectorAll('button')[target]?.focus()
  }

  const content = <>
    <header className="da-title">
      <h1>Análisis dimensionales</h1>
      <p>Explora los resultados de la intervención por dimensión y nivel.</p>
    </header>
    <div role="tabpanel" id="da-sheet-0" aria-labelledby="da-tab-0" hidden={sheet !== 0}>
      <SessionsSheet onExpand={expand} />
    </div>
    {additionalSheets.map((Sheet, offset) => {
      const index = offset + 1
      return <div key={index} role="tabpanel" id={'da-sheet-' + index} aria-labelledby={'da-tab-' + index} hidden={sheet !== index}>
        {opened.includes(index) && <Suspense fallback={<div className="da-loading" role="status">Abriendo {sheets[index].label}…</div>}>
          <Sheet active={sheet === index} onExpand={expand} />
        </Suspense>}
      </div>
    })}
    {sheets.slice(additionalSheets.length + 1).map((item, offset) => {
      const index = offset + additionalSheets.length + 1
      return <section key={item.label} role="tabpanel" hidden={sheet !== index}
        id={'da-sheet-' + index} aria-labelledby={'da-tab-' + index} className="da-sheet-preview">
        <h2>{item.label}</h2>
        <p>{item.detail}</p>
        <p>Esta hoja se incorporará en una siguiente etapa. Puedes explorar el primer análisis en <strong>Sesiones</strong>.</p>
        <button type="button" className="da-link-button" onClick={() => setSheet(0)}>Abrir Sesiones</button>
      </section>
    })}
    <div className="da-tabs" role="tablist" aria-label="Hojas de análisis dimensional" onKeyDown={moveTab}>
      {sheets.map((item, index) => <button type="button" key={item.label} role="tab" id={'da-tab-' + index}
        aria-controls={'da-sheet-' + index} aria-selected={sheet === index} tabIndex={sheet === index ? 0 : -1}
        onClick={() => selectSheet(index)}>{item.label}</button>)}
    </div>
  </>

  return <div className="da-page">
    <div ref={inlineSlot} />
    <dialog ref={dialog} className="da-workspace-dialog" aria-labelledby="da-expanded-title" onClose={restore}
      onClick={event => { if (event.target === event.currentTarget) event.currentTarget.close() }}>
      <header className="da-result-heading da-expanded-heading">
        <h2 id="da-expanded-title">Análisis dimensionales</h2>
        <button type="button" className="da-action" aria-label="Salir de la vista ampliada"
          onClick={() => dialog.current?.close()}><Minimize2 size={16} /> <span>Reducir</span></button>
      </header>
      <div ref={expandedSlot} className="da-expanded-body" />
    </dialog>
    {createPortal(content, workspace)}
  </div>
}
