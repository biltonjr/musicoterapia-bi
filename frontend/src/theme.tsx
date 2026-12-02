import { useEffect, useState } from 'react'

export type ThemeChoice = 'light' | 'dark'
const STORAGE_KEY = 'musicoterapia-theme'

function readStored(): ThemeChoice | null {
  try {
    const value = window.localStorage.getItem(STORAGE_KEY)
    return value === 'light' || value === 'dark' ? value : null
  } catch { return null }
}

function systemTheme(): ThemeChoice {
  return window.matchMedia?.('(prefers-color-scheme: dark)').matches ? 'dark' : 'light'
}

export function currentTheme(): ThemeChoice {
  const attribute = document.documentElement.dataset.theme
  return attribute === 'light' || attribute === 'dark' ? attribute : systemTheme()
}

function apply(theme: ThemeChoice | null) {
  if (theme) document.documentElement.dataset.theme = theme
  else delete document.documentElement.dataset.theme
  const meta = document.querySelector('meta[name="theme-color"]')
  if (meta) meta.setAttribute('content', (theme ?? systemTheme()) === 'dark' ? '#0b1420' : '#0f1c2e')
}

/** Aplica la elección guardada; sin elección, el tema sigue al sistema. */
export function initTheme() { apply(readStored()) }

/** Tema efectivo; se actualiza al cambiar la elección o la preferencia del sistema. */
export function useTheme(): ThemeChoice {
  const [theme, setTheme] = useState<ThemeChoice>(currentTheme)
  useEffect(() => {
    const update = () => setTheme(currentTheme())
    const observer = new MutationObserver(update)
    observer.observe(document.documentElement, { attributes: true, attributeFilter: ['data-theme'] })
    const query = window.matchMedia?.('(prefers-color-scheme: dark)')
    query?.addEventListener('change', update)
    return () => { observer.disconnect(); query?.removeEventListener('change', update) }
  }, [])
  return theme
}

export function ThemeToggle() {
  const theme = useTheme()
  const next: ThemeChoice = theme === 'dark' ? 'light' : 'dark'
  const toggle = () => {
    apply(next)
    try { window.localStorage.setItem(STORAGE_KEY, next) } catch { /* sin almacenamiento disponible */ }
  }
  return <button type="button" className="theme-toggle" onClick={toggle} role="switch" aria-checked={theme === 'dark'}
    aria-label="Modo oscuro" title={theme === 'dark' ? 'Cambiar a tema claro' : 'Cambiar a tema oscuro'}>
    <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8"
      strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
      {theme === 'dark'
        ? <><circle cx="12" cy="12" r="4" /><path d="M12 2v2m0 16v2M4.9 4.9l1.4 1.4m11.4 11.4 1.4 1.4M2 12h2m16 0h2M4.9 19.1l1.4-1.4m11.4-11.4 1.4-1.4" /></>
        : <path d="M21 12.8A9 9 0 1 1 11.2 3a7 7 0 0 0 9.8 9.8z" />}
    </svg>
    <span>{theme === 'dark' ? 'Claro' : 'Oscuro'}</span>
  </button>
}
