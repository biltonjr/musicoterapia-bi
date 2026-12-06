import { createContext, useCallback, useContext, useEffect, useMemo, useState } from 'react'
import type { ReactNode } from 'react'
import { DEFAULT_THRESHOLDS, KPI_ORDER, isThresholdModified, isThresholdValid } from './metadata'
import type { KpiId, ThresholdMap, ThresholdRule } from './metadata'

export type AIProviderId = 'openai' | 'anthropic' | 'gemini' | 'openai_compatible'

export type AISettings = {
  provider: AIProviderId
  model: string
  baseUrl: string
  sessionApiKey: string
}

export type AIContextItem = {
  id: string
  label: string
  description?: string
  data: unknown
}

export type PageAIContext = {
  pageTitle: string
  summary: string
  fullScopeLabel?: string
  fullData: unknown
  items: AIContextItem[]
  suggestedPrompts?: string[]
}

type AIDrawerState = { trigger: HTMLElement; context?: PageAIContext }

type AppContextValue = {
  demoMode: boolean
  setDemoMode: (value: boolean) => void
  toggleDemoMode: () => void
  thresholds: ThresholdMap
  updateThreshold: (id: KpiId, rule: ThresholdRule) => void
  resetThreshold: (id: KpiId) => void
  resetAllThresholds: () => void
  hasCustomThresholds: boolean
  aiSettings: AISettings
  updateAISettings: (next: Partial<AISettings>) => void
  resetAISettings: () => void
  aiDrawer: AIDrawerState | null
  openAIDrawer: (trigger: HTMLElement, context?: PageAIContext) => void
  closeAIDrawer: () => void
  pageAIContext: PageAIContext | null
  setPageAIContext: (ctx: PageAIContext | null) => void
}

const DEMO_STORAGE_KEY = 'musicoterapia_demo_mode_v1'
const THRESHOLDS_STORAGE_KEY = 'musicoterapia_thresholds_v1'
const AI_SETTINGS_STORAGE_KEY = 'musicoterapia_ai_settings_v1'
const AI_KEY_SESSION_KEY = 'musicoterapia_ai_session_key_v1'

export const DEFAULT_AI_SETTINGS: AISettings = {
  provider: 'openai',
  model: 'gpt-5.4-mini',
  baseUrl: '',
  sessionApiKey: '',
}

function loadDemoMode(): boolean {
  try {
    return window.localStorage.getItem(DEMO_STORAGE_KEY) === 'true'
  } catch {
    return false
  }
}

function loadThresholds(): ThresholdMap {
  try {
    const raw = window.localStorage.getItem(THRESHOLDS_STORAGE_KEY)
    if (!raw) return { ...DEFAULT_THRESHOLDS }
    const parsed = JSON.parse(raw) as Partial<ThresholdMap>
    const result = { ...DEFAULT_THRESHOLDS }
    for (const id of KPI_ORDER) {
      const candidate = parsed[id]
      if (candidate && typeof candidate.verde === 'number' && typeof candidate.ambar === 'number' && isThresholdValid(id, candidate)) {
        result[id] = { verde: candidate.verde, ambar: candidate.ambar }
      }
    }
    return result
  } catch {
    return { ...DEFAULT_THRESHOLDS }
  }
}

function loadAISettings(): AISettings {
  const validProviders: AIProviderId[] = ['openai', 'anthropic', 'gemini', 'openai_compatible']
  let base: Omit<AISettings, 'sessionApiKey'> = {
    provider: DEFAULT_AI_SETTINGS.provider,
    model: DEFAULT_AI_SETTINGS.model,
    baseUrl: DEFAULT_AI_SETTINGS.baseUrl,
  }
  try {
    const raw = window.localStorage.getItem(AI_SETTINGS_STORAGE_KEY)
    if (raw) {
      const parsed = JSON.parse(raw) as Partial<Omit<AISettings, 'sessionApiKey'>>
      if (parsed.provider && validProviders.includes(parsed.provider)) {
        base.provider = parsed.provider
      }
      if (typeof parsed.model === 'string' && parsed.model.trim()) {
        base.model = parsed.model.trim()
      }
      if (typeof parsed.baseUrl === 'string') {
        base.baseUrl = parsed.baseUrl.trim()
      }
    }
  } catch {
    // ignore malformed storage
  }
  let sessionApiKey = ''
  try {
    sessionApiKey = window.sessionStorage.getItem(AI_KEY_SESSION_KEY) ?? ''
  } catch {
    sessionApiKey = ''
  }
  return { ...base, sessionApiKey }
}

const AppContext = createContext<AppContextValue | null>(null)

export function AppProvider({ children }: { children: ReactNode }) {
  const [demoMode, setDemoModeState] = useState<boolean>(loadDemoMode)
  const [thresholds, setThresholds] = useState<ThresholdMap>(loadThresholds)
  const [aiSettings, setAISettings] = useState<AISettings>(loadAISettings)
  const [aiDrawer, setAIDrawer] = useState<AIDrawerState | null>(null)
  const openAIDrawer = useCallback((trigger: HTMLElement, context?: PageAIContext) => {
    setAIDrawer({ trigger, context })
  }, [])
  const closeAIDrawer = useCallback(() => setAIDrawer(null), [])
  const [pageAIContext, setPageAIContext] = useState<PageAIContext | null>(null)

  const setDemoMode = useCallback((value: boolean) => {
    setDemoModeState(value)
    try {
      window.localStorage.setItem(DEMO_STORAGE_KEY, String(value))
    } catch {
      // ignore storage errors
    }
  }, [])

  const toggleDemoMode = useCallback(() => {
    setDemoModeState(prev => {
      const next = !prev
      try {
        window.localStorage.setItem(DEMO_STORAGE_KEY, String(next))
      } catch {
        // ignore storage errors
      }
      return next
    })
  }, [])

  const persistThresholds = useCallback((next: ThresholdMap) => {
    try {
      window.localStorage.setItem(THRESHOLDS_STORAGE_KEY, JSON.stringify(next))
    } catch {
      // ignore storage errors
    }
  }, [])

  const updateThreshold = useCallback((id: KpiId, rule: ThresholdRule) => {
    if (!isThresholdValid(id, rule)) return
    setThresholds(prev => {
      const next = { ...prev, [id]: { verde: rule.verde, ambar: rule.ambar } }
      persistThresholds(next)
      return next
    })
  }, [persistThresholds])

  const resetThreshold = useCallback((id: KpiId) => {
    setThresholds(prev => {
      const next = { ...prev, [id]: { ...DEFAULT_THRESHOLDS[id] } }
      persistThresholds(next)
      return next
    })
  }, [persistThresholds])

  const resetAllThresholds = useCallback(() => {
    const next = { ...DEFAULT_THRESHOLDS }
    setThresholds(next)
    try {
      window.localStorage.removeItem(THRESHOLDS_STORAGE_KEY)
    } catch {
      // ignore storage errors
    }
  }, [])

  const hasCustomThresholds = useMemo(
    () => KPI_ORDER.some(id => isThresholdModified(id, thresholds[id])),
    [thresholds],
  )

  const updateAISettings = useCallback((partial: Partial<AISettings>) => {
    setAISettings(prev => {
      const next: AISettings = { ...prev, ...partial }
      try {
        window.localStorage.setItem(
          AI_SETTINGS_STORAGE_KEY,
          JSON.stringify({ provider: next.provider, model: next.model, baseUrl: next.baseUrl }),
        )
        if (next.sessionApiKey) {
          window.sessionStorage.setItem(AI_KEY_SESSION_KEY, next.sessionApiKey)
        } else {
          window.sessionStorage.removeItem(AI_KEY_SESSION_KEY)
        }
      } catch {
        // ignore storage errors
      }
      return next
    })
  }, [])

  const resetAISettings = useCallback(() => {
    setAISettings({ ...DEFAULT_AI_SETTINGS })
    try {
      window.localStorage.removeItem(AI_SETTINGS_STORAGE_KEY)
      window.sessionStorage.removeItem(AI_KEY_SESSION_KEY)
    } catch {
      // ignore storage errors
    }
  }, [])

  const value = useMemo<AppContextValue>(() => ({
    demoMode,
    setDemoMode,
    toggleDemoMode,
    thresholds,
    updateThreshold,
    resetThreshold,
    resetAllThresholds,
    hasCustomThresholds,
    aiSettings,
    updateAISettings,
    resetAISettings,
    aiDrawer,
    openAIDrawer,
    closeAIDrawer,
    pageAIContext,
    setPageAIContext,
  }), [
    demoMode, setDemoMode, toggleDemoMode,
    thresholds, updateThreshold, resetThreshold, resetAllThresholds, hasCustomThresholds,
    aiSettings, updateAISettings, resetAISettings,
    aiDrawer, openAIDrawer, closeAIDrawer, pageAIContext,
  ])

  return <AppContext.Provider value={value}>{children}</AppContext.Provider>
}

export function useAppContext() {
  const ctx = useContext(AppContext)
  if (!ctx) throw new Error('useAppContext debe usarse dentro de AppProvider')
  return ctx
}

export function usePageAIContext(ctx: PageAIContext | null) {
  const { setPageAIContext } = useAppContext()
  useEffect(() => {
    setPageAIContext(ctx)
    return () => setPageAIContext(null)
  }, [ctx, setPageAIContext])
}
