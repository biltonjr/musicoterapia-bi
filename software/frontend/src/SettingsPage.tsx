import { useEffect, useMemo, useState } from 'react'
import { CheckCircle2, KeyRound, RotateCcw, Sliders, Sparkles } from 'lucide-react'
import { DEFAULT_AI_SETTINGS, useAppContext, usePageAIContext } from './AppContext'
import type { AIProviderId } from './AppContext'
import {
  DEFAULT_THRESHOLDS,
  KPI_METADATA,
  KPI_ORDER,
  formatThresholdRanges,
  isThresholdModified,
  isThresholdValid,
} from './metadata'
import type { KpiId } from './metadata'
import { useOperationQuery } from './operations'

type ServerProviderInfo = {
  id: AIProviderId
  nombre: string
  modelo_defecto: string
  modelos_sugeridos: string[]
  requiere_base_url: boolean
  clave_servidor_configurada: boolean
}

type ServerAIConfig = {
  proveedor_defecto: AIProviderId
  modelo_defecto: string
  base_url_defecto: string | null
  proveedores: ServerProviderInfo[]
}

type DraftMap = Record<KpiId, { verde: string; ambar: string }>

function toDraftMap(source: typeof DEFAULT_THRESHOLDS): DraftMap {
  return Object.fromEntries(
    KPI_ORDER.map(id => [id, { verde: String(source[id].verde), ambar: String(source[id].ambar) }]),
  ) as DraftMap
}

export default function SettingsPage() {
  const {
    thresholds,
    updateThreshold,
    resetThreshold,
    resetAllThresholds,
    hasCustomThresholds,
    aiSettings,
    updateAISettings,
    resetAISettings,
  } = useAppContext()

  const serverAI = useOperationQuery<ServerAIConfig>('/api/ia/config')
  const [drafts, setDrafts] = useState<DraftMap>(() => toDraftMap(thresholds))
  const [savedNotice, setSavedNotice] = useState('')
  const [aiNotice, setAINotice] = useState('')

  useEffect(() => {
    setDrafts(toDraftMap(thresholds))
  }, [thresholds])

  const aiContext = useMemo(() => ({
    pageTitle: 'Configuración del sistema',
    summary: 'Umbrales de semáforos K1–K7 y configuración del proveedor de análisis por IA.',
    fullData: {
      umbrales_activos: Object.fromEntries(
        KPI_ORDER.map(id => [id, {
          activo: formatThresholdRanges(id, thresholds[id]),
          documento: formatThresholdRanges(id, DEFAULT_THRESHOLDS[id]),
          personalizado: isThresholdModified(id, thresholds[id]),
        }]),
      ),
      ia: {
        proveedor: aiSettings.provider,
        modelo: aiSettings.model,
        usa_base_url_personalizada: Boolean(aiSettings.baseUrl),
      },
    },
    items: [
      {
        id: 'semaforos',
        label: 'Configuración actual de semáforos K1–K7',
        data: thresholds,
      },
    ],
    suggestedPrompts: [
      'Compara los umbrales de semáforo actuales contra los valores por defecto del documento',
    ],
  }), [thresholds, aiSettings.provider, aiSettings.model, aiSettings.baseUrl])

  usePageAIContext(aiContext)

  function handleThresholdChange(id: KpiId, field: 'verde' | 'ambar', raw: string) {
    setSavedNotice('')
    const nextDraft = { ...drafts[id], [field]: raw }
    setDrafts(prev => ({ ...prev, [id]: nextDraft }))
    const parsed = { verde: Number(nextDraft.verde), ambar: Number(nextDraft.ambar) }
    if (nextDraft.verde.trim() !== '' && nextDraft.ambar.trim() !== '' && isThresholdValid(id, parsed)) {
      updateThreshold(id, parsed)
      setSavedNotice(`Semáforo de ${id} actualizado. Los indicadores reflejan el cambio en tiempo real.`)
    }
  }

  function handleResetOne(id: KpiId) {
    resetThreshold(id)
    setSavedNotice(`${id} restablecido al nivel por defecto del documento.`)
  }

  function handleResetAll() {
    resetAllThresholds()
    setSavedNotice('Todos los semáforos (K1–K7) regresaron a los niveles establecidos en el documento (Sección 3.3).')
  }

  const providers = serverAI.data?.proveedores ?? [
    {
      id: 'openai' as AIProviderId,
      nombre: 'OpenAI',
      modelo_defecto: 'gpt-5.4-mini',
      modelos_sugeridos: ['gpt-5.4-mini', 'gpt-5.4', 'gpt-4.1-mini', 'gpt-4o-mini'],
      requiere_base_url: false,
      clave_servidor_configurada: false,
    },
    {
      id: 'anthropic' as AIProviderId,
      nombre: 'Anthropic (Claude)',
      modelo_defecto: 'claude-sonnet-4-5',
      modelos_sugeridos: ['claude-sonnet-4-5', 'claude-haiku-4-5'],
      requiere_base_url: false,
      clave_servidor_configurada: false,
    },
    {
      id: 'gemini' as AIProviderId,
      nombre: 'Google Gemini',
      modelo_defecto: 'gemini-2.5-flash',
      modelos_sugeridos: ['gemini-2.5-flash', 'gemini-2.5-pro'],
      requiere_base_url: false,
      clave_servidor_configurada: false,
    },
    {
      id: 'openai_compatible' as AIProviderId,
      nombre: 'Compatible con OpenAI (Ollama / OpenRouter / Groq / DeepSeek)',
      modelo_defecto: 'gpt-5.4-mini',
      modelos_sugeridos: ['llama3.1:8b', 'openai/gpt-5.4-mini', 'deepseek-chat', 'llama-3.3-70b-versatile'],
      requiere_base_url: true,
      clave_servidor_configurada: false,
    },
  ]

  const currentProviderInfo = providers.find(p => p.id === aiSettings.provider) ?? providers[0]

  return <div className="operation-page settings-grid">
    <div className="operation-heading">
      <div>
        <div className="eyebrow">PARÁMETROS DEL SISTEMA</div>
        <h1>Configuración</h1>
        <p className="intro">Personaliza los niveles de los semáforos de los indicadores (K1–K7) y el proveedor de análisis por IA.</p>
      </div>
    </div>

    <section className="panel operation-stack">
      <div className="operation-subheading">
        <div>
          <h2 style={{ margin: 0, display: 'flex', alignItems: 'center', gap: 8 }}>
            <Sliders size={18} /> Niveles de semáforos (K1–K7)
          </h2>
          <p className="intro">Los cambios se aplican de inmediato en Indicadores, Modo demostración y análisis por IA (guardados localmente sin modificar la base de datos).</p>
        </div>
        <button
          type="button"
          className="operation-secondary"
          disabled={!hasCustomThresholds}
          onClick={handleResetAll}
          style={{ display: 'inline-flex', alignItems: 'center', gap: 6 }}
        >
          <RotateCcw size={14} /> Restablecer valores del documento
        </button>
      </div>

      {savedNotice && <div className="fr04-success" role="status">{savedNotice}</div>}

      <div className="form-table-wrap">
        <table className="threshold-table">
          <thead>
            <tr>
              <th>Indicador</th>
              <th>Criterio</th>
              <th>Umbral Verde</th>
              <th>Umbral Ámbar</th>
              <th>Vista previa activa</th>
              <th>Por defecto (Documento)</th>
              <th>Acción</th>
            </tr>
          </thead>
          <tbody>{KPI_ORDER.map(id => {
            const meta = KPI_METADATA[id]
            const draft = drafts[id]
            const parsed = { verde: Number(draft.verde), ambar: Number(draft.ambar) }
            const valid = draft.verde.trim() !== '' && draft.ambar.trim() !== '' && isThresholdValid(id, parsed)
            const activeRanges = formatThresholdRanges(id, thresholds[id])
            const docRanges = formatThresholdRanges(id, DEFAULT_THRESHOLDS[id])
            const modified = isThresholdModified(id, thresholds[id])

            return <tr key={id}>
              <td>
                <strong>{id} · {meta.label}</strong>
                <div style={{ fontSize: 11, color: '#6b7f90', marginTop: 2 }}>{meta.defaultThresholdBasis}</div>
              </td>
              <td style={{ whiteSpace: 'nowrap', fontSize: 11, color: '#4c6579' }}>
                {meta.higherIsBetter ? 'Mayor es mejor' : 'Menor es mejor'}
              </td>
              <td>
                <input
                  type="number"
                  step={meta.step}
                  aria-label={`Umbral verde para ${id}`}
                  className={'threshold-input' + (!valid ? ' invalid' : '')}
                  value={draft.verde}
                  onChange={e => handleThresholdChange(id, 'verde', e.target.value)}
                />
              </td>
              <td>
                <input
                  type="number"
                  step={meta.step}
                  aria-label={`Umbral ámbar para ${id}`}
                  className={'threshold-input' + (!valid ? ' invalid' : '')}
                  value={draft.ambar}
                  onChange={e => handleThresholdChange(id, 'ambar', e.target.value)}
                />
                {!valid && (
                  <div style={{ fontSize: 10, color: '#b53c36', marginTop: 4 }}>
                    {meta.higherIsBetter ? 'Verde debe ser mayor que Ámbar' : 'Verde (≥0) debe ser menor que Ámbar'}
                  </div>
                )}
              </td>
              <td>
                <div className="demo-semaphore-row">
                  <span className="demo-sem-pill verde">{activeRanges.verde}</span>
                  <span className="demo-sem-pill ambar">{activeRanges.ambar}</span>
                  <span className="demo-sem-pill rojo">{activeRanges.rojo}</span>
                </div>
              </td>
              <td style={{ fontSize: 11, color: '#5b7284' }}>
                V: {docRanges.verde}<br />
                A: {docRanges.ambar}<br />
                R: {docRanges.rojo}
              </td>
              <td>
                <button
                  type="button"
                  className="operation-secondary"
                  disabled={!modified}
                  onClick={() => handleResetOne(id)}
                  style={{ fontSize: 11, padding: '6px 10px' }}
                >
                  Por defecto
                </button>
              </td>
            </tr>
          })}</tbody>
        </table>
      </div>
    </section>

    <section className="panel operation-stack">
      <div className="operation-subheading">
        <div>
          <h2 style={{ margin: 0, display: 'flex', alignItems: 'center', gap: 8 }}>
            <Sparkles size={18} /> Proveedor de análisis por IA
          </h2>
          <p className="intro">Por defecto utiliza OpenAI con el modelo <code>gpt-5.4-mini</code>, y permite cambiar a Anthropic, Google Gemini o cualquier endpoint compatible con OpenAI (Ollama, OpenRouter, Groq, DeepSeek).</p>
        </div>
        <button
          type="button"
          className="operation-secondary"
          onClick={() => {
            resetAISettings()
            setAINotice(`Proveedor restablecido a OpenAI (${DEFAULT_AI_SETTINGS.model}).`)
          }}
          style={{ display: 'inline-flex', alignItems: 'center', gap: 6 }}
        >
          <RotateCcw size={14} /> Restablecer OpenAI (gpt-5.4-mini)
        </button>
      </div>

      {aiNotice && <div className="fr04-success" role="status">{aiNotice}</div>}

      <div className="provider-status-grid">
        {providers.map(p => (
          <button
            key={p.id}
            type="button"
            className={'provider-card' + (aiSettings.provider === p.id ? ' selected' : '')}
            style={{ textAlign: 'left' }}
            onClick={() => {
              setAINotice('')
              updateAISettings({ provider: p.id, model: p.modelo_defecto })
            }}
          >
            <strong>{p.nombre}</strong>
            <span style={{ fontSize: 11, color: '#597082' }}>Defecto: <code>{p.modelo_defecto}</code></span>
            <span style={{ fontSize: 11, color: p.clave_servidor_configurada ? '#0e786b' : '#7c5d19', display: 'inline-flex', alignItems: 'center', gap: 5 }}>
              {p.clave_servidor_configurada
                ? <><CheckCircle2 size={13} /> Clave configurada en servidor (.env)</>
                : <><KeyRound size={13} /> Requiere clave en .env o sesión</>}
            </span>
          </button>
        ))}
      </div>

      <div className="operation-form-grid">
        <label>Proveedor activo
          <select
            value={aiSettings.provider}
            onChange={e => {
              const nextProvider = e.target.value as AIProviderId
              const meta = providers.find(item => item.id === nextProvider)
              updateAISettings({ provider: nextProvider, model: meta?.modelo_defecto ?? aiSettings.model })
              setAINotice('')
            }}
          >
            {providers.map(p => <option key={p.id} value={p.id}>{p.nombre}</option>)}
          </select>
        </label>

        <label>Modelo
          <input
            value={aiSettings.model}
            maxLength={120}
            list="ai-model-suggestions"
            placeholder={currentProviderInfo.modelo_defecto}
            onChange={e => { updateAISettings({ model: e.target.value }); setAINotice('') }}
          />
          <datalist id="ai-model-suggestions">
            {currentProviderInfo.modelos_sugeridos.map(m => <option key={m} value={m} />)}
          </datalist>
        </label>

        {currentProviderInfo.requiere_base_url && (
          <label>URL base del servidor compatible (http/https)
            <input
              type="url"
              value={aiSettings.baseUrl}
              maxLength={300}
              placeholder="Ej. http://localhost:11434/v1 o https://openrouter.ai/api/v1"
              onChange={e => { updateAISettings({ baseUrl: e.target.value }); setAINotice('') }}
            />
          </label>
        )}

        <label>Clave API temporal de sesión (opcional)
          <input
            type="password"
            autoComplete="off"
            value={aiSettings.sessionApiKey}
            maxLength={300}
            placeholder={currentProviderInfo.clave_servidor_configurada ? 'Opcional: sobrescribe clave del servidor' : 'Ingresa tu API key (solo esta sesión)'}
            onChange={e => { updateAISettings({ sessionApiKey: e.target.value }); setAINotice('') }}
          />
        </label>
      </div>

      <p className="operation-help">
        La clave API ingresada aquí se guarda únicamente en <code>sessionStorage</code> del navegador (se borra al cerrar la pestaña) y nunca se almacena en la base de datos ni en disco. Para uso permanente en local, define <code>OPENAI_API_KEY</code>, <code>ANTHROPIC_API_KEY</code> o <code>GEMINI_API_KEY</code> en <code>software/.env</code>.
      </p>
    </section>
  </div>
}
