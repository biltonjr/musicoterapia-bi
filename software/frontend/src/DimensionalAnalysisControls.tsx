import { useEffect, useId, useState } from 'react'
import { ChevronDown, ChevronLeft, ChevronRight, Plus, RotateCcw, X } from 'lucide-react'
import { scopeParams } from './dimensionalScope'
import type { Catalog, ControlGroup, Member, Period, Scope } from './dimensionalScope'
import { useOperationQuery } from './operations'

export function useDimensionalQuery<T>(url: string | null) {
  const [settled, setSettled] = useState(url)
  useEffect(() => {
    const timer = window.setTimeout(() => setSettled(url), 180)
    return () => window.clearTimeout(timer)
  }, [url])

  const query = useOperationQuery<T>(url === settled ? url : null)
  return url && url !== settled ? { ...query, loading: true } : query
}

const quickChoices: Partial<Record<string, { all: string; options: Member[] }>> = {
  escenario: { all: 'Ambos escenarios', options: [
    { valor: 'HIBRIDO', etiqueta: 'Híbrido' }, { valor: 'SINTETICO_IA', etiqueta: 'Sintético IA' },
  ] },
  inclusion: { all: 'Todos los pacientes', options: [
    { valor: 'Incluido', etiqueta: 'Pacientes elegibles' }, { valor: 'Excluido', etiqueta: 'Pacientes excluidos' },
  ] },
  modalidad: { all: 'Todas', options: [
    { valor: 'Individual', etiqueta: 'Individual' }, { valor: 'Grupal', etiqueta: 'Grupal' },
  ] },
  turno: { all: 'Todos', options: [
    { valor: 'MANANA', etiqueta: 'Mañana' }, { valor: 'TARDE', etiqueta: 'Tarde' }, { valor: 'NOCHE', etiqueta: 'Noche' },
  ] },
}

function catalogUrl<L extends string>(prefix: string, scope: Scope<L>, level: L, search = '', page = 1) {
  const params = scopeParams(scope, level)
  params.set('nivel', level)
  if (search) params.set('buscar', search)
  if (page > 1) params.set('pagina', String(page))
  return prefix + params
}

function QuickControl({ level, label, url, selected, onChange, config }: {
  level: string; label: string; url: string | null; selected: Member[]
  onChange: (values: Member[]) => void; config: NonNullable<typeof quickChoices[string]>
}) {
  const result = useDimensionalQuery<Catalog>(url)
  const current = selected[0]?.valor ?? ''
  const availability = new Map(result.data?.valores.map(choice => [choice.valor, choice.disponible]))
  const options = [{ valor: '', etiqueta: config.all }, ...config.options]
  const isDisabled = (value: string) => Boolean(value && value !== current && availability.get(value) !== true)
  const select = (choice: Member) => onChange(choice.valor ? [choice] : [])

  return <>
    {level === 'modalidad' || level === 'turno' ? <div className="da-segments" role="group" aria-label={label} aria-busy={result.loading}>
      {options.map(choice => <button type="button" key={choice.valor} aria-pressed={current === choice.valor}
        disabled={isDisabled(choice.valor)} onClick={() => select(choice)}>{choice.etiqueta}</button>)}
    </div> : <select className="da-input" aria-label={label} value={current} aria-busy={result.loading}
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

function ListControl<L extends string>({ level, label, prefix, scope, selected, ready, open, searchable, onToggle, onChange }: {
  level: L; label: string; prefix: string; scope: Scope<L>; selected: Member[]; ready: boolean; open: boolean; searchable: boolean
  onToggle: () => void; onChange: (values: Member[]) => void
}) {
  const [search, setSearch] = useState('')
  const [page, setPage] = useState(1)
  const optionsId = useId()
  const result = useDimensionalQuery<Catalog>(open && ready ? catalogUrl(prefix, scope, level, search.trim(), page) : null)
  const selection = new Set(selected.map(member => member.valor))
  const toggle = (choice: Member) => onChange(selection.has(choice.valor)
    ? selected.filter(member => member.valor !== choice.valor) : [...selected, choice])

  return <>
    <button type="button" className="da-input da-picker-trigger" aria-label={label + ', ' +
      (selected.length ? selected.map(item => item.etiqueta).join(', ') : 'todos los valores')}
      aria-expanded={open} aria-controls={optionsId} onClick={onToggle}>
      <span>{selected.length === 1 ? selected[0].etiqueta : selected.length ? selected.length + ' seleccionados' : 'Todos los valores'}</span>
      <ChevronDown size={16} />
    </button>
    {open && <div className="da-picker-options" id={optionsId}>
      {!!selected.length && <div className="da-selection-list">
        {selected.map(member => <button type="button" key={member.valor} onClick={() => toggle(member)}
          aria-label={'Quitar ' + member.etiqueta + ' de ' + label}>
          <span>{member.etiqueta}</span><X size={13} />
        </button>)}
        <button type="button" className="da-inline-action" onClick={() => onChange([])}>Limpiar selección</button>
      </div>}
      {searchable && <input type="search" className="da-input" value={search} maxLength={120}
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

type ControlsProps<L extends string> = {
  controls: readonly (L | 'periodo')[]
  groups: readonly ControlGroup<L>[]
  catalogPrefix: string
  searchLevels: ReadonlySet<L>
  period: Period
  scope: Scope<L>
  ready: boolean
  pinned: ReadonlyMap<L, Member>
  onPeriod: (period: Period) => void
  onSelection: (level: L, members: Member[]) => void
  onAdd: (control: L | 'periodo') => void
  onRemove: (control: L | 'periodo') => void
  onMove: (position: number, direction: -1 | 1) => void
  onReset: () => void
}

export default function DimensionalAnalysisControls<L extends string>({ controls, groups, catalogPrefix, searchLevels, period, scope, ready, pinned,
  onPeriod, onSelection, onAdd, onRemove, onMove, onReset }: ControlsProps<L>) {
  const [open, setOpen] = useState<L | null>(null)
  const labels = new Map(groups.flatMap(group => group.levels))
  return <section className="da-controls-panel" aria-label="Controles del análisis">
    <div className="da-controls-heading">
      <h2>Controles</h2>
      <div className="da-controls-actions">
        <label className="da-add-control">
          <Plus size={16} />
          <select className="da-input" aria-label="Añadir control" value="" onChange={event => {
            const control = event.target.value as L | 'periodo'
            if (control) onAdd(control)
          }}>
            <option value="">Añadir control</option>
            {groups.map(group => {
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
        const label = labels.get(control) ?? control
        const fixed = control === 'periodo' ? undefined : pinned.get(control as L)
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
            : quick ? <QuickControl level={control as L} label={label} selected={selected} config={quick}
              url={ready ? catalogUrl(catalogPrefix, scope, control as L) : null}
              onChange={members => onSelection(control as L, members)} />
              : <ListControl level={control as L} label={label} prefix={catalogPrefix} scope={scope} ready={ready} selected={selected}
                searchable={searchLevels.has(control as L)} open={open === control}
                onToggle={() => setOpen(open === control ? null : control as L)}
                onChange={members => onSelection(control as L, members)} />}
        </section>
      })}
      {!controls.length && <p className="da-control-note">Añade un control para acotar la consulta.</p>}
    </div>
  </section>
}
