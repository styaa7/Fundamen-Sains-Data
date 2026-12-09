"""
SkripsiFlow AI Advisor — Integrasi Multi-Provider LLM (Groq / OpenRouter / Gemini).

Mendukung:
  - Groq (`GROQ_API_KEY`) — cepat, gratis, dan bebas geo-block di seluruh region Render
  - OpenRouter / OpenAI-compatible (`OPENROUTER_API_KEY` atau `OPENAI_API_KEY`)
  - Google Gemini (`GEMINI_API_KEY`) dengan auto-discovery model aktif
"""

import asyncio
import json
import os
from typing import Any, Dict, List, Optional, Tuple

import httpx

_DEFAULT_GROQ_MODELS: List[str] = [
    "llama-3.3-70b-versatile",
    "llama-3.1-8b-instant",
    "openai/gpt-oss-20b",
]

_DEFAULT_OPENROUTER_MODELS: List[str] = [
    "meta-llama/llama-3.3-70b-instruct:free",
    "google/gemma-3-27b-it:free",
]

_DEFAULT_GEMINI_MODELS: List[str] = [
    "gemini-3.6-flash",
    "gemini-3.5-flash",
    "gemini-3.5-flash-lite",
    "gemini-3.7-flash",
    "gemini-3.8-flash",
    "gemini-flash-latest",
]

_cached_active_gemini_model: Optional[str] = None


class AiAdvisorError(Exception):
    """Error terstruktur saat memanggil AI API."""

    def __init__(self, message: str, status_code: int = 502):
        super().__init__(message)
        self.message = message
        self.status_code = status_code


def _extract_json_payload(raw_text: str) -> Dict[str, Any]:
    cleaned = raw_text.strip()
    if cleaned.startswith("```"):
        lines = cleaned.splitlines()
        if len(lines) >= 3:
            cleaned = "\n".join(lines[1:-1]).strip()
            if cleaned.lower().startswith("json"):
                cleaned = cleaned[4:].strip()
    return json.loads(cleaned)


def _str_list(data: Dict[str, Any], key: str) -> List[str]:
    val = data.get(key)
    if not isinstance(val, list):
        return []
    return [str(item).strip() for item in val if str(item).strip()]


def _extract_provider_error(response: httpx.Response) -> str:
    try:
        data = response.json()
        err = data.get("error")
        if isinstance(err, dict) and err.get("message"):
            return str(err["message"]).strip()
        if isinstance(data.get("message"), str):
            return data["message"].strip()
    except Exception:
        pass
    return f"HTTP {response.status_code}"


def _is_usable_gemini_model(name: str, methods: List[str]) -> bool:
    if "generateContent" not in methods:
        return False
    lower = name.lower()
    blocked_tokens = (
        "image",
        "tts",
        "audio",
        "live",
        "embedding",
        "veo",
        "robotics",
        "computer-use",
    )
    return not any(tok in lower for tok in blocked_tokens)


async def _discover_active_gemini_model(
    client: httpx.AsyncClient,
    api_key: str,
) -> Optional[str]:
    try:
        resp = await client.get(
            "https://generativelanguage.googleapis.com/v1beta/models",
            params={"key": api_key},
        )
        if resp.status_code >= 400:
            return None
        models = resp.json().get("models", [])
    except Exception:
        return None

    flash_candidates: List[str] = []
    other_candidates: List[str] = []
    for entry in models:
        raw_name = str(entry.get("name") or "")
        short_name = raw_name.removeprefix("models/").strip()
        methods = entry.get("supportedGenerationMethods") or []
        if not short_name or not _is_usable_gemini_model(short_name, methods):
            continue
        lower = short_name.lower()
        if "flash" in lower:
            if "lite" not in lower and "preview" not in lower and "exp" not in lower:
                flash_candidates.insert(0, short_name)
            else:
                flash_candidates.append(short_name)
        elif "gemini" in lower:
            other_candidates.append(short_name)

    if flash_candidates:
        return flash_candidates[0]
    if other_candidates:
        return other_candidates[0]
    return None


async def _call_openai_compatible_json(
    *,
    provider_label: str,
    endpoint: str,
    api_key: str,
    candidates: List[str],
    prompt: str,
    temperature: float,
    extra_headers: Optional[Dict[str, str]] = None,
) -> Tuple[Dict[str, Any], str]:
    headers = {
        "Authorization": f"Bearer {api_key}",
        "Content-Type": "application/json",
    }
    if extra_headers:
        headers.update(extra_headers)

    response: Optional[httpx.Response] = None
    used_model = candidates[0]

    try:
        async with httpx.AsyncClient(timeout=20.0) as client:
            for model_name in candidates:
                used_model = model_name
                payload = {
                    "model": model_name,
                    "temperature": temperature,
                    "response_format": {"type": "json_object"},
                    "messages": [
                        {
                            "role": "system",
                            "content": (
                                "Anda adalah asisten akademik SkripsiFlow berbahasa Indonesia. "
                                "Selalu balas hanya dengan JSON objek yang valid."
                            ),
                        },
                        {"role": "user", "content": prompt},
                    ],
                }
                response = await client.post(endpoint, headers=headers, json=payload)
                if response.status_code == 200:
                    break
                if response.status_code in (400, 404, 429, 503):
                    # Jika model tertentu tidak mendukung json_object/tidak ditemukan/sibuk, coba fallback
                    continue
                break
    except httpx.TimeoutException as exc:
        raise AiAdvisorError(
            f"Permintaan ke {provider_label} timeout (>20 detik).",
            status_code=504,
        ) from exc
    except httpx.HTTPError as exc:
        raise AiAdvisorError(
            f"Koneksi ke {provider_label} gagal: {exc}",
            status_code=502,
        ) from exc

    assert response is not None
    if response.status_code == 429:
        raise AiAdvisorError(
            f"Kuota {provider_label} sedang penuh (rate limit). Coba beberapa saat lagi.",
            status_code=429,
        )
    if response.status_code >= 400:
        detail = _extract_provider_error(response)
        raise AiAdvisorError(
            f"{provider_label} menolak permintaan (HTTP {response.status_code}): {detail}",
            status_code=502,
        )

    try:
        body = response.json()
        raw_text = body["choices"][0]["message"]["content"]
        parsed = _extract_json_payload(raw_text)
    except (KeyError, IndexError, TypeError, json.JSONDecodeError) as exc:
        raise AiAdvisorError(
            f"Respons {provider_label} tidak sesuai format JSON yang diharapkan.",
            status_code=502,
        ) from exc

    if not isinstance(parsed, dict):
        raise AiAdvisorError(
            f"Respons JSON {provider_label} harus berbentuk objek.",
            status_code=502,
        )

    return parsed, used_model


async def _call_gemini_json(
    prompt: str,
    *,
    api_key: str,
    temperature: float = 0.4,
) -> Tuple[Dict[str, Any], str]:
    global _cached_active_gemini_model

    env_model = (os.getenv("GEMINI_MODEL") or "").strip().removeprefix("models/")
    candidates: List[str] = []
    for m in [env_model, _cached_active_gemini_model, *_DEFAULT_GEMINI_MODELS]:
        if m and m not in candidates:
            candidates.append(m)

    payload = {
        "contents": [{"parts": [{"text": prompt}]}],
        "generationConfig": {
            "temperature": temperature,
            "responseMimeType": "application/json",
        },
    }

    response: Optional[httpx.Response] = None
    used_model = candidates[0]

    try:
        discovered_tried = False
        async with httpx.AsyncClient(timeout=20.0) as client:
            for model_name in candidates:
                used_model = model_name
                endpoint = (
                    f"https://generativelanguage.googleapis.com/v1beta/models/"
                    f"{model_name}:generateContent"
                )
                response = await client.post(
                    endpoint,
                    params={"key": api_key},
                    json=payload,
                )
                if response.status_code == 200:
                    break

                if response.status_code in (404, 429, 503):
                    if response.status_code == 404 and not discovered_tried:
                        discovered_tried = True
                        discovered = await _discover_active_gemini_model(client, api_key)
                        if discovered and discovered not in candidates:
                            candidates.append(discovered)
                    continue

                break
    except httpx.TimeoutException as exc:
        raise AiAdvisorError(
            "Permintaan ke Gemini API timeout (>20 detik).",
            status_code=504,
        ) from exc
    except httpx.HTTPError as exc:
        raise AiAdvisorError(
            f"Koneksi ke Gemini API gagal: {exc}",
            status_code=502,
        ) from exc

    assert response is not None

    if response.status_code == 429:
        raise AiAdvisorError(
            "Kuota Gemini API sedang penuh (rate limit). Coba beberapa saat lagi.",
            status_code=429,
        )
    if response.status_code >= 400:
        detail = _extract_provider_error(response)
        raise AiAdvisorError(
            f"Gemini API menolak permintaan (HTTP {response.status_code}): {detail}",
            status_code=502,
        )

    _cached_active_gemini_model = used_model

    try:
        body = response.json()
        raw_text = body["candidates"][0]["content"]["parts"][0]["text"]
        parsed = _extract_json_payload(raw_text)
    except (KeyError, IndexError, TypeError, json.JSONDecodeError) as exc:
        raise AiAdvisorError(
            "Respons Gemini API tidak sesuai format JSON yang diharapkan.",
            status_code=502,
        ) from exc

    if not isinstance(parsed, dict):
        raise AiAdvisorError(
            "Respons JSON Gemini harus berbentuk objek.",
            status_code=502,
        )

    return parsed, used_model


async def _call_ai_json(
    prompt: str,
    *,
    temperature: float = 0.4,
) -> Tuple[Dict[str, Any], str]:
    """Memilih provider AI aktif: Groq (prioritas bebas geo-block), OpenRouter/OpenAI, atau Gemini."""
    groq_key = (os.getenv("GROQ_API_KEY") or "").strip()
    openrouter_key = (os.getenv("OPENROUTER_API_KEY") or "").strip()
    openai_key = (os.getenv("OPENAI_API_KEY") or "").strip()
    gemini_key = (os.getenv("GEMINI_API_KEY") or "").strip()

    preferred = (os.getenv("AI_PROVIDER") or "").strip().lower()

    providers: List[str] = []
    if preferred in ("groq", "openrouter", "openai", "gemini"):
        providers.append(preferred)
    for name in ("groq", "openrouter", "openai", "gemini"):
        if name not in providers:
            providers.append(name)

    configured_calls = []
    for name in providers:
        if name == "groq" and groq_key:
            env_m = (os.getenv("GROQ_MODEL") or os.getenv("AI_MODEL") or "").strip()
            models = [m for m in [env_m, *_DEFAULT_GROQ_MODELS] if m]
            configured_calls.append(
                lambda k=groq_key, ms=models: _call_openai_compatible_json(
                    provider_label="Groq AI",
                    endpoint="https://api.groq.com/openai/v1/chat/completions",
                    api_key=k,
                    candidates=list(dict.fromkeys(ms)),
                    prompt=prompt,
                    temperature=temperature,
                )
            )
        elif name == "openrouter" and openrouter_key:
            env_m = (os.getenv("OPENROUTER_MODEL") or os.getenv("AI_MODEL") or "").strip()
            models = [m for m in [env_m, *_DEFAULT_OPENROUTER_MODELS] if m]
            configured_calls.append(
                lambda k=openrouter_key, ms=models: _call_openai_compatible_json(
                    provider_label="OpenRouter AI",
                    endpoint="https://openrouter.ai/api/v1/chat/completions",
                    api_key=k,
                    candidates=list(dict.fromkeys(ms)),
                    prompt=prompt,
                    temperature=temperature,
                    extra_headers={"X-Title": "SkripsiFlow"},
                )
            )
        elif name == "openai" and openai_key:
            base_url = (
                os.getenv("OPENAI_BASE_URL") or "https://api.openai.com/v1"
            ).rstrip("/")
            env_m = (os.getenv("OPENAI_MODEL") or os.getenv("AI_MODEL") or "gpt-4o-mini").strip()
            configured_calls.append(
                lambda k=openai_key, u=base_url, m=env_m: _call_openai_compatible_json(
                    provider_label="OpenAI-Compatible API",
                    endpoint=f"{u}/chat/completions",
                    api_key=k,
                    candidates=[m],
                    prompt=prompt,
                    temperature=temperature,
                )
            )
        elif name == "gemini" and gemini_key:
            configured_calls.append(
                lambda k=gemini_key: _call_gemini_json(
                    prompt,
                    api_key=k,
                    temperature=temperature,
                )
            )

    if not configured_calls:
        raise AiAdvisorError(
            "API key AI belum dikonfigurasi. Isi GROQ_API_KEY (disarankan di Render) atau GEMINI_API_KEY di Environment Variable.",
            status_code=503,
        )

    last_error: Optional[AiAdvisorError] = None
    for call in configured_calls:
        try:
            return await call()
        except AiAdvisorError as exc:
            last_error = exc
            continue

    assert last_error is not None
    raise last_error


async def review_topic_with_gemini(
    *,
    title: str,
    background: str,
    problem_formulation: str,
    methodology: str,
    description: str,
    ml_quality: Dict[str, Any],
    ml_category: Dict[str, Any],
) -> Dict[str, Any]:
    prompt = (
        "Anda adalah dosen pembimbing skripsi di Indonesia yang objektif, konstruktif, dan singkat.\n"
        "Evaluasi usulan topik skripsi mahasiswa berikut berdasarkan konteks akademik serta hasil "
        "model Machine Learning internal (Naive Bayes & SVM).\n\n"
        f"Judul: {title}\n"
        f"Latar Belakang: {background or '-'}\n"
        f"Deskripsi: {description or '-'}\n"
        f"Rumusan Masalah: {problem_formulation or '-'}\n"
        f"Metodologi: {methodology or '-'}\n\n"
        f"Hasil ML Kelayakan (Naive Bayes): status={ml_quality.get('predicted_status')}, "
        f"confidence={ml_quality.get('confidence')}\n"
        f"Hasil ML Kategori (SVM): kategori={ml_category.get('predicted_category')}, "
        f"confidence={ml_category.get('confidence')}\n\n"
        "Balas HANYA JSON valid dengan struktur persis seperti berikut (Bahasa Indonesia):\n"
        "{\n"
        '  "ringkasan": "2-3 kalimat evaluasi keseluruhan kelayakan & ketajaman topik",\n'
        '  "kelebihan": ["poin kelebihan 1", "poin kelebihan 2"],\n'
        '  "saran_perbaikan": ["langkah perbaikan konkret 1", "langkah perbaikan konkret 2", "langkah perbaikan konkret 3"],\n'
        '  "alternatif_judul": ["Alternatif Judul Akademik 1", "Alternatif Judul Akademik 2"]\n'
        "}"
    )

    parsed, model_name = await _call_ai_json(prompt, temperature=0.4)
    return {
        "ringkasan": str(parsed.get("ringkasan") or "").strip(),
        "kelebihan": _str_list(parsed, "kelebihan"),
        "saran_perbaikan": _str_list(parsed, "saran_perbaikan"),
        "alternatif_judul": _str_list(parsed, "alternatif_judul"),
        "model": model_name,
    }


async def generate_study_plan_with_gemini(
    *,
    thesis_title: str,
    current_stage_order: int,
    current_stage_name: str,
    overall_progress_percentage: float,
    estimated_days_remaining: int,
    risk_level: str,
    ontime_probability: float,
    total_consultations: int,
) -> Dict[str, Any]:
    prompt = (
        "Anda adalah AI Academic Coach untuk mahasiswa skripsi di Indonesia.\n"
        "Susun rencana aksi mingguan yang praktis, realistis, dan memotivasi berdasarkan metrik progres ML.\n\n"
        f"Judul Skripsi: {thesis_title}\n"
        f"Tahap Berjalan: Tahap {current_stage_order} dari 8 ({current_stage_name})\n"
        f"Progres Keseluruhan: {overall_progress_percentage:.1f}%\n"
        f"Estimasi Selesai (Linear Regression): {estimated_days_remaining} hari\n"
        f"Risiko Keterlambatan (Logistic Regression): {risk_level} (peluang tepat waktu {ontime_probability * 100:.0f}%)\n"
        f"Total Konsultasi: {total_consultations} kali\n\n"
        "Balas HANYA JSON valid (Bahasa Indonesia):\n"
        "{\n"
        '  "fokus_utama": "1-2 kalimat strategi utama sesuai tahap dan tingkat risiko saat ini",\n'
        '  "langkah_minggu_ini": ["Target aksi konkret 1", "Target aksi konkret 2", "Target aksi konkret 3"],\n'
        '  "siapkan_untuk_bimbingan": "1 kalimat hal terpenting yang perlu dibawa saat konsultasi berikutnya"\n'
        "}"
    )

    parsed, model_name = await _call_ai_json(prompt, temperature=0.4)
    return {
        "fokus_utama": str(parsed.get("fokus_utama") or "").strip(),
        "langkah_minggu_ini": _str_list(parsed, "langkah_minggu_ini"),
        "siapkan_untuk_bimbingan": str(parsed.get("siapkan_untuk_bimbingan") or "").strip(),
        "model": model_name,
    }


async def generate_consultation_helper_with_gemini(
    *,
    mode: str,
    thesis_title: str,
    current_stage_order: int,
    current_stage_name: str,
    progress_percentage: float,
    recent_notes: List[str],
) -> Dict[str, Any]:
    notes_block = "\n".join(f"- {n}" for n in recent_notes[:6]) if recent_notes else "- Belum ada catatan revisi sebelumnya."

    if mode == "lecturer_summary":
        prompt = (
            "Anda adalah asisten akademik untuk Dosen Pembimbing skripsi di Indonesia.\n"
            "Ringkas kesiapan mahasiswa berdasarkan tahap berjalan dan riwayat catatan revisi agar dosen cepat mengambil keputusan ACC tahap.\n\n"
            f"Judul Skripsi: {thesis_title}\n"
            f"Tahap Berjalan: Tahap {current_stage_order}/8 — {current_stage_name} ({progress_percentage:.0f}%)\n"
            f"Riwayat Catatan & Bimbingan:\n{notes_block}\n\n"
            "Balas HANYA JSON valid (Bahasa Indonesia):\n"
            "{\n"
            '  "ringkasan": "2 kalimat ringkasan posisi progres mahasiswa saat ini",\n'
            '  "poin_utama": ["Poin verifikasi / temuan penting 1", "Poin verifikasi 2", "Poin verifikasi 3"],\n'
            '  "rekomendasi": "1 kalimat rekomendasi hal yang dicek dosen sebelum menyetujui kenaikan tahap"\n'
            "}"
        )
    else:
        prompt = (
            "Anda membantu mahasiswa menyusun draf agenda bimbingan skripsi yang sopan, padat, dan siap dikirim ke dosen pembimbing.\n\n"
            f"Judul Skripsi: {thesis_title}\n"
            f"Tahap Berjalan: Tahap {current_stage_order}/8 — {current_stage_name} ({progress_percentage:.0f}%)\n"
            f"Konteks/Catatan Terakhir:\n{notes_block}\n\n"
            "Balas HANYA JSON valid (Bahasa Indonesia):\n"
            "{\n"
            '  "ringkasan": "2-3 kalimat draf agenda siap pakai di kolom Pengajuan Konsultasi",\n'
            '  "poin_utama": ["Pertanyaan/topik diskusi 1", "Pertanyaan/topik diskusi 2", "Pertanyaan/topik diskusi 3"],\n'
            '  "rekomendasi": "Lampiran atau draf yang sebaiknya disiapkan sebelum bertemu dosen"\n'
            "}"
        )

    parsed, model_name = await _call_ai_json(prompt, temperature=0.45)
    return {
        "mode": mode,
        "ringkasan": str(parsed.get("ringkasan") or "").strip(),
        "poin_utama": _str_list(parsed, "poin_utama"),
        "rekomendasi": str(parsed.get("rekomendasi") or "").strip(),
        "model": model_name,
    }


async def generate_smart_tip_with_gemini(
    *,
    thesis_title: str,
    stage_order: int,
    stage_name: str,
    progress_percentage: float,
    total_consultations: int,
) -> Dict[str, Any]:
    prompt = (
        "Berikan 1 tip harian skripsi yang sangat spesifik, praktis, dan singkat (maksimal 25 kata) "
        "dalam Bahasa Indonesia tanpa emoji sesuai konteks mahasiswa:\n"
        f"Judul: {thesis_title or 'Belum ada judul tetap'}\n"
        f"Tahap: {stage_order}/8 ({stage_name}), Progres {progress_percentage:.0f}%, Konsultasi {total_consultations}x\n\n"
        "Balas HANYA JSON valid:\n"
        '{"tip": "...", "kategori": "Metodologi / Penulisan / Bimbingan / Riset"}'
    )

    parsed, model_name = await _call_ai_json(prompt, temperature=0.6)
    return {
        "tip": str(parsed.get("tip") or "").strip(),
        "kategori": str(parsed.get("kategori") or "Bimbingan").strip(),
        "model": model_name,
    }


async def _probe_openai_compatible_models(
    client: httpx.AsyncClient,
    *,
    name: str,
    label: str,
    endpoint: str,
    api_key: str,
    model: str,
) -> Dict[str, Any]:
    try:
        resp = await client.get(
            endpoint,
            headers={"Authorization": f"Bearer {api_key}"},
        )
        if resp.status_code == 200:
            return {
                "provider": name,
                "label": label,
                "configured": True,
                "reachable": True,
                "model": model,
                "detail": "Terhubung",
            }
        return {
            "provider": name,
            "label": label,
            "configured": True,
            "reachable": False,
            "model": model,
            "detail": _extract_provider_error(resp),
        }
    except Exception as exc:
        return {
            "provider": name,
            "label": label,
            "configured": True,
            "reachable": False,
            "model": model,
            "detail": str(exc),
        }


async def _probe_gemini_models(
    client: httpx.AsyncClient,
    *,
    api_key: str,
    model: str,
) -> Dict[str, Any]:
    try:
        resp = await client.get(
            "https://generativelanguage.googleapis.com/v1beta/models",
            params={"key": api_key},
        )
        if resp.status_code == 200:
            return {
                "provider": "gemini",
                "label": "Google Gemini",
                "configured": True,
                "reachable": True,
                "model": model,
                "detail": "Terhubung",
            }
        return {
            "provider": "gemini",
            "label": "Google Gemini",
            "configured": True,
            "reachable": False,
            "model": model,
            "detail": _extract_provider_error(resp),
        }
    except Exception as exc:
        return {
            "provider": "gemini",
            "label": "Google Gemini",
            "configured": True,
            "reachable": False,
            "model": model,
            "detail": str(exc),
        }


async def get_ai_provider_status(probe_live: bool = False) -> Dict[str, Any]:
    """Laporkan status konfigurasi & keterjangkauan provider AI Advisor (tanpa membocorkan API key)."""
    groq_key = (os.getenv("GROQ_API_KEY") or "").strip()
    openrouter_key = (os.getenv("OPENROUTER_API_KEY") or "").strip()
    openai_key = (os.getenv("OPENAI_API_KEY") or "").strip()
    gemini_key = (os.getenv("GEMINI_API_KEY") or "").strip()

    preferred = (os.getenv("AI_PROVIDER") or "").strip().lower()
    order: List[str] = []
    if preferred in ("groq", "openrouter", "openai", "gemini"):
        order.append(preferred)
    for name in ("groq", "openrouter", "openai", "gemini"):
        if name not in order:
            order.append(name)

    configs = {
        "groq": {
            "label": "Groq AI",
            "key": groq_key,
            "model": (os.getenv("GROQ_MODEL") or os.getenv("AI_MODEL") or _DEFAULT_GROQ_MODELS[0]).strip(),
            "endpoint": "https://api.groq.com/openai/v1/models",
        },
        "openrouter": {
            "label": "OpenRouter AI",
            "key": openrouter_key,
            "model": (os.getenv("OPENROUTER_MODEL") or os.getenv("AI_MODEL") or _DEFAULT_OPENROUTER_MODELS[0]).strip(),
            "endpoint": "https://openrouter.ai/api/v1/models",
        },
        "openai": {
            "label": "OpenAI-Compatible",
            "key": openai_key,
            "model": (os.getenv("OPENAI_MODEL") or os.getenv("AI_MODEL") or "gpt-4o-mini").strip(),
            "endpoint": f"{(os.getenv('OPENAI_BASE_URL') or 'https://api.openai.com/v1').rstrip('/')}/models",
        },
        "gemini": {
            "label": "Google Gemini",
            "key": gemini_key,
            "model": (os.getenv("GEMINI_MODEL") or _cached_active_gemini_model or _DEFAULT_GEMINI_MODELS[0]).strip(),
            "endpoint": "https://generativelanguage.googleapis.com/v1beta/models",
        },
    }

    configured = [name for name in order if configs[name]["key"]]
    providers_detail: List[Dict[str, Any]] = []

    if probe_live and configured:
        async with httpx.AsyncClient(timeout=5.0) as client:
            tasks = []
            for name in order:
                cfg = configs[name]
                if not cfg["key"]:
                    providers_detail.append({
                        "provider": name,
                        "label": cfg["label"],
                        "configured": False,
                        "reachable": False,
                        "model": cfg["model"],
                        "detail": "API key belum dikonfigurasi",
                    })
                elif name == "gemini":
                    tasks.append(_probe_gemini_models(client, api_key=cfg["key"], model=cfg["model"]))
                else:
                    tasks.append(
                        _probe_openai_compatible_models(
                            client,
                            name=name,
                            label=cfg["label"],
                            endpoint=cfg["endpoint"],
                            api_key=cfg["key"],
                            model=cfg["model"],
                        )
                    )
            if tasks:
                live_results = await asyncio.gather(*tasks)
                by_name = {item["provider"]: item for item in live_results}
                providers_detail = [
                    by_name[name] if name in by_name else next(p for p in providers_detail if p["provider"] == name)
                    for name in order
                ]
    else:
        for name in order:
            cfg = configs[name]
            is_cfg = bool(cfg["key"])
            providers_detail.append({
                "provider": name,
                "label": cfg["label"],
                "configured": is_cfg,
                "reachable": is_cfg,
                "model": cfg["model"],
                "detail": "Terkonfigurasi" if is_cfg else "API key belum dikonfigurasi",
            })

    reachable_list = [p for p in providers_detail if p["configured"] and p["reachable"]]
    active = len(reachable_list) > 0
    primary = reachable_list[0]["provider"] if reachable_list else (configured[0] if configured else None)

    return {
        "active": active,
        "configured": len(configured) > 0,
        "primary_provider": primary,
        "configured_providers": configured,
        "providers": providers_detail,
    }
