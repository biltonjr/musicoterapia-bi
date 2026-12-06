import { useEffect, useLayoutEffect, useRef, useState } from 'react'
import { createPortal } from 'react-dom'
import Markdown from 'react-markdown'
import remarkGfm from 'remark-gfm'
import { Check, Copy, Layers, ListChecks, Send, Settings, Sparkles, X } from 'lucide-react'
import { useAppContext } from './AppContext'
import type { PageAIContext } from './AppContext'
import { useSession } from './Auth'
import { readOperation } from './operations'

type AnalyzeResponse = {
  proveedor: string
  proveedor_nombre: string
  modelo: string
  pagina: string
  alcance: 'pagina_completa' | 'seleccion'
  analisis: string
  uso_tokens: { entrada: number | null; salida: number | null; total: number | null } | null
}

const providerLabel: Record<string, string> = {
  openai: 'OpenAI',
  anthropic: 'Anthropic',
  gemini: 'Google Gemini',
  openai_compatible: 'Compatible OpenAI',
}

export default function AIDrawer({ onOpenSettings }: { onOpenSettings: () => void }) {
  const { aiDrawer, pageAIContext } = useAppContext()
  if (!aiDrawer) return null
  return createPortal(
    <AnalysisDialog trigger={aiDrawer.trigger} pageAIContext={aiDrawer.context ?? pageAIContext}
      onOpenSettings={onOpenSettings} />,
    aiDrawer.trigger.closest('dialog') ?? document.body,
  )
}

function AnalysisDialog({ trigger, pageAIContext, onOpenSettings }: {
  trigger: HTMLElement; pageAIContext: PageAIContext | null; onOpenSettings: () => void
}) {
  const { request } = useSession()
  const { closeAIDrawer, aiSettings } = useAppContext()
  const dialog = useRef<HTMLDialogElement>(null)
  const pendingAnalysis = useRef<AbortController | null>(null)

  const [scope, setScope] = useState<'pagina_completa' | 'seleccion'>('pagina_completa')
  const [selectedIds, setSelectedIds] = useState(() => pageAIContext?.items.slice(0, 2).map(item => item.id) ?? [])
  const [question, setQuestion] = useState('')
  const [loading, setLoading] = useState(false)
  const [error, setError] = useState('')
  const [result, setResult] = useState<AnalyzeResponse | null>(null)
  const [copied, setCopied] = useState(false)

  useLayoutEffect(() => {
    const element = dialog.current
    if (element && !element.open) element.showModal()
  }, [])
  useEffect(() => () => pendingAnalysis.current?.abort(), [])

  const items = pageAIContext?.items ?? []

  function toggleItem(id: string) {
    setSelectedIds(prev => prev.includes(id) ? prev.filter(x => x !== id) : [...prev, id])
  }

  async function runAnalysis(promptOverride?: string) {
    if (pendingAnalysis.current) return
    if (!pageAIContext) {
      setError('Aún no hay datos cargados en esta página para analizar.')
      return
    }
    if (scope === 'seleccion' && selectedIds.length === 0) {
      setError('Selecciona al menos un elemento específico para analizar.')
      return
    }

    const chosenItems = items.filter(item => selectedIds.includes(item.id))
    const contextPayload = scope === 'pagina_completa'
      ? pageAIContext.fullData
      : Object.fromEntries(chosenItems.map(item => [item.label, item.data]))

    const finalQuestion = (promptOverride ?? question).trim()
    const controller = new AbortController()
    pendingAnalysis.current = controller
    setLoading(true)
    setError('')
    try {
      const response = await request('/api/ia/analizar', {
        method: 'POST',
        signal: controller.signal,
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          pagina: pageAIContext.pageTitle,
          alcance: scope,
          elementos_seleccionados: scope === 'seleccion' ? chosenItems.map(i => i.label) : [],
          contexto: contextPayload,
          pregunta: finalQuestion || null,
          proveedor: aiSettings.provider,
          modelo: aiSettings.model || 'gpt-5.4-mini',
          base_url: aiSettings.provider === 'openai_compatible' ? (aiSettings.baseUrl || null) : null,
          api_key: aiSettings.sessionApiKey || null,
        }),
      })
      const data = await readOperation<AnalyzeResponse>(response)
      if (!controller.signal.aborted) setResult(data)
    } catch (cause) {
      if (!controller.signal.aborted) {
        setError(cause instanceof Error ? cause.message : 'No se pudo generar el análisis por IA.')
      }
    } finally {
      pendingAnalysis.current = null
      if (!controller.signal.aborted) setLoading(false)
    }
  }

  async function copyAnalysis() {
    if (!result?.analisis) return
    try {
      await navigator.clipboard.writeText(result.analisis)
      setCopied(true)
      window.setTimeout(() => setCopied(false), 1800)
    } catch {
      // clipboard unavailable
    }
  }

  return <dialog ref={dialog} className="ai-backdrop" aria-label="Análisis por IA"
    onClose={() => {
      closeAIDrawer()
      if (trigger.isConnected) trigger.focus({ preventScroll: true })
    }}
    onClick={event => { if (event.target === event.currentTarget) event.currentTarget.close() }}>
    <aside className="ai-drawer">
      <header className="ai-drawer-header">
        <div>
          <h2><Sparkles size={17} /> Análisis por IA</h2>
          <p>{pageAIContext ? pageAIContext.pageTitle : 'Esperando datos visibles en la página'}</p>
        </div>
        <button type="button" className="ai-close-btn" aria-label="Cerrar panel de IA" onClick={() => dialog.current?.close()}>
          <X size={18} />
        </button>
      </header>

      <div className="ai-drawer-body">
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 8, flexWrap: 'wrap', fontSize: 12 }}>
          <span className="tag-pill">
            Proveedor: <strong>{providerLabel[aiSettings.provider] ?? aiSettings.provider}</strong> · <code>{aiSettings.model || 'gpt-5.4-mini'}</code>
          </span>
          <button
            type="button"
            className="operation-text"
            style={{ display: 'inline-flex', alignItems: 'center', gap: 5, fontSize: 12 }}
            onClick={() => { closeAIDrawer(); onOpenSettings() }}
          >
            <Settings size={13} /> Cambiar proveedor / API key
          </button>
        </div>

        {pageAIContext ? (
          <>
            <p className="intro" style={{ fontSize: 12 }}>{pageAIContext.summary}</p>

            <div>
              <strong style={{ fontSize: 11, color: '#536b7d', display: 'block', marginBottom: 6 }}>Alcance del análisis</strong>
              <div className="ai-scope-toggle">
                <button
                  type="button"
                  className={'ai-scope-btn' + (scope === 'pagina_completa' ? ' active' : '')}
                  onClick={() => setScope('pagina_completa')}
                >
                  <Layers size={15} /> {pageAIContext.fullScopeLabel ?? 'Toda la página actual'}
                </button>
                <button
                  type="button"
                  disabled={items.length === 0}
                  className={'ai-scope-btn' + (scope === 'seleccion' ? ' active' : '')}
                  onClick={() => setScope('seleccion')}
                >
                  <ListChecks size={15} /> Elementos específicos ({selectedIds.length})
                </button>
              </div>
            </div>

            {scope === 'seleccion' && items.length > 0 && (
              <div className="ai-items-picker" role="group" aria-label="Seleccionar elementos a analizar">
                {items.map(item => {
                  const active = selectedIds.includes(item.id)
                  return (
                    <button
                      type="button"
                      key={item.id}
                      aria-pressed={active}
                      className={'ai-item-chip' + (active ? ' selected' : '')}
                      onClick={() => toggleItem(item.id)}
                    >
                      {active && <Check size={12} />} {item.label}
                    </button>
                  )
                })}
              </div>
            )}

            {!!pageAIContext.suggestedPrompts?.length && (
              <div>
                <strong style={{ fontSize: 11, color: '#536b7d', display: 'block', marginBottom: 6 }}>Consultas rápidas</strong>
                <div className="ai-quick-prompts">
                  {pageAIContext.suggestedPrompts.map(prompt => (
                    <button
                      type="button"
                      key={prompt}
                      className="ai-prompt-chip"
                      disabled={loading}
                      onClick={() => { setQuestion(prompt); void runAnalysis(prompt) }}
                    >
                      {prompt}
                    </button>
                  ))}
                </div>
              </div>
            )}

            <label style={{ display: 'flex', flexDirection: 'column', gap: 6, fontSize: 12, fontWeight: 700, color: '#4c6579' }}>
              Pregunta o enfoque (opcional)
              <textarea
                rows={3}
                maxLength={1500}
                value={question}
                onChange={e => setQuestion(e.target.value)}
                placeholder="Ej. Explica las causas de los indicadores en ámbar o compara ambos escenarios…"
                style={{ border: '1px solid #d7e2e8', borderRadius: 8, padding: '9px 11px', fontSize: 12, resize: 'vertical' }}
              />
            </label>

            <div className="operation-actions">
              <button
                type="button"
                className="operation-primary"
                disabled={loading}
                onClick={() => void runAnalysis()}
                style={{ display: 'inline-flex', alignItems: 'center', gap: 7 }}
              >
                <Send size={14} /> {loading ? 'Analizando con IA…' : 'Generar análisis'}
              </button>
            </div>
          </>
        ) : (
          <p className="operation-help">Abre un tablero con datos o selecciona un paciente para habilitar el análisis contextual por IA.</p>
        )}

        {error && <div className="error-panel" role="alert" style={{ marginTop: 0 }}>{error}</div>}

        {result && (
          <section className="ai-result-card" aria-live="polite">
            <div className="ai-result-meta">
              <span><strong>{result.proveedor_nombre}</strong> · <code>{result.modelo}</code></span>
              <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                {result.uso_tokens?.total != null && <span>{result.uso_tokens.total} tokens</span>}
                <button
                  type="button"
                  className="operation-text"
                  onClick={() => void copyAnalysis()}
                  style={{ display: 'inline-flex', alignItems: 'center', gap: 4, fontSize: 11 }}
                >
                  {copied ? <><Check size={12} /> Copiado</> : <><Copy size={12} /> Copiar</>}
                </button>
              </div>
            </div>
            <div className="ai-markdown">
              <Markdown remarkPlugins={[remarkGfm]}>{result.analisis}</Markdown>
            </div>
            <div className="ai-disclaimer">
              Análisis descriptivo generado bajo demanda a partir de datos visibles seudonimizados de prueba. No constituye diagnóstico clínico ni prescripción médica.
            </div>
          </section>
        )}
      </div>
    </aside>
  </dialog>
}
