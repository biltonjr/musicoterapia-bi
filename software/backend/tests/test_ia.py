import os
import unittest
from types import SimpleNamespace
from unittest.mock import patch

from fastapi import HTTPException
from fastapi.responses import JSONResponse
from starlette.requests import Request

from app import auth, ia, main


def run_sync(coro):
    try:
        coro.send(None)
    except StopIteration as stop:
        return stop.value
    raise AssertionError("Coroutine yielded unexpectedly")


def make_user():
    return auth.UserProfile(
        id_usuario_sistema=1,
        codigo_personal="PERS-01",
        nombre_completo="Analista BI",
        rol="ANALISTA",
        alcance_datos="GLOBAL",
        solo_lectura=True,
        permisos=auth.Permissions(
            ver_tablero=True, ver_respuesta=True, ver_evaluaciones=True, ver_agitacion=True,
            ver_fr04=True, ver_ficha_fr04=True, editar_fr04=False,
            registrar_altas=False, registrar_perfil_clinico=False, registrar_preferencias=False,
            registrar_sesiones=False, registrar_musica=False,
        ),
    )


class AIAnalysisTests(unittest.TestCase):
    def test_default_config_uses_openai_gpt_5_4_mini_and_hides_keys(self):
        with patch.dict(os.environ, {"OPENAI_API_KEY": "sk-secret-value"}, clear=False):
            os.environ.pop("AI_PROVIDER", None)
            os.environ.pop("AI_MODEL", None)
            cfg = ia.ai_config(make_user())
        self.assertEqual(cfg["proveedor_defecto"], "openai")
        self.assertEqual(cfg["modelo_defecto"], "gpt-5.4-mini")
        serialized = str(cfg)
        self.assertNotIn("sk-secret-value", serialized)
        openai_info = next(p for p in cfg["proveedores"] if p["id"] == "openai")
        self.assertTrue(openai_info["clave_servidor_configurada"])

    def test_missing_api_key_returns_400(self):
        payload = ia.AnalyzeInput(
            pagina="Indicadores",
            alcance="pagina_completa",
            contexto={"k1": 75.0},
            proveedor="openai",
        )
        with patch.dict(os.environ, {"OPENAI_API_KEY": ""}, clear=False):
            with self.assertRaises(HTTPException) as ctx:
                ia.analyze_metrics(payload, make_user())
        self.assertEqual(ctx.exception.status_code, 400)

    def test_base_url_rejects_non_http_schemes(self):
        with self.assertRaises(ValueError):
            ia.AnalyzeInput(
                pagina="Indicadores",
                contexto={"k1": 70},
                proveedor="openai_compatible",
                base_url="file:///etc/passwd",
            )

    def test_openai_and_other_providers_dispatch_cleanly(self):
        for provider, fn_name, expected_model in (
            ("openai", "_call_openai", "gpt-5.4-mini"),
            ("anthropic", "_call_anthropic", "claude-sonnet-4-5"),
            ("gemini", "_call_gemini", "gemini-2.5-flash"),
        ):
            payload = ia.AnalyzeInput(
                pagina="Indicadores",
                alcance="seleccion",
                elementos_seleccionados=["K1"],
                contexto={"K1": {"valor": 78.2, "estado": "verde"}},
                proveedor=provider,
                api_key="test-key",
            )
            with patch.object(ia, fn_name, return_value=("## Resumen\nK1 está en Verde.", {"entrada": 50, "salida": 20, "total": 70})) as call_fn:
                result = ia.analyze_metrics(payload, make_user())
            call_fn.assert_called_once()
            self.assertEqual(result["proveedor"], provider)
            self.assertEqual(result["modelo"], expected_model)
            self.assertIn("Resumen", result["analisis"])

    def test_readonly_middleware_allows_ai_post_but_blocks_db_writes(self):
        async def next_ok(_request):
            return JSONResponse(status_code=200, content={"ok": True})

        def make_request(method: str, path: str) -> Request:
            return Request({
                "type": "http",
                "method": method,
                "path": path,
                "headers": [],
                "query_string": b"",
            })

        with patch.object(main, "READ_ONLY", True):
            ai_resp = run_sync(main.prevent_api_caching(make_request("POST", "/api/ia/analizar"), next_ok))
            write_resp = run_sync(main.prevent_api_caching(make_request("POST", "/api/pacientes"), next_ok))
        self.assertEqual(ai_resp.status_code, 200)
        self.assertEqual(ai_resp.headers.get("Cache-Control"), "no-store")
        self.assertEqual(write_resp.status_code, 403)

    def test_provider_error_mapping_hides_secrets(self):
        fake_401 = SimpleNamespace(status_code=401)
        class FakeAuthError(Exception):
            status_code = 401
        exc = ia._map_provider_error(FakeAuthError("sk-secret-leak"), "openai", "gpt-5.4-mini")
        self.assertEqual(exc.status_code, 502)
        self.assertNotIn("sk-secret-leak", exc.detail)
        self.assertEqual(fake_401.status_code, 401)


class SensitiveContextTests(unittest.TestCase):
    def test_genetic_profile_never_reaches_provider(self):
        text = ia._serialize_context({"formulario": {"perfil_genetico": {"genotipo_apoe": "e4/e4"}, "registros": [{"genotipo_apoe": "e3/e4", "x": 1}]}})
        self.assertNotIn("apoe", text.lower())
        self.assertNotIn("perfil_genetico", text)
        self.assertIn('"x": 1', text)
