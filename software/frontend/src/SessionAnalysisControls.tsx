import { useEffect, useState } from 'react'
import { ChevronDown, ChevronLeft, ChevronRight, Plus, RotateCcw, X } from 'lucide-react'
import { controlLabels, cutControls, scopeParams, sessionDimensions } from './sessionAnalysis'
import type { Catalog, Control, FilterLevel, Member, Period, Scope } from './sessionAnalysis'
import { useOperationQuery } from './operations'

export const sessionsPath = '/api/analisis-dimensionales/sesiones'

export function useSessionQuery<T>(url: string | null) {
  const [settled, setSettled] = useState(url)
  useEffect(() => {
    const timer = window.setTimeout(() => setSettled(url), 180)
    return () => window.clearTimeout(timer)
  }, [url])

  const query = useOperationQuery<T>(url === settled ? url : null)
  return url && url !== settled ? { ...query, loading: true } : query
}

const quickChoices: Partial<Record<FilterLevel, { all: string; options: Member[] }>> = {
  escenario: { all: 'Ambos escenarios', options: [
    { valor: 'HIBRIDO', etiqueta: 'Híbrido' }, { valor: 'SINTETICO_IA', etiqueta: 'Sintético IA' },
  ] },
  inclusion: { all: 'Todos los pacientes', options: [
    { valor: 'Incluido', etiqueta: 'Pacientes elegibles' }, { valor: 'Excluido', etiqueta: 'Pacientes excluidos' },
  ] },
  modalidad: { all: 'Todas', options: [
    { valor: 'Individual', etiqueta: 'Individual' }, { valor: 'Grupal', etiqueta: 'Grupal' },
  ] },
}

const searchable = new Set<FilterLevel>(['paciente', 'edad', 'fecha', 'mes', 'pista', 'lista', 'artista', 'genero', 'responsable'])
const controlGroups = [{ label: 'Filtros del corte', levels: cutControls }, ...sessionDimensions]

function catalogUrl(scope: Scope, level: FilterLevel, search = '', page = 1) {
  const params = scopeParams(scope, level)
  params.set('nivel', level)
  params.set('catalogo', 'true')
  if (search) params.set('buscar', search)
  if (page > 1) params.set('pagina', String(page))
  return sessionsPath + '/valores?' + params
}

function QuickControl({ level, scope, selected, ready, onChange, config }: {
  level: FilterLevel; scope: Scope; selected: Member[]; ready: boolean
  onChange: (values: Member[]) => void; config: NonNullable<typeof quickChoices[FilterLevel]>
}) {
  const result = useSessionQuery<Catalog>(ready ? catalogUrl(scope, level) : null)
  const current = selected[0]?.valor ?? ''
  const availability = new Map(result.data?.valores.map(choice => [choice.valor, choice.disponible]))
  const options = [{ valor: '', etiqueta: config.all }, ...config.options]
  const isDisabled = (value: string) => Boolean(value && value !== current && availability.get(value) !== true)
  const select = (choice: Member) => onChange(choice.valor ? [choice] : [])

  return <>
    {level === 'modalidad' ? <div className="da-segments" role="group" aria-label={controlLabels[level]} aria-busy={result.loading}>
      {options.map(choice => <button type="button" key={choice.valor} aria-pressed={current === choice.valor}
        disabled={isDisabled(choice.valor)} onClick={() => select(choice)}>{choice.etiqueta}</button>)}
    </div> : <select className="da-input" aria-label={controlLabels[level]} value={current} aria-busy={result.loading}
      onChange={event => {
        const choice = options.find(option => option.valor === event.target.value)
        if (choice) select(choice)
      }}>
      {options.map(choice => <option key={choice.valor} value={choice.valor} disabled={isDisabled(choice.valor)}>
        {choice.etiqueta}{availability.get(choice.valor) === false ? ' · Sin datos' : ''}
      </option>)}
    </select>}
    {result.error && <button type="button" className="da-inline-action" onClick={result.refresh}>
      Reintentar disponibilidad
    </button>}
  </>
}

function ListControl({ level, scope, selected, ready, open, onToggle, onChange }: {
  level: FilterLevel; scope: Scope; selected: Member[]; ready: boolean; open: boolean
  onToggle: () => void; onChange: (values: Member[]) => void
}) {
  const [search, setSearch] = useState('')
  const [page, setPage] = useState(1)
  const result = useSessionQuery<Catalog>(open && ready ? catalogUrl(scope, level, search.trim(), page) : null)
  const label = controlLabels[level]
  const selection = new Set(selected.map(member => member.valor))
  const toggle = (choice: Member) => onChange(selection.has(choice.valor)
    ? selected.filter(member => member.valor !== choice.valor) : [...selected, choice])

  return <>
    <button type="button" className="da-input da-picker-trigger" aria-label={label + ', ' +
      (selected.length ? selected.map(item => item.etiqueta).join(', ') : 'todos los valores')}
      aria-expanded={open} aria-controls={'da-options-' + level} onClick={onToggle}>
      <span>{selected.length === 1 ? selected[0].etiqueta : selected.length ? selected.length + ' seleccionados' : 'Todos los valores'}</span>
      <ChevronDown size={16} />
    </button>
    {open && <div className="da-picker-options" id={'da-options-' + level}>
      {!!selected.length && <div className="da-selection-list">
        {selected.map(member => <button type="button" key={member.valor} onClick={() => toggle(member)}
          aria-label={'Quitar ' + member.etiqueta + ' de ' + label}>
          <span>{member.etiqueta}</span><X size={13} />
        </button>)}
        <button type="button" className="da-inline-action" onClick={() => onChange([])}>Limpiar selección</button>
      </div>}
      {searchable.has(level) && <input type="search" className="da-input" value={search} maxLength={120}
        aria-label={'Buscar en ' + label} placeholder="Buscar valor"
        onChange={event => { setSearch(event.target.value); setPage(1) }} />}
      {!ready && <p className="da-control-note">Completa el periodo para consultar valores.</p>}
      {result.loading && <p className="da-control-note" role="status">Cargando opciones…</p>}
      {result.error && <p className="da-control-note" role="alert">No se pudieron cargar las opciones.{' '}
        <button type="button" className="da-inline-action" onClick={result.refresh}>Reintentar</button>
      </p>}
      {result.data && (result.data.valores.length ? <ul className="da-choice-list" aria-label={'Opciones de ' + label}>
        {result.data.valores.map(choice => <li key={choice.valor}>
          <label>
            <input type="checkbox" checked={selection.has(choice.valor)}
              disabled={!choice.disponible && !selection.has(choice.valor)} onChange={() => toggle(choice)} />
            <span>{choice.etiqueta}</span>
            {!choice.disponible && <small>Sin datos</small>}
          </label>
        </li>)}
      </ul> : <p className="da-control-note">No hay coincidencias.</p>)}
      {(page > 1 || result.data?.hay_mas) && <div className="da-page-control">
        <span>Página {page}</span>
        <button type="button" aria-label="Valores anteriores" disabled={page === 1 || result.loading}
          onClick={() => setPage(page - 1)}><ChevronLeft size={15} /></button>
        <button type="button" aria-label="Valores siguientes" disabled={!result.data?.hay_mas}
          onClick={() => setPage(page + 1)}><ChevronRight size={15} /></button>
      </div>}
    </div>}
  </>
}

type ControlsProps = {
  controls: Control[]
  period: Period
  scope: Scope
  ready: boolean
  pinned: ReadonlyMap<FilterLevel, Member>
  onPeriod: (period: Period) => void
  onSelection: (level: FilterLevel, members: Member[]) => void
  onAdd: (control: Control) => void
  onRemove: (control: Control) => void
  onMove: (position: number, direction: -1 | 1) => void
  onReset: () => void
}

export default function SessionAnalysisControls({ controls, period, scope, ready, pinned,
  onPeriod, onSelection, onAdd, onRemove, onMove, onReset }: ControlsProps) {
  const [open, setOpen] = useState<FilterLevel | null>(null)
  return <section className="da-controls-panel" aria-label="Controles del análisis">
    <div className="da-controls-heading">
      <h2>Controles</h2>
      <div className="da-controls-actions">
        <label className="da-add-control">
          <Plus size={16} />
          <select className="da-input" aria-label="Añadir control" value="" onChange={event => {
            const control = event.target.value as Control
            if (control) onAdd(control)
          }}>
            <option value="">Añadir control</option>
            {controlGroups.map(group => {
              const available = group.levels.filter(([level]) => !controls.includes(level))
              return available.length > 0 && <optgroup key={group.label} label={group.label}>
                {available.map(([level, label]) => <option key={level} value={level}>{label}</option>)}
              </optgroup>
            })}
          </select>
        </label>
        <button type="button" className="da-action" onClick={() => { setOpen(null); onReset() }}>
          <RotateCcw size={15} /> Restablecer
        </button>
      </div>
    </div>
    <div className="da-controls">
      {controls.map((control, position) => {
        const label = controlLabels[control]
        const fixed = control === 'periodo' ? undefined : pinned.get(control)
        const selected = scope.filters.filter(item => item.nivel === control)
        const quick = control === 'periodo' ? undefined : quickChoices[control]

        return <section key={control} className={'da-control da-control-' + control} aria-label={'Control de ' + label}>
          <header>
            <h3>{label}</h3>
            <div className="da-control-tools">
              <button type="button" title="Mover a la izquierda" aria-label={'Mover ' + label + ' a la izquierda'}
                disabled={position === 0} onClick={() => onMove(position, -1)}><ChevronLeft size={15} /></button>
              <button type="button" title="Mover a la derecha" aria-label={'Mover ' + label + ' a la derecha'}
                disabled={position === controls.length - 1} onClick={() => onMove(position, 1)}><ChevronRight size={15} /></button>
              <button type="button" title="Quitar control" aria-label={'Quitar control de ' + label}
                onClick={() => { if (control === open) setOpen(null); onRemove(control) }}><X size={15} /></button>
            </div>
          </header>
          {control === 'periodo' ? <div className="da-period">
            <label>Desde<input type="date" className="da-input" value={period.desde} max={period.hasta}
              onChange={event => onPeriod({ ...period, desde: event.target.value })} /></label>
            <label>Hasta<input type="date" className="da-input" value={period.hasta} min={period.desde}
              onChange={event => onPeriod({ ...period, hasta: event.target.value })} /></label>
          </div> : fixed ? <p className="da-control-note">Desglose en <strong>{fixed.etiqueta}</strong></p>
            : quick ? <QuickControl level={control} scope={scope} ready={ready} selected={selected} config={quick}
              onChange={members => onSelection(control, members)} />
              : <ListControl level={control} scope={scope} ready={ready} selected={selected} open={open === control}
                onToggle={() => setOpen(open === control ? null : control)}
                onChange={members => onSelection(control, members)} />}
        </section>
      })}
      {!controls.length && <p className="da-control-note">Añade un control para acotar la consulta.</p>}
    </div>
  </section>
}
