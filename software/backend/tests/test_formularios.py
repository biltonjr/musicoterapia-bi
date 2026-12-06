import unittest
from contextlib import nullcontext
from datetime import date, datetime
from unittest.mock import Mock, patch

from fastapi import HTTPException

from app import auth, formularios


def make_user(scope="GLOBAL", user_id=1):
    return auth.UserProfile(
        id_usuario_sistema=user_id,
        codigo_personal="PERS-01",
        nombre_completo="Usuario Prueba",
        rol="INVESTIGADOR" if scope == "GLOBAL" else "CUIDADOR",
        alcance_datos=scope,
        solo_lectura=True,
        permisos=auth.Permissions(
            ver_tablero=True,
            ver_respuesta=True,
            ver_evaluaciones=scope == "GLOBAL",
            ver_agitacion=True,
            ver_fr04=scope == "GLOBAL",
            ver_ficha_fr04=scope == "GLOBAL",
            editar_fr04=False,
            registrar_altas=scope == "GLOBAL",
            registrar_perfil_clinico=scope == "GLOBAL",
            registrar_preferencias=scope == "GLOBAL",
            registrar_sesiones=True,
            registrar_musica=True,
            fichas_lectura=auth.readable_forms(
                {"REGISTRAR_FR03", "REGISTRAR_FR08", "VER_RP01", "VER_RP04"}
                | ({"REGISTRAR_FR01_ALTA", "VER_RP02", "VER_RP03"} if scope == "GLOBAL" else set()),
                scope == "GLOBAL",
            ),
        ),
    )


class PatientFormsTests(unittest.TestCase):
    def test_fr04_calculates_iso_weeks_and_1800s_threshold_from_oltp(self):
        sessions = [
            # Week 1: 3 sessions, exactly 1800s -> CUMPLE
            {"codigo_sesion": "S1", "fecha_hora_inicio_sesion": datetime(2024, 1, 1, 9, 0),
             "fecha_hora_fin_sesion": datetime(2024, 1, 1, 9, 10), "estado_participacion": "COMPLETA",
             "fecha_hora_ingreso_paciente": None, "fecha_hora_salida_paciente": None, "segundos": 600},
            {"codigo_sesion": "S2", "fecha_hora_inicio_sesion": datetime(2024, 1, 3, 9, 0),
             "fecha_hora_fin_sesion": datetime(2024, 1, 3, 9, 10), "estado_participacion": "COMPLETA",
             "fecha_hora_ingreso_paciente": None, "fecha_hora_salida_paciente": None, "segundos": 600},
            {"codigo_sesion": "S3", "fecha_hora_inicio_sesion": datetime(2024, 1, 5, 9, 0),
             "fecha_hora_fin_sesion": datetime(2024, 1, 5, 9, 10), "estado_participacion": "INTERRUMPIDA",
             "fecha_hora_ingreso_paciente": None, "fecha_hora_salida_paciente": None, "segundos": 600},
            # Week 2: gap week (0 sessions) -> NO_CUMPLE
            # Week 3: 3 sessions, 1799s -> NO_CUMPLE
            {"codigo_sesion": "S4", "fecha_hora_inicio_sesion": datetime(2024, 1, 15, 9, 0),
             "fecha_hora_fin_sesion": datetime(2024, 1, 15, 9, 10), "estado_participacion": "COMPLETA",
             "fecha_hora_ingreso_paciente": None, "fecha_hora_salida_paciente": None, "segundos": 600},
            {"codigo_sesion": "S5", "fecha_hora_inicio_sesion": datetime(2024, 1, 17, 9, 0),
             "fecha_hora_fin_sesion": datetime(2024, 1, 17, 9, 10), "estado_participacion": "COMPLETA",
             "fecha_hora_ingreso_paciente": None, "fecha_hora_salida_paciente": None, "segundos": 600},
            {"codigo_sesion": "S6", "fecha_hora_inicio_sesion": datetime(2024, 1, 19, 9, 0),
             "fecha_hora_fin_sesion": datetime(2024, 1, 19, 9, 9), "estado_participacion": "COMPLETA",
             "fecha_hora_ingreso_paciente": None, "fecha_hora_salida_paciente": None, "segundos": 599},
        ]
        conn = Mock()
        with patch.object(formularios, "fetch_all", return_value=sessions):
            result = formularios._load_fr04(conn, 10, False, 1, page=1, page_size=25)

        self.assertEqual(result["total"], 3)
        self.assertEqual(result["resumen_paciente"]["semanas_intervencion"], 3)
        self.assertEqual(result["resumen_paciente"]["semanas_cumplen"], 1)
        self.assertEqual(result["resumen_paciente"]["semanas_no_cumplen"], 2)
        self.assertAlmostEqual(result["resumen_paciente"]["tasa_adherencia"], 33.33, places=2)
        # Newest first: Week 3 (NO_CUMPLE), Week 2 (NO_CUMPLE), Week 1 (CUMPLE)
        self.assertEqual([w["clasificacion"] for w in result["registros"]], ["NO_CUMPLE", "NO_CUMPLE", "CUMPLE"])
        self.assertEqual(result["registros"][1]["sesiones_realizadas"], 0)

    def test_propios_role_cannot_read_clinical_scale_forms(self):
        user = make_user(scope="PROPIOS", user_id=7)
        for code in ("FR05", "FR06", "FR07"):
            with self.assertRaises(HTTPException) as ctx:
                formularios.patient_form_detail(1, code, user)
            self.assertEqual(ctx.exception.status_code, 403)

    def test_readable_forms_follow_role_permissions(self):
        terapeuta = {"REGISTRAR_FR01_ALTA", "REGISTRAR_FR01_PREF", "REGISTRAR_FR02", "REGISTRAR_FR03",
                     "REGISTRAR_FR04", "VER_RP01", "VER_RP03"}
        cuidador = {"REGISTRAR_FR03", "REGISTRAR_FR08", "VER_RP01", "VER_RP04"}
        evaluador = {"REGISTRAR_FR01_CLIN", "REGISTRAR_FR05", "REGISTRAR_FR06", "REGISTRAR_FR07",
                     "VER_RP01", "VER_RP02", "VER_RP03", "VER_RP04"}
        self.assertEqual(auth.readable_forms(terapeuta, True), ["FR01", "FR02", "FR03", "FR04"])
        self.assertEqual(auth.readable_forms(cuidador, False), ["FR02", "FR03", "FR08"])
        self.assertEqual(len(auth.readable_forms(evaluador, True)), 8)

    def test_propios_role_cannot_read_fr01(self):
        user = make_user(scope="PROPIOS", user_id=7)
        with self.assertRaises(HTTPException) as ctx:
            formularios.patient_form_detail(1, "FR01", user)
        self.assertEqual(ctx.exception.status_code, 403)

    def test_therapist_fr01_only_returns_musical_preferences(self):
        user = make_user().model_copy(update={"rol": "TERAPEUTA"})
        patient = {"id_paciente": 1, "codigo_paciente": "QA-01", "escenario": "HIBRIDO", "sexo": "FEMENINO"}
        preferences = {"preferencias": "Boleros", "musica_a_evitar": "Marchas", "observaciones": "Nota reservada"}
        conn = Mock()
        with patch.object(formularios, "connection", return_value=nullcontext(conn)), \
                patch.object(formularios, "_check_patient_access", return_value=patient), \
                patch.object(formularios, "read_preferences", return_value=preferences), \
                patch.object(formularios, "_load_fr01") as clinical:
            result = formularios.patient_form_detail(1, "FR01", user, pagina=1, tamano_pagina=25)
        clinical.assert_not_called()
        self.assertTrue(result["solo_preferencias"])
        self.assertEqual(result["paciente"], {"id_paciente": 1, "codigo_paciente": "QA-01", "escenario": "HIBRIDO"})
        self.assertEqual(result["preferencias_musicales"], {"preferencias": "Boleros", "musica_a_evitar": "Marchas"})
        self.assertEqual(result["registros"], [])
        self.assertNotIn("perfil_genetico", result)

    def test_patient_form_detail_returns_code_and_name_from_oltp(self):
        user = make_user(scope="GLOBAL")
        patient = {
            "id_paciente": 10,
            "codigo_paciente": "NACC0001",
            "escenario": "HIBRIDO",
            "sexo": "FEMENINO",
            "fecha_ingreso_programa": date(2023, 1, 10),
            "fecha_salida_programa": None,
            "estado_seguimiento": "EGRESADO",
            "id_usuario_registro": 1,
        }
        conn = Mock()
        with patch.object(formularios, "connection", return_value=nullcontext(conn)), \
                patch.object(formularios, "_check_patient_access", return_value=patient), \
                patch.object(formularios, "_load_fr08", return_value={"total": 0, "pagina": 1, "tamano_pagina": 25,
                                                                      "total_paginas": 0, "hay_mas": False, "registros": []}):
            result = formularios.patient_form_detail(10, "FR08", user)

        self.assertEqual(result["codigo"], "FR08")
        self.assertEqual(result["nombre"], "Registro de episodios de agitación por turno")
        self.assertEqual(result["origen"], "OLTP")
        self.assertEqual(result["paciente"]["codigo_paciente"], "NACC0001")
