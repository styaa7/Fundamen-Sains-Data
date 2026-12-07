"""
SkripsiFlow Gemini AI Advisor — Integrasi LLM untuk Pra-Review Topik Skripsi.

Menggabungkan output model ML klasik (Naive Bayes & SVM) dengan Gemini API
untuk memberikan saran perbaikan terstruktur dan alternatif judul akademik.
"""

import json
import os
from typing import Any, Dict

import httpx


class AiAdvisorError(Exception):
    """Error terstruktur saat memanggil Gemini AI API."""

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
    api_key = (os.getenv("GEMINI_API_KEY") or "").strip()
    if not api_key:
        raise AiAdvisorError(
            "GEMINI_API_KEY belum dikonfigurasi di server (.env / Render Environment).",
            status_code=503,
        )

    model_name = (os.getenv("GEMINI_MODEL") or "gemini-2.5-flash").strip()
    endpoint = (
        f"https://generativelanguage.googleapis.com/v1beta/models/"
        f"{model_name}:generateContent"
    )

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

    payload = {
        "contents": [{"parts": [{"text": prompt}]}],
        "generationConfig": {
            "temperature": 0.4,
            "responseMimeType": "application/json",
        },
    }

    try:
        async with httpx.AsyncClient(timeout=20.0) as client:
            response = await client.post(
                endpoint,
                params={"key": api_key},
                json=payload,
            )
    except httpx.TimeoutException as exc:
        raise AiAdvisorError("Permintaan ke Gemini API timeout (>20 detik).", status_code=504) from exc
    except httpx.HTTPError as exc:
        raise AiAdvisorError(f"Koneksi ke Gemini API gagal: {exc}", status_code=502) from exc

    if response.status_code == 429:
        raise AiAdvisorError(
            "Kuota Gemini API sedang penuh (rate limit). Coba beberapa saat lagi.",
            status_code=429,
        )
    if response.status_code >= 400:
        raise AiAdvisorError(
            f"Gemini API menolak permintaan (HTTP {response.status_code}). Periksa API key & kuota.",
            status_code=502,
        )

    try:
        body = response.json()
        raw_text = body["candidates"][0]["content"]["parts"][0]["text"]
        parsed = _extract_json_payload(raw_text)
    except (KeyError, IndexError, TypeError, json.JSONDecodeError) as exc:
        raise AiAdvisorError(
            "Respons Gemini API tidak sesuai format JSON yang diharapkan.",
            status_code=502,
        ) from exc

    def _str_list(key: str) -> list[str]:
        val = parsed.get(key)
        if not isinstance(val, list):
            return []
        return [str(item).strip() for item in val if str(item).strip()]

    return {
        "ringkasan": str(parsed.get("ringkasan") or "").strip(),
        "kelebihan": _str_list("kelebihan"),
        "saran_perbaikan": _str_list("saran_perbaikan"),
        "alternatif_judul": _str_list("alternatif_judul"),
        "model": model_name,
    }
