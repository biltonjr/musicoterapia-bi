import React from 'react'
import ReactDOM from 'react-dom/client'
import App from './App'
import { AuthGate } from './Auth'
import { initTheme } from './theme'
import './theme.css'
import './style.css'
import './auth.css'
import './operations.css'
import './records.css'
import './responsive.css'

initTheme()

ReactDOM.createRoot(document.getElementById('root')!).render(
  <React.StrictMode>
    <AuthGate><App /></AuthGate>
  </React.StrictMode>,
)
