import unittest
from contextlib import nullcontext
from datetime import date
from decimal import Decimal
from unittest.mock import Mock, patch

from app import indicadores, queries


class DimensionalDashboardTests(unittest.TestCase):
    def test_response_uses_distinct_bases_for_experience_and_latency(self):
        monthly = [{"mes": "2024-01", "positivas": 3, "no_positivas": 2,
                    "minutos_respuesta": Decimal("8.5"), "con_respuesta": 2,
                    "respuestas_observadas": 3, "sin_respuesta": 2}]
        result = indicadores.response_metrics(monthly)
        self.assertEqual(result["k1"]["tasa_positiva"], 60)
        self.assertEqual(result["k1"]["participaciones_validas"], 5)
        self.assertEqual(result["k1"]["estado"], "ambar")
        self.assertEqual(result["k6"]["tiempo_promedio_minutos"], 4.25)
        self.assertEqual(result["k6"]["minutos_respuesta"], 8.5)
        self.assertEqual(result["k6"]["respuestas_observadas"], 3)
        self.assertEqual(result["k6"]["tasa_sin_respuesta"], 40)
        self.assertEqual(result["k6"]["estado"], "ambar")

    def test_clinical_and_agitation_expose_formula_measures(self):
        pairs = [
            {
                "instrumento": "CMAI",
                "pares": 4,
                "reduccion": Decimal("7.5"),
                "promedio_basal": Decimal("62.0"),
                "promedio_seguimiento": Decimal("54.5"),
                "suma_basal": Decimal("248.0"),
                "suma_seguimiento": Decimal("218.0"),
                "suma_reduccion": Decimal("30.0"),
                "respondedores": 3,
                "basales_sobre_corte": 0,
                "cruces_corte": 0,
            },
            {
                "instrumento": "CSDD",
                "pares": 2,
                "reduccion": Decimal("3.5"),
                "promedio_basal": Decimal("14.0"),
                "promedio_seguimiento": Decimal("10.5"),
                "suma_basal": Decimal("28.0"),
                "suma_seguimiento": Decimal("21.0"),
                "suma_reduccion": Decimal("7.0"),
                "respondedores": 0,
                "basales_sobre_corte": 2,
                "cruces_corte": 1,
            },
        ]
        mmse = {
            "pacientes": 5,
            "promedio": Decimal("21.4"),
            "suma_puntaje": Decimal("107.0"),
            "variacion": Decimal("-0.5"),
            "suma_variacion": Decimal("-2.0"),
            "promedio_inicial": Decimal("21.9"),
            "pacientes_con_variacion": 4,
        }
        result = indicadores.clinical_metrics(pairs, mmse)
        self.assertEqual(result["k2"]["suma_reduccion"], 30.0)
        self.assertEqual(result["k2"]["promedio_basal"], 62.0)
        self.assertEqual(result["k2"]["promedio_seguimiento"], 54.5)
        self.assertEqual(result["k3"]["suma_reduccion"], 7.0)
        self.assertEqual(result["k3"]["cruces_corte"], 1)
        self.assertEqual(result["k5"]["suma_puntaje"], 107.0)
        self.assertEqual(result["k5"]["suma_variacion"], -2.0)
        self.assertEqual(result["k5"]["estado"], "ambar")

    def test_scope_is_passed_to_the_datamart_and_excludes_other_reports(self):
        start, end = date(2024, 1, 1), date(2024, 1, 31)
        conn = Mock()
        with patch.object(indicadores, "datamart_connection", return_value=nullcontext(conn)), \
                patch.object(indicadores, "fetch_all", return_value=[]) as fetch, \
                patch.object(indicadores, "fetch_one") as other:
            dashboard = indicadores.read_dashboard("HIBRIDO", start, end, "incluidos", ("RP01",), 42)
        fetch.assert_called_once_with(conn, queries.MONTHLY_RESPONSE, ("HIBRIDO", True, start, end, "ALL", "ALL", None, 42, 42))
        other.assert_not_called()
        self.assertEqual(dashboard["filtros"]["alcance"], "propios")
        self.assertEqual(dashboard["filtros"]["nivel"], "TODOS")
        self.assertEqual(dashboard["k1"]["estado"], "sin_datos")
        self.assertIsNone(dashboard["k1"]["tasa_positiva"])
        self.assertNotIn("k2", dashboard)

    def test_alzheimer_level_filter_passes_cdr_params(self):
        start, end = date(2024, 1, 1), date(2024, 1, 31)
        conn = Mock()
        with patch.object(indicadores, "datamart_connection", return_value=nullcontext(conn)), \
                patch.object(indicadores, "fetch_all", return_value=[]) as fetch:
            dashboard = indicadores.read_dashboard("HIBRIDO", start, end, "incluidos", ("RP01",), 0, "1.0")
        fetch.assert_called_once_with(
            conn, queries.MONTHLY_RESPONSE, ("HIBRIDO", True, start, end, "VAL", "VAL", Decimal("1.0"), 0, 0),
        )
        self.assertEqual(dashboard["filtros"]["nivel"], "1.0")

    def test_adherence_includes_full_iso_weeks_overlapping_the_range(self):
        conn = Mock()
        with patch.object(indicadores, "fetch_one", return_value={"cumplen": 2, "paciente_semanas": 4}) as fetch:
            result = indicadores.read_adherence(conn, "HIBRIDO", "todos", date(2024, 1, 3), date(2024, 1, 10))
        fetch.assert_called_once_with(
            conn, queries.ADHERENCE, ("HIBRIDO", False, date(2024, 1, 1), date(2024, 1, 8), "ALL", "ALL", None),
        )
        self.assertEqual(result["tasa_adherencia"], 50)
        self.assertEqual(result["no_cumplen"], 2)
        self.assertEqual(result["estado"], "rojo")

    def test_alzheimer_breakdown_orders_levels_and_evaluates_kpis(self):
        start, end = date(2024, 1, 1), date(2024, 12, 31)
        conn = Mock()
        side_effects = [
            [{"cdr": Decimal("1.0"), "pacientes": 20}, {"cdr": Decimal("0.5"), "pacientes": 50}],
            [
                {"cdr": Decimal("0.5"), "positivas": 8, "no_positivas": 2,
                 "minutos_respuesta": Decimal("10"), "con_respuesta": 5, "respuestas_observadas": 5, "sin_respuesta": 0},
                {"cdr": Decimal("1.0"), "positivas": 4, "no_positivas": 6,
                 "minutos_respuesta": Decimal("24"), "con_respuesta": 4, "respuestas_observadas": 4, "sin_respuesta": 1},
            ],
        ]
        with patch.object(indicadores, "datamart_connection", return_value=nullcontext(conn)), \
                patch.object(indicadores, "fetch_all", side_effect=side_effects):
            result = indicadores.read_alzheimer_breakdown("HIBRIDO", start, end, "incluidos", ("RP01",), 0)
        self.assertEqual([row["nivel"] for row in result["niveles"]], ["0.5", "1.0"])
        self.assertEqual(result["niveles"][0]["k1"]["valor"], 80.0)
        self.assertEqual(result["niveles"][0]["k1"]["estado"], "verde")
        self.assertEqual(result["niveles"][1]["k6"]["valor"], 6.0)
        self.assertEqual(result["niveles"][1]["k6"]["estado"], "rojo")

    def test_semaphore_uses_unrounded_value_and_correct_direction(self):
        self.assertEqual(indicadores.status("k1", Decimal("69.999")), "ambar")
        self.assertEqual(indicadores.status("k6", Decimal("3")), "verde")
        self.assertEqual(indicadores.status("k6", Decimal("5.001")), "rojo")
        self.assertEqual(indicadores.status("k7", None), "sin_datos")


class FiveFactQueriesTests(unittest.TestCase):
    def test_dashboard_reads_only_the_five_dimensional_facts(self):
        sql = " ".join(v for k, v in vars(queries).items() if k.isupper() and isinstance(v, str))
        for support in ("HechoRespuestaDiaria", "HechoTurnoDiario", "HechoPuntajeValido"):
            self.assertNotIn(support, sql)
        for fact in ("HechoSesiones", "HechoAdherencia", "HechoEvaluacionCmaiCsdd",
                     "HechoEvaluacionCognitiva", "HechoAgitacionPorTurno"):
            self.assertIn(fact, sql)
