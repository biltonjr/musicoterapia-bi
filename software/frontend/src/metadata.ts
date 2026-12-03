export type KpiId = 'K1' | 'K2' | 'K3' | 'K4' | 'K5' | 'K6' | 'K7'
export type FormCode = 'FR01' | 'FR02' | 'FR03' | 'FR04' | 'FR05' | 'FR06' | 'FR07' | 'FR08'
export type SemaphoreStatus = 'verde' | 'ambar' | 'rojo' | 'sin_datos'
export type AlzheimerLevel = 'TODOS' | '0.5' | '1.0' | '2.0' | '3.0' | '0.0' | 'SIN_CDR'

export type AlzheimerLevelInfo = {
  code: AlzheimerLevel
  label: string
  shortLabel: string
  description: string
  tone: 'neutral' | 'mild' | 'moderate' | 'severe' | 'none'
}

export const ALZHEIMER_LEVELS: AlzheimerLevelInfo[] = [
  {
    code: 'TODOS',
    label: 'Todos los niveles de Alzheimer',
    shortLabel: 'Todos',
    description: 'Incluye todos los estadios CDR registrados en la población seleccionada.',
    tone: 'neutral',
  },
  {
    code: '0.5',
    label: 'CDR 0,5 · Muy leve (DCL)',
    shortLabel: 'CDR 0,5 · Muy leve',
    description: 'Deterioro cognitivo leve o demencia cuestionable (incluido en población elegible).',
    tone: 'mild',
  },
  {
    code: '1.0',
    label: 'CDR 1 · Demencia leve',
    shortLabel: 'CDR 1 · Leve',
    description: 'Demencia en estadio leve (incluido en población elegible).',
    tone: 'mild',
  },
  {
    code: '2.0',
    label: 'CDR 2 · Demencia moderada',
    shortLabel: 'CDR 2 · Moderada',
    description: 'Demencia en estadio moderado (incluido en población elegible).',
    tone: 'moderate',
  },
  {
    code: '3.0',
    label: 'CDR 3 · Demencia grave',
    shortLabel: 'CDR 3 · Grave',
    description: 'Demencia en estadio grave o severo (excluido del criterio inicial 0,5–2).',
    tone: 'severe',
  },
  {
    code: '0.0',
    label: 'CDR 0 · Sin demencia',
    shortLabel: 'CDR 0 · Sin demencia',
    description: 'Sin deterioro clínico en CDR inicial (excluido del criterio 0,5–2).',
    tone: 'none',
  },
  {
    code: 'SIN_CDR',
    label: 'Sin CDR registrado',
    shortLabel: 'Sin CDR',
    description: 'Pacientes sin puntaje CDR válido registrado en el OLTP.',
    tone: 'neutral',
  },
]

export function getAlzheimerLevelInfo(code: string | null | undefined): AlzheimerLevelInfo {
  return ALZHEIMER_LEVELS.find(item => item.code === code) ?? ALZHEIMER_LEVELS[ALZHEIMER_LEVELS.length - 1]
}

export type AcademicReference = {
  apa: string
  doiLabel: string
  doiUrl: string
}

export type ThresholdRule = {
  verde: number
  ambar: number
}

export type ThresholdMap = Record<KpiId, ThresholdRule>

export type KpiMetadata = {
  id: KpiId
  label: string
  unit: string
  higherIsBetter: boolean
  step: number
  formula: string
  formulaNote: string
  defaultThreshold: ThresholdRule
  defaultThresholdBasis: string
  sourceForms: { code: FormCode; label: string }[]
  references: AcademicReference[]
}

export type FormMetadata = {
  code: FormCode
  name: string
  shortName: string
  oltpSource: string
  description: string
  sources: AcademicReference[]
  verbatimQuote: string
  quoteLocation: string
  adaptationNote: string
}

const REF_BAKER_2019: AcademicReference = {
  apa: 'Baker, F. A., Bloska, J., Braat, S., Bukowska, A., Clark, I., Hsu, M. H., Kvamme, T., Lautenschlager, N., Lee, Y.-E. C., Smrokowska-Reichmann, A., Sousa, T. V., Stensaeth, K. A., Tamplin, J., Wosch, T., & Odell-Miller, H. (2019). HOMESIDE: home-based family caregiver-delivered music and reading interventions for people living with dementia: protocol of a randomised controlled trial. BMJ Open, 9(11), e031332.',
  doiLabel: '10.1136/bmjopen-2019-031332',
  doiUrl: 'https://doi.org/10.1136/bmjopen-2019-031332',
}

const REF_BAKER_2023: AcademicReference = {
  apa: 'Baker, F. A., Lee, Y.-E. C., Sousa, T. V., Stretton-Smith, P. A., Tamplin, J., Sveinsdottir, V., Geretsegger, M., Wake, J. D., Assmus, J., & Gold, C. (2023). Clinical effectiveness of music interventions for dementia and depression in elderly care (HOMESIDE): an international randomised controlled trial. eClinicalMedicine, 65, 102224.',
  doiLabel: '10.1016/j.eclinm.2023.102224',
  doiUrl: 'https://doi.org/10.1016/j.eclinm.2023.102224',
}

const REF_BAKER_2022_MIDDEL: AcademicReference = {
  apa: 'Baker, F. A., Lee, Y.-E. C., Sousa, T. V., Stretton-Smith, P. A., Tamplin, J., Sveinsdottir, V., Geretsegger, M., Wake, J. D., Assmus, J., & Gold, C. (2022). Clinical effectiveness of music interventions for dementia and depression in elderly care (MIDDEL): Australian cohort of an international pragmatic cluster-randomised controlled trial. The Lancet Healthy Longevity, 3(3), e153–e165.',
  doiLabel: '10.1016/S2666-7568(22)00027-7',
  doiUrl: 'https://doi.org/10.1016/S2666-7568(22)00027-7',
}

const REF_FLO_2022: AcademicReference = {
  apa: 'Flo, B. K., Matziorinis, A. M., Skouras, S., Sudmann, T. T., Gold, C., & Koelsch, S. (2022). Study protocol for the Alzheimer and music therapy study: An RCT to compare the efficacy of music therapy and physical activity on brain plasticity, depressive symptoms, and cognitive decline, in a population with and at risk for Alzheimer’s disease (ALMUTH). PLOS ONE, 17(6), e0270682.',
  doiLabel: '10.1371/journal.pone.0270682',
  doiUrl: 'https://doi.org/10.1371/journal.pone.0270682',
}

const REF_MATZIORINIS_2024: AcademicReference = {
  apa: 'Matziorinis, A. M., Gaser, C., & Koelsch, S. (2024). Music therapy and physical activity in Alzheimer’s disease: Results from the ALMUTH randomized controlled trial. Imaging Neuroscience, 2, imag_a_00248.',
  doiLabel: '10.1162/imag_a_00248',
  doiUrl: 'https://doi.org/10.1162/imag_a_00248',
}

const REF_MOR_2021: AcademicReference = {
  apa: 'Mor, V. (2021). Music & Memory: A Pragmatic TRial for Nursing Home Residents With ALzheimer’s Disease (METRIcAL) — Study Protocol v3.0 (ClinicalTrials.gov ID: NCT03821844). Brown University School of Public Health.',
  doiLabel: 'ClinicalTrials.gov: NCT03821844',
  doiUrl: 'https://clinicaltrials.gov/study/NCT03821844',
}

const REF_MCCREEDY_2022: AcademicReference = {
  apa: 'McCreedy, E. M., Gutman, R., Baier, R., Rudolph, J. L., Thomas, K. S., Dvorchak, F., Uth, R., Ogarek, J., & Mor, V. (2022). Measuring the Effects of a Personalized Music Intervention on Agitated Behaviors Among Nursing Home Residents With Dementia: Design Features for Cluster-Randomized Adaptive Trial (METRIcAL). JAMDA, 23(7), 1171–1177.',
  doiLabel: '10.1016/j.jamda.2021.12.030',
  doiUrl: 'https://doi.org/10.1016/j.jamda.2021.12.030',
}

const REF_COHEN_MANSFIELD_1989: AcademicReference = {
  apa: 'Cohen-Mansfield, J., Marx, M. S., & Rosenthal, A. S. (1989). A description of agitation in a nursing home. Journal of Gerontology, 44(3), M77–M84.',
  doiLabel: '10.1093/geronj/44.3.M77',
  doiUrl: 'https://doi.org/10.1093/geronj/44.3.M77',
}

const REF_ALEXOPOULOS_1988: AcademicReference = {
  apa: 'Alexopoulos, G. S., Abrams, R. C., Young, R. C., & Shamoian, C. A. (1988). Cornell Scale for Depression in Dementia. Biological Psychiatry, 23(3), 271–284.',
  doiLabel: '10.1016/0006-3223(88)90038-8',
  doiUrl: 'https://doi.org/10.1016/0006-3223(88)90038-8',
}

const REF_FOLSTEIN_1975: AcademicReference = {
  apa: 'Folstein, M. F., Folstein, S. E., & McHugh, P. R. (1975). "Mini-mental state": A practical method for grading the cognitive state of patients for the clinician. Journal of Psychiatric Research, 12(3), 189–198.',
  doiLabel: '10.1016/0022-3956(75)90026-6',
  doiUrl: 'https://doi.org/10.1016/0022-3956(75)90026-6',
}

const REF_VAN_DER_STEEN_2025: AcademicReference = {
  apa: 'van der Steen, J. T., van der Wouden, J. C., Methley, A. M., Smaling, H. J. A., Vink, A. C., & Bruinsma, M. S. (2025). Music-based therapeutic interventions for people with dementia. Cochrane Database of Systematic Reviews, 2025(3), CD003477.',
  doiLabel: '10.1002/14651858.CD003477.pub5',
  doiUrl: 'https://doi.org/10.1002/14651858.CD003477.pub5',
}

const REF_TING_2024: AcademicReference = {
  apa: 'Ting, B., Su, C.-H., Chen, D., Hsu, W.-T., Tsai, C.-L., Lin, P.-Y., & Li, D. J. (2024). The Sound of Memory: Investigating Music Therapy’s Cognitive Benefits in Patients with Dementia—A Network Meta-Analysis of Randomized Controlled Trials. European Journal of Investigation in Health, Psychology and Education, 14(2), 344–364.',
  doiLabel: '10.3390/ejihpe14020024',
  doiUrl: 'https://doi.org/10.3390/ejihpe14020024',
}

export const KPI_ORDER: KpiId[] = ['K1', 'K2', 'K3', 'K4', 'K5', 'K6', 'K7']

export const DEFAULT_THRESHOLDS: ThresholdMap = {
  K1: { verde: 70, ambar: 50 },
  K2: { verde: 6, ambar: 3 },
  K3: { verde: 4, ambar: 2 },
  K4: { verde: 80, ambar: 60 },
  K5: { verde: 24, ambar: 18 },
  K6: { verde: 3, ambar: 5 },
  K7: { verde: 1, ambar: 0.5 },
}

export const KPI_METADATA: Record<KpiId, KpiMetadata> = {
  K1: {
    id: 'K1',
    label: 'Experiencia positiva',
    unit: '%',
    higherIsBetter: true,
    step: 1,
    formula: '[ Participaciones con experiencia positiva ÷ Total de participaciones con experiencia valorada (positiva + neutra + negativa) ] × 100',
    formulaNote: 'Mide el porcentaje de participaciones en sesiones de musicoterapia valoradas como positivas. Excluye registros sin valoración o marcados como «No sabe».',
    defaultThreshold: DEFAULT_THRESHOLDS.K1,
    defaultThresholdBasis: 'Umbral orientativo del proyecto (Sección 3.3 del informe maestro).',
    sourceForms: [{ code: 'FR03', label: 'FR03 · Diario de sesión' }],
    references: [REF_BAKER_2019, REF_BAKER_2023, REF_VAN_DER_STEEN_2025],
  },
  K2: {
    id: 'K2',
    label: 'Reducción de agitación · CMAI',
    unit: 'pts',
    higherIsBetter: true,
    step: 0.5,
    formula: 'Suma de reducciones individuales de CMAI (puntaje basal − último seguimiento válido) ÷ Cantidad de pacientes con evaluación basal y de seguimiento',
    formulaNote: 'Equivale a Promedio CMAI basal − Promedio CMAI del último seguimiento válido (rango 29–203). Un valor positivo indica menor agitación.',
    defaultThreshold: DEFAULT_THRESHOLDS.K2,
    defaultThresholdBasis: 'Meta Verde ≥ 6 pts tomada del cambio clínicamente relevante usado en el tamaño muestral de METRIcAL (Sección 3.3).',
    sourceForms: [{ code: 'FR05', label: 'FR05 · Resultado de agitación CMAI' }],
    references: [REF_COHEN_MANSFIELD_1989, REF_MOR_2021, REF_MCCREEDY_2022, REF_VAN_DER_STEEN_2025],
  },
  K3: {
    id: 'K3',
    label: 'Reducción de síntomas depresivos · CSDD',
    unit: 'pts',
    higherIsBetter: true,
    step: 0.5,
    formula: 'Suma de reducciones individuales de CSDD (puntaje basal − último seguimiento válido) ÷ Cantidad de pacientes con evaluación basal y de seguimiento',
    formulaNote: 'Equivale a Promedio CSDD basal − Promedio CSDD del último seguimiento válido (rango 0–38). Un valor positivo indica menos síntomas depresivos.',
    defaultThreshold: DEFAULT_THRESHOLDS.K3,
    defaultThresholdBasis: 'Umbral orientativo del proyecto complementado con el corte clínico CSDD ≤ 10 (Alexopoulos et al., 1988).',
    sourceForms: [{ code: 'FR06', label: 'FR06 · Resultado de síntomas depresivos CSDD' }],
    references: [REF_ALEXOPOULOS_1988, REF_VAN_DER_STEEN_2025, REF_TING_2024],
  },
  K4: {
    id: 'K4',
    label: 'Adherencia semanal',
    unit: '%',
    higherIsBetter: true,
    step: 1,
    formula: '[ Paciente-semanas que cumplieron la dosis (≥ 3 sesiones y ≥ 30 min) ÷ Total de paciente-semanas en intervención ] × 100',
    formulaNote: 'Evalúa cada semana ISO entre la primera y última sesión del paciente; cumple si realiza ≥ 3 sesiones completas/interrumpidas y ≥ 1 800 segundos acumulados.',
    defaultThreshold: DEFAULT_THRESHOLDS.K4,
    defaultThresholdBasis: 'Umbral orientativo del proyecto (Sección 3.3) adaptado del protocolo de dosis semanal de HOMESIDE.',
    sourceForms: [
      { code: 'FR03', label: 'FR03 · Diario de sesión' },
      { code: 'FR04', label: 'FR04 · Control semanal de adherencia' },
    ],
    references: [REF_BAKER_2019, REF_BAKER_2023],
  },
  K5: {
    id: 'K5',
    label: 'Último MMSE válido',
    unit: 'pts',
    higherIsBetter: true,
    step: 1,
    formula: 'Suma del último puntaje MMSE válido por paciente ÷ Cantidad de pacientes con al menos una evaluación MMSE válida',
    formulaNote: 'Refleja el estado cognitivo más reciente (escala 0–30 pts) y reporta además la variación media frente al primer MMSE del periodo.',
    defaultThreshold: DEFAULT_THRESHOLDS.K5,
    defaultThresholdBasis: 'Cortes clínicos orientativos MMSE (Verde ≥ 24, Ámbar 18 a <24, Rojo < 18; Sección 3.3).',
    sourceForms: [{ code: 'FR07', label: 'FR07 · Resultado cognitivo MMSE' }],
    references: [REF_FOLSTEIN_1975, REF_MATZIORINIS_2024, REF_FLO_2022, REF_VAN_DER_STEEN_2025],
  },
  K6: {
    id: 'K6',
    label: 'Tiempo hasta la primera respuesta positiva',
    unit: 'min',
    higherIsBetter: false,
    step: 0.5,
    formula: 'Suma de minutos hasta la 1.ª respuesta positiva ÷ Cantidad de participaciones con respuesta positiva y latencia medida',
    formulaNote: 'Menor tiempo es mejor. La tasa complementaria sin respuesta divide participaciones sin respuesta entre el total de observaciones válidas.',
    defaultThreshold: DEFAULT_THRESHOLDS.K6,
    defaultThresholdBasis: 'Indicador propio (Sección 3.2.6); techo Ámbar ≤ 5 min alineado al intervalo máximo de observación directa en METRIcAL.',
    sourceForms: [{ code: 'FR03', label: 'FR03 · Diario de sesión' }],
    references: [REF_MOR_2021],
  },
  K7: {
    id: 'K7',
    label: 'Reducción de episodios de agitación',
    unit: 'por turno',
    higherIsBetter: true,
    step: 0.1,
    formula: 'Suma de reducciones de tasa por paciente (episodios/turno del trimestre inicial − trimestre reciente) ÷ Cantidad de pacientes con ≥ 2 trimestres observados',
    formulaNote: 'Cada tasa trimestral divide los episodios registrados entre los turnos válidos observados de ese paciente. Un valor positivo indica menos episodios por turno.',
    defaultThreshold: DEFAULT_THRESHOLDS.K7,
    defaultThresholdBasis: 'Indicador propio (Sección 3.2.6) con antecedente de observación de episodios de agitación por franja en METRIcAL.',
    sourceForms: [{ code: 'FR08', label: 'FR08 · Registro de episodios de agitación por turno' }],
    references: [REF_MOR_2021, REF_MCCREEDY_2022],
  },
}

export const FORM_METADATA: Record<FormCode, FormMetadata> = {
  FR01: {
    code: 'FR01',
    name: 'Perfil clínico y de visita',
    shortName: 'Perfil clínico',
    oltpSource: 'dbo.paciente, dbo.visita_clinica, dbo.diagnostico_paciente, dbo.sintoma_visita, dbo.medicamento_paciente_visita, dbo.perfil_genetico_paciente',
    description:
      'Registra la identificación seudonimizada del paciente, su pertenencia al programa y escenario, el perfil genético APOE y los datos demográficos, diagnósticos, síntomas y medicamentos capturados en cada visita clínica.',
    sources: [REF_BAKER_2019, REF_BAKER_2023, REF_FLO_2022],
    verbatimQuote:
      '«During the first session, baseline characteristics are assessed for describing the sample, including age, gender, medication, education, previous ailments, smoking history, preferred intervention, resilience..., and self-reported musical skills... At baseline, dyad demographics and dementia diagnostic data were collected.»',
    quoteLocation: 'Flo et al. (2022), p. 9 (Assessment and outcome measures); Baker et al. (2023), p. 4 (Outcomes) y p. 7 (Table 1)',
    adaptationNote:
      'Adaptado de las variables basales de HOMESIDE (demografía, diagnóstico de demencia, estado civil y educación) y ALMUTH (edad, sexo, años de educación y medicación). Alineado al OLTP BD_Musicoterapia_Alzheimer incorporando centro de atención, estado civil, tipo de residencia, síntomas de la visita, medicación por visita y perfil genético APOE; se omitieron campos que el OLTP no almacena (CIE-10, BIMS, tabaquismo, Gold-MSI y preferencias musicales).',
  },
  FR02: {
    code: 'FR02',
    name: 'Música utilizada en la sesión',
    shortName: 'Música utilizada',
    oltpSource: 'dbo.exposicion_musical, dbo.sesion_musical, dbo.lista_reproduccion, dbo.cancion, dbo.artista_musical, dbo.etiqueta_musical',
    description:
      'Documenta cada pista reproducida durante la participación del paciente en una sesión musical: lista de reproducción utilizada, orden de reproducción, marcas de inicio y fin, título, álbum, año de publicación, artistas y géneros.',
    sources: [REF_MOR_2021, REF_MCCREEDY_2022],
    verbatimQuote:
      '«iPod Metadata: The iPod shuffle retains limited data about use. Information about the songs played (e.g., artist, album, track title, duration of track, genre) and the number of times a song is played are available and will be downloaded.»',
    quoteLocation: 'Mor (2021), METRIcAL Protocol v3.0, §6.1 Data Sources (p. 15) y §10.1 (p. 24)',
    adaptationNote:
      'Adaptado del registro de metadatos musicales de iPod/iTunes del protocolo METRIcAL (§6.1 y §10.1). En el OLTP se vinculó directamente con cada participación de sesión mediante exposicion_musical, registrando la lista de reproducción, el orden de reproducción y las horas exactas de inicio y fin de cada pista (de donde se derivan la duración y el conteo de reproducciones), junto con catálogos normalizados de canciones, artistas y géneros.',
  },
  FR03: {
    code: 'FR03',
    name: 'Diario de sesión',
    shortName: 'Diario de sesión',
    oltpSource: 'dbo.participacion_sesion, dbo.sesion_musical, dbo.observacion_paciente, dbo.clasificacion_observacion',
    description:
      'Registra la participación del paciente en cada sesión (modalidad, actividad, horarios, estado de asistencia, experiencia inmediata y efecto el resto del día), además de la observación de primera respuesta positiva, su latencia en minutos, puntaje breve de agitación (0–16) antes/después y conductas clasificadas. Alimenta directamente K1, K4 y K6.',
    sources: [REF_BAKER_2019, REF_BAKER_2023, REF_MOR_2021],
    verbatimQuote:
      '«After each session, caregivers diarised (appendix p 4) their experiences, documenting duration, types of activities used, and whether they perceived a positive impact on BPSD (agitation, distress, lucidity, awareness) immediately post-music use and for the rest of the day. ... Perceived effects (positive, neutral/unsure, or negative) and durations of music and reading intervention sessions recorded in the participant diaries were summarised by intervention group, country, and type of activity.»',
    quoteLocation: 'Baker et al. (2023), p. 3 (Interventions) y p. 5 (Statistical analysis)',
    adaptationNote:
      'Adaptado del diario para cuidadores de HOMESIDE (duración, tipo de actividad, experiencia inmediata positiva/neutra/negativa/no sabe, efecto durante el resto del día y comentarios). Se integró una sección de observación complementaria propia del proyecto —inspirada en la observación directa de METRIcAL— con hora de inicio de la música, primera respuesta positiva y su latencia en minutos (K6), conductas observadas y puntaje breve de agitación (0–16) antes y después.',
  },
  FR04: {
    code: 'FR04',
    name: 'Control semanal de adherencia',
    shortName: 'Control semanal',
    oltpSource: 'Calculado en tiempo real desde OLTP (dbo.participacion_sesion + dbo.sesion_musical)',
    description:
      'Consolida automáticamente por semana ISO todas las sesiones completas o interrumpidas del paciente entre su primera y última sesión registrada, clasificando cada semana como CUMPLE (≥ 3 sesiones y ≥ 30 minutos / 1 800 segundos acumulados) o NO_CUMPLE. Alimenta el indicador K4.',
    sources: [REF_BAKER_2019, REF_BAKER_2023],
    verbatimQuote:
      '«Once trained, caregivers were recommended to use music five times per week for approximately 30 min over 12 weeks, with a minimum of two sessions per week. ... Adherence (yes/no) was derived for the music and reading groups using diary and phone call data.»',
    quoteLocation: 'Baker et al. (2023), p. 3 (Interventions) y p. 5 (Statistical analysis)',
    adaptationNote:
      'Ficha de elaboración propia adaptada del criterio de dosis y adherencia semanal de HOMESIDE. En el OLTP no existe una tabla manual para FR04: esta ficha se calcula automáticamente por semana ISO a partir de los diarios FR03 (participacion_sesion y sesion_musical), evaluando el umbral operativo del proyecto de ≥ 3 sesiones válidas y ≥ 1 800 segundos efectivos (30 min) acumulados por paciente-semana.',
  },
  FR05: {
    code: 'FR05',
    name: 'Resultado de agitación CMAI',
    shortName: 'Agitación CMAI',
    oltpSource: 'dbo.evaluacion_paciente, dbo.resultado_evaluacion, dbo.instrumento_evaluacion (CMAI)',
    description:
      'Transcribe el puntaje total del Inventario de Agitación de Cohen-Mansfield (CMAI, rango 29–203), momento de evaluación (inicial o seguimiento), ventana de observación, estado del puntaje y evaluador. Alimenta el indicador K2.',
    sources: [REF_COHEN_MANSFIELD_1989, REF_MOR_2021, REF_MCCREEDY_2022],
    verbatimQuote:
      '«The CMAI has 29 items organized under three domains: aggressive behavior, physically nonaggressive behavior, and verbally agitated behavior. For each item, a staff member familiar with the resident’s behavior is asked how often each behavior occurred in the past week. Response choices are: never (1)... or several times an hour (7). ... The total CMAI score ranges from 29 to 203.»',
    quoteLocation: 'Mor (2021), METRIcAL Protocol v3.0, §9.4.1 Primary outcome (p. 20); McCreedy et al. (2022), p. 5 (Outcomes)',
    adaptationNote:
      'Ficha de transcripción propia del puntaje total CMAI (29–203) aplicado cada 90 días por entrevista al personal familiarizado con el paciente, adoptando la ventana de observación de una semana definida en METRIcAL (8 días calendario inclusivos en el OLTP). En el OLTP se almacena el puntaje consolidado junto con su estado (VALIDO / NO_EVALUABLE / NO_CONSTA), motivo y forma de cálculo.',
  },
  FR06: {
    code: 'FR06',
    name: 'Resultado de síntomas depresivos CSDD',
    shortName: 'Depresión CSDD',
    oltpSource: 'dbo.evaluacion_paciente, dbo.resultado_evaluacion, dbo.instrumento_evaluacion (CSDD)',
    description:
      'Transcribe el puntaje total de la Escala de Cornell para la Depresión en Demencia (CSDD, 19 ítems, rango 0–38), ventana de la semana previa, estado del puntaje y evaluador. Alimenta el indicador K3 y el cruce del corte clínico (>10 a ≤10).',
    sources: [REF_ALEXOPOULOS_1988],
    verbatimQuote:
      '«Each question is scored on a two-point scale: 0 = absent; 1 = mild or intermittent; 2 = severe; n / a = unable to evaluate. Ratings should be based on symptoms and signs occurring during the week prior to interview. ... A score >10 probably major depressive episode. A score >18 definite major depressive episode.»',
    quoteLocation: 'Alexopoulos et al. (1988); hoja oficial del instrumento Cornell Scale for Depression in Dementia (pp. 2–4)',
    adaptationNote:
      'Ficha de transcripción propia del puntaje total de la escala CSDD (0–38, cortes clínicos >10 probable y >18 definida) aplicada sobre los signos y síntomas de los 7 días previos cada 90 días. Alineada al OLTP registrando el momento de evaluación, ventana de observación, estado del puntaje (VALIDO / NO_EVALUABLE / NO_CONSTA), motivo y trazabilidad del evaluador.',
  },
  FR07: {
    code: 'FR07',
    name: 'Resultado cognitivo MMSE',
    shortName: 'Cognitivo MMSE',
    oltpSource: 'dbo.evaluacion_paciente, dbo.resultado_evaluacion, dbo.instrumento_evaluacion (MMSE, MoCA, CDR, GDS)',
    description:
      'Transcribe el resultado del Mini-Mental State Examination (MMSE, rango 0–30) asociado a cada visita clínica junto con los instrumentos complementarios registrados en la misma evaluación: MoCA (0–30), CDR global (0 a 3) y GDS (0–15). Alimenta el indicador K5 y el criterio de inclusión (CDR 0,5–2).',
    sources: [REF_FOLSTEIN_1975, REF_FLO_2022, REF_BAKER_2022_MIDDEL],
    verbatimQuote:
      '«The Mini-Mental State Examination (MMSE) is the most frequently used screening tool for dementia... a brief global assessment of cognitive status with 30 items to examine orientation, attention, memory, language, and visuo-spatial skills. A full score of 30 indicates normal cognition, while an MMSE score <17 is often reported as moderate-severe cognitive impairment.»',
    quoteLocation: 'Flo et al. (2022), p. 10 (Secondary outcomes); versión española NORMACODERM (Anexo 2, pp. 2 y 4: «Puntuación máxima (30)»)',
    adaptationNote:
      'Ficha de transcripción propia del puntaje total MMSE (0–30) por visita clínica. Alineada al OLTP agrupando en la misma evaluación los instrumentos complementarios disponibles: MoCA (0–30), CDR global (0; 0,5; 1; 2; 3 — adoptado de MIDDEL para definir gravedad y elegibilidad del estudio) y GDS (0–15 — adoptado de ALMUTH/MIDDEL).',
  },
  FR08: {
    code: 'FR08',
    name: 'Registro de episodios de agitación por turno',
    shortName: 'Agitación por turno',
    oltpSource: 'dbo.agitacion_turno, dbo.usuario_sistema',
    description:
      'Registra el conteo de episodios de agitación observados por el personal responsable en cada turno operativo (mañana, tarde o noche), horario del turno, cobertura de observación y observaciones cualitativas. Alimenta el indicador K7.',
    sources: [REF_MOR_2021, REF_MCCREEDY_2022],
    verbatimQuote:
      '«At least four observations will be conducted for each resident: one in the morning; one mid-day; one in the late afternoon; and one with music... The Agitated Behaviors Mapping Instrument (ABMI) will be used to observe resident behaviors at the point of intervention. Using independent, trained observers, we will observe the frequency of residents’ agitated behaviors over short intervals.»',
    quoteLocation: 'Mor (2021), METRIcAL Protocol v3.0, §6.1 (pp. 15–16) y §10.1 (p. 24)',
    adaptationNote:
      'Ficha de elaboración propia diseñada por el equipo tomando como antecedente la observación directa por franjas del día de METRIcAL (mañana, tarde y noche). En el OLTP (agitacion_turno) se simplificó el mapeo por micro-intervalos del ABMI a un conteo consolidado de episodios por turno (total_episodios), incorporando hora de inicio/fin, cobertura de observación (OBSERVADO / OBSERVACION_PARCIAL / NO_OBSERVADO) y notas del responsable.',
  },
}

export const FORM_ORDER: FormCode[] = ['FR01', 'FR02', 'FR03', 'FR04', 'FR05', 'FR06', 'FR07', 'FR08']

export function evaluateSemaphore(id: KpiId, value: number | null | undefined, thresholds: ThresholdMap): SemaphoreStatus {
  if (value === null || value === undefined || Number.isNaN(value)) return 'sin_datos'
  const rule = thresholds[id]
  if (!KPI_METADATA[id].higherIsBetter) {
    if (value <= rule.verde) return 'verde'
    if (value <= rule.ambar) return 'ambar'
    return 'rojo'
  }
  if (value >= rule.verde) return 'verde'
  if (value >= rule.ambar) return 'ambar'
  return 'rojo'
}

export function formatThresholdRanges(id: KpiId, rule: ThresholdRule): { verde: string; ambar: string; rojo: string } {
  const unit = KPI_METADATA[id].unit
  const suffix = unit === '%' ? '%' : ` ${unit}`
  const fmt = (n: number) =>
    new Intl.NumberFormat('es-PE', { maximumFractionDigits: 2 }).format(n)
  if (!KPI_METADATA[id].higherIsBetter) {
    return {
      verde: `≤ ${fmt(rule.verde)}${suffix}`,
      ambar: `> ${fmt(rule.verde)} a ≤ ${fmt(rule.ambar)}${suffix}`,
      rojo: `> ${fmt(rule.ambar)}${suffix}`,
    }
  }
  return {
    verde: `≥ ${fmt(rule.verde)}${suffix}`,
    ambar: `${fmt(rule.ambar)} a < ${fmt(rule.verde)}${suffix}`,
    rojo: `< ${fmt(rule.ambar)}${suffix}`,
  }
}

export function isThresholdValid(id: KpiId, rule: ThresholdRule): boolean {
  if (!Number.isFinite(rule.verde) || !Number.isFinite(rule.ambar)) return false
  if (KPI_METADATA[id].higherIsBetter) return rule.verde > rule.ambar
  return rule.verde < rule.ambar && rule.verde >= 0
}

export function isThresholdModified(id: KpiId, rule: ThresholdRule): boolean {
  const def = DEFAULT_THRESHOLDS[id]
  return rule.verde !== def.verde || rule.ambar !== def.ambar
}
