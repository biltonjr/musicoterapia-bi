import { expect, test } from '@playwright/test'
import type { Page } from '@playwright/test'

const patients = [1, 2].map(id => ({
  id_paciente: id,
  codigo_paciente: `QA-${id}`,
  escenario: 'HIBRIDO',
  sexo: 'F',
  fecha_ingreso_programa: '2024-01-01',
  fecha_salida_programa: null,
  nivel_alzheimer_codigo: '0.5',
}))

const pagination = { pagina: 1, tamano_pagina: 25, total_paginas: 1, hay_mas: false }

async function mockPatientApi(page: Page, { restricted = false, therapist = false } = {}) {
  const payloads: unknown[] = []
  const detailRequests: string[] = []
  await page.route('**/api/**', async route => {
    const url = new URL(route.request().url())
    if (url.pathname === '/api/auth/sesion') {
      return route.fulfill({ json: {
        codigo_personal: 'PRUEBA', nombre_completo: 'Sesión sintética', rol: therapist ? 'TERAPEUTA' : restricted ? 'CUIDADOR' : 'DIRECTOR',
        alcance_datos: restricted ? 'PROPIOS' : 'GLOBAL', solo_lectura: true, permisos: { registrar_altas: true },
      } })
    }
    if (url.pathname === '/api/ia/analizar') {
      payloads.push(route.request().postDataJSON())
      return route.fulfill({ json: { proveedor_nombre: 'Simulado', modelo: 'prueba', analisis: 'Resultado sintético.' } })
    }
    if (['/api/formularios/pacientes', '/api/pacientes'].includes(url.pathname)) {
      return route.fulfill({ json: { ...pagination, total: patients.length, pacientes: patients } })
    }
    const formRoute = url.pathname.match(/^\/api\/formularios\/pacientes\/(\d+)\/(resumen|FR0[1-8])$/)
    if (formRoute) {
      const [, id, code] = formRoute
      const patient = patients[Number(id) - 1]
      if (code === 'resumen') {
        const forms = Array.from({ length: 8 }, (_, i) => ({
          codigo: `FR0${i + 1}`, nombre: `Formulario ${i + 1}`, origen: 'OLTP', registros: 2,
          restringido: (restricted || therapist) && [4, 5, 6].includes(i),
          solo_preferencias: therapist && i === 0,
        }))
        return route.fulfill({ json: { paciente: patient, formularios: forms, fuente: 'OLTP' } })
      }
      detailRequests.push(code)
      if (therapist && code === 'FR01') {
        return route.fulfill({ json: {
          ...pagination, paciente: patient, codigo: code, origen: 'OLTP', total: 1, registros: [],
          solo_preferencias: true, preferencias_musicales: { preferencias: 'Boleros', musica_a_evitar: 'Marchas' },
        } })
      }
      const number = Number(url.searchParams.get('pagina') ?? 1)
      const weekly = code === 'FR04'
      const records = weekly ? [{
        semana_iso: `2024-S0${number}`, semana_inicio: `2024-01-0${number}`, semana_fin: '2024-01-07',
        sesiones_realizadas: 3, minutos_realizados: 30, segundos_realizados: 1800, clasificacion: 'CUMPLE',
      }] : []
      return route.fulfill({ json: {
        ...pagination, paciente: patient, codigo: code, origen: 'OLTP', total: records.length,
        pagina: number, total_paginas: weekly ? 2 : 1, hay_mas: weekly && number === 1, registros: records,
      } })
    }
    if (url.pathname === '/api/pacientes/1') {
      return route.fulfill({ json: { paciente: patients[0], perfil_clinico: null, medicamentos: [], preferencias: null } })
    }
    return route.fulfill({ status: 404, json: { detail: 'Ruta fuera de esta prueba' } })
  })
  return { payloads, detailRequests }
}

test('analiza el formulario y la página activos y conserva el foco al cerrar', async ({ page }) => {
  const { payloads } = await mockPatientApi(page)
  await page.goto('/')
  await page.getByRole('button', { name: 'Abrir sesiones de QA-1' }).click()
  const forms = page.getByRole('dialog', { name: 'QA-1' })
  const aiButton = forms.getByRole('button', { name: 'Analizar con IA' })
  const ai = page.getByRole('dialog', { name: 'Análisis por IA' })

  await forms.getByRole('tab', { name: /FR04/ }).click()
  await forms.getByRole('button', { name: 'Siguiente' }).click()
  await aiButton.click()
  await ai.getByRole('button', { name: 'Generar análisis' }).click()
  await expect(ai.getByText('Resultado sintético.')).toBeVisible()
  expect(payloads[0]).toMatchObject({ contexto: {
    paciente: { codigo_paciente: 'QA-1' }, formulario_actual: {
      codigo: 'FR04', pagina: 2, registros_visibles: [{ semana_iso: '2024-S02' }],
    },
  } })
  await page.keyboard.press('Escape')
  await expect(ai).toBeHidden()
  await expect(forms).toBeVisible()
  await expect(aiButton).toBeFocused()

  await forms.getByRole('tab', { name: /FR03/ }).click()
  await aiButton.click()
  await expect(ai.getByText('Resultado sintético.')).toHaveCount(0)
  await ai.getByRole('button', { name: 'Generar análisis' }).click()
  await expect.poll(() => payloads.length).toBe(2)
  expect(payloads[1]).toMatchObject({ contexto: {
    paciente: { codigo_paciente: 'QA-1' }, formulario_actual: { codigo: 'FR03', pagina: 1, registros_visibles: [] },
  } })

  await ai.getByRole('button', { name: 'Cerrar panel de IA' }).click()
  await forms.getByRole('button', { name: 'Cerrar formularios' }).click()
  await page.getByRole('button', { name: 'Abrir sesiones de QA-2' }).click()
  await page.getByRole('dialog', { name: 'QA-2' }).getByRole('button', { name: 'Analizar con IA' }).click()
  await ai.getByRole('button', { name: 'Generar análisis' }).click()
  await expect.poll(() => payloads.length).toBe(3)
  expect(payloads[2]).toMatchObject({ contexto: {
    paciente: { codigo_paciente: 'QA-2' }, formulario_actual: { codigo: 'FR02', pagina: 1, registros_visibles: [] },
  } })
})

test('bloquea la IA para formularios restringidos', async ({ page }) => {
  const { payloads, detailRequests } = await mockPatientApi(page, { restricted: true })
  await page.goto('/')
  await page.getByRole('button', { name: 'Abrir evaluaciones de QA-1' }).click()
  const forms = page.getByRole('dialog', { name: 'QA-1' })
  await expect(forms.getByRole('tab', { name: /FR05/ })).toBeDisabled()
  await expect(forms.getByRole('button', { name: 'Analizar con IA' })).toBeDisabled()
  expect(detailRequests).toEqual([])
  expect(payloads).toEqual([])
})

test('FR01 del terapeuta muestra únicamente preferencias musicales', async ({ page }) => {
  const { payloads } = await mockPatientApi(page, { therapist: true })
  await page.goto('/')
  await page.getByRole('button', { name: 'Abrir preferencias musicales de QA-1' }).click()
  const forms = page.getByRole('dialog', { name: 'QA-1' })
  await expect(forms.getByText('Boleros')).toBeVisible()
  await expect(forms.getByText('Marchas')).toBeVisible()
  await expect(forms.getByText('Genotipo APOE')).toHaveCount(0)
  await expect(forms.getByText('Identificación y programa')).toHaveCount(0)
  await forms.getByRole('button', { name: 'Analizar con IA' }).click()
  await page.getByRole('dialog', { name: 'Análisis por IA' }).getByRole('button', { name: 'Generar análisis' }).click()
  await expect.poll(() => payloads.length).toBe(1)
  expect(payloads[0]).toMatchObject({ contexto: {
    preferencias_musicales: { preferencias: 'Boleros', musica_a_evitar: 'Marchas' },
  } })
  expect(JSON.stringify(payloads[0])).not.toContain('QA-1')
})

test('la ficha de Pacientes recupera el foco al cerrar el panel de IA', async ({ page }) => {
  await mockPatientApi(page)
  await page.goto('/')
  await page.getByRole('button', { name: 'Pacientes', exact: true }).click()
  await page.getByRole('button', { name: 'Ver ficha de QA-1' }).click()
  const patient = page.getByRole('dialog', { name: 'QA-1' })
  const aiButton = patient.getByRole('button', { name: 'Analizar con IA' })
  await aiButton.click()
  await expect(page.getByRole('dialog', { name: 'Análisis por IA' }).getByText('Paciente QA-1 (FR01)')).toBeVisible()
  await page.keyboard.press('Escape')
  await expect(patient).toBeVisible()
  await expect(aiButton).toBeFocused()
})
