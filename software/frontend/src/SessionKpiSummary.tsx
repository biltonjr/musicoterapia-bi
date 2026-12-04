import { Activity, CircleOff, ClipboardCheck, Smile, Timer } from 'lucide-react'
import type { LucideIcon } from 'lucide-react'
import { displayValue, sessionIndicators } from './sessionAnalysis'
import type { Measures } from './sessionAnalysis'

const concise = new Intl.NumberFormat('es-PE', { maximumFractionDigits: 1 })

type SummaryCard = {
  code?: 'K1' | 'K6'
  label: string
  icon: LucideIcon
  tone: string
  value: number | null
  unit: string
  base: number | null
  basis: string
  formula?: string
  calculation?: string
}

export default function SessionKpiSummary({ total }: { total: Measures }) {
  const kpi = sessionIndicators(total)
  const cards: SummaryCard[] = [
    { code: 'K1', label: 'Experiencia positiva', icon: Smile, tone: 'violet', value: kpi.experiencia, unit: '%',
      base: total.valoradas, basis: 'valoradas', formula: 'Positivas ÷ valoradas × 100',
      calculation: `${displayValue(total.positivas)} ÷ ${displayValue(total.valoradas)} × 100` },
    { code: 'K6', label: 'Tiempo medio hasta la primera respuesta', icon: Timer, tone: 'blue', value: kpi.primeraRespuesta, unit: 'min',
      base: total.con_respuesta, basis: 'con respuesta', formula: 'Latencia acumulada ÷ participaciones con respuesta',
      calculation: `${displayValue(total.latencia)} ÷ ${displayValue(total.con_respuesta)}` },
  ]
  const complementary: SummaryCard[] = [
    { label: 'Sin respuesta (complemento de K6)', icon: CircleOff, tone: 'gold', value: kpi.sinRespuesta, unit: '%',
      base: kpi.observaciones, basis: 'observaciones válidas', formula: 'Sin respuesta ÷ (con respuesta + sin respuesta) × 100',
      calculation: `${displayValue(total.sin_respuesta)} ÷ (${displayValue(total.con_respuesta)} + ${displayValue(total.sin_respuesta)}) × 100` },
    { label: 'Reducción media de agitación breve', icon: Activity, tone: 'green', value: kpi.reduccionAgitacion, unit: 'pts',
      base: total.con_agitacion, basis: 'con ambos puntajes', formula: '(Puntos antes − puntos después) ÷ participaciones con ambos puntajes',
      calculation: `(${displayValue(total.agitacion_antes)} − ${displayValue(total.agitacion_despues)}) ÷ ${displayValue(total.con_agitacion)}` },
    { label: 'Participaciones valoradas', icon: ClipboardCheck, tone: 'violet', value: total.valoradas, unit: '',
      base: null, basis: 'positivas, neutras y negativas' },
  ]

  return <section className="da-summary" aria-label="Resumen del corte">
    <div className="da-summary-groups">
      {[
        { id: 'sesiones-kpi', title: 'KPI del informe', items: cards },
        { id: 'sesiones-complementos', title: 'Datos complementarios', items: complementary },
      ].map(group => <section className="da-summary-group" key={group.id} aria-labelledby={group.id}>
        <h3 id={group.id}>{group.title}</h3>
        <dl className="da-kpi-grid">
          {group.items.map(card => {
            const { code, label, icon: Icon, tone, value, unit, base, basis } = card
            return <div className={'da-kpi da-kpi-' + tone} key={label}>
              <dt><Icon size={17} aria-hidden="true" /><span>{code && <b className="da-kpi-code">{code} </b>}{label}</span></dt>
              <dd>{value === null ? '—' : <>{concise.format(value)}{unit && <small>{unit}</small>}</>}</dd>
              <dd>{base !== null && <>{displayValue(base)} </>}{basis}</dd>
            </div>
          })}
        </dl>
      </section>)}
    </div>
    <details className="da-kpi-formulas">
      <summary>Fórmulas y bases del corte</summary>
      <dl>{[...cards, ...complementary].filter(card => card.formula).map(card => <div key={card.label}>
        <dt>{card.code && `${card.code} · `}{card.label}</dt>
        <dd>{card.formula}</dd>
        <dd>{card.value === null ? 'Sin base para calcular el indicador' : `${card.calculation} = ${displayValue(card.value)} ${card.unit}`}</dd>
      </div>)}</dl>
    </details>
  </section>
}
