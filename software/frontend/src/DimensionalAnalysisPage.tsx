import { useLayoutEffect, useRef, useState } from 'react'
import type { KeyboardEvent } from 'react'
import { createPortal } from 'react-dom'
import { ArrowUp, Maximize2, Minimize2 } from 'lucide-react'
import { FORM_METADATA } from './metadata'
import SessionAnalysisControls, { sessionsPath, useSessionQuery } from './SessionAnalysisControls'
import SessionAnalysisResults from './SessionAnalysisResults'
import SessionAnalysisVisuals, { useMusicComparison } from './SessionAnalysisVisuals'
import SessionKpiSummary from './SessionKpiSummary'
import { drillLevels, initialControls, initialFilters, initialPeriod, levelInSentence, measures, scopeParams, sessionDimensions } from './sessionAnalysis'
import type { Analysis, Control, DrillStep, FilterLevel, Level, Member } from './sessionAnalysis'
import './dimensional-analysis.css'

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
  const [controls, setControls] = useState<Control[]>(initialControls)
  const [period, setPeriod] = useState(initialPeriod)
  const [filters, setFilters] = useState(initialFilters)
  const [level, setLevel] = useState<Level>('anio')
  const [trail, setTrail] = useState<DrillStep[]>([])
  const [page, setPage] = useState(1)

  const dimension = sessionDimensions.find(group => group.levels.some(([value]) => value === level))!
  const pinned = new Map<FilterLevel, Member>(trail.map(step => [step.nivel, step]))
  const scopedPeriod = controls.includes('periodo') ? period : null
  const ready = !scopedPeriod || Boolean(scopedPeriod.desde && scopedPeriod.hasta && scopedPeriod.desde <= scopedPeriod.hasta)
  const scope = { period: scopedPeriod, filters: [...filters.filter(filter => !pinned.has(filter.nivel)), ...trail] }
  const params = scopeParams(scope)
  const comparison = useMusicComparison(ready ? params.toString() : null)
  params.set('filas', level)
  params.set('columnas', 'ninguna')
  params.set('pagina_filas', String(page))
  const result = useSessionQuery<Analysis>(ready ? sessionsPath + '?' + params : null)
  const nextLevel = drillLevels[level]

  function groupBy(value: Level) {
    setLevel(value)
    setTrail([])
    setPage(1)
  }

  function removeControl(control: Control) {
    setControls(items => items.filter(item => item !== control))
    setFilters(items => items.filter(item => item.nivel !== control))
    setPage(1)
  }

  function moveControl(position: number, direction: -1 | 1) {
    setControls(items => {
      const reordered = [...items]
      const target = position + direction
      if (target < 0 || target >= reordered.length) return items
      const [item] = reordered.splice(position, 1)
      reordered.splice(target, 0, item)
      return reordered
    })
  }

  function drill(member: Member) {
    if (!nextLevel) return
    setTrail(steps => [...steps, { ...member, nivel: level }])
    setLevel(nextLevel)
    setPage(1)
  }

  function goUp() {
    const parent = trail.at(-1)
    if (!parent) return
    setLevel(parent.nivel)
    setTrail(steps => steps.slice(0, -1))
    setPage(1)
  }

  function reset() {
    setControls(initialControls)
    setFilters(initialFilters)
    setPeriod(initialPeriod)
    groupBy('anio')
  }

  return <div className="da-workspace">
    <SessionAnalysisControls controls={controls} period={period} scope={scope} ready={ready} pinned={pinned}
      onPeriod={value => { setPeriod(value); setPage(1) }}
      onSelection={(name, members) => {
        setFilters(items => [...items.filter(item => item.nivel !== name), ...members.map(member => ({ ...member, nivel: name }))])
        setPage(1)
      }}
      onAdd={control => { setControls(items => [...items, control]); setPage(1) }}
      onRemove={removeControl} onMove={moveControl} onReset={reset} />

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

  function moveTab(event: KeyboardEvent<HTMLDivElement>) {
    const target = { ArrowLeft: (sheet + sheets.length - 1) % sheets.length,
      ArrowRight: (sheet + 1) % sheets.length, Home: 0, End: sheets.length - 1 }[event.key]
    if (target === undefined) return
    event.preventDefault()
    setSheet(target)
    event.currentTarget.querySelectorAll('button')[target]?.focus()
  }

  const content = <>
    <header className="da-title">
      <h1>Análisis dimensionales</h1>
      <p>Explora las participaciones de musicoterapia por dimensión y nivel.</p>
    </header>
    <div role="tabpanel" id="da-sheet-0" aria-labelledby="da-tab-0" hidden={sheet !== 0}>
      <SessionsSheet onExpand={expand} />
    </div>
    {sheets.slice(1).map((item, index) => <section key={item.label} role="tabpanel" hidden={sheet !== index + 1}
      id={'da-sheet-' + (index + 1)} aria-labelledby={'da-tab-' + (index + 1)} className="da-sheet-preview">
      <h2>{item.label}</h2>
      <p>{item.detail}</p>
      <p>Esta hoja se incorporará en una siguiente etapa. Puedes explorar el primer análisis en <strong>Sesiones</strong>.</p>
      <button type="button" className="da-link-button" onClick={() => setSheet(0)}>Abrir Sesiones</button>
    </section>)}
    <div className="da-tabs" role="tablist" aria-label="Hojas de análisis dimensional" onKeyDown={moveTab}>
      {sheets.map((item, index) => <button type="button" key={item.label} role="tab" id={'da-tab-' + index}
        aria-controls={'da-sheet-' + index} aria-selected={sheet === index} tabIndex={sheet === index ? 0 : -1}
        onClick={() => setSheet(index)}>{item.label}</button>)}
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
