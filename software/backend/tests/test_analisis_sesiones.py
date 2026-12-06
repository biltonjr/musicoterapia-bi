import os
import unittest
from datetime import date
from unittest.mock import patch

from app import analisis_sesiones as sessions
from app.indicadores import SCENARIOS, read_dashboard


class SessionAnalysisTests(unittest.TestCase):
    @patch.object(sessions, "query_datamart", return_value=[])
    def test_default_crossing_joins_only_referenced_dimensions(self, query):
        result = sessions.session_analysis(sessions.SessionAnalysis())
        sql, params = query.call_args.args

        for dimension in ("DimPaciente", "DimTiempo", "DimMusica"):
            self.assertIn(f"JOIN dbo.{dimension}", sql)
        for dimension in ("DimIntervencion", "DimCuidador"):
            self.assertNotIn(f"JOIN dbo.{dimension}", sql)
        self.assertNotIn("HASH JOIN", sql)
        self.assertEqual(params, (date(2022, 1, 1), date(2024, 12, 31), "HIBRIDO", 1, 16, 1, 8))
        self.assertEqual(result["total"], dict.fromkeys(sessions.MEASURES))
        self.assertEqual(result["paginas_filas"], 0)

    @patch.object(sessions, "query_datamart", return_value=[])
    def test_filter_dimensions_and_page_offsets_are_retained(self, query):
        scope = sessions.SessionAnalysis(
            escenario="AMBOS", poblacion="todos", filas="mes", columnas="ninguna",
            filtro=["responsable:42", "actividad:Escucha"], pagina_filas=2,
        )
        sessions.session_analysis(scope)
        sql, params = query.call_args.args

        self.assertIn("JOIN dbo.DimCuidador", sql)
        self.assertIn("JOIN dbo.DimIntervencion", sql)
        self.assertNotIn("JOIN dbo.DimPaciente", sql)
        self.assertNotIn("JOIN dbo.DimMusica", sql)
        self.assertEqual(params, (scope.desde, scope.hasta, "42", "Escucha", 17, 32, 1, 8))

    @patch.object(sessions, "query_datamart", return_value=[])
    def test_value_lookup_ignores_its_filter_and_retains_other_dimensions(self, query):
        scope = sessions.SessionValues(
            escenario="AMBOS", poblacion="todos", nivel="rol", buscar=" supervisor ",
            filtro=["rol:antiguo", "genero:Clásica"], pagina=2,
        )

        self.assertEqual(sessions.session_values(scope), {"valores": [], "hay_mas": False})
        sql, params = query.call_args.args
        self.assertIn("JOIN dbo.DimCuidador", sql)
        self.assertIn("JOIN dbo.DimMusica", sql)
        self.assertNotIn("JOIN dbo.DimPaciente", sql)
        self.assertEqual(params, (scope.desde, scope.hasta, "Clásica", "supervisor", "supervisor", 24))


@unittest.skipUnless(os.getenv("MUSICOTERAPIA_TEST_DATAMART") == "1", "Requiere un Datamart cargado")
class SessionAnalysisIntegrationTests(unittest.TestCase):
    def test_default_and_wide_crossings_keep_total_across_pages(self):
        defaults = sessions.session_analysis(sessions.SessionAnalysis())
        self.assertGreater(defaults["total"]["valoradas"], 0)
        self.assertTrue(defaults["celdas"])

        wide_options = {"filas": "paciente", "columnas": "pista"}
        first = sessions.session_analysis(sessions.SessionAnalysis(**wide_options))
        second = sessions.session_analysis(sessions.SessionAnalysis(
            **wide_options, pagina_filas=2, pagina_columnas=2,
        ))

        for page in (first, second):
            self.assertEqual(page["total"], defaults["total"])
            self.assertEqual(len(page["filas"]), sessions.ROWS_PER_PAGE)
            self.assertEqual(len(page["columnas"]), sessions.COLUMNS_PER_PAGE)
            self.assertEqual(page["paginas_filas"], first["paginas_filas"])
            self.assertEqual(page["paginas_columnas"], first["paginas_columnas"])
            rows = {row["valor"] for row in page["filas"]}
            columns = {column["valor"] for column in page["columnas"]}
            self.assertTrue(all(cell["fila"] in rows and cell["columna"] in columns for cell in page["celdas"]))
        for axis in ("filas", "columnas"):
            self.assertTrue({member["valor"] for member in first[axis]}.isdisjoint(
                member["valor"] for member in second[axis]
            ))

    def test_kpis_match_the_dashboard_for_both_scenarios(self):
        start, end = date(2024, 1, 1), date(2024, 1, 31)
        for scenario in SCENARIOS:
            with self.subTest(scenario=scenario):
                result = sessions.session_analysis(sessions.SessionAnalysis(
                    escenario=scenario, desde=start, hasta=end, filas="mes", columnas="ninguna",
                ))
                self.assertEqual(result["columnas"], [{"valor": "total", "etiqueta": "Total"}])
                self.assertEqual(result["celdas"][0]["medidas"], result["total"])
                total = result["total"]
                dashboard = read_dashboard(scenario, start, end, "incluidos", ("RP01",), 0)
                self.assertAlmostEqual(float(total["positivas"] / total["valoradas"] * 100),
                                       dashboard["k1"]["tasa_positiva"], places=4)
                self.assertAlmostEqual(float(total["latencia"] / total["con_respuesta"]),
                                       dashboard["k6"]["tiempo_promedio_minutos"], places=4)

    def test_empty_cut_and_combined_filters(self):
        start, end = date(2024, 1, 1), date(2024, 1, 31)
        genres = sessions.session_values(sessions.SessionValues(nivel="genero", desde=start, hasta=end))
        genre = genres["valores"][0]["valor"]
        result = sessions.session_analysis(sessions.SessionAnalysis(
            desde=start, hasta=end, filtro=["genero:" + genre, "mes:2024-01"],
        ))
        self.assertEqual([row["valor"] for row in result["filas"]], [genre])
        empty = sessions.session_analysis(sessions.SessionAnalysis(
            desde=date(2100, 1, 1), hasta=date(2100, 1, 31), filas="mes", columnas="ninguna",
        ))
        self.assertEqual(empty["total"], dict.fromkeys(sessions.MEASURES))
        self.assertEqual((empty["filas"], empty["columnas"], empty["celdas"]), ([], [], []))


class EvaluationPeriodPairsTests(unittest.TestCase):
    def test_pairs_use_the_selected_period_like_the_dashboard(self):
        from app.analisis_evaluaciones import EvaluationAnalysis, period_pairs
        sql, params = period_pairs(EvaluationAnalysis(escenario="HIBRIDO", poblacion="incluidos",
                                                      desde=date(2023, 1, 1), hasta=date(2023, 12, 31)))
        self.assertEqual(params, ["HIBRIDO", date(2023, 1, 1), date(2023, 12, 31)])
        self.assertIn("fecha BETWEEN ? AND ?", sql)
        self.assertIn("con_par_cmai>0.5", sql)
        _, params = period_pairs(EvaluationAnalysis(escenario="AMBOS", poblacion="todos", todo_periodo=True))
        self.assertEqual(params, [date.min, date.max])
