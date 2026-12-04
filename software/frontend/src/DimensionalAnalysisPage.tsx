import { useCallback, useEffect, useLayoutEffect, useRef, useState } from 'react'
import type { KeyboardEvent } from 'react'
import { createPortal } from 'react-dom'
import { ArrowDownToDot, ChevronDown, ChevronLeft, ChevronRight, Filter, Maximize2, Minimize2, RotateCcw, SlidersHorizontal, X } from 'lucide-react'
import { FORM_METADATA } from './metadata'
import { populationLabels, scenarioLabels, useOperationQuery } from './operations'
import SessionAnalysisResults from './SessionAnalysisResults'
import { dimensions, drillLevels, initialScope, levelLabels, metrics, scopeParams } from './sessionAnalysis'
import type { Analysis, AnalysisFilter, ColumnLevel, Level, Member, Metric, Scope } from './sessionAnalysis'
import './dimensional-analysis.css'

const basePath = '/api/analisis-dimensionales/sesiones'
const sheets = [
  { label: 'Sesiones', detail: 'Participación y respuesta a la música por sesión.' },
  { label: 'Adherencia', detail: 'Cumplimiento de la dosis de intervención por paciente y semana.' },
  { label: 'CMAI y CSDD', detail: 'Cambios en agitación y síntomas depresivos entre evaluaciones.' },
  { label: 'MMSE', detail: 'Puntaje de la evaluación cognitiva por paciente y visita.' },
  { label: 'Agitación por turno', detail: 'Episodios de agitación por paciente y turno asistencial.' },
]

function LevelOptions({ disabled }: { disabled?: ColumnLevel }) {
  return <>{dimensions.map(group => <optgroup key={group.label} label={group.label}>
    {group.levels.map(([value, label]) => <option key={value} value={value} disabled={disabled === value}>{label}</option>)}
  </optgroup>)}</>
}

function FilterValues({ level, scope, onSelect }: { level: Level; scope: Scope; onSelect: (filter: AnalysisFilter) => void }) {
  const [search, setSearch] = useState('')
  const [query, setQuery] = useState('')
  const [page, setPage] = useState(1)

  useEffect(() => {
    const timer = window.setTimeout(() => { setQuery(search); setPage(1) }, 280)
    return () => window.clearTimeout(timer)
  }, [search])

  const params = scopeParams(scope)
  params.set('nivel', level)
  params.set('buscar', query)
  params.set('pagina', String(page))
  const result = useOperationQuery<{ valores: Member[]; hay_mas: boolean }>(basePath + '/valores?' + params)
  const waiting = result.loading || query !== search
  return <div className="da-filter-values">
    <label>Buscar en {levelLabels[level].toLowerCase()}
      <input type="search" value={search} onChange={event => setSearch(event.target.value)} maxLength={120}
        placeholder="Buscar valor" />
    </label>
    <label>Valor
      <select aria-label="Valor" value="" disabled={waiting || !result.data?.valores.length}
        onChange={event => {
          const choice = result.data?.valores.find(member => member.valor === event.target.value)
          if (choice) onSelect({ nivel: level, ...choice })
        }}>
        <option value="">{waiting ? 'Cargando valores…' : result.data?.valores.length ? 'Selecciona un valor' : 'Sin valores'}</option>
        {result.data?.valores.map(member => <option key={member.valor} value={member.valor}>{member.etiqueta}</option>)}
      </select>
    </label>
    {result.error && <div role="alert" className="da-small-error">No se pudieron cargar los valores.
      <button type="button" className="da-link-button" onClick={result.refresh}>Reintentar</button>
    </div>}
    {(page > 1 || result.data?.hay_mas) && <div className="da-page-control">
      <span>Página {page}</span>
      <button aria-label="Valores anteriores" type="button" disabled={waiting || page === 1}
        onClick={() => setPage(page - 1)}><ChevronLeft size={16} /></button>
      <button aria-label="Valores siguientes" type="button" disabled={waiting || !result.data?.hay_mas}
        onClick={() => setPage(page + 1)}><ChevronRight size={16} /></button>
    </div>}
  </div>
}

function Sources({ metric }: { metric: Metric }) {
  const sources = [FORM_METADATA.FR02, FORM_METADATA.FR03]
  return <footer className="da-source">
    <p><strong>Fuente</strong> Datamart · HechoSesiones, a partir de FR02 y FR03.</p>
    <details>
      <summary>Fórmula y referencias</summary>
      <p><strong>{metric.label}.</strong> {metric.formula}</p>
      <p>El CDR inicial es el primer CDR válido registrado para el paciente.</p>
      <p>Al abrir el análisis por música, el peso de cada participación se reparte según las reproducciones registradas.
        Por eso algunas bases pueden ser fraccionarias.</p>
      <ul>{sources.map(form => <li key={form.code}>
        <strong>{form.code} · {form.shortName}</strong>
        {form.sources.map(ref => <a key={ref.doiUrl} href={ref.doiUrl} target="_blank" rel="noreferrer"
          title={ref.apa}>{ref.doiLabel}</a>)}
      </li>)}</ul>
    </details>
  </footer>
}

function ActiveFilters({ filters, onRemove }: { filters: AnalysisFilter[]; onRemove: (level: Level) => void }) {
  if (!filters.length) return null
  return <ul className="da-filter-chips" aria-label="Filtros activos">
    {filters.map(filter => <li key={filter.nivel}>
      <span><small>{levelLabels[filter.nivel]}</small><strong>{filter.etiqueta}</strong></span>
      <button type="button" aria-label={'Quitar filtro de ' + levelLabels[filter.nivel]}
        onClick={() => onRemove(filter.nivel)}><X size={14} /></button>
    </li>)}
  </ul>
}

function SessionsSheet({ onExpand }: { onExpand: (trigger: HTMLButtonElement) => void }) {
  const [scope, setScope] = useState(initialScope)
  const [rowLevel, setRowLevel] = useState<Level>('genero')
  const [columnLevel, setColumnLevel] = useState<ColumnLevel>('cdr')
  const [metric, setMetric] = useState(metrics[0])
  const [filterLevel, setFilterLevel] = useState<Level | ''>('')
  const [rowPage, setRowPage] = useState(1)
  const [columnPage, setColumnPage] = useState(1)
  const [mobilePanel, setMobilePanel] = useState<'filters' | 'settings' | null>(null)

  const resetPages = useCallback(() => { setRowPage(1); setColumnPage(1) }, [])
  const updateScope = (change: Partial<Scope>) => {
    setScope(previous => ({ ...previous, ...change }))
    resetPages()
  }
  const addFilters = useCallback((selected: AnalysisFilter[]) => {
    setScope(previous => ({
      ...previous, filters: [...previous.filters.filter(filter => !selected.some(item => item.nivel === filter.nivel)), ...selected],
    }))
    resetPages()
  }, [resetPages])
  const pickCell = useCallback((row: Member, column: Member) => {
    const selected = [{ ...row, nivel: rowLevel }]
    if (columnLevel !== 'ninguna') selected.push({ ...column, nivel: columnLevel })
    addFilters(selected)
  }, [rowLevel, columnLevel, addFilters])
  const reset = () => {
    setScope(initialScope)
    setRowLevel('genero')
    setColumnLevel('cdr')
    setMetric(metrics[0])
    setFilterLevel('')
    resetPages()
  }

  const validPeriod = Boolean(scope.desde && scope.hasta && scope.desde <= scope.hasta)
  const params = scopeParams(scope)
  params.set('filas', rowLevel)
  params.set('columnas', columnLevel)
  params.set('pagina_filas', String(rowPage))
  params.set('pagina_columnas', String(columnPage))
  const result = useOperationQuery<Analysis>(validPeriod ? basePath + '?' + params : null)
  const changeRows = (level: Level) => { setRowLevel(level); resetPages() }
  const changeColumns = (level: ColumnLevel) => { setColumnLevel(level); resetPages() }
  const rowDrill = drillLevels[rowLevel]
  const columnDrill = columnLevel === 'ninguna' ? undefined : drillLevels[columnLevel]
  const axisTitle = columnLevel === 'ninguna' ? levelLabels[rowLevel] : levelLabels[rowLevel] + ' × ' + levelLabels[columnLevel]
  const removeFilter = (level: Level) => updateScope({ filters: scope.filters.filter(filter => filter.nivel !== level) })
  const resultBody = <>
    {!validPeriod && <p role="alert" className="da-status">Selecciona dos fechas en orden para consultar el periodo.</p>}
    {result.loading && <div className="da-loading" role="status">
      <span>Consultando sesiones en el Datamart…</span>
      <div /><div /><div />
    </div>}
    {result.error && <div className="da-status" role="alert">{result.error}
      <button type="button" className="da-link-button" onClick={result.refresh}>Reintentar</button>
    </div>}
    {result.data && <SessionAnalysisResults data={result.data} metric={metric} rowLevel={rowLevel}
      columnLevel={columnLevel} onPick={pickCell} rowPage={rowPage} columnPage={columnPage}
      onRowPage={setRowPage} onColumnPage={setColumnPage} />}
    <Sources metric={metric} />
  </>

  return <div className="da-workspace">
    <aside className="da-sidebar da-filters" aria-label="Filtros del análisis">
      <h2><Filter size={17} /> Filtros</h2>
      <button type="button" className="da-side-toggle" aria-controls="da-filter-controls" aria-expanded={mobilePanel === 'filters'}
        onClick={() => setMobilePanel(mobilePanel === 'filters' ? null : 'filters')}>
        <Filter size={17} /> Filtros{scope.filters.length ? ' (' + scope.filters.length + ')' : ''}<ChevronDown size={16} />
      </button>
      <div id="da-filter-controls" className="da-sidebar-controls" data-open={mobilePanel === 'filters'}>
        <label>Escenario
          <select value={scope.escenario} onChange={event => updateScope({ escenario: event.target.value as Scope['escenario'] })}>
            <option value="HIBRIDO">{scenarioLabels.HIBRIDO}</option>
            <option value="SINTETICO_IA">{scenarioLabels.SINTETICO_IA}</option>
            <option value="AMBOS">Ambos escenarios</option>
          </select>
        </label>
        {scope.escenario === 'AMBOS' && <p className="da-note da-scenario-note">
          La vista combina los dos escenarios. Elige Escenario en filas o columnas para verlos por separado.
        </p>}
        <label>Población
          <select value={scope.poblacion} onChange={event => updateScope({ poblacion: event.target.value as Scope['poblacion'] })}>
            {Object.entries(populationLabels).map(([value, label]) => <option key={value} value={value}>{label}</option>)}
          </select>
        </label>
        <div className="da-dates">
          <label>Desde<input type="date" value={scope.desde} max={scope.hasta} required
            onChange={event => updateScope({ desde: event.target.value })} /></label>
          <label>Hasta<input type="date" value={scope.hasta} min={scope.desde} required
            onChange={event => updateScope({ hasta: event.target.value })} /></label>
        </div>
        <div className="da-filter-section">
          <label>Añadir filtro
            <select value={filterLevel} disabled={!validPeriod} onChange={event => setFilterLevel(event.target.value as Level | '')}>
              <option value="">Seleccionar nivel</option>
              <LevelOptions />
            </select>
          </label>
          {filterLevel && validPeriod && <FilterValues key={filterLevel} level={filterLevel} scope={scope}
            onSelect={filter => { addFilters([filter]); setFilterLevel('') }} />}
          <ActiveFilters filters={scope.filters} onRemove={removeFilter} />
        </div>
        <button type="button" className="da-link-button da-reset" onClick={reset}><RotateCcw size={15} /> Restablecer vista</button>
      </div>
    </aside>

    <aside className="da-sidebar da-settings" aria-label="Configuración del cruce">
      <h2><SlidersHorizontal size={17} /> Configurar cruce</h2>
      <button type="button" className="da-side-toggle" aria-controls="da-axis-controls" aria-expanded={mobilePanel === 'settings'}
        onClick={() => setMobilePanel(mobilePanel === 'settings' ? null : 'settings')}>
        <SlidersHorizontal size={17} /> Configurar cruce<ChevronDown size={16} />
      </button>
      <div id="da-axis-controls" className="da-sidebar-controls" data-open={mobilePanel === 'settings'}>
        <label>Medida
          <select aria-label="Medida" value={metric.id} onChange={event => setMetric(metrics.find(item => item.id === event.target.value) ?? metrics[0])}>
            {metrics.map(item => <option key={item.id} value={item.id}>{item.id.split('_')[0]} · {item.label}</option>)}
          </select>
        </label>
        <label>Filas
          <select aria-label="Filas" value={rowLevel} onChange={event => changeRows(event.target.value as Level)}>
            <LevelOptions disabled={columnLevel} />
          </select>
        </label>
        {rowDrill && rowDrill !== columnLevel && <button type="button" className="da-link-button da-drill"
          onClick={() => changeRows(rowDrill)}><ArrowDownToDot size={15} /> Bajar a {levelLabels[rowDrill].toLowerCase()}</button>}
        <label>Columnas
          <select aria-label="Columnas" value={columnLevel} onChange={event => changeColumns(event.target.value as ColumnLevel)}>
            <option value="ninguna">Sin segundo nivel</option>
            <LevelOptions disabled={rowLevel} />
          </select>
        </label>
        {columnDrill && columnDrill !== rowLevel && <button type="button" className="da-link-button da-drill"
          onClick={() => changeColumns(columnDrill)}><ArrowDownToDot size={15} /> Bajar a {levelLabels[columnDrill].toLowerCase()}</button>}
        <p className="da-note">Elige los niveles para agrupar las participaciones. Pulsa un resultado para usarlo como filtro.</p>
      </div>
    </aside>

    <section className="da-results" aria-busy={result.loading} aria-labelledby="da-result-title">
      <header className="da-result-heading">
        <div>
          <h2 id="da-result-title">{metric.label}</h2>
          <p>{axisTitle}</p>
        </div>
        <button type="button" className="da-view-toggle da-expand-trigger" aria-label="Ampliar análisis" aria-haspopup="dialog"
          onClick={event => onExpand(event.currentTarget)}><Maximize2 size={16} /> <span>Ampliar</span></button>
      </header>
      {resultBody}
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
        <button type="button" className="da-view-toggle" aria-label="Salir de la vista ampliada"
          onClick={() => dialog.current?.close()}><Minimize2 size={16} /> <span>Reducir</span></button>
      </header>
      <div ref={expandedSlot} className="da-expanded-body" />
    </dialog>
    {createPortal(content, workspace)}
  </div>
}
