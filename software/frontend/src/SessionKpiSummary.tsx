import { Activity, CircleOff, ClipboardCheck, Smile, Timer } from 'lucide-react'
import { displayValue, sessionIndicators } from './sessionAnalysis'
import type { Measures } from './sessionAnalysis'

const concise = new Intl.NumberFormat('es-PE', { maximumFractionDigits: 1 })

export default function SessionKpiSummary({ total }: { total: Measures }) {
  const kpi = sessionIndicators(total)
  const cards = [
    { label: 'Experiencia positiva', icon: Smile, tone: 'violet', value: kpi.experiencia, unit: '%',
      base: total.valoradas, basis: 'valoradas', formula: 'Positivas ÷ valoradas × 100',
      calculation: `${displayValue(total.positivas)} ÷ ${displayValue(total.valoradas)} × 100` },
    { label: 'Tiempo medio hasta la primera respuesta', icon: Timer, tone: 'blue', value: kpi.primeraRespuesta, unit: 'min',
      base: total.con_respuesta, basis: 'con respuesta', formula: 'Latencia acumulada ÷ participaciones con respuesta',
      calculation: `${displayValue(total.latencia)} ÷ ${displayValue(total.con_respuesta)}` },
    { label: 'Observaciones sin respuesta', icon: CircleOff, tone: 'gold', value: kpi.sinRespuesta, unit: '%',
      base: kpi.observaciones, basis: 'observaciones válidas', formula: 'Sin respuesta ÷ (con respuesta + sin respuesta) × 100',
      calculation: `${displayValue(total.sin_respuesta)} ÷ (${displayValue(total.con_respuesta)} + ${displayValue(total.sin_respuesta)}) × 100` },
    { label: 'Reducción media de agitación', icon: Activity, tone: 'green', value: kpi.reduccionAgitacion, unit: 'pts',
      base: total.con_agitacion, basis: 'con ambos puntajes', formula: '(Puntos antes − puntos después) ÷ participaciones con ambos puntajes',
      calculation: `(${displayValue(total.agitacion_antes)} − ${displayValue(total.agitacion_despues)}) ÷ ${displayValue(total.con_agitacion)}` },
    { label: 'Participaciones valoradas', icon: ClipboardCheck, tone: 'violet', value: total.valoradas, unit: '',
      base: null, basis: 'positivas, neutras y negativas' },
  ]

  return <section className="da-summary" aria-label="Indicadores del corte">
    <dl className="da-kpi-grid">
      {cards.map(({ label, icon: Icon, tone, value, unit, base, basis }) => <div className={'da-kpi da-kpi-' + tone} key={label}>
        <dt><Icon size={17} aria-hidden="true" /><span>{label}</span></dt>
        <dd>{value === null ? '—' : <>{concise.format(value)}{unit && <small>{unit}</small>}</>}</dd>
        <dd>{base !== null && <>{displayValue(base)} </>}{basis}</dd>
      </div>)}
    </dl>
    <details className="da-kpi-formulas">
      <summary>Cómo se calculan los indicadores</summary>
      <dl>{cards.filter(card => card.formula).map(card => <div key={card.label}>
        <dt>{card.label}</dt>
        <dd>{card.formula}</dd>
        <dd>{card.value === null ? 'Sin base para calcular el indicador' : `${card.calculation} = ${displayValue(card.value)} ${card.unit}`}</dd>
      </div>)}</dl>
    </details>
  </section>
}
