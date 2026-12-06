"""Análisis descriptivo por IA bajo demanda con soporte multi-proveedor."""

import json
import logging
import os
from typing import Any, Literal
from urllib.parse import urlsplit

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, ConfigDict, Field, SecretStr, field_validator

from .auth import AuthenticatedUser, require_json


router = APIRouter(prefix="/api/ia", tags=["Análisis por IA"])
logger = logging.getLogger(__name__)

ProviderId = Literal["openai", "anthropic", "gemini", "openai_compatible"]
MAX_CONTEXT_CHARS = 60_000

PROVIDERS: dict[str, dict[str, Any]] = {
    "openai": {
        "id": "openai",
        "nombre": "OpenAI",
        "modelo_defecto": "gpt-5.4-mini",
        "modelos_sugeridos": ["gpt-5.4-mini", "gpt-5.4", "gpt-4.1-mini", "gpt-4o-mini"],
        "env_key": "OPENAI_API_KEY",
        "requiere_base_url": False,
    },
    "anthropic": {
        "id": "anthropic",
        "nombre": "Anthropic (Claude)",
        "modelo_defecto": "claude-sonnet-4-5",
        "modelos_sugeridos": ["claude-sonnet-4-5", "claude-haiku-4-5", "claude-3-7-sonnet-latest"],
        "env_key": "ANTHROPIC_API_KEY",
        "requiere_base_url": False,
    },
    "gemini": {
        "id": "gemini",
        "nombre": "Google Gemini",
        "modelo_defecto": "gemini-2.5-flash",
        "modelos_sugeridos": ["gemini-2.5-flash", "gemini-2.5-pro", "gemini-2.0-flash"],
        "env_key": "GEMINI_API_KEY",
        "requiere_base_url": False,
    },
    "openai_compatible": {
        "id": "openai_compatible",
        "nombre": "Compatible con OpenAI (Ollama / OpenRouter / Groq / DeepSeek)",
        "modelo_defecto": "gpt-5.4-mini",
        "modelos_sugeridos": ["llama3.1:8b", "openai/gpt-5.4-mini", "deepseek-chat", "llama-3.3-70b-versatile"],
        "env_key": "OPENAI_API_KEY",
        "requiere_base_url": True,
    },
}

SYSTEM_PROMPT = """Eres un analista senior de Inteligencia de Negocios del sistema "Musicoterapia BI" orientado a adultos mayores con enfermedad de Alzheimer y demencia.

Reglas estrictas:
1. Basa todo tu análisis ÚNICAMENTE en los datos estructurados proporcionados en el contexto. No inventes cifras, pacientes, denominadores ni fechas que no aparezcan explícitamente.
2. Cuando analices KPIs (K1–K7), menciona los valores exactos, el estado del semáforo activo (Verde, Ámbar o Rojo), los denominadores/bases de cálculo, y si hay dos escenarios (Híbrido vs Sintético IA), destaca las brechas relevantes y su significado metodológico.
3. Cuando analices formularios de pacientes (FR01–FR08) cargados del OLTP, resume los patrones observables de forma descriptiva y cronológica sin emitir diagnósticos médicos ni recomendaciones farmacológicas.
4. Recuerda brevemente las limitaciones cuando corresponda: los datos corresponden a registros seudonimizados de prueba / validación académica del proyecto y este análisis es de apoyo descriptivo, no sustituye criterio clínico.
5. Responde en español claro y estructurado en Markdown (resumen ejecutivo, hallazgos clave, alertas o puntos de atención y lectura metodológica). Sé conciso y directo."""


class AnalyzeInput(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    pagina: str = Field(min_length=1, max_length=120)
    alcance: Literal["pagina_completa", "seleccion"] = "pagina_completa"
    elementos_seleccionados: list[str] = Field(default_factory=list, max_length=40)
    contexto: Any
    pregunta: str | None = Field(default=None, max_length=1500)
    proveedor: ProviderId | None = None
    modelo: str | None = Field(default=None, min_length=1, max_length=120)
    base_url: str | None = Field(default=None, max_length=300)
    api_key: SecretStr | None = None

    @field_validator("base_url")
    @classmethod
    def validate_base_url(cls, value: str | None):
        if value is None or value == "":
            return None
        parsed = urlsplit(value)
        if parsed.scheme not in {"http", "https"} or not parsed.netloc:
            raise ValueError("La URL base debe comenzar con http:// o https:// e incluir un host válido")
        return value


def default_provider() -> ProviderId:
    env_provider = os.getenv("AI_PROVIDER", "openai").strip().lower()
    if env_provider in PROVIDERS:
        return env_provider  # type: ignore[return-value]
    return "openai"


def default_model(provider: ProviderId) -> str:
    env_model = os.getenv("AI_MODEL", "").strip()
    if env_model and provider == default_provider():
        return env_model
    return PROVIDERS[provider]["modelo_defecto"]


def _is_local_url(url: str | None) -> bool:
    if not url:
        return False
    host = (urlsplit(url).hostname or "").lower()
    return host in {"localhost", "127.0.0.1", "::1"}


def _resolve_api_key(provider: ProviderId, override: SecretStr | None, base_url: str | None) -> str:
    if override is not None:
        raw = override.get_secret_value().strip()
        if raw:
            return raw
    env_var = PROVIDERS[provider]["env_key"]
    env_val = os.getenv(env_var, "").strip()
    if env_val:
        return env_val
    if provider == "gemini":
        alt = os.getenv("GOOGLE_API_KEY", "").strip()
        if alt:
            return alt
    if provider == "openai_compatible":
        alt = os.getenv("AI_API_KEY", "").strip()
        if alt:
            return alt
        if _is_local_url(base_url):
            return "local-no-key"
    raise HTTPException(
        status_code=400,
        detail=(
            f"No hay clave API configurada para {PROVIDERS[provider]['nombre']}. "
            f"Ingresa una clave temporal en Configuración o define {env_var} en software/.env."
        ),
    )


# Datos que no salen hacia el proveedor de IA aunque el cliente los envíe.
SENSITIVE_CONTEXT_KEYS = {"perfil_genetico", "genotipo_apoe", "cantidad_alelos_apoe_e4"}


def _strip_sensitive(value: Any) -> Any:
    if isinstance(value, dict):
        return {k: _strip_sensitive(v) for k, v in value.items() if k not in SENSITIVE_CONTEXT_KEYS}
    if isinstance(value, list):
        return [_strip_sensitive(v) for v in value]
    return value


def _serialize_context(context: Any) -> str:
    context = _strip_sensitive(context)
    if isinstance(context, str):
        text = context
    else:
        text = json.dumps(context, ensure_ascii=False, indent=2, default=str)
    if len(text) > MAX_CONTEXT_CHARS:
        text = text[:MAX_CONTEXT_CHARS] + "\n... [contexto recortado por tamaño máximo]"
    return text


def _build_user_prompt(payload: AnalyzeInput) -> str:
    scope_desc = (
        "Toda la página visible"
        if payload.alcance == "pagina_completa"
        else "Selección específica: " + (", ".join(payload.elementos_seleccionados) or "elementos filtrados")
    )
    parts = [
        f"Página actual: {payload.pagina}",
        f"Alcance solicitado: {scope_desc}",
    ]
    if payload.pregunta:
        parts.append(f"Consulta específica del usuario: {payload.pregunta}")
    else:
        parts.append(
            "Realiza un análisis ejecutivo y descriptivo de los datos mostrados: resume el estado general, "
            "destaca indicadores o hallazgos críticos, verifica la consistencia de las bases y señala observaciones relevantes."
        )
    parts.append("Datos visibles (JSON):")
    parts.append(_serialize_context(payload.contexto))
    return "\n\n".join(parts)


def _call_openai(model: str, api_key: str, base_url: str | None, user_prompt: str, compatible: bool) -> tuple[str, dict | None]:
    from openai import OpenAI

    client = OpenAI(api_key=api_key, base_url=base_url or None, timeout=60.0)
    kwargs: dict[str, Any] = {
        "model": model,
        "messages": [
            {"role": "system", "content": SYSTEM_PROMPT},
            {"role": "user", "content": user_prompt},
        ],
    }
    if compatible:
        kwargs["max_tokens"] = 1800
    else:
        kwargs["max_completion_tokens"] = 1800
    response = client.chat.completions.create(**kwargs)
    text = (response.choices[0].message.content or "").strip() if response.choices else ""
    usage = None
    if getattr(response, "usage", None):
        usage = {
            "entrada": getattr(response.usage, "prompt_tokens", None),
            "salida": getattr(response.usage, "completion_tokens", None),
            "total": getattr(response.usage, "total_tokens", None),
        }
    return text, usage


def _call_anthropic(model: str, api_key: str, user_prompt: str) -> tuple[str, dict | None]:
    from anthropic import Anthropic

    client = Anthropic(api_key=api_key, timeout=60.0)
    message = client.messages.create(
        model=model,
        max_tokens=1800,
        system=SYSTEM_PROMPT,
        messages=[{"role": "user", "content": user_prompt}],
    )
    chunks = [block.text for block in message.content if getattr(block, "type", None) == "text" and getattr(block, "text", None)]
    text = "\n".join(chunks).strip()
    usage = None
    if getattr(message, "usage", None):
        inp = getattr(message.usage, "input_tokens", None)
        out = getattr(message.usage, "output_tokens", None)
        usage = {"entrada": inp, "salida": out, "total": (inp or 0) + (out or 0) if inp is not None and out is not None else None}
    return text, usage


def _call_gemini(model: str, api_key: str, user_prompt: str) -> tuple[str, dict | None]:
    from google import genai
    from google.genai import types

    client = genai.Client(api_key=api_key)
    response = client.models.generate_content(
        model=model,
        contents=user_prompt,
        config=types.GenerateContentConfig(
            system_instruction=SYSTEM_PROMPT,
            max_output_tokens=1800,
            temperature=0.2,
        ),
    )
    text = (getattr(response, "text", None) or "").strip()
    usage = None
    meta = getattr(response, "usage_metadata", None)
    if meta:
        usage = {
            "entrada": getattr(meta, "prompt_token_count", None),
            "salida": getattr(meta, "candidates_token_count", None),
            "total": getattr(meta, "total_token_count", None),
        }
    return text, usage


def _map_provider_error(exc: Exception, provider: ProviderId, model: str) -> HTTPException:
    status_code = getattr(exc, "status_code", None) or getattr(exc, "code", None)
    name = type(exc).__name__
    logger.warning("Error de proveedor IA (%s / %s): %s (status=%s)", provider, model, name, status_code)
    if status_code in {401, 403}:
        return HTTPException(status_code=502, detail="El proveedor de IA rechazó la clave API o los permisos de la cuenta.")
    if status_code == 404:
        return HTTPException(status_code=502, detail=f"El modelo '{model}' no fue encontrado en {PROVIDERS[provider]['nombre']}.")
    if status_code == 429:
        return HTTPException(status_code=502, detail="El proveedor de IA indicó límite de cuota o velocidad (429). Intenta más tarde o cambia de proveedor.")
    if "Timeout" in name or isinstance(exc, TimeoutError):
        return HTTPException(status_code=504, detail="El proveedor de IA superó el tiempo de espera.")
    if "Connection" in name or "Connect" in name:
        return HTTPException(status_code=502, detail="No se pudo conectar con el servidor del proveedor de IA.")
    return HTTPException(status_code=502, detail=f"No se pudo obtener respuesta de {PROVIDERS[provider]['nombre']} ({name}).")


@router.get("/config")
def ai_config(user: AuthenticatedUser):
    provider = default_provider()
    env_base_url = os.getenv("AI_BASE_URL", "").strip() or None
    providers_info = []
    for pid, meta in PROVIDERS.items():
        has_env = bool(os.getenv(meta["env_key"], "").strip())
        if pid == "gemini" and not has_env:
            has_env = bool(os.getenv("GOOGLE_API_KEY", "").strip())
        if pid == "openai_compatible" and not has_env:
            has_env = bool(os.getenv("AI_API_KEY", "").strip()) or _is_local_url(env_base_url)
        providers_info.append({
            "id": pid,
            "nombre": meta["nombre"],
            "modelo_defecto": meta["modelo_defecto"],
            "modelos_sugeridos": meta["modelos_sugeridos"],
            "requiere_base_url": meta["requiere_base_url"],
            "clave_servidor_configurada": has_env,
        })
    return {
        "proveedor_defecto": provider,
        "modelo_defecto": default_model(provider),
        "base_url_defecto": env_base_url,
        "proveedores": providers_info,
    }


@router.post("/analizar", dependencies=[Depends(require_json)])
def analyze_metrics(payload: AnalyzeInput, user: AuthenticatedUser):
    provider: ProviderId = payload.proveedor or default_provider()
    model = (payload.modelo or "").strip() or default_model(provider)
    base_url = payload.base_url or (os.getenv("AI_BASE_URL", "").strip() or None if provider == "openai_compatible" else None)

    if provider == "openai_compatible" and not base_url:
        raise HTTPException(
            status_code=400,
            detail="Debes indicar una URL base válida para el proveedor compatible con OpenAI (ej. http://localhost:11434/v1 o https://openrouter.ai/api/v1).",
        )

    api_key = _resolve_api_key(provider, payload.api_key, base_url)
    user_prompt = _build_user_prompt(payload)

    try:
        if provider == "openai":
            text, usage = _call_openai(model, api_key, None, user_prompt, compatible=False)
        elif provider == "openai_compatible":
            text, usage = _call_openai(model, api_key, base_url, user_prompt, compatible=True)
        elif provider == "anthropic":
            text, usage = _call_anthropic(model, api_key, user_prompt)
        else:
            text, usage = _call_gemini(model, api_key, user_prompt)
    except HTTPException:
        raise
    except Exception as exc:
        raise _map_provider_error(exc, provider, model) from exc

    if not text:
        raise HTTPException(status_code=502, detail="El proveedor de IA devolvió una respuesta vacía.")

    return {
        "proveedor": provider,
        "proveedor_nombre": PROVIDERS[provider]["nombre"],
        "modelo": model,
        "pagina": payload.pagina,
        "alcance": payload.alcance,
        "analisis": text,
        "uso_tokens": usage,
    }
