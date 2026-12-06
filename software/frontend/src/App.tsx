import { lazy, Suspense, useState } from 'react'
import {
  BarChart3,
  CalendarCheck,
  ClipboardList,
  Grid3X3,
  Music2,
  Presentation,
  Settings,
  Sparkles,
  Users,
} from 'lucide-react'
import AIDrawer from './AIDrawer'
import { useAppContext } from './AppContext'
import { useSession } from './Auth'
import DashboardPage from './DashboardPage'
import FR04Page from './FR04Page'
import PatientFormsPage from './PatientFormsPage'
import PatientsPage from './PatientsPage'
import SessionsPage from './SessionsPage'
import SettingsPage from './SettingsPage'

const DimensionalAnalysisPage = lazy(() => import('./DimensionalAnalysisPage'))

const sections = {
  dashboard: { title: 'Indicadores', Icon: BarChart3 },
  dimensional: { title: 'Análisis dimensionales', Icon: Grid3X3 },
  forms: { title: 'Formularios de Pacientes', Icon: ClipboardList },
  patients: { title: 'Pacientes', Icon: Users },
  sessions: { title: 'Sesiones', Icon: Music2 },
  fr04: { title: 'Control semanal', Icon: CalendarCheck },
  settings: { title: 'Configuración', Icon: Settings },
}
type Section = keyof typeof sections

export default function App() {
  const { user, signOut, signingOut, signOutError } = useSession()
  const { demoMode, toggleDemoMode, openAIDrawer } = useAppContext()
  const { ver_tablero, ver_fr04, registrar_sesiones, registrar_altas, registrar_perfil_clinico, registrar_preferencias } = user.permisos
  const allowed: Record<Section, boolean> = {
    dashboard: ver_tablero,
    dimensional: user.rol === 'DIRECTOR' && user.alcance_datos === 'GLOBAL' && user.permisos.ver_respuesta,
    forms: true,
    patients: registrar_altas || registrar_perfil_clinico || registrar_preferencias,
    sessions: registrar_sesiones,
    fr04: ver_fr04,
    settings: true,
  }
  const navigation = (Object.keys(sections) as Section[]).filter(key => allowed[key])
  const [selected, setSelected] = useState<Section | null>(null)
  const section = selected && allowed[selected] ? selected : navigation[0]

  return <div className="app-shell">
    <aside className="sidebar">
      <div className="brand">
        <div className="brand-icon"><Music2 size={21} /></div>
        <div><strong>Musicoterapia</strong><span>INTELIGENCIA DE NEGOCIOS</span></div>
      </div>
      <nav className="module-navigation" aria-label="Módulos">
        {navigation.map(key => {
          const NavIcon = sections[key].Icon
          return <button
            key={key}
            type="button"
            className={'nav-button' + (section === key ? ' nav-active' : '')}
            aria-current={section === key ? 'page' : undefined}
            onClick={() => setSelected(key)}
          >
            <NavIcon size={18} />
            {sections[key].title}
          </button>
        })}
      </nav>
      <div className="sidebar-footer">Alzheimer y musicoterapia · 2022–2024</div>
    </aside>

    <div className="content">
      <header className="topbar">
        <span>{section ? sections[section].title.toUpperCase() : 'CUENTA'}</span>
        <div className="topbar-right">
          {section !== 'dimensional' && <div className="topbar-controls">
            <button
              type="button"
              className={'demo-toggle' + (demoMode ? ' active' : '')}
              aria-pressed={demoMode}
              onClick={toggleDemoMode}
              title="Muestra citas textuales, adaptaciones, fuentes DOI y configuración de semáforos"
            >
              <span className="demo-dot" aria-hidden="true" />
              <Presentation size={14} />
              Modo demostración
            </button>
            <button
              type="button"
              className="ai-trigger-btn"
              onClick={event => openAIDrawer(event.currentTarget)}
            >
              <Sparkles size={14} />
              Analizar con IA
            </button>
          </div>}
          <div className="account-menu">
            <span>{user.nombre_completo}</span>
            <button type="button" onClick={signOut} disabled={signingOut}>{signingOut ? 'Cerrando…' : 'Cerrar sesión'}</button>
          </div>
        </div>
      </header>
      <main key={section} className="page-scroll" tabIndex={0}>
        <div className={section === 'dimensional' ? 'page dimensional-page-container' : 'page'}>
          {user.solo_lectura && <p className="source-pill mode-pill">{user.origen_datos === 'azure' ? 'Azure SQL' : 'Base local'} · Solo lectura</p>}
          {demoMode && section !== 'dimensional' && (
            <div className="demo-banner" role="status">
              <strong><Presentation size={15} /> Modo demostración activo:</strong>
              <span>Se muestran las fórmulas y valores desglosados de cada medida, configuración de semáforos, fichas origen, citas textuales, adaptaciones y referencias APA/DOI en Indicadores y Formularios de Pacientes.</span>
              <button type="button" className="operation-secondary" style={{ fontSize: 11, padding: '5px 10px' }} onClick={toggleDemoMode}>
                Desactivar
              </button>
            </div>
          )}
          {signOutError && <div className="error-panel" role="alert">{signOutError}</div>}
          {section === 'dashboard' ? <DashboardPage />
            : section === 'dimensional' ? <Suspense fallback={<p role="status">Cargando análisis dimensionales…</p>}><DimensionalAnalysisPage /></Suspense>
            : section === 'forms' ? <PatientFormsPage />
              : section === 'fr04' ? <FR04Page />
                : section === 'patients' ? <PatientsPage />
                  : section === 'sessions' ? <SessionsPage />
                    : section === 'settings' ? <SettingsPage />
                      : <section className="panel"><h1>Tu cuenta está activa</h1><p>Tu rol no dispone de acceso a los módulos actuales.</p></section>}
        </div>
      </main>
    </div>

    <AIDrawer onOpenSettings={() => setSelected('settings')} />
  </div>
}
