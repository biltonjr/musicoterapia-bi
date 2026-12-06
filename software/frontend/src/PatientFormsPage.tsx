import { useEffect, useMemo, useRef, useState } from 'react'
import { Activity, BookOpen, Brain, CalendarDays, ClipboardList, Database, ExternalLink, FileText, Lock, Music2, Quote, Sparkles, X } from 'lucide-react'
import type { LucideIcon } from 'lucide-react'
import { useAppContext, usePageAIContext } from './AppContext'
import { useSession } from './Auth'
import { ALZHEIMER_LEVELS, FORM_METADATA, getAlzheimerLevelInfo } from './metadata'
import type { AlzheimerLevel, FormCode } from './metadata'
import { displayDateTime, scenarioLabels, useOperationQuery } from './operations'
import type { Scenario } from './operations'

type PatientRow = {
  id_paciente: number
  codigo_paciente: string
  escenario: Scenario
  sexo: string | null
  estado_seguimiento?: string | null
  fecha_ingreso_programa: string
  fecha_salida_programa: string | null
  cdr_inicial?: string | null
  cdr_ultimo?: string | null
  nivel_alzheimer_codigo?: string
  nivel_alzheimer_etiqueta?: string
}

type AlzheimerProfile = {
  nivel_codigo: string
  nivel_etiqueta: string
  cdr_inicial: string | null
  cdr_inicial_etiqueta: string
  cdr_inicial_fecha: string | null
  cdr_ultimo: string | null
  cdr_ultimo_etiqueta: string
  cdr_ultimo_fecha: string | null
  total_mediciones_cdr: number
  evolucion_cdr: 'ESTABLE' | 'PROGRESION' | 'MEJORA' | 'UNICA_MEDICION' | 'SIN_DATOS'
  criterio_inclusion_cdr: boolean
  estado_cognitivo: string | null
  nombre_diagnostico: string | null
  tiene_diagnostico_alzheimer: boolean | null
  papel_alzheimer_en_diagnostico: string | null
  mmse_ultimo: number | null
  mmse_ultimo_fecha: string | null
  mmse_categoria: string | null
}

type PatientPage = {
  pacientes: PatientRow[]
  pagina: number
  tamano_pagina: number
  total: number
  total_paginas: number
  hay_mas: boolean
}

type FormSummaryItem = {
  codigo: FormCode
  nombre: string
  origen: string
  registros: number
  restringido: boolean
  solo_preferencias?: boolean
}

type SummaryResponse = {
  fuente: string
  paciente: PatientRow
  perfil_alzheimer?: AlzheimerProfile | null
  formularios: FormSummaryItem[]
}

type FormDetailResponse = {
  codigo: FormCode
  nombre: string
  origen: string
  paciente: PatientRow
  total: number
  pagina: number
  tamano_pagina: number
  total_paginas: number
  hay_mas: boolean
  solo_preferencias?: boolean
  preferencias_musicales?: { preferencias: string | null; musica_a_evitar: string | null } | null
  registrador?: string | null
  perfil_genetico?: { genotipo_apoe: string | null; cantidad_alelos_apoe_e4: number | null } | null
  resumen_paciente?: {
    semanas_intervencion: number
    semanas_cumplen: number
    semanas_no_cumplen: number
    tasa_adherencia: number | null
  }
  registros: Record<string, any>[]
}

type FormGroup = 'visitas' | 'sesiones' | 'evaluaciones' | 'agitacion'

const FORM_GROUP_ORDER: FormGroup[] = ['visitas', 'sesiones', 'evaluaciones', 'agitacion']
const FORM_GROUPS: Record<FormGroup, { label: string; codes: FormCode[]; Icon: LucideIcon }> = {
  visitas: { label: 'Visitas', codes: ['FR01'], Icon: CalendarDays },
  sesiones: { label: 'Sesiones', codes: ['FR02', 'FR03', 'FR04'], Icon: Music2 },
  evaluaciones: { label: 'Evaluaciones', codes: ['FR05', 'FR06', 'FR07'], Icon: ClipboardList },
  agitacion: { label: 'Agitación', codes: ['FR08'], Icon: Activity },
}

const integer = new Intl.NumberFormat('es-PE')
const decimal = new Intl.NumberFormat('es-PE', { minimumFractionDigits: 2, maximumFractionDigits: 2 })

function prettyEnum(value: string | null | undefined) {
  if (!value) return '—'
  const words = value.toLowerCase().replaceAll('_', ' ')
  return words[0].toUpperCase() + words.slice(1)
}

function fmtDuration(seconds: number | null | undefined) {
  if (seconds === null || seconds === undefined) return '—'
  const mins = Math.floor(seconds / 60)
  const secs = Math.abs(seconds % 60)
  return `${mins} min ${String(secs).padStart(2, '0')} s`
}

function DemoFormProvenance({ code }: { code: FormCode }) {
  const meta = FORM_METADATA[code]
  return <section className="demo-form-card" aria-label={`Modo demostración ${code}`}>
    <h3><BookOpen size={15} /> Modo demostración · Origen y adaptación de {meta.code} ({meta.name})</h3>
    <div className="demo-form-grid">
      <div className="demo-form-section">
        <strong>Descripción del formulario</strong>
        <p>{meta.description}</p>
      </div>
      <div className="demo-form-section">
        <strong><Quote size={12} style={{ verticalAlign: '-2px', marginRight: 4 }} />Cita textual de la fuente original</strong>
        <blockquote className="demo-quote-block">
          {meta.verbatimQuote}
          <span className="demo-quote-loc">— {meta.quoteLocation}</span>
        </blockquote>
      </div>
      <div className="demo-form-section">
        <strong>De dónde y cómo se adaptó este texto para crear el formulario</strong>
        <p>{meta.adaptationNote}</p>
        <p style={{ marginTop: 6, fontSize: 11, color: '#6b4e17' }}>
          <strong>Tablas OLTP consultadas:</strong> <code>{meta.oltpSource}</code>
        </p>
      </div>
      <div className="demo-form-section">
        <strong>Fuente(s) y enlace DOI</strong>
        <ol className="demo-refs-list">
          {meta.sources.map(src => (
            <li key={src.doiUrl}>
              <span>{src.apa}</span>
              <a href={src.doiUrl} target="_blank" rel="noreferrer">
                {src.doiLabel} <ExternalLink size={11} style={{ verticalAlign: '-1px' }} />
              </a>
            </li>
          ))}
        </ol>
      </div>
    </div>
  </section>
}

function RenderFR01Preferences({ preferences }: { preferences: FormDetailResponse['preferencias_musicales'] }) {
  if (!preferences) return <p className="operation-help">Este paciente no registra preferencias musicales.</p>

  return <dl className="operation-summary">
    <div><dt>Preferencias</dt><dd>{preferences.preferencias ?? '—'}</dd></div>
    <div><dt>Música a evitar</dt><dd>{preferences.musica_a_evitar ?? '—'}</dd></div>
  </dl>
}

function RenderFR01({ data }: { data: FormDetailResponse }) {
  const [activeVisitIndex, setActiveVisitIndex] = useState(0)
  const p = data.paciente
  const gen = data.perfil_genetico
  const visit = data.registros[activeVisitIndex]

  useEffect(() => setActiveVisitIndex(0), [data.paciente.id_paciente, data.pagina])

  return <div className="operation-stack">
    <div className="form-record-card">
      <div className="form-record-head">
        <strong>Identificación y programa</strong>
        <span className="tag-pill">{scenarioLabels[p.escenario]}</span>
      </div>
      <dl className="operation-summary">
        <div><dt>Código seudonimizado</dt><dd>{p.codigo_paciente}</dd></div>
        <div><dt>Sexo</dt><dd>{prettyEnum(p.sexo)}</dd></div>
        <div><dt>Estado de seguimiento</dt><dd>{prettyEnum(p.estado_seguimiento)}</dd></div>
        <div><dt>Ingreso al programa</dt><dd>{p.fecha_ingreso_programa}</dd></div>
        <div><dt>Salida del programa</dt><dd>{p.fecha_salida_programa ?? '—'}</dd></div>
        <div><dt>Registrador</dt><dd>{data.registrador ?? '—'}</dd></div>
        <div><dt>Genotipo APOE</dt><dd>{gen?.genotipo_apoe ?? 'No consta'}</dd></div>
        <div><dt>Alelos APOE ε4</dt><dd>{gen?.cantidad_alelos_apoe_e4 ?? 'No consta'}</dd></div>
      </dl>
    </div>

    {data.registros.length === 0 ? (
      <p className="operation-help">Este paciente no registra visitas clínicas en el OLTP.</p>
    ) : <>
      <div className="visit-tabs" role="tablist" aria-label="Visitas clínicas del paciente">
        {data.registros.map((visit, index) => (
          <button key={visit.id_visita_clinica} type="button" role="tab"
            id={`visit-tab-${visit.id_visita_clinica}`}
            aria-controls={`visit-panel-${visit.id_visita_clinica}`}
            aria-selected={activeVisitIndex === index}
            className={'visit-tab' + (activeVisitIndex === index ? ' active' : '')}
            onClick={() => setActiveVisitIndex(index)}>
            <span>Visita #{visit.numero_visita}</span><small>{visit.fecha_visita}</small>
          </button>
        ))}
      </div>
      {visit && <article className="form-record-card visit-panel" role="tabpanel" tabIndex={0}
        id={`visit-panel-${visit.id_visita_clinica}`}
        aria-labelledby={`visit-tab-${visit.id_visita_clinica}`} key={visit.id_visita_clinica}>
        <div className="form-record-head">
          <strong>Visita #{visit.numero_visita} · {visit.fecha_visita}</strong>
          <span className="tag-pill">{visit.nombre_centro_atencion ?? visit.codigo_centro_atencion ?? 'Centro no registrado'}</span>
        </div>
        <dl className="operation-summary">
          <div><dt>Edad en visita</dt><dd>{visit.edad_paciente_en_visita ?? '—'}</dd></div>
          <div><dt>Años de educación</dt><dd>{visit.anios_educacion_completados ?? '—'}</dd></div>
          <div><dt>Estado civil</dt><dd>{prettyEnum(visit.estado_civil)}</dd></div>
          <div><dt>Tipo de residencia</dt><dd>{prettyEnum(visit.tipo_residencia)}</dd></div>
          <div><dt>Registrador visita</dt><dd>{visit.registrador_codigo ?? '—'}</dd></div>
        </dl>
        {!!visit.diagnosticos?.length && (
          <div>
            <strong style={{ fontSize: 12, display: 'block', marginBottom: 6 }}>Diagnósticos registrados</strong>
            <div className="form-table-wrap">
              <table className="form-data-table">
                <thead><tr><th>Fecha</th><th>Diagnóstico</th><th>Estado cognitivo</th><th>Alzheimer</th><th>Papel Alzheimer</th></tr></thead>
                <tbody>{visit.diagnosticos.map((d: any, idx: number) => (
                  <tr key={idx}>
                    <td>{d.fecha_diagnostico}</td>
                    <td>{d.nombre_diagnostico ?? '—'}</td>
                    <td>{prettyEnum(d.estado_cognitivo)}</td>
                    <td>{d.tiene_diagnostico_alzheimer == null ? 'No consta' : d.tiene_diagnostico_alzheimer ? 'Sí' : 'No'}</td>
                    <td>{prettyEnum(d.papel_alzheimer_en_diagnostico)}</td>
                  </tr>
                ))}</tbody>
              </table>
            </div>
          </div>
        )}
        {!!visit.sintomas?.length && (
          <div>
            <strong style={{ fontSize: 12, display: 'block', marginBottom: 6 }}>Síntomas de la visita</strong>
            <div className="tag-list">
              {visit.sintomas.map((s: any, idx: number) => (
                <span key={idx} className={'tag-pill ' + (s.presenta_sintoma ? 'neutral' : '')}>
                  {prettyEnum(s.nombre_sintoma)}: {s.presenta_sintoma == null ? 'No consta' : s.presenta_sintoma ? 'Presente' : 'Ausente'}
                  {s.severidad_sintoma ? ` (${prettyEnum(s.severidad_sintoma)})` : ''}
                </span>
              ))}
            </div>
          </div>
        )}
        {!!visit.medicamentos?.length && (
          <div>
            <strong style={{ fontSize: 12, display: 'block', marginBottom: 6 }}>Medicamentos de la visita ({visit.medicamentos.length})</strong>
            <div className="tag-list">
              {visit.medicamentos.map((med: string) => <span className="tag-pill" key={med}>{med}</span>)}
            </div>
          </div>
        )}
      </article>}
    </>}
  </div>
}

function RenderFR02({ data }: { data: FormDetailResponse }) {
  if (!data.registros.length) return <p className="operation-help">Sin pistas musicales registradas para este paciente en el OLTP.</p>
  return <div className="form-table-wrap">
    <table className="form-data-table">
      <thead>
        <tr>
          <th>Sesión</th>
          <th>Orden</th>
          <th>Canción / Álbum</th>
          <th>Artista(s)</th>
          <th>Género(s)</th>
          <th>Año</th>
          <th>Lista</th>
          <th>Horario pista</th>
          <th>Duración</th>
          <th>Responsable</th>
        </tr>
      </thead>
      <tbody>{data.registros.map(row => (
        <tr key={row.id_exposicion_musical}>
          <td><strong>{row.codigo_sesion}</strong><br /><small>{displayDateTime(row.fecha_hora_inicio_sesion)}</small></td>
          <td>#{row.orden_reproduccion}</td>
          <td>
            <strong>{row.titulo_cancion}</strong>
            {row.nombre_album && <><br /><small>{row.nombre_album}</small></>}
            {row.tiene_letra != null && <><br /><small>{row.tiene_letra ? 'Con letra' : 'Instrumental'}</small></>}
          </td>
          <td>{row.artistas ?? '—'}</td>
          <td>{row.generos ?? '—'}</td>
          <td>{row.anio_publicacion ?? '—'}</td>
          <td>{row.nombre_lista_reproduccion ?? '—'}</td>
          <td>{displayDateTime(row.fecha_hora_inicio_cancion)}<br /><small>a {displayDateTime(row.fecha_hora_fin_cancion)}</small></td>
          <td>{fmtDuration(row.duracion_segundos)}</td>
          <td>{row.responsable_codigo}</td>
        </tr>
      ))}</tbody>
    </table>
  </div>
}

function RenderFR03({ data }: { data: FormDetailResponse }) {
  if (!data.registros.length) return <p className="operation-help">Sin registros de diario de sesión para este paciente en el OLTP.</p>
  return <div className="operation-stack">
    {data.registros.map(row => {
      const expClass = row.experiencia_sesion === 'POSITIVA' ? 'positive'
        : row.experiencia_sesion === 'NEGATIVA' ? 'negative'
          : row.experiencia_sesion === 'NEUTRA' ? 'neutral' : ''
      return <article className="form-record-card" key={row.id_participacion_sesion}>
        <div className="form-record-head">
          <strong>{row.codigo_sesion} · {displayDateTime(row.fecha_hora_inicio_sesion)}</strong>
          <div className="tag-list">
            <span className="tag-pill">{prettyEnum(row.estado_participacion)}</span>
            {row.experiencia_sesion && <span className={'tag-pill ' + expClass}>Experiencia: {prettyEnum(row.experiencia_sesion)}</span>}
          </div>
        </div>
        <dl className="operation-summary">
          <div><dt>Modalidad / Actividad</dt><dd>{prettyEnum(row.modalidad_sesion)} · {prettyEnum(row.tipo_actividad)}</dd></div>
          <div><dt>Duración efectiva</dt><dd>{fmtDuration(row.duracion_segundos)}</dd></div>
          <div><dt>Ingreso / Salida</dt><dd>{displayDateTime(row.fecha_hora_ingreso_paciente)} → {displayDateTime(row.fecha_hora_salida_paciente)}</dd></div>
          <div><dt>Efecto resto del día</dt><dd>{prettyEnum(row.efecto_resto_dia)}</dd></div>
          <div><dt>Respuesta positiva</dt><dd>{prettyEnum(row.estado_respuesta_positiva)}</dd></div>
          <div><dt>Latencia 1.ª respuesta</dt><dd>{row.minutos_hasta_primera_respuesta == null ? '—' : `${decimal.format(row.minutos_hasta_primera_respuesta)} min`}</dd></div>
          <div><dt>Agitación breve (0–16)</dt><dd>Antes: {row.puntaje_agitacion_antes ?? '—'} · Después: {row.puntaje_agitacion_despues ?? '—'}</dd></div>
          <div><dt>Responsable</dt><dd>{row.responsable_codigo}</dd></div>
        </dl>
        {row.motivo_interrupcion && <p style={{ margin: 0, fontSize: 12 }}><strong>Motivo interrupción:</strong> {row.motivo_interrupcion}</p>}
        {row.comentarios && <p style={{ margin: 0, fontSize: 12 }}><strong>Comentarios:</strong> {row.comentarios}</p>}
        {!!row.observaciones?.length && (
          <div>
            <strong style={{ fontSize: 11, color: '#536c7e', display: 'block', marginBottom: 4 }}>Observaciones conductuales clasificadas</strong>
            <div className="tag-list">
              {row.observaciones.map((obs: any) => (
                <span className="tag-pill" key={obs.id_observacion_paciente}>
                  {displayDateTime(obs.fecha_hora_observacion)} · {prettyEnum(obs.nombre_respuesta_observada ?? obs.tipo_observacion)}
                  {obs.descripcion_observacion ? `: ${obs.descripcion_observacion}` : ''}
                </span>
              ))}
            </div>
          </div>
        )}
      </article>
    })}
  </div>
}

function RenderFR04({ data }: { data: FormDetailResponse }) {
  const summary = data.resumen_paciente
  return <div className="operation-stack">
    {summary && (
      <div className="fr04-summary" style={{ marginTop: 0 }}>
        <div className="fr04-stat highlighted">
          <small>Adherencia del paciente</small>
          <strong>{summary.tasa_adherencia === null ? '—' : `${decimal.format(summary.tasa_adherencia)} %`}</strong>
        </div>
        <div className="fr04-stat"><small>Semanas en intervención</small><strong>{integer.format(summary.semanas_intervencion)}</strong></div>
        <div className="fr04-stat"><small>Semanas que cumplen</small><strong>{integer.format(summary.semanas_cumplen)}</strong></div>
        <div className="fr04-stat"><small>Semanas que no cumplen</small><strong>{integer.format(summary.semanas_no_cumplen)}</strong></div>
      </div>
    )}
    {!data.registros.length ? (
      <p className="operation-help">Sin sesiones completas o interrumpidas para calcular semanas de adherencia.</p>
    ) : (
      <div className="form-table-wrap">
        <table className="form-data-table">
          <thead>
            <tr>
              <th>Semana ISO</th>
              <th>Periodo</th>
              <th>Sesiones válidas</th>
              <th>Tiempo acumulado</th>
              <th>Clasificación</th>
              <th>Sesiones de la semana</th>
            </tr>
          </thead>
          <tbody>{data.registros.map(week => (
            <tr key={week.semana_inicio}>
              <td><strong>{week.semana_iso}</strong></td>
              <td>{week.semana_inicio} a {week.semana_fin}</td>
              <td>{integer.format(week.sesiones_realizadas)}</td>
              <td>{decimal.format(week.minutos_realizados)} min ({integer.format(week.segundos_realizados)} s)</td>
              <td>
                <span className={'tag-pill ' + (week.clasificacion === 'CUMPLE' ? 'positive' : 'negative')}>
                  {week.clasificacion === 'CUMPLE' ? 'Cumple dosis' : 'No cumple'}
                </span>
              </td>
              <td>
                {week.sesiones?.length
                  ? week.sesiones.map((s: any) => `${s.codigo_sesion} (${decimal.format(s.minutos)} min)`).join(', ')
                  : '0 sesiones en la semana'}
              </td>
            </tr>
          ))}</tbody>
        </table>
      </div>
    )}
  </div>
}

function RenderScale({ data, scaleName, rangeLabel }: { data: FormDetailResponse; scaleName: string; rangeLabel: string }) {
  if (!data.registros.length) return <p className="operation-help">Sin evaluaciones {scaleName} registradas para este paciente en el OLTP.</p>
  return <div className="form-table-wrap">
    <table className="form-data-table">
      <thead>
        <tr>
          <th>Fecha evaluación</th>
          <th>Momento</th>
          <th>Puntaje ({rangeLabel})</th>
          <th>Estado</th>
          <th>Ventana de observación</th>
          <th>Evaluador</th>
          <th>Motivo / Cálculo</th>
        </tr>
      </thead>
      <tbody>{data.registros.map(row => (
        <tr key={row.id_evaluacion_paciente}>
          <td>{displayDateTime(row.fecha_hora_evaluacion)}</td>
          <td><strong>{prettyEnum(row.momento_evaluacion)}</strong><br /><small>{prettyEnum(row.condicion_evaluada)}</small></td>
          <td><strong>{row.puntuacion_obtenida == null ? '—' : decimal.format(row.puntuacion_obtenida)}</strong></td>
          <td><span className={'tag-pill ' + (row.estado_puntaje === 'VALIDO' ? 'positive' : 'neutral')}>{prettyEnum(row.estado_puntaje)}</span></td>
          <td>{row.ventana_inicio_fecha ?? '—'} a {row.ventana_fin_fecha ?? '—'}</td>
          <td>{row.evaluador_codigo ?? '—'}</td>
          <td>{row.motivo_sin_puntuacion ?? prettyEnum(row.forma_calculo_puntuacion)}</td>
        </tr>
      ))}</tbody>
    </table>
  </div>
}

function RenderFR07({ data }: { data: FormDetailResponse }) {
  if (!data.registros.length) return <p className="operation-help">Sin evaluaciones cognitivas (MMSE / MoCA / CDR / GDS) registradas en el OLTP.</p>
  const renderScore = (inst: any) => {
    if (!inst) return '—'
    if (inst.estado_puntaje !== 'VALIDO') return `${prettyEnum(inst.estado_puntaje)}`
    return inst.puntuacion_obtenida == null ? '—' : decimal.format(inst.puntuacion_obtenida)
  }
  return <div className="form-table-wrap">
    <table className="form-data-table">
      <thead>
        <tr>
          <th>Fecha evaluación</th>
          <th>Visita</th>
          <th>Momento</th>
          <th>MMSE (0–30)</th>
          <th>MoCA (0–30)</th>
          <th>CDR (0–3)</th>
          <th>GDS (0–15)</th>
          <th>Evaluador</th>
        </tr>
      </thead>
      <tbody>{data.registros.map(row => (
        <tr key={row.id_evaluacion_paciente}>
          <td>{displayDateTime(row.fecha_hora_evaluacion)}</td>
          <td>{row.numero_visita != null ? `Visita #${row.numero_visita}` : '—'}<br /><small>{row.fecha_visita ?? ''}</small></td>
          <td>{prettyEnum(row.momento_evaluacion)}</td>
          <td><strong>{renderScore(row.instrumentos?.MMSE)}</strong></td>
          <td>{renderScore(row.instrumentos?.MOCA)}</td>
          <td>{renderScore(row.instrumentos?.CDR)}</td>
          <td>{renderScore(row.instrumentos?.GDS)}</td>
          <td>{row.evaluador_codigo ?? '—'}</td>
        </tr>
      ))}</tbody>
    </table>
  </div>
}

function RenderFR08({ data }: { data: FormDetailResponse }) {
  if (!data.registros.length) return <p className="operation-help">Sin registros de episodios de agitación por turno para este paciente en el OLTP.</p>
  return <div className="form-table-wrap">
    <table className="form-data-table">
      <thead>
        <tr>
          <th>Fecha turno</th>
          <th>Turno</th>
          <th>Horario</th>
          <th>Cobertura observación</th>
          <th>Episodios</th>
          <th>Responsable</th>
          <th>Observaciones</th>
        </tr>
      </thead>
      <tbody>{data.registros.map(row => (
        <tr key={row.id_agitacion_turno}>
          <td>{row.fecha_turno}</td>
          <td><strong>{prettyEnum(row.tipo_turno)}</strong></td>
          <td>{row.hora_inicio_turno ?? '—'} a {row.hora_fin_turno ?? '—'}</td>
          <td><span className={'tag-pill ' + (row.cobertura_observacion === 'OBSERVADO' ? 'positive' : 'neutral')}>{prettyEnum(row.cobertura_observacion)}</span></td>
          <td><strong>{row.total_episodios == null ? '—' : integer.format(row.total_episodios)}</strong></td>
          <td>{row.responsable_codigo}</td>
          <td>{row.observaciones ?? '—'}</td>
        </tr>
      ))}</tbody>
    </table>
  </div>
}

const evolutionLabels: Record<AlzheimerProfile['evolucion_cdr'], { label: string; cls: string }> = {
  ESTABLE: { label: 'CDR estable', cls: 'positive' },
  MEJORA: { label: 'Mejora en CDR', cls: 'positive' },
  PROGRESION: { label: 'Progresión en CDR', cls: 'negative' },
  UNICA_MEDICION: { label: 'Única medición CDR', cls: '' },
  SIN_DATOS: { label: 'Sin mediciones CDR', cls: '' },
}

function AlzheimerProfileCard({ profile }: { profile: AlzheimerProfile }) {
  const stage = getAlzheimerLevelInfo(profile.cdr_ultimo ?? profile.cdr_inicial ?? profile.nivel_codigo)
  const evo = evolutionLabels[profile.evolucion_cdr]
  const changed = profile.cdr_inicial && profile.cdr_ultimo && profile.cdr_inicial !== profile.cdr_ultimo

  return <div className="alzheimer-profile-card">
    <div className="alzheimer-profile-head">
      <strong><Brain size={15} /> Nivel de Alzheimer y estadio clínico (OLTP)</strong>
      <div className="tag-list">
        <span className={'alzheimer-pill ' + stage.tone}>{stage.label}</span>
        <span className={'tag-pill ' + evo.cls}>{evo.label}</span>
        <span className={'tag-pill ' + (profile.criterio_inclusion_cdr ? 'positive' : 'neutral')}>
          {profile.criterio_inclusion_cdr ? 'Elegible por CDR inicial (0,5–2)' : 'Fuera de rango CDR inicial (0,5–2)'}
        </span>
      </div>
    </div>
    <dl className="operation-summary">
      <div>
        <dt>Estadio CDR inicial → último</dt>
        <dd>
          {changed
            ? `${profile.cdr_inicial_etiqueta} → ${profile.cdr_ultimo_etiqueta}`
            : profile.cdr_inicial_etiqueta}
          {profile.total_mediciones_cdr > 0 ? ` (${profile.total_mediciones_cdr} eval.)` : ''}
        </dd>
      </div>
      <div>
        <dt>Etapa cognitiva (FR01)</dt>
        <dd>{prettyEnum(profile.estado_cognitivo)}</dd>
      </div>
      <div>
        <dt>Diagnóstico de Alzheimer</dt>
        <dd>
          {profile.tiene_diagnostico_alzheimer === true
            ? `Sí · ${prettyEnum(profile.papel_alzheimer_en_diagnostico)}`
            : profile.tiene_diagnostico_alzheimer === false
              ? 'No'
              : 'No consta'}
        </dd>
      </div>
      <div>
        <dt>Último MMSE válido (FR07)</dt>
        <dd>
          {profile.mmse_ultimo == null
            ? 'Sin registro'
            : `${decimal.format(profile.mmse_ultimo)} / 30 · ${profile.mmse_categoria}`}
        </dd>
      </div>
    </dl>
  </div>
}

export default function PatientFormsPage() {
  const { demoMode, openAIDrawer } = useAppContext()
  const { user } = useSession()
  const preferencesOnly = user.rol === 'TERAPEUTA'
  const [scenario, setScenario] = useState<Scenario>('HIBRIDO')
  const [levelFilter, setLevelFilter] = useState<AlzheimerLevel>('TODOS')
  const [search, setSearch] = useState('')
  const [appliedSearch, setAppliedSearch] = useState('')
  const [patientPage, setPatientPage] = useState(1)
  const [selectedPatient, setSelectedPatient] = useState<number | null>(null)
  const [activeGroup, setActiveGroup] = useState<FormGroup>('visitas')
  const [activeForm, setActiveForm] = useState<FormCode>('FR01')
  const [formPage, setFormPage] = useState(1)
  const formsDialog = useRef<HTMLDialogElement>(null)
  const formsTrigger = useRef<HTMLButtonElement | null>(null)

  const searching = search.trim() !== appliedSearch
  useEffect(() => {
    if (!searching) return
    const timer = window.setTimeout(() => {
      setAppliedSearch(search.trim())
      setPatientPage(1)
    }, 280)
    return () => window.clearTimeout(timer)
  }, [search, searching])

  const listParams = new URLSearchParams({
    escenario: scenario,
    buscar: appliedSearch,
    nivel: levelFilter,
    pagina: String(patientPage),
  })
  const patientList = useOperationQuery<PatientPage>(`/api/formularios/pacientes?${listParams}`)
  const summary = useOperationQuery<SummaryResponse>(
    selectedPatient === null ? null : `/api/formularios/pacientes/${selectedPatient}/resumen`,
  )
  useEffect(() => {
    const dialog = formsDialog.current
    if (!dialog) return
    if (selectedPatient !== null && !dialog.open) {
      dialog.showModal()
      dialog.querySelector<HTMLButtonElement>('.forms-dialog-close')?.focus()
    } else if (selectedPatient === null && dialog.open) {
      dialog.close()
    }
  }, [selectedPatient])

  useEffect(() => {
    if (!summary.data || summary.data.paciente.id_paciente !== selectedPatient) return
    const codes = FORM_GROUPS[activeGroup].codes
    const currentItem = summary.data.formularios.find(item => item.codigo === activeForm)
    if (!codes.includes(activeForm) || !currentItem || currentItem.restringido) {
      const firstAvailable = codes.find(code => {
        const item = summary.data!.formularios.find(form => form.codigo === code)
        return item && !item.restringido
      })
      setActiveForm(firstAvailable ?? codes[0])
      setFormPage(1)
    }
  }, [summary.data, selectedPatient, activeGroup, activeForm])

  const formParams = new URLSearchParams({ pagina: String(formPage), tamano_pagina: '25' })
  const activeSummaryItem = summary.data?.formularios.find(f => f.codigo === activeForm)
  const preferencesForm = activeForm === 'FR01' && (preferencesOnly || activeSummaryItem?.solo_preferencias)
  const canLoadForm = selectedPatient !== null
    && summary.data?.paciente.id_paciente === selectedPatient
    && Boolean(activeSummaryItem)
    && !activeSummaryItem?.restringido
  const detail = useOperationQuery<FormDetailResponse>(
    canLoadForm ? `/api/formularios/pacientes/${selectedPatient}/${activeForm}?${formParams}` : null,
  )

  const aiContext = useMemo(() => {
    const patientSummary = summary.data
    const form = detail.data
    if (!canLoadForm || !patientSummary || !form) return null
    if (preferencesForm) {
      if (!form.solo_preferencias || !form.preferencias_musicales) return null
      const data = { preferencias_musicales: form.preferencias_musicales }
      return {
        pageTitle: 'FR01 · Preferencias musicales',
        summary: 'Preferencias musicales y música a evitar.',
        fullData: data,
        items: [{ id: 'preferencias_musicales', label: 'Preferencias musicales', data }],
      }
    }
    const p = patientSummary.paciente
    const formMeta = FORM_METADATA[activeForm]
    const activeRecords = form.registros
    // Sin perfil genético (APOE) y con pocos registros: el contexto sale hacia el proveedor de IA.
    const { perfil_genetico: _genetica, ...formSinGenetica } = form
    const visibleRecords = activeRecords.slice(0, 10)
    return {
      pageTitle: `Formularios de Pacientes · ${p.codigo_paciente} · ${activeForm}`,
      summary: `Paciente ${p.codigo_paciente} (${scenarioLabels[p.escenario]}) · Formulario activo: ${activeForm} — ${formMeta.name}`,
      fullData: {
        paciente: p,
        nivel_alzheimer: patientSummary.perfil_alzheimer ?? null,
        conteo_formularios_oltp: patientSummary.formularios,
        formulario_actual: {
          codigo: activeForm,
          nombre: formMeta.name,
          total_registros: form.total,
          pagina: form.pagina,
          resumen_paciente: form.resumen_paciente ?? null,
          registros_visibles: visibleRecords,
        },
      },
      items: [
        {
          id: 'resumen_paciente',
          label: `Resumen y nivel de Alzheimer de ${p.codigo_paciente}`,
          data: { paciente: p, nivel_alzheimer: patientSummary.perfil_alzheimer ?? null, conteo_formularios: patientSummary.formularios },
        },
        {
          id: activeForm,
          label: `${activeForm} · ${formMeta.name} (${form.total} reg.)`,
          data: { ...formSinGenetica, registros: visibleRecords },
        },
        ...(activeRecords.length > 0 ? [{
          id: 'ultimos_5',
          label: `Últimos ${Math.min(5, activeRecords.length)} registros de ${activeForm}`,
          data: { codigo: activeForm, registros: activeRecords.slice(0, 5) },
        }] : []),
      ],
      suggestedPrompts: [
        `Resume los hallazgos descriptivos del formulario ${activeForm} (${formMeta.name}) de este paciente`,
        'Analiza la evolución cronológica de los registros visibles en este formulario',
        '¿Qué vacíos, registros no evaluables o alertas operativas se observan en este paciente?',
      ],
    }
  }, [canLoadForm, summary.data, activeForm, detail.data, preferencesForm])

  usePageAIContext(aiContext)

  const pageData = patientList.data
  const resultStart = pageData?.pacientes.length ? (pageData.pagina - 1) * pageData.tamano_pagina + 1 : 0
  const resultEnd = resultStart ? resultStart - 1 + (pageData?.pacientes.length ?? 0) : 0
  return <div className="operation-page">
    <div className="operation-heading">
      <div>
        <h1>Formularios de Pacientes</h1>
        <p className="intro">Consulta en modo de solo lectura los ocho formularios llenados por paciente directamente desde la base transaccional (OLTP).</p>
      </div>
    </div>

    <section className="panel patient-filter-panel" aria-labelledby="forms-filter-heading">
      <h2 id="forms-filter-heading">Buscar pacientes</h2>
      <div className="patient-filter-grid">
        <label>Escenario
          <select value={scenario} onChange={event => {
            setScenario(event.target.value as Scenario)
            setAppliedSearch(search.trim())
            setPatientPage(1)
            setSelectedPatient(null)
          }}>
            <option value="HIBRIDO">Híbrido</option>
            <option value="SINTETICO_IA">Sintético IA</option>
          </select>
        </label>
        <label>Nivel de Alzheimer (CDR inicial)
          <select value={levelFilter} onChange={event => {
            setLevelFilter(event.target.value as AlzheimerLevel)
            setPatientPage(1)
            setSelectedPatient(null)
          }}>
            {ALZHEIMER_LEVELS.map(lvl => (
              <option key={lvl.code} value={lvl.code}>{lvl.label}</option>
            ))}
          </select>
        </label>
        <label>Buscar por código
          <input value={search} maxLength={60} placeholder="Ej. NACC o SYN" onChange={event => setSearch(event.target.value)} />
        </label>
      </div>
    </section>

    <section className="panel operation-stack forms-directory-panel" aria-labelledby="forms-directory-heading">
      <div className="forms-directory-heading">
        <div><h2 id="forms-directory-heading">Directorio de pacientes</h2>
          <p className="operation-help">{pageData ? `${integer.format(pageData.total)} pacientes` : 'Pacientes registrados'}</p></div>
      </div>
      {patientList.error && <p className="operation-error" role="alert">{patientList.error} <button className="operation-text" onClick={patientList.refresh}>Reintentar</button></p>}
      <div className="form-patient-table-wrap" aria-busy={patientList.loading || searching}>
        <table id="forms-patient-table" className="form-patient-table" aria-label="Pacientes disponibles para consultar formularios">
          <thead><tr><th scope="col">Paciente</th><th scope="col">Formularios</th></tr></thead>
          <tbody>
            {(patientList.loading || searching) && <tr><td className="form-patient-table-state" colSpan={2} role="status">Consultando pacientes…</td></tr>}
            {!patientList.loading && !searching && patientList.error && <tr><td className="form-patient-table-state" colSpan={2}>No se pudo cargar el directorio.</td></tr>}
            {!patientList.loading && !searching && !patientList.error && pageData?.total === 0 && <tr><td className="form-patient-table-state" colSpan={2}>No hay pacientes que coincidan con estos filtros.</td></tr>}
            {!patientList.loading && !searching && !patientList.error && pageData?.pacientes.map(row => (
              <tr key={row.id_paciente}>
                <th scope="row"><strong className="form-patient-code">{row.codigo_paciente}</strong></th>
                <td><div className="forms-group-actions" role="group" aria-label={`Formularios de ${row.codigo_paciente}`}>
                  {FORM_GROUP_ORDER.map(group => {
                    const { label: groupLabel, Icon } = FORM_GROUPS[group]
                    const label = group === 'visitas' && preferencesOnly ? 'Preferencias musicales' : groupLabel
                    return <button key={group} type="button" className="form-group-action" aria-haspopup="dialog"
                      aria-label={`Abrir ${label.toLowerCase()} de ${row.codigo_paciente}`} title={label}
                      onClick={event => {
                        formsTrigger.current = event.currentTarget
                        setActiveGroup(group)
                        setActiveForm(FORM_GROUPS[group].codes[0])
                        setFormPage(1)
                        setSelectedPatient(row.id_paciente)
                      }}>
                      <Icon size={15} aria-hidden="true" /><span>{label}</span>
                    </button>
                  })}
                </div></td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      <nav className="forms-patient-pagination" aria-label="Paginación del directorio de formularios">
        <p className="operation-help" role="status" aria-live="polite">{pageData && !searching
          ? pageData.total > 0
            ? `Mostrando ${integer.format(resultStart)}–${integer.format(resultEnd)} de ${integer.format(pageData.total)} · página ${integer.format(pageData.pagina)} de ${integer.format(pageData.total_paginas)}`
            : '0 pacientes'
          : searching || patientList.loading ? `Consultando página ${integer.format(patientPage)}…`
            : patientList.error ? 'No se pudo cargar la página.' : `Página ${integer.format(patientPage)}`}</p>
        <div className="forms-patient-pagination-actions">
          <button type="button" className="operation-secondary" aria-controls="forms-patient-table"
            disabled={patientPage === 1 || searching || patientList.loading}
            onClick={() => setPatientPage(value => value - 1)}>Anterior</button>
          <button type="button" className="operation-secondary" aria-controls="forms-patient-table"
            disabled={!pageData?.hay_mas || searching || patientList.loading}
            onClick={() => setPatientPage(value => value + 1)}>Siguiente</button>
        </div>
      </nav>
    </section>

    <dialog ref={formsDialog} className="forms-review-dialog" aria-labelledby="forms-dialog-heading"
      onClose={() => {
        setSelectedPatient(null)
        formsTrigger.current?.focus()
      }}
      onClick={event => { if (event.target === formsDialog.current) formsDialog.current?.close() }}>
      <header className="forms-dialog-header">
        <div>
          <span className="forms-dialog-eyebrow">{activeGroup === 'visitas' && preferencesOnly ? 'Preferencias musicales' : FORM_GROUPS[activeGroup].label} · Formularios del paciente</span>
          <h2 id="forms-dialog-heading">{summary.data?.paciente.codigo_paciente ?? 'Detalle de formularios'}</h2>
          {summary.data && !preferencesForm && <p>{scenarioLabels[summary.data.paciente.escenario]} · Ingreso al programa {summary.data.paciente.fecha_ingreso_programa}</p>}
        </div>
        <div className="patient-dialog-actions">
          <button type="button" className="ai-trigger-btn" disabled={!aiContext}
            onClick={event => openAIDrawer(event.currentTarget)}><Sparkles size={15} /> Analizar con IA</button>
          <button type="button" className="forms-dialog-close" aria-label="Cerrar formularios"
            onClick={() => formsDialog.current?.close()}><X size={18} /></button>
        </div>
      </header>

      <div className="forms-dialog-body">
        {summary.loading && <p className="operation-help" role="status">Cargando formularios del paciente…</p>}
        {summary.error && <p className="operation-error" role="alert">{summary.error} <button className="operation-text" onClick={summary.refresh}>Reintentar</button></p>}

        {summary.data && <>
          <div className="forms-dialog-meta">
            <span className="form-oltp-pill"><Database size={13} /> OLTP · Solo lectura</span>
            {detail.data && !preferencesForm && <span className="tag-pill">Total en OLTP: {integer.format(detail.data.total)} registro(s)</span>}
          </div>

          {FORM_GROUPS[activeGroup].codes.length > 1 && <div className="forms-modal-tabs" role="tablist" aria-label={`Formularios de ${FORM_GROUPS[activeGroup].label.toLowerCase()}`}>
            {FORM_GROUPS[activeGroup].codes.map(code => {
              const item = summary.data!.formularios.find(form => form.codigo === code)
              const meta = FORM_METADATA[code]
              const isRestricted = item?.restringido ?? false
              return <button key={code} type="button" role="tab" aria-selected={activeForm === code}
                disabled={!item || isRestricted}
                className={'form-tab-btn' + (activeForm === code ? ' active' : '')}
                onClick={() => { setActiveForm(code); setFormPage(1) }}
                title={isRestricted ? 'Tu rol no tiene acceso a evaluaciones clínicas individuales' : `${meta.code} · ${meta.name}`}>
                <span className="form-tab-top"><span className="form-code-badge">{meta.code}</span>
                  <span className="form-count-pill">{isRestricted ? <><Lock size={10} /> Restringido</> : item ? `${integer.format(item.registros)} reg.` : 'No disponible'}</span>
                </span>
                <span className="form-tab-name">{meta.shortName}</span>
              </button>
            })}
          </div>}

          {activeGroup === 'visitas' && !preferencesForm && summary.data.perfil_alzheimer && <AlzheimerProfileCard profile={summary.data.perfil_alzheimer} />}

          <section className="forms-detail-panel">
            <div className="form-header-banner">
              <div>
                <div className="form-header-title">
                  <span className="form-code-badge" style={{ fontSize: 12, padding: '4px 9px' }}>{FORM_METADATA[activeForm].code}</span>
                  <h2><FileText size={17} style={{ verticalAlign: '-3px', marginRight: 6 }} />{preferencesForm ? 'Preferencias musicales' : FORM_METADATA[activeForm].name}</h2>
                </div>
                <p className="intro" style={{ marginTop: 4 }}>
                  Origen: {preferencesForm ? 'OLTP' : detail.data?.origen ?? FORM_METADATA[activeForm].oltpSource}
                </p>
              </div>
            </div>

            {demoMode && !preferencesForm && <DemoFormProvenance code={activeForm} />}

            {activeSummaryItem?.restringido ? (
              <p className="operation-help">Tu rol actual no tiene acceso a la ficha {activeForm}.</p>
            ) : !activeSummaryItem ? (
              <p className="operation-help">Este formulario no está disponible para el paciente.</p>
            ) : detail.loading ? (
              <p className="operation-help" role="status">Consultando {activeForm} desde el OLTP…</p>
            ) : detail.error ? (
              <p className="operation-error" role="alert">{detail.error} <button className="operation-text" onClick={detail.refresh}>Reintentar</button></p>
            ) : detail.data ? (
              <>
                {activeForm === 'FR01' && (preferencesForm
                  ? <RenderFR01Preferences preferences={detail.data.preferencias_musicales} />
                  : <RenderFR01 data={detail.data} />)}
                {activeForm === 'FR02' && <RenderFR02 data={detail.data} />}
                {activeForm === 'FR03' && <RenderFR03 data={detail.data} />}
                {activeForm === 'FR04' && <RenderFR04 data={detail.data} />}
                {activeForm === 'FR05' && <RenderScale data={detail.data} scaleName="CMAI" rangeLabel="29–203" />}
                {activeForm === 'FR06' && <RenderScale data={detail.data} scaleName="CSDD" rangeLabel="0–38" />}
                {activeForm === 'FR07' && <RenderFR07 data={detail.data} />}
                {activeForm === 'FR08' && <RenderFR08 data={detail.data} />}

                {detail.data.total_paginas > 1 && (
                  <div className="operation-actions forms-detail-pagination">
                    <span className="operation-help">Página {integer.format(detail.data.pagina)} de {integer.format(detail.data.total_paginas)}</span>
                    <div className="operation-actions">
                      <button type="button" className="operation-secondary" disabled={formPage <= 1} onClick={() => setFormPage(value => value - 1)}>Anterior</button>
                      <button type="button" className="operation-secondary" disabled={!detail.data.hay_mas} onClick={() => setFormPage(value => value + 1)}>Siguiente</button>
                    </div>
                  </div>
                )}
              </>
            ) : null}
          </section>
        </>}
      </div>
    </dialog>
  </div>
}
