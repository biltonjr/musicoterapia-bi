import { expect, test } from '@playwright/test'
import type { Page } from '@playwright/test'

const sessions = {
  valoradas: 10, positivas: 8, minutos: 120, latencia: 14, con_respuesta: 7, sin_respuesta: 3,
  agitacion_antes: 9, agitacion_despues: 6, con_agitacion: 3,
}
const adherence = { sesiones: 6, minutos: 70, en_intervencion: 3, cumplen: 2 }
const evaluations = {
  puntaje_cmai: 169, evaluaciones_cmai: 3, pares_cmai: 1, basal_cmai: 64, seguimiento_cmai: 54,
  reduccion_cmai: 10, respondedores_cmai: 1,
  puntaje_csdd: 39, evaluaciones_csdd: 3, pares_csdd: 1, basal_csdd: 15, seguimiento_csdd: 8,
  reduccion_csdd: 7, basal_csdd_mayor_10: 1, cruzan_corte_csdd: 1,
}
const cognitive = { puntaje: 72, evaluaciones: 3, pacientes: 2, puntaje_ultimo: 49, pacientes_con_variacion: 1, variacion: 3 }
const agitation = { episodios: 12, turnos: 8, episodios_inicial: 8, turnos_inicial: 4, episodios_reciente: 4, turnos_reciente: 4 }
const comparison = { tasa_inicial: 2, tasa_reciente: 1, k7: 1, comparables: 2, bajaron: 1, subieron: 0 }

async function mockDimensionalAPI(page: Page) {
  const requests: unknown[] = []
  await page.route('**/api/**', async route => {
    const url = new URL(route.request().url())
    if (url.pathname === '/api/auth/sesion') return route.fulfill({ json: {
      codigo_personal: 'PRUEBA', nombre_completo: 'Sesión sintética', rol: 'DIRECTOR',
      alcance_datos: 'GLOBAL', solo_lectura: true, permisos: { ver_respuesta: true },
    } })
    if (url.pathname === '/api/ia/analizar') {
      requests.push(route.request().postDataJSON())
      return route.fulfill({ json: {
        proveedor_nombre: 'Simulado', modelo: 'prueba', analisis: 'Resultado dimensional de prueba.',
      } })
    }
    if (url.pathname.endsWith('/valores')) return route.fulfill({ json: {
      valores: ['HIBRIDO', 'SINTETICO_IA', 'Incluido', 'Excluido'].map(valor => ({ valor, etiqueta: valor, disponible: true })),
      hay_mas: false,
    } })

    const pageNumber = Number(url.searchParams.get('pagina_filas') ?? 1)
    const patientLevel = url.searchParams.get('filas') === 'paciente'
    const group = patientLevel
      ? { valor: 'QA-IDENTIFICADOR', etiqueta: 'QA-PACIENTE' }
      : { valor: String(2022 + pageNumber), etiqueta: String(2022 + pageNumber) }
    const paginated = { paginas_filas: 2, trimestres: [] }
    const sheets: Record<string, object> = {
      sesiones: { ...paginated, total: sessions, columnas: [], filas: [group],
        celdas: [{ fila: group.valor, medidas: sessions }] },
      adherencia: { ...paginated, total: adherence, filas: [{ ...group, medidas: adherence }],
        distribucion: { cumplen: 2, falta_frecuencia: 1, falta_duracion: 0, faltan_ambas: 0 },
        semanas: [], etapas: [], matriz: [], dosis: [] },
      evaluaciones: { ...paginated, total: evaluations, filas: [{ ...group, medidas: evaluations }] },
      mmse: { ...paginated, total: cognitive, filas: [{ ...group, medidas: cognitive }] },
      agitacion: { ...paginated, total: agitation, comparacion: comparison,
        filas: [{ ...group, medidas: agitation, comparacion: comparison }] },
    }
    const result = sheets[url.pathname.split('/').at(-1) ?? '']
    return result ? route.fulfill({ json: result }) : route.fulfill({ status: 404 })
  })
  return requests
}

test('analiza el corte de cada pestaña y conserva el foco en vista ampliada', async ({ page }) => {
  const requests = await mockDimensionalAPI(page)
  await page.goto('/')
  const scenarios = [
    ['Sesiones', 'Sesiones por', { K1_experiencia_positiva_pct: 80, K6_tiempo_hasta_primera_respuesta_min: 2 }],
    ['Adherencia', 'Adherencia por', { K4_adherencia_pct: 100 * 2 / 3 }],
    ['CMAI y CSDD', 'CMAI y CSDD por', { K2_CMAI: { reduction: 10 }, K3_CSDD: { reduction: 7 } }],
    ['MMSE', 'Evaluación cognitiva (MMSE) por', { K5_ultimo_MMSE: 24.5 }],
    ['Agitación por turno', 'Agitación por', { K7: { k7: 1 } }],
  ] as const

  for (const [index, [tab, title, indicators]] of scenarios.entries()) {
    await page.getByRole('tab', { name: tab, exact: true }).click()
    const panel = page.getByRole('tabpanel', { name: tab, exact: true })
    if (tab === 'Agitación por turno') await panel.getByRole('button', { name: 'Ampliar análisis' }).click()
    const trigger = panel.getByRole('button', { name: 'Analizar con IA' })
    await trigger.click()
    const drawer = page.getByRole('dialog', { name: 'Análisis por IA' })
    await expect(drawer.getByRole('button', { name: 'Este análisis dimensional' })).toBeVisible()
    expect(requests).toHaveLength(index)
    await drawer.getByRole('button', { name: 'Generar análisis' }).click()
    await expect(drawer.getByText('Resultado dimensional de prueba.')).toBeVisible()
    expect(requests.at(-1)).toMatchObject({
      pagina: expect.stringContaining(title),
      contexto: {
        corte: { periodo: { desde: '2022-01-01', hasta: '2024-12-31' },
          filtros: expect.arrayContaining([{ nivel: 'escenario', etiqueta: 'Híbrido' }]) },
        totales_del_corte: { indicadores: indicators },
        detalle: { pagina_visible: 1, filas_visibles: [{ grupo: '2023' }] },
      },
    })
    await drawer.getByRole('button', { name: 'Cerrar panel de IA' }).click()
    await expect(trigger).toBeFocused()
  }
})

test('recoge el filtro actual y omite las filas individuales de pacientes', async ({ page }) => {
  const requests = await mockDimensionalAPI(page)
  await page.goto('/')
  const panel = page.getByRole('tabpanel', { name: 'Sesiones' })
  await panel.getByRole('combobox', { name: 'Escenario', exact: true }).selectOption('SINTETICO_IA')
  await panel.getByRole('combobox', { name: 'Dimensión', exact: true }).selectOption('Paciente')
  await panel.getByRole('combobox', { name: 'Nivel', exact: true }).selectOption('paciente')
  await expect(panel.getByText('QA-PACIENTE', { exact: true }).first()).toBeVisible()
  await panel.getByRole('button', { name: 'Analizar con IA' }).click()
  const drawer = page.getByRole('dialog', { name: 'Análisis por IA' })
  await drawer.getByRole('button', { name: 'Generar análisis' }).click()
  await expect(drawer.getByText('Resultado dimensional de prueba.')).toBeVisible()
  expect(requests[0]).toMatchObject({ contexto: { corte: {
    filtros: expect.arrayContaining([{ nivel: 'escenario', etiqueta: 'Sintético IA' }]),
  } } })
  expect(JSON.stringify(requests[0])).not.toContain('QA-PACIENTE')
  expect(JSON.stringify(requests[0])).not.toContain('QA-IDENTIFICADOR')
})
